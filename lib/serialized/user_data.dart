import 'package:fabric_flutter/serialized/user_status.dart';
import 'package:material_ui/material_ui.dart';
import 'package:json_annotation/json_annotation.dart';

import '../helper/firestore_helper.dart';
import '../helper/utils.dart';

part 'user_data.g.dart';

enum UserPresence { active, inactive, away }

/// User Device OS
enum UserOS { android, ios, macos, linux, web, fuchsia, windows, unknown }

/// Billing Subscription Status for a user account.
///
/// Governs whether the account's subscription is active, within its grace
/// period, or on hold. A missing status is treated as [ok] since an account
/// without a hold marker is not on hold.
enum UserBillingStatus {
  /// Billing is current and the account is not on hold.
  ok,

  /// The subscription is within its grace period before being held.
  grace,

  /// Billing has lapsed and the account is on hold.
  hold,
}

/// Stores the completion status of onboarding steps for a user.
///
/// Onboarding flags track whether the user has completed critical setup tasks
/// such as accepting terms, uploading an avatar, or finishing the main flow.
@JsonSerializable(explicitToJson: true, checked: true)
class UserDataOnboarding {
  @JsonKey(includeIfNull: true)
  final bool avatar;
  @JsonKey(includeIfNull: true)
  final bool name;
  @JsonKey(includeIfNull: true)
  final bool terms;
  @JsonKey(includeIfNull: true)
  final bool main;

  UserDataOnboarding({
    this.main = false,
    this.avatar = false,
    this.name = false,
    this.terms = false,
  });

  factory UserDataOnboarding.fromJson(Map<String, dynamic>? json) =>
      _$UserDataOnboardingFromJson(json ?? {});

  Map<String, dynamic> toJson() => _$UserDataOnboardingToJson(this);
}

/// Stores social media and web links associated with a user profile.
///
/// These links enable the application to display and navigate to the user's
/// external profiles and personal website across common social platforms.
@JsonSerializable(explicitToJson: true, checked: true)
class InterfaceLinks {
  @JsonKey(includeIfNull: true)
  String? behance;
  @JsonKey(includeIfNull: true)
  String? dribbble;
  @JsonKey(includeIfNull: true)
  String? facebook;
  @JsonKey(includeIfNull: true)
  String? instagram;
  @JsonKey(includeIfNull: true)
  String? linkedin;
  @JsonKey(includeIfNull: true)
  String? tiktok;
  @JsonKey(includeIfNull: true)
  String? x;
  @JsonKey(includeIfNull: true)
  String? website;
  @JsonKey(includeIfNull: true)
  String? youtube;

  InterfaceLinks({
    this.behance,
    this.dribbble,
    this.facebook,
    this.instagram,
    this.linkedin,
    this.tiktok,
    this.x,
    this.youtube,
    this.website,
  });

  factory InterfaceLinks.fromJson(Map<String, dynamic>? json) =>
      _$InterfaceLinksFromJson(json ?? {});

  Map<String, dynamic> toJson() => _$InterfaceLinksToJson(this);
}

/// Loan from loan service
List<String> _fcmFromJson(dynamic json) {
  if (json == null) return [];
  if (json is String) return [json];
  if (json is Iterable) {
    return json
        .map((e) => e?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }
  return [];
}

/// Loan from loan service
@JsonSerializable(explicitToJson: true, checked: true)
class UserData {
  /// User avatar URL
  @JsonKey(includeIfNull: false)
  final String? avatar;

  /// email used for authentication
  @JsonKey(includeIfNull: false)
  String? email;

  /// Firebase Cloud Messaging [fcm] token https://firebase.google.com/docs/cloud-messaging
  @JsonKey(includeToJson: false, fromJson: _fcmFromJson)
  final List<String> fcm;

  /// User id
  @JsonKey(includeIfNull: false)
  final dynamic id;

  /// User name = [firstName] + [lastName]
  @JsonKey(includeIfNull: true)
  final String name;

  /// First Name
  @JsonKey(includeIfNull: false)
  String? firstName;

  /// Name abbreviation
  /// abbr = [firstName] + [lastName] first characters
  @JsonKey(includeIfNull: false)
  final String abbr;

  /// Last Name
  @JsonKey(includeIfNull: false)
  String? lastName;

  /// Language
  @JsonKey(includeIfNull: false)
  String? language;

  /// User onboarding journey
  @JsonKey(includeIfNull: false)
  final UserDataOnboarding? onboarding;

  /// User Links
  @JsonKey(includeIfNull: false)
  InterfaceLinks? links;

  /// User device type
  @JsonKey(includeIfNull: true, defaultValue: UserOS.unknown)
  UserOS os;

  /// Last time the user was ping
  @JsonKey(
    fromJson: FirestoreHelper.timestampFromJson,
    // toJson: FirestoreHelper.timestampToJson,
    includeIfNull: true,
    defaultValue: null,
    includeToJson: false,
  )
  final DateTime? ping;

  /// phone used for authentication
  @JsonKey(includeIfNull: false)
  String? phone;

  /// Holds a plain-text password used exclusively when creating a new user.
  ///
  /// This field is **write-only by convention**: it is never read back from the
  /// database (Firestore security rules prevent storing it), and it is `null`
  /// for every existing-user fetch. It is serialized into [toJson] only so that
  /// callers can pass the value to a Cloud Function or auth endpoint during
  /// account creation. Once the account is created the field should be treated
  /// as `null` and discarded.
  @JsonKey(includeIfNull: false)
  String? password;

  /// User role
  @JsonKey(includeIfNull: true)
  String role;

  /// User role
  @JsonKey(includeIfNull: false)
  Map<String, String> groups;

  @JsonKey(includeIfNull: false)
  List<String> roles;

  /// User presence
  final UserPresence presence;

  /// Optional username
  @JsonKey(includeIfNull: false)
  String? username;

  /// Billing Customer ID
  @JsonKey(includeToJson: false)
  final String? bcId;

  /// Billing Subscription ID
  @JsonKey(includeToJson: false)
  final String? bsId;

  /// Billing Subscription Item ID to track events
  @JsonKey(includeToJson: false)
  final String? bsiId;

  /// Billing Subscription Status
  ///
  /// Read from the billing provider only; a missing value means the account is
  /// not on hold, so it defaults to [UserBillingStatus.ok].
  @JsonKey(
    includeToJson: false,
    defaultValue: UserBillingStatus.ok,
    unknownEnumValue: UserBillingStatus.ok,
  )
  final UserBillingStatus bss;

  /// Billing Grace Until
  ///
  /// End of the grace period before a held subscription is enforced. Read from
  /// the billing provider only.
  @JsonKey(
    fromJson: FirestoreHelper.timestampFromJson,
    includeIfNull: true,
    defaultValue: null,
    includeToJson: false,
  )
  final DateTime? bgu;

  /// Theme Mode
  @JsonKey(
    includeIfNull: false,
    defaultValue: ThemeMode.light,
    unknownEnumValue: ThemeMode.light,
  )
  final ThemeMode theme;

  /// Country code
  String? country;

  /// Visual Density
  /// Custom visual density for the user interface
  @JsonKey(includeIfNull: false, unknownEnumValue: CustomVisualDensity.adaptive)
  final CustomVisualDensity visualDensity;

  UserData({
    this.onboarding,
    this.phone,
    this.ping,
    this.username,
    this.email,
    this.fcm = const [],
    this.id,
    this.role = 'unknown',
    this.groups = const {},
    this.roles = const [],
    this.avatar,
    this.firstName,
    this.lastName,
    this.language,
    this.password,
    this.bcId,
    this.bsId,
    this.bsiId,
    this.bss = UserBillingStatus.ok,
    this.bgu,
    this.theme = ThemeMode.light,
    this.links,
    this.os = UserOS.unknown,
    this.country,
    this.visualDensity = CustomVisualDensity.adaptive,
  }) : presence = Utils.getPresence(ping),
       name = Utils.nameFromParts(firstName: firstName, lastName: lastName),
       abbr = Utils.nameAbbreviation(firstName: firstName, lastName: lastName);

  factory UserData.fromJson(Map<String, dynamic>? json) =>
      _$UserDataFromJson(json ?? {});

  Map<String, dynamic> toJson() => _$UserDataToJson(this);
}
