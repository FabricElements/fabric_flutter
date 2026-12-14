import 'dart:async';
import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../helper/log_color.dart';
import '../helper/serialization_error.dart';
import '../helper/user_roles.dart';
import '../helper/utils.dart';
import '../serialized/user_data.dart';
import '../serialized/user_status.dart';
import 'state_document.dart';

final _auth = FirebaseAuth.instance;
final db = FirebaseFirestore.instance;

/// This is a change notifier class which keeps track of state within the widgets.
class StateUser extends StateDocument {
  StateUser();

  /// State specific functionality
  User? _userObject;
  Map<String, dynamic>? _claims;
  String? _pingReference;
  DateTime _pingLast = DateTime.now().subtract(const Duration(minutes: 10));

  bool _init = false;
  String? _language;
  ThemeMode? _theme;

  // Initialize the user status
  bool _ready = false;

  /// Tracks whether a deserialization error occurred during the last [serialized] read.
  ///
  /// This flag complements the [error] property, which uses dedup logic to avoid
  /// notifying listeners twice for the same error message. [hadSerializationError]
  /// is not deduplicated, so consumers can reliably detect every deserialization
  /// failure, including repeated failures on the same data. The flag is reset at
  /// the start of each [serialized] read and reflects whether that specific read failed.
  bool _hadSerializationError = false;

  /// Returns whether a deserialization error occurred during the last [serialized] read.
  bool get hadSerializationError => _hadSerializationError;

  @override
  int get debounceTime =>
      _ready && !loading && initialized ? super.debounceTime : 3000;

  /// More at [streamStatus]
  /// ignore: close_sinks
  final _controllerStreamStatus = StreamController<UserStatus>.broadcast();

  /// More at [streamUser]
  /// ignore: close_sinks
  final _controllerStreamUser = StreamController<User?>.broadcast();

  /// More at [streamSerialized]
  /// ignore: close_sinks
  final _controllerStreamSerialized = StreamController<UserData?>.broadcast();

  /// Independent function to clear all credential data
  void clearAuth({bool notify = false}) {
    _theme = null;
    _userObject = null;
    _claims = null;
    _token = null;
    error = null;
    return clear(notify: notify);
  }

  /// More at [token]
  String? _token;

  /// Gets the authenticated user token and retrieves costume claims
  Future<void> _getToken(User? userObject) async {
    _claims = null;
    _token = null;
    if (userObject != null) {
      try {
        final tokenResult = await userObject.getIdTokenResult();
        _token = tokenResult.token;
        _claims = tokenResult.claims;
      } catch (e) {
        debugPrint(LogColor.error(e));
      }
    }
    if (userObject != null && initialized) notifyListeners();
    await _userStatusUpdate();
  }

  /// Get user token
  String? get token {
    if (_token == null) _getToken(object);
    return _token;
  }

  /// Get user id
  String? get id => _userObject?.uid;

  /// Set object with the [User] data
  set object(User? user) {
    _userObject = user;
    _controllerStreamUser.sink.add(_userObject);
    if (initialized) notifyListeners();
  }

  /// [admin] Returns true if the authenticated user is an admin
  bool get admin => role == 'admin';

  /// [role] Returns user role
  String get role =>
      (serialized.role != 'unknown' ? serialized.role : null) ??
      claims['role'] ??
      'unknown';

  /// [object] Returns a [User] object
  User? get object => _userObject;

  Map<String, dynamic> get claims => _claims ?? {};

  /// Returns serialized data [UserData]
  ///
  /// [serialized] is read many times per update — `role` reads it twice,
  /// `admin`/`id`/`signedIn` route through it, and every widget that watches
  /// this notifier reads it on build. Because [data] is replaced by a new map
  /// on each update (never mutated in place), [cachedSerialize] lets repeated
  /// reads of the same data reuse the previous [UserData] instead of rebuilding
  /// it with [UserData.fromJson] each time.
  @override
  UserData get serialized {
    final currentData = data;
    try {
      _hadSerializationError = false;
      return cachedSerialize(
        currentData,
        () => UserData.fromJson(currentData ?? {}),
      );
    } catch (e) {
      _hadSerializationError = true;
      error = serializationError(e);
      return UserData.fromJson(null);
    }
  }

  /// [signedIn] Returns true when the user is authenticated
  bool get signedIn => _userObject != null;

  /// Returns the current user role
  String roleFromData({
    String? group,

    /// [clean] returns the role without the group
    bool clean = false,
  }) {
    if (id != null && admin) {
      return role;
    }
    if (group == null || data == null) {
      return role;
    }
    return UserRoles.roleFromData(
      group: group,
      compareData: data,
      role: role,
      clean: clean,
    );
  }

  /// Ping user
  ///
  /// Requires a document reference, so this is a no-op until [ref] is assigned
  /// by a successful sign-in.
  void ping(String reference) async {
    if (ref == null || reference == _pingReference) return;
    _pingLast = serialized.ping ?? _pingLast;
    DateTime timeRef = DateTime.now().subtract(const Duration(minutes: 1));
    if (_pingLast.isAfter(timeRef)) return;
    _pingReference = reference;
    _pingLast = DateTime.now(); // Define before saving because it's async
    /// Get user device
    UserOS userOs = UserOS.unknown;
    try {
      if (kIsWeb) {
        userOs = UserOS.web;
      } else {
        String os = Platform.operatingSystem;
        userOs = UserOS.values.firstWhere(
          (e) => e.name == os.toLowerCase(),
          orElse: () => UserOS.unknown,
        );
      }
    } catch (e) {
      debugPrint(LogColor.error('Device type error: ${e.toString()}'));
    }

    /// Save ping data
    try {
      await ref?.set({
        'ping': FieldValue.serverTimestamp(),
        'os': userOs.name,
      }, SetOptions(merge: true));
    } catch (error) {
      debugPrint(LogColor.error('User ping error: ${error.toString()}'));
    }
  }

  /// Sign Out user
  void signOut() async {
    try {
      /// Ping user before sign out to change the status
      await ref?.set({
        'ping': DateTime.timestamp().subtract(const Duration(minutes: 5)),
      }, SetOptions(merge: true));
    } catch (error) {
      debugPrint(LogColor.error('User ping error: ${error.toString()}'));
    }
    await cancel(notify: false);
    // Force initialized to prevent debounce and ensure the status is updated immediately
    initialized = true;
    await _auth.signOut();
    clearAuth(notify: false);
    await _userStatusUpdate();
  }

  /// Displays content only if the the role matches for current user
  bool accessByRole({String? group, List<String> roles = const ['admin']}) {
    return roles.contains(roleFromData(group: group));
  }

  /// Keep the last user status to prevent unnecessary updates
  UserStatus? _lastUserStatus;

  /// User Status
  UserStatus get userStatus => UserStatus(
    role: role,
    admin: admin,
    signedIn: signedIn,
    uid: object?.uid,
    language: language,
    theme: theme,
    visualDensity: visualDensity,
    // DO NOT USE firestore document as a source of truth for ready status
    // because it can cause flickering when the document is loading or has an error
    ready: _ready && _init,
  );

  /// Update user status data
  Future<void> _userStatusUpdate() async {
    if (!_ready || !userStatus.ready) return;
    // Deep comparison
    Map<String, dynamic> oldUserStatus = _lastUserStatus?.toJson() ?? {};
    Map<String, dynamic> newUserStatus = userStatus.toJson();
    if (const DeepCollectionEquality().equals(oldUserStatus, newUserStatus)) {
      return;
    }
    _lastUserStatus = userStatus;
    _controllerStreamStatus.sink.add(userStatus);
    notifyListeners();
  }

  /// Fetch user data in case the user is authenticated but the user data is not loaded yet
  /// (e.g. after a hot reload or loosing connection and getting it back)
  /// This function is independent and can be called multiple times without causing duplicated calls or flickering
  Future<void> _loadUserData(String? uid) async {
    if (uid == null) return;
    bool hasUserData = (initialized && (data?.isNotEmpty ?? false));
    if (object?.uid == uid && hasUserData) {
      return;
    }

    /// Small delay to ensure everything is ready and avoid flickering
    await Future.delayed(Duration(milliseconds: debounceTimeNotInitialized));
    try {
      /// Get User document data
      ref = db.collection('user').doc(uid);
      await listen();
    } catch (e) {
      debugPrint(
        LogColor.error(
          'StateUser - Listen User Document error: ${e.toString()}',
        ),
      );
    }
  }

  /// Refresh auth state
  Future<void> _refreshAuth(User? userObject) async {
    if (!_init) return;
    if (userObject == null) {
      _ready = false;
      await cancel(notify: true);
      clearAuth(notify: true);
    } else {
      /// Only transition to not-ready when the user identity actually changes
      /// (fresh sign-in, account switch). Keep [ready] true for same-user
      /// re-emits (token refresh ~every 60 min, Firestore user-doc ping
      /// writes) so route-level guards reading [userStatus.ready] do not
      /// replace content with a loading spinner during a transient refresh.
      final bool sameUser = _userObject?.uid == userObject.uid;
      if (!sameUser) _ready = false;

      /// Load user data if the user is authenticated but the user data is not loaded yet
      await _loadUserData(userObject.uid);
      try {
        /// Get user token
        /// Call before _controllerStreamStatus to prevent unauthenticated calls
        await _getToken(userObject);
      } catch (e) {
        debugPrint(
          LogColor.error('StateUser - Refresh auth error: ${e.toString()}'),
        );
      }
    }

    /// Set user object
    object = userObject;

    /// Small delay to ensure all streams are updated
    await Future.delayed(Duration(milliseconds: debounceTimeNotInitialized));
    await _userStatusUpdate();
    if (userObject != null) {
      /// Wait 3 seconds to ensure everything is ready and avoid flickering
      await Future.delayed(const Duration(seconds: 3));
    }
    _ready = true;
    await _userStatusUpdate();
  }

  /// Init app and prevent duplicated calls
  Future<void> init() async {
    /// Prevent duplicated calls when the user is already authenticated and has user data loaded
    if (_init) {
      await _loadUserData(object?.uid);
      return;
    }
    _init = true;
    Utils.getLanguage()
        .then((value) => _language = value)
        .catchError((error) => '');

    /// Listen to user changes
    _auth.userChanges().listen(
      _refreshAuth,
      onError: (e) {
        debugPrint(
          LogColor.error('StateUser - Auth userChanges error: ${e.toString()}'),
        );
        error = e.toString();
        _ready = true;
        _userStatusUpdate();
      },
    );
  }

  bool get initCalled => _init;

  /// Stream Firebase [User] data
  Stream<User?> get streamUser => _controllerStreamUser.stream;

  /// Stream UserState
  Stream<UserStatus> get streamStatus => _controllerStreamStatus.stream;

  /// Stream serialized [UserData]
  Stream<UserData?> get streamSerialized => _controllerStreamSerialized.stream;

  /// Get User or Device language
  String get language => _language ?? 'en';

  /// Set User or Device language
  set language(String value) {
    _language = value;
  }

  /// Get User or Device language
  ThemeMode get theme => _theme ?? ThemeMode.system;

  /// Visual density for the app
  CustomVisualDensity? _visualDensity;

  /// Visual density for the app
  CustomVisualDensity get visualDensity =>
      _visualDensity ?? CustomVisualDensity.adaptive;

  /// Visual density for the app
  VisualDensity get visualDensityValue {
    switch (visualDensity) {
      case CustomVisualDensity.compact:
        return VisualDensity.compact;
      case CustomVisualDensity.comfortable:
        return VisualDensity.comfortable;
      case CustomVisualDensity.standard:
        return VisualDensity.standard;
      case CustomVisualDensity.large:
        return VisualDensity(horizontal: 2, vertical: 2);
      // case CustomVisualDensity.adaptive:
      default:
        return VisualDensity.adaptivePlatformDensity;
    }
  }

  @override
  callbackDefault(dynamic data) async {
    _controllerStreamSerialized.sink.add(data != null ? serialized : null);
    if ((_language ?? 'en') != serialized.language) {
      _language = serialized.language;
    }
    if (_theme != serialized.theme) {
      _theme = serialized.theme;
    }
    if (_visualDensity != serialized.visualDensity) {
      _visualDensity = serialized.visualDensity;
    }
    await _userStatusUpdate();
  }
}
