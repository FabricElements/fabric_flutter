import 'dart:async';

import 'package:fabric_flutter/component/phone_input.dart';
import 'package:fabric_flutter/helper/app_global.dart';
import 'package:fabric_flutter/helper/app_localizations_delegate.dart';
import 'package:fabric_flutter/helper/email_link_storage.dart';
import 'package:fabric_flutter/placeholder/loading_screen.dart';
import 'package:fabric_flutter/state/state_analytics.dart';
import 'package:fabric_flutter/state/state_global.dart';
import 'package:fabric_flutter/state/state_user.dart';
import 'package:fabric_flutter/state/state_view_auth.dart';
import 'package:fabric_flutter/serialized/user_status.dart';
import 'package:fabric_flutter/view/view_auth_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../support/firebase_test_harness.dart';

/// Fakes [AuthService] so the page's sign-in branches become reachable.
///
/// [AuthService] is reached through `view_auth_page.dart`, which re-exports the
/// seam, so this also pins that the re-export keeps a single import working.
///
/// The real service can never fail on demand in a widget test: under the
/// mocked Firebase method channel `signInAnonymously` simply never completes,
/// so the `catch` blocks are dead code. This double either throws [error] or
/// waits on [pending], which is what lets the failure and mid-flight-dispose
/// paths be exercised.
class _FakeAuthService implements AuthService {
  /// Throws this object from every seam method when set.
  Object? error;

  /// Blocks every seam method until completed when set.
  Completer<void>? pending;

  /// Records the name of every seam method that was invoked, in order.
  final List<String> calls = <String>[];

  /// Records the argument map of every `sendSignInLinkToEmail` call.
  final List<Map<String, String?>> sentLinks = <Map<String, String?>>[];

  /// Records the `(email, link)` pair of every `signInWithEmailLink` call.
  final List<(String, String)> completedLinks = <(String, String)>[];

  /// The marker that makes [isSignInWithEmailLink] report a real link.
  ///
  /// The Firebase SDK recognises its own links by query parameters, so the
  /// double keys off `oobCode` the same way.
  static const String linkMarker = 'oobCode=';

  /// Applies the configured behavior for the seam method named [name].
  Future<void> _run(String name) async {
    calls.add(name);
    final blocker = pending;
    if (blocker != null) await blocker.future;
    final failure = error;
    if (failure != null) throw failure;
  }

  @override
  Future<void> signInAnonymously() => _run('signInAnonymously');

  @override
  Future<void> signInWithApple({
    AuthWebSignInMode webSignInMode = AuthWebSignInMode.redirect,
  }) => _run('signInWithApple');

  @override
  Future<void> signInWithGoogle({
    required List<String> scopes,
    AuthWebSignInMode webSignInMode = AuthWebSignInMode.redirect,
  }) => _run('signInWithGoogle');

  @override
  Future<void> resolveRedirectSignIn() => _run('resolveRedirectSignIn');

  @override
  Future<String> signInWithPhoneNumber(String phoneNumber) async {
    await _run('signInWithPhoneNumber');
    return 'verification-id';
  }

  @override
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required PhoneVerificationCompleted verificationCompleted,
    required PhoneVerificationFailed verificationFailed,
    required PhoneCodeSent codeSent,
    required PhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
  }) => _run('verifyPhoneNumber');

  @override
  Future<void> confirmPhoneCode(String smsCode) => _run('confirmPhoneCode');

  @override
  Future<void> signInWithPhoneCredential({
    required String verificationId,
    required String smsCode,
  }) => _run('signInWithPhoneCredential');

  @override
  Future<void> signInWithCredential(AuthCredential credential) =>
      _run('signInWithCredential');

  @override
  Future<void> sendSignInLinkToEmail({
    required String email,
    required String url,
    String? iOSBundleId,
    String? androidPackageName,
    bool androidInstallApp = false,
    String? linkDomain,
  }) async {
    await _run('sendSignInLinkToEmail');
    sentLinks.add(<String, String?>{
      'email': email,
      'url': url,
      'iOSBundleId': iOSBundleId,
      'androidPackageName': androidPackageName,
      'androidInstallApp': '$androidInstallApp',
      'linkDomain': linkDomain,
    });
  }

  @override
  bool isSignInWithEmailLink(String link) => link.contains(linkMarker);

  @override
  Future<void> signInWithEmailLink({
    required String email,
    required String link,
  }) async {
    await _run('signInWithEmailLink');
    completedLinks.add((email, link));
  }

  @override
  Future<void> completeEmailLinkSignIn(String link) async {
    await _run('completeEmailLinkSignIn');
    if (!isSignInWithEmailLink(link)) return;
    completedLinks.add(('stored@example.com', link));
  }
}

/// Mounts [ViewAuthPage] with the providers and localizations it reads.
///
/// [connected] seeds [StateGlobal.connected]; the page shows its loader until a
/// device is connected. [state] lets a test drive the auth-flow section before
/// or after mounting. [authService] replaces the Firebase backend so sign-in
/// results can be controlled. The navigator and scaffold-messenger keys are
/// wired the way consumers must wire them, because the page's failure alerts
/// are raised without a context and resolve the root one instead. The returned
/// future settles the 500ms post-frame delay the page uses to flip its private
/// `initialized` flag, so callers land on the fully rendered page rather than
/// the loading screen.
///
/// [size] pins the logical viewport, and [padding] installs a synthetic
/// [MediaQuery] inset, so a test can reproduce a device whose content does not
/// fit below the status bar. [textScaler] enlarges text the same way. All three
/// default to the ambient values, so a test that does not ask for them renders
/// exactly what it did before.
///
/// [stateUser] is registered only when supplied, which keeps every existing
/// test on the no-`StateUser` tree the page has to tolerate.
Future<StateViewAuth> _pumpAuth(
  WidgetTester tester, {
  bool connected = true,
  StateViewAuth? state,
  StateUser? stateUser,
  bool phone = false,
  bool google = false,
  bool anonymous = false,
  bool email = false,
  String? emailLinkDomain,
  bool emailLinkAndroidInstallApp = false,
  String? title,
  String? description,
  String? logo,
  bool logoCircle = false,
  Size? size,
  EdgeInsets? padding,
  TextScaler? textScaler,
  TargetPlatform? platform,
  bool settle = true,
  AuthService? authService,
  List<ViewAuthLegalLink>? legalLinks,
  AuthWebSignInMode webSignInMode = AuthWebSignInMode.redirect,
}) async {
  final global = StateGlobal()..connected = connected;
  final viewAuth = state ?? StateViewAuth();
  if (size != null) {
    // A logical pixel ratio of 1 makes `size` the exact logical viewport.
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<StateGlobal>.value(value: global),
        ChangeNotifierProvider<StateAnalytics>.value(value: StateAnalytics()),
        ChangeNotifierProvider<StateViewAuth>.value(value: viewAuth),
        if (stateUser != null)
          ChangeNotifierProvider<StateUser>.value(value: stateUser),
      ],
      child: MaterialApp(
        navigatorKey: AppGlobal.navigatorKey,
        scaffoldMessengerKey: AppGlobal.snackbarKey,
        localizationsDelegates: const [AppLocalizationsDelegate(locales: {})],
        supportedLocales: const [Locale('en', 'US')],
        theme: platform == null ? null : ThemeData(platform: platform),
        builder: (BuildContext context, Widget? child) {
          // The page reads both values from the root MediaQuery, so overriding
          // them here is equivalent to running on the device being simulated.
          final Widget wrapped = child ?? const SizedBox.shrink();
          if (textScaler == null && padding == null) return wrapped;
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: textScaler,
              padding: padding,
              viewPadding: padding,
            ),
            child: wrapped,
          );
        },
        home: ViewAuthPage(
          url: 'https://example.com/auth',
          phone: phone,
          google: google,
          anonymous: anonymous,
          email: email,
          emailLinkDomain: emailLinkDomain,
          emailLinkAndroidInstallApp: emailLinkAndroidInstallApp,
          title: title,
          description: description,
          logo: logo,
          logoCircle: logoCircle,
          authService: authService,
          legalLinks: legalLinks,
          webSignInMode: webSignInMode,
        ),
      ),
    ),
  );
  // The page registers a post-frame callback on its first build, then awaits a
  // 500ms delay before flipping its private `initialized` flag. Pump the first
  // frame so the callback is scheduled, advance past the delay, then settle the
  // rebuild so the page leaves its loading screen.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  // The loading screen animates indefinitely, so only settle when the page is
  // expected to leave it (i.e. when the device is connected).
  if (settle) {
    await tester.pumpAndSettle();
  }
  return viewAuth;
}

/// Advances enough frames for an awaited seam call and its alert to render.
///
/// The alert is presented through the app-level [ScaffoldMessenger], so it
/// needs a frame after the future resolves and another for the snackbar
/// entrance animation.
Future<void> _settleAlert(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));
}

/// Fakes the three [StateUser] members the page reads for its sign-in reset.
///
/// The real container derives `signedIn` and `streamStatus` from the Firebase
/// singletons and only publishes a *ready* status, which a widget test cannot
/// drive. This double owns the stream, so a test can emit the exact sequence of
/// status events it wants the page to observe.
class _FakeStateUser extends StateUser {
  /// Whether [signedIn] reports an authenticated visitor.
  bool signedInValue = false;

  /// Streams the status events a test emits through [emit].
  final StreamController<UserStatus> _controller =
      StreamController<UserStatus>.broadcast();

  /// Whether [_controller] has been closed by [destroy].
  bool destroyed = false;

  /// Publishes [signedIn] as the next status event.
  void emit({required bool signedIn}) {
    signedInValue = signedIn;
    _controller.add(UserStatus(signedIn: signedIn, ready: true));
  }

  /// Closes the stream, standing in for the end of a test's lifetime.
  void destroy() {
    destroyed = true;
    _controller.close();
  }

  @override
  bool get signedIn => signedInValue;

  @override
  UserStatus get userStatus => UserStatus(signedIn: signedInValue, ready: true);

  @override
  Stream<UserStatus> get streamStatus => _controller.stream;
}

void main() {
  setUpAll(() async {
    await setupFirebaseForTest();
  });

  setUp(() {
    // A GlobalKey cannot be attached to two trees, and a key left over from a
    // torn-down pump would still resolve, so each test needs a pristine one.
    AppGlobal.navigatorKey = GlobalKey<NavigatorState>();
    // The store is a process-wide static, so a leftover address would let one
    // test complete a link another test requested.
    EmailLinkStorage.clear();
  });

  group('ViewAuthPage', () {
    group('connectivity gating', () {
      testWidgets('should show the loader while the device is offline', (
        WidgetTester tester,
      ) async {
        // Arrange & Act
        await _pumpAuth(
          tester,
          connected: false,
          anonymous: true,
          settle: false,
        );

        // Assert – offline never reaches the home section buttons.
        expect(find.byType(FilledButton), findsNothing);
      });

      testWidgets('should render the home section once connected', (
        WidgetTester tester,
      ) async {
        // Arrange & Act
        await _pumpAuth(tester, anonymous: true, title: 'Sign in here');

        // Assert
        expect(find.text('Sign in here'), findsOneWidget);
      });
    });

    group('provider gating of sign-in options', () {
      testWidgets('should render an anonymous button when enabled', (
        WidgetTester tester,
      ) async {
        // Arrange & Act
        await _pumpAuth(tester, anonymous: true);

        // Assert
        expect(find.byType(FilledButton), findsWidgets);
      });

      testWidgets('should render no auth buttons when all providers are off', (
        WidgetTester tester,
      ) async {
        // Arrange & Act
        await _pumpAuth(tester);

        // Assert
        expect(find.byType(FilledButton), findsNothing);
      });
    });

    group('section transitions', () {
      testWidgets('should surface the phone input on section 1', (
        WidgetTester tester,
      ) async {
        // Arrange
        final state = StateViewAuth()..section = 1;

        // Act
        await _pumpAuth(tester, phone: true, state: state);

        // Assert – the IndexedStack keeps every section mounted, so the phone
        // input is present and section 1 is selected.
        expect(find.byType(PhoneInput), findsOneWidget);
        final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
        expect(stack.index, 1);
      });

      testWidgets('should select section 2 for verification-code entry', (
        WidgetTester tester,
      ) async {
        // Arrange
        final state = StateViewAuth()..section = 2;

        // Act
        await _pumpAuth(tester, phone: true, state: state);

        // Assert
        final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
        expect(stack.index, 2);
      });

      testWidgets('should default to the home section', (
        WidgetTester tester,
      ) async {
        // Arrange & Act
        final state = await _pumpAuth(tester, phone: true);

        // Assert
        expect(state.section, 0);
        final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
        expect(stack.index, 0);
      });
    });

    group('anonymous sign-in through the injected service', () {
      testWidgets(
        'should confirm the temporary account when sign-in succeeds',
        (WidgetTester tester) async {
          // Arrange
          final auth = _FakeAuthService();
          await _pumpAuth(tester, anonymous: true, authService: auth);

          // Act
          await tester.tap(find.text('SIGN IN ANONYMOUSLY'));
          await _settleAlert(tester);

          // Assert – the rendered success alert, not an internal flag.
          expect(auth.calls, ['signInAnonymously']);
          expect(
            find.text('Signed in with temporary account.'),
            findsOneWidget,
          );
          expect(find.text('Sign in failed'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'should render the disabled-provider alert when anonymous auth is off',
        (WidgetTester tester) async {
          // Arrange
          final auth = _FakeAuthService()
            ..error = FirebaseAuthException(
              code: 'operation-not-allowed',
              message: 'ignored in favor of the localized copy',
            );
          await _pumpAuth(tester, anonymous: true, authService: auth);

          // Act
          await tester.tap(find.text('SIGN IN ANONYMOUSLY'));
          await _settleAlert(tester);

          // Assert – the specific message for this code, plus the shared title.
          expect(find.text('Sign in failed'), findsOneWidget);
          expect(
            find.text('Anonymous auth hasn\'t been enabled for this project.'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'should render the generic failure alert for other auth codes',
        (WidgetTester tester) async {
          // Arrange
          final auth = _FakeAuthService()
            ..error = FirebaseAuthException(code: 'network-request-failed');
          await _pumpAuth(tester, anonymous: true, authService: auth);

          // Act
          await tester.tap(find.text('SIGN IN ANONYMOUSLY'));
          await _settleAlert(tester);

          // Assert – title and body both fall back to the localized default.
          expect(find.text('Sign in failed'), findsNWidgets(2));
          expect(
            find.text('Anonymous auth hasn\'t been enabled for this project.'),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'should render the Firebase message for a non-auth Firebase error',
        (WidgetTester tester) async {
          // Arrange
          final auth = _FakeAuthService()
            ..error = FirebaseException(
              plugin: 'firebase_auth',
              message: 'Backend unavailable',
            );
          await _pumpAuth(tester, anonymous: true, authService: auth);

          // Act
          await tester.tap(find.text('SIGN IN ANONYMOUSLY'));
          await _settleAlert(tester);

          // Assert
          expect(find.text('Sign in failed'), findsOneWidget);
          expect(find.text('Backend unavailable'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('should stay silent when the user cancels', (
        WidgetTester tester,
      ) async {
        // Arrange
        final auth = _FakeAuthService()
          ..error = FirebaseAuthException(
            code: 'canceled',
            message: 'user closed the sheet',
          );
        await _pumpAuth(tester, anonymous: true, authService: auth);

        // Act
        await tester.tap(find.text('SIGN IN ANONYMOUSLY'));
        await _settleAlert(tester);

        // Assert – a cancellation is not a failure, so nothing is surfaced.
        expect(find.text('Sign in failed'), findsNothing);
        expect(find.text('user closed the sheet'), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        expect(tester.takeException(), isNull);
      });
    });

    group('loading and error states on provider buttons', () {
      testWidgets(
        'should show the loading screen while an anonymous sign-in is pending',
        (WidgetTester tester) async {
          // Arrange – hold the sign-in open so the loading state is observable.
          final blocker = Completer<void>();
          final auth = _FakeAuthService()..pending = blocker;
          await _pumpAuth(tester, anonymous: true, authService: auth);
          expect(find.byType(LoadingScreen), findsNothing);

          // Act
          await tester.tap(find.text('SIGN IN ANONYMOUSLY'));
          await tester.pump();

          // Assert – the page-level loader replaces the form while pending.
          expect(find.byType(LoadingScreen), findsOneWidget);
          expect(find.text('SIGN IN ANONYMOUSLY'), findsNothing);

          // Cleanup – release the pending call and settle the alert.
          blocker.complete();
          await _settleAlert(tester);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'should not render a raw error string from a failed anonymous sign-in',
        (WidgetTester tester) async {
          // Arrange – a plain string error lands in the generic catch arm.
          final auth = _FakeAuthService()..error = 'anonymous boom';
          await _pumpAuth(tester, anonymous: true, authService: auth);

          // Act
          await tester.tap(find.text('SIGN IN ANONYMOUSLY'));
          await _settleAlert(tester);

          // Assert – the localized fallback renders, the raw value does not.
          expect(find.text('Sign in failed'), findsNWidgets(2));
          expect(find.text('anonymous boom'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    });

    group('phone sign-in through the injected service', () {
      testWidgets(
        'should render the failure alert when phone verification is rejected',
        (WidgetTester tester) async {
          // Arrange – section 1 with a usable number renders the verify action.
          // The page picks `signInWithPhoneNumber` on web/macOS and
          // `verifyPhoneNumber` elsewhere; both fail here so the assertion
          // holds on every host.
          final state = StateViewAuth()
            ..section = 1
            ..phone = '+15555550123';
          final auth = _FakeAuthService()
            ..error = 'phone verification rejected';
          await _pumpAuth(tester, phone: true, state: state, authService: auth);

          // Act
          await tester.tap(find.text('VERIFY'));
          await _settleAlert(tester);

          // Assert
          expect(auth.calls, hasLength(1));
          expect(
            auth.calls.single,
            anyOf('signInWithPhoneNumber', 'verifyPhoneNumber'),
          );
          expect(find.text('Sign in failed'), findsNWidgets(2));
          expect(find.text('phone verification rejected'), findsNothing);
          expect(state.section, 1);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'should advance to the code section when verification succeeds',
        (WidgetTester tester) async {
          // Arrange
          final state = StateViewAuth()
            ..section = 1
            ..phone = '+15555550123';
          final auth = _FakeAuthService();
          await _pumpAuth(tester, phone: true, state: state, authService: auth);

          // Act
          await tester.tap(find.text('VERIFY'));
          await _settleAlert(tester);

          // Assert – no failure alert, and the flow moved on.
          expect(find.text('Sign in failed'), findsNothing);
          expect(state.section, 2);
          final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
          expect(stack.index, 2);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('should render the failure alert when the SMS code is '
          'refused', (WidgetTester tester) async {
        // Arrange – a six digit code on section 2 renders the sign-in action.
        final state = StateViewAuth()
          ..section = 2
          ..verificationId = 'verification-id'
          ..phoneVerificationCode = '123456';
        final auth = _FakeAuthService()..error = 'invalid sms code';
        await _pumpAuth(tester, phone: true, state: state, authService: auth);

        // Act
        await tester.tap(find.text('SIGN IN WITH PHONE'));
        await _settleAlert(tester);

        // Assert
        expect(auth.calls, ['signInWithPhoneCredential']);
        expect(find.text('Sign in failed'), findsNWidgets(2));
        expect(find.text('invalid sms code'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    });

    group('unmounting mid-flight', () {
      testWidgets('should not throw when the page is disposed before the '
          'sign-in future fails', (WidgetTester tester) async {
        // Arrange – hold the seam open so the page can be torn down while the
        // call is still in flight.
        final blocker = Completer<void>();
        final auth = _FakeAuthService()
          ..pending = blocker
          ..error = 'late failure';
        final state = StateViewAuth()
          ..section = 1
          ..phone = '+15555550123';
        await _pumpAuth(tester, phone: true, state: state, authService: auth);
        await tester.tap(find.text('VERIFY'));
        await tester.pump();

        // Act – unmount the whole app, then let the pending call fail.
        await tester.pumpWidget(const SizedBox.shrink());
        blocker.complete();
        await _settleAlert(tester);

        // Assert – no setState or BuildContext use after dispose.
        expect(auth.calls, hasLength(1));
        expect(tester.takeException(), isNull);
        expect(find.byType(SnackBar), findsNothing);
      });

      testWidgets('should not throw when the page is disposed before an '
          'anonymous sign-in resolves', (WidgetTester tester) async {
        // Arrange
        final blocker = Completer<void>();
        final auth = _FakeAuthService()..pending = blocker;
        await _pumpAuth(tester, anonymous: true, authService: auth);
        await tester.tap(find.text('SIGN IN ANONYMOUSLY'));
        await tester.pump();

        // Act
        await tester.pumpWidget(const SizedBox.shrink());
        blocker.complete();
        await _settleAlert(tester);

        // Assert
        expect(auth.calls, ['signInAnonymously']);
        expect(tester.takeException(), isNull);
        expect(find.byType(SnackBar), findsNothing);
      });
    });

    group('legal links consent line', () {
      /// Records every URL handed to the platform launcher.
      ///
      /// `url_launcher` reaches the platform through a method channel, so the
      /// test intercepts that channel instead of the plugin: the production
      /// path (`UrlSafety.launch` -> `launchUrl`) stays exactly as shipped.
      List<String> mockLauncher(WidgetTester tester) {
        final launched = <String>[];
        const channel = MethodChannel('plugins.flutter.io/url_launcher');
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (MethodCall call) async {
            if (call.method == 'launch') {
              launched.add((call.arguments as Map)['url'] as String);
            }
            return true;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          ),
        );
        return launched;
      }

      testWidgets('should render the consent sentence with every label', (
        WidgetTester tester,
      ) async {
        // Arrange & Act
        await _pumpAuth(
          tester,
          anonymous: true,
          legalLinks: [
            ViewAuthLegalLink(
              label: 'Terms',
              url: Uri.parse('https://example.com/terms'),
            ),
            ViewAuthLegalLink(
              label: 'Privacy',
              url: Uri.parse('https://example.com/privacy'),
            ),
          ],
        );

        // Assert – the sentence and both link labels are on screen.
        expect(
          find.textContaining('By continuing, you agree to our'),
          findsOneWidget,
        );
        expect(find.text('Terms'), findsOneWidget);
        expect(find.text('Privacy'), findsOneWidget);
      });

      testWidgets('should open a link externally when it is tapped', (
        WidgetTester tester,
      ) async {
        // Arrange
        final launched = mockLauncher(tester);
        await _pumpAuth(
          tester,
          anonymous: true,
          legalLinks: [
            ViewAuthLegalLink(
              label: 'Terms',
              url: Uri.parse('https://example.com/terms'),
            ),
          ],
        );

        // Act
        await tester.tap(find.text('Terms'));
        await tester.pump();

        // Assert
        expect(launched, ['https://example.com/terms']);
      });

      testWidgets('should render no consent line when no links are given', (
        WidgetTester tester,
      ) async {
        // Arrange & Act
        await _pumpAuth(tester, anonymous: true);

        // Assert
        expect(
          find.textContaining('By continuing, you agree to our'),
          findsNothing,
        );
      });
    });

    group('passwordless email-link sign-in', () {
      /// Advances past the awaited send and its success alert.
      Future<void> settleSend(WidgetTester tester) async {
        await tester.tap(find.text('EMAIL ME A SIGN-IN LINK'));
        await _settleAlert(tester);
      }

      testWidgets('should hide the email option when it is disabled', (
        WidgetTester tester,
      ) async {
        // Arrange & Act
        await _pumpAuth(tester, anonymous: true);

        // Assert
        expect(find.text('SIGN IN WITH EMAIL'), findsNothing);
      });

      testWidgets('should offer the email option when it is enabled', (
        WidgetTester tester,
      ) async {
        // Arrange & Act
        await _pumpAuth(tester, email: true);

        // Assert
        expect(find.text('SIGN IN WITH EMAIL'), findsOneWidget);
      });

      testWidgets('should reveal an email field with no password field', (
        WidgetTester tester,
      ) async {
        // Arrange
        await _pumpAuth(tester, email: true);

        // Act
        await tester.tap(find.text('SIGN IN WITH EMAIL'));
        await tester.pumpAndSettle();

        // Assert – the email step exists and no password affordance does.
        expect(find.text('Email address'), findsWidgets);
        expect(find.textContaining('password'), findsNothing);
        expect(find.textContaining('Password'), findsNothing);
        expect(find.text('SIGN UP'), findsNothing);
      });

      testWidgets('should store the email and show the inbox state', (
        WidgetTester tester,
      ) async {
        // Arrange
        final auth = _FakeAuthService();
        final state = StateViewAuth()..email = 'user@example.com';
        await _pumpAuth(
          tester,
          email: true,
          state: state,
          authService: auth,
          emailLinkDomain: 'app.example.com',
          emailLinkAndroidInstallApp: true,
        );

        // Act
        await tester.tap(find.text('SIGN IN WITH EMAIL'));
        await tester.pumpAndSettle();
        await settleSend(tester);

        // Assert
        expect(auth.calls, ['sendSignInLinkToEmail']);
        final sent = auth.sentLinks.single;
        expect(sent['email'], 'user@example.com');
        expect(sent['linkDomain'], 'app.example.com');
        expect(sent['androidInstallApp'], 'true');
        expect(state.emailLinkSent, isTrue);
        expect(state.section, 4);
        expect(find.text('Check your inbox'), findsOneWidget);
        final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
        expect(stack.index, 4);
      });

      testWidgets('should keep the path and query in the continue URL', (
        WidgetTester tester,
      ) async {
        // Arrange – the page is mounted at a deep link the host owns.
        final auth = _FakeAuthService();
        final state = StateViewAuth()..email = 'user@example.com';
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<StateGlobal>.value(
                value: StateGlobal()..connected = true,
              ),
              ChangeNotifierProvider<StateAnalytics>.value(
                value: StateAnalytics(),
              ),
              ChangeNotifierProvider<StateViewAuth>.value(value: state),
            ],
            child: MaterialApp(
              navigatorKey: AppGlobal.navigatorKey,
              scaffoldMessengerKey: AppGlobal.snackbarKey,
              localizationsDelegates: const [
                AppLocalizationsDelegate(locales: {}),
              ],
              supportedLocales: const [Locale('en', 'US')],
              home: ViewAuthPage(
                url: 'https://app.example.com/connect?request=rid-42',
                email: true,
                authService: auth,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();

        // Act
        await tester.tap(find.text('SIGN IN WITH EMAIL'));
        await tester.pumpAndSettle();
        await settleSend(tester);

        // Assert – both the path and the query survive into the link settings,
        // so the host page resumes the flow it interrupted.
        final continueUrl = Uri.parse(auth.sentLinks.single['url']!);
        expect(continueUrl.path, '/connect');
        expect(continueUrl.queryParameters['request'], 'rid-42');
      });

      testWidgets('should complete the sign-in from an incoming link', (
        WidgetTester tester,
      ) async {
        // Arrange – a host forwards the link it received on a native platform.
        const link =
            'https://app.example.com/connect?request=rid-42&oobCode=abc123';
        final auth = _FakeAuthService();
        final state = StateViewAuth();
        EmailLinkStorage.write('user@example.com');
        await _pumpAuth(tester, email: true, state: state, authService: auth);
        final page = tester.state<ViewAuthPageState>(find.byType(ViewAuthPage));

        // Act
        await page.completeEmailLinkSignIn(link);
        await _settleAlert(tester);

        // Assert – the remembered address is used, and forgotten afterwards so
        // a later link cannot reuse it.
        expect(auth.calls, ['signInWithEmailLink']);
        expect(auth.completedLinks, [('user@example.com', link)]);
        expect(EmailLinkStorage.read(), isNull);
        expect(state.awaitingEmailForLink, isFalse);
        expect(state.emailLinkSent, isFalse);
      });

      testWidgets(
        'should leave a link-purposed entry for the host linking flow',
        (WidgetTester tester) async {
          // Arrange – the host app asked for the link to link an email address
          // to the signed-in account, so it tagged the stored entry `link` and
          // will redeem the single-use `oobCode` itself.
          const link =
              'https://app.example.com/connect?request=rid-42&oobCode=abc123';
          final auth = _FakeAuthService();
          final state = StateViewAuth();
          EmailLinkStorage.write(
            'user@example.com',
            purpose: EmailLinkPurpose.link,
          );
          await _pumpAuth(tester, email: true, state: state, authService: auth);
          final page = tester.state<ViewAuthPageState>(
            find.byType(ViewAuthPage),
          );

          // Act – the host forwards the link to the page.
          await page.completeEmailLinkSignIn(link);
          await tester.pumpAndSettle();

          // Assert – no completion is attempted and nothing is consumed: the
          // entry, the address, and the single-use code are all left for the
          // host's linking flow.
          expect(auth.calls, <String>[]);
          expect(auth.completedLinks, isEmpty);
          expect(EmailLinkStorage.read(), 'user@example.com');
          expect(EmailLinkStorage.readPurpose(), EmailLinkPurpose.link);
          expect(state.awaitingEmailForLink, isFalse);
          expect(state.returnUrl, isNot(link));
        },
      );

      testWidgets('should not alert or park on the inbox step when opened', (
        WidgetTester tester,
      ) async {
        // Arrange – the visitor already opened the link, which is itself the
        // confirmation that they received it.
        const link =
            'https://app.example.com/connect?request=rid-42&oobCode=abc123';
        final auth = _FakeAuthService();
        final state = StateViewAuth()..section = 4;
        EmailLinkStorage.write('user@example.com');
        await _pumpAuth(tester, email: true, state: state, authService: auth);
        final page = tester.state<ViewAuthPageState>(find.byType(ViewAuthPage));

        // Act
        await page.completeEmailLinkSignIn(link);
        await _settleAlert(tester);

        // Assert – no "link sent" message is shown, and the view is not left
        // parked on the inbox step of the completed flow.
        expect(find.text('Sign-in link sent'), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        expect(state.section, 0);
        expect(state.emailLinkSent, isFalse);
        expect(state.awaitingEmailForLink, isFalse);
      });

      testWidgets('should prompt for the email when none was stored', (
        WidgetTester tester,
      ) async {
        // Arrange – a link opened on a device that never requested it.
        final auth = _FakeAuthService();
        const link = 'https://app.example.com/connect?oobCode=abc123';
        final state = StateViewAuth();
        await _pumpAuth(tester, email: true, state: state, authService: auth);
        final page = tester.state<ViewAuthPageState>(find.byType(ViewAuthPage));

        // Act
        await page.completeEmailLinkSignIn(link);
        await tester.pumpAndSettle();

        // Assert – no completion is attempted because there is nothing to match
        // the link against, so the address is asked for instead.
        expect(auth.calls, <String>[]);
        expect(auth.completedLinks, isEmpty);
        expect(state.awaitingEmailForLink, isTrue);
        expect(state.section, 4);
        expect(
          find.text('Enter the email address this link was sent to.'),
          findsWidgets,
        );
      });

      testWidgets('should alert when the link is no longer valid', (
        WidgetTester tester,
      ) async {
        // Arrange
        final auth = _FakeAuthService()
          ..error = FirebaseAuthException(code: 'expired-action-code');
        final state = StateViewAuth();
        EmailLinkStorage.write('user@example.com');
        await _pumpAuth(tester, email: true, state: state, authService: auth);
        final page = tester.state<ViewAuthPageState>(find.byType(ViewAuthPage));

        // Act – the failure is raised from the completion path, not the send.
        await page.completeEmailLinkSignIn(
          'https://app.example.com/connect?oobCode=abc123',
        );
        await _settleAlert(tester);

        // Assert
        expect(auth.calls, ['signInWithEmailLink']);
        expect(
          find.text('This sign-in link is no longer valid. Request a new one.'),
          findsOneWidget,
        );
      });

      testWidgets('should expose automation keys on every email control', (
        WidgetTester tester,
      ) async {
        // Arrange
        final state = StateViewAuth()..email = 'user@example.com';
        final handle = tester.ensureSemantics();
        await _pumpAuth(tester, email: true, state: state);

        // Assert – the home option is agent-reachable.
        expect(
          find.bySemanticsIdentifier('auth_home_button_email'),
          findsOneWidget,
        );

        // Act – move into the email step and settle on the inbox state.
        await tester.tap(find.text('SIGN IN WITH EMAIL'));
        await tester.pumpAndSettle();

        // Assert
        expect(
          find.bySemanticsIdentifier('auth_email_input_email'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('auth_email_button_send-link'),
          findsOneWidget,
        );
        handle.dispose();
      });
    });

    group('web sign-in mode', () {
      testWidgets('should default to redirect mode', (
        WidgetTester tester,
      ) async {
        // Arrange & Act – the historic constructor call, with no mode argument.
        await _pumpAuth(tester, google: true);

        // Assert – the page opts into the redirect flow without being asked.
        final state = tester.state<ViewAuthPageState>(
          find.byType(ViewAuthPage),
        );
        expect(state.widget.webSignInMode, AuthWebSignInMode.redirect);
      });

      testWidgets('should accept an explicit popup mode', (
        WidgetTester tester,
      ) async {
        // Arrange & Act – the opt-out a host uses to keep the popup flow.
        await _pumpAuth(
          tester,
          google: true,
          webSignInMode: AuthWebSignInMode.popup,
        );

        // Assert
        final state = tester.state<ViewAuthPageState>(
          find.byType(ViewAuthPage),
        );
        expect(state.widget.webSignInMode, AuthWebSignInMode.popup);
      });

      testWidgets('should resolve a pending redirect result on request', (
        WidgetTester tester,
      ) async {
        // Arrange
        final auth = _FakeAuthService();
        await _pumpAuth(tester, authService: auth);
        final state = tester.state<ViewAuthPageState>(
          find.byType(ViewAuthPage),
        );

        // Act – the host entry point for a redirect that returned.
        await state.resolveRedirectSignIn();
        await _settleAlert(tester);

        // Assert – the result is collected and no failure is reported.
        expect(auth.calls, ['resolveRedirectSignIn']);
        expect(find.text('Sign in failed'), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets(
        'should render the failure alert when a redirect is refused',
        (WidgetTester tester) async {
          // Arrange
          final auth = _FakeAuthService()
            ..error = FirebaseAuthException(code: 'network-request-failed');
          await _pumpAuth(tester, authService: auth);
          final state = tester.state<ViewAuthPageState>(
            find.byType(ViewAuthPage),
          );

          // Act
          await state.resolveRedirectSignIn();
          await _settleAlert(tester);

          // Assert – the same localized alert the popup path shows.
          expect(auth.calls, ['resolveRedirectSignIn']);
          expect(find.text('Sign in failed'), findsOneWidget);
          expect(
            find.text('Network error. Check your connection and try again'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('should stay silent when a redirect is cancelled', (
        WidgetTester tester,
      ) async {
        // Arrange – a user-cancelled redirect is not worth an alert.
        final auth = _FakeAuthService()
          ..error = FirebaseAuthException(code: 'canceled');
        await _pumpAuth(tester, authService: auth);
        final state = tester.state<ViewAuthPageState>(
          find.byType(ViewAuthPage),
        );

        // Act
        await state.resolveRedirectSignIn();
        await _settleAlert(tester);

        // Assert
        expect(auth.calls, ['resolveRedirectSignIn']);
        expect(find.text('Sign in failed'), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('should explain an account that already exists', (
        WidgetTester tester,
      ) async {
        // Arrange
        final auth = _FakeAuthService()
          ..error = FirebaseAuthException(
            code: 'account-exists-with-different-credential',
          );
        await _pumpAuth(tester, authService: auth);
        final state = tester.state<ViewAuthPageState>(
          find.byType(ViewAuthPage),
        );

        // Act
        await state.resolveRedirectSignIn();
        await _settleAlert(tester);

        // Assert
        expect(find.text('Sign in failed'), findsOneWidget);
        expect(
          find.text('An account already exists with the same email address'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    });

    group('header safe area', () {
      const String logoUrl = 'https://example.com/logo.png';
      const ValueKey<String> logoKey = ValueKey<String>(
        'auth-page-logo-circle-$logoUrl',
      );
      // A realistic iPhone inset; the bug is that content taller than the
      // space below it slides the logo up under the clock.
      const EdgeInsets iosInset = EdgeInsets.only(top: 59, bottom: 34);

      /// Mounts the page on iOS with [description] sized to overflow the
      /// viewport, and asserts the logo stayed inside the safe area.
      Future<void> expectLogoBelowInset(
        WidgetTester tester, {
        required Size size,
        required String description,
        TextScaler? textScaler,
      }) async {
        // Arrange & Act – a long description (and optionally enlarged text)
        // makes the column taller than the space below the inset, which is
        // the condition that used to push the logo over the status bar.
        await _pumpAuth(
          tester,
          platform: TargetPlatform.iOS,
          logo: logoUrl,
          logoCircle: true,
          title: 'Sign in',
          description: description,
          size: size,
          padding: iosInset,
          textScaler: textScaler,
        );

        // Assert – the logo is whole and starts below the inset.
        final Rect logo = tester.getRect(find.byKey(logoKey));
        expect(logo.top, greaterThanOrEqualTo(iosInset.top));
        expect(logo.height, greaterThan(0.0));
        expect(tester.takeException(), isNull);
      }

      testWidgets('should keep the logo below the iOS status bar inset', (
        WidgetTester tester,
      ) async {
        await expectLogoBelowInset(
          tester,
          size: const Size(390, 600),
          description: 'd' * 200,
        );
      });

      testWidgets('should keep the logo below the inset on a short viewport', (
        WidgetTester tester,
      ) async {
        await expectLogoBelowInset(
          tester,
          size: const Size(390, 520),
          description: 'd' * 200,
        );
      });

      testWidgets('should keep the logo below the inset with enlarged text', (
        WidgetTester tester,
      ) async {
        // Arrange & Act – a large text scale defeats any fix that only shrinks
        // the logo, because the text itself is not shrinkable.
        await expectLogoBelowInset(
          tester,
          size: const Size(320, 568),
          description: 'd' * 200,
          textScaler: const TextScaler.linear(1.3),
        );
      });

      testWidgets('should not move the logo when the content already fits', (
        WidgetTester tester,
      ) async {
        // Arrange & Act – short content that fits below the inset.
        await _pumpAuth(
          tester,
          platform: TargetPlatform.iOS,
          logo: logoUrl,
          logoCircle: true,
          title: 'Sign in',
          size: const Size(390, 600),
          padding: iosInset,
        );

        // Assert – the logo sits exactly where it always has on iOS, so the
        // fix only ever intervenes when the content overflows.
        final Rect logo = tester.getRect(find.byKey(logoKey));
        expect(logo.top, 145.0);
        expect(logo.height, 150.0);
        expect(tester.takeException(), isNull);
      });

      testWidgets('should leave the Android header on the un-pinned path', (
        WidgetTester tester,
      ) async {
        // Arrange & Act – a tall page on Android, where nothing may change.
        await _pumpAuth(
          tester,
          logo: logoUrl,
          logoCircle: true,
          title: 'Sign in',
          description: 'd' * 200,
          size: const Size(390, 600),
          padding: const EdgeInsets.only(top: 24, bottom: 0),
        );

        // Assert – the logo keeps its natural size, the iOS-only scroll
        // viewport is absent, and the header still overflows the top exactly
        // as it did before the fix (the pinned iOS path is deliberately not
        // taken here).
        final Rect logo = tester.getRect(find.byKey(logoKey));
        expect(logo.height, 150.0);
        expect(find.byType(SingleChildScrollView), findsNothing);
        expect(logo.top, -2.0);
      });
    });

    group('sign-in button spacing', () {
      testWidgets('should paint a 16px gap between stacked sign-in buttons', (
        WidgetTester tester,
      ) async {
        // Arrange & Act – two providers that render on every host platform.
        await _pumpAuth(tester, anonymous: true, email: true);

        // Assert – measure the painted button surfaces, not the padded tap
        // targets the finder resolves to.
        final Rect first = tester.getRect(
          find
              .descendant(
                of: find.byType(FilledButton).at(0),
                matching: find.byType(Material),
              )
              .first,
        );
        final Rect second = tester.getRect(
          find
              .descendant(
                of: find.byType(FilledButton).at(1),
                matching: find.byType(Material),
              )
              .first,
        );

        expect(second.top - first.bottom, 16.0);
      });
    });

    group('backward compatibility', () {
      testWidgets('should default to the Firebase implementation when no '
          'service is injected', (WidgetTester tester) async {
        // Arrange & Act – the historic constructor call, with no seam argument.
        await _pumpAuth(tester, anonymous: true);

        // Assert – the page still resolves a working service on its own.
        final state = tester.state<ViewAuthPageState>(
          find.byType(ViewAuthPage),
        );
        expect(state.widget.authService, isNull);
        expect(state.auth, isA<FirebaseAuthService>());
      });
    });

    group('sign-in reset', () {
      testWidgets('should clear the view state when the visitor signs in', (
        WidgetTester tester,
      ) async {
        // Arrange – the email-link flow left the page on the "check your
        // inbox" step, and nobody is signed in yet.
        final stateUser = _FakeStateUser();
        addTearDown(stateUser.destroy);
        final state = StateViewAuth()
          ..section = 4
          ..email = 'visitor@example.com';
        await _pumpAuth(tester, state: state, stateUser: stateUser);
        expect(state.section, 4);

        // Act – the visitor authenticates somewhere else in the app.
        stateUser.emit(signedIn: true);
        await tester.pump();

        // Assert – the page forgets the parked step.
        expect(state.section, 0);
        expect(state.email, isNull);
      });

      testWidgets(
        'should clear the view state when mounted already signed in',
        (WidgetTester tester) async {
          // Arrange – the visitor signed in while the page was unmounted, so no
          // transition event will ever arrive for it.
          final stateUser = _FakeStateUser()..signedInValue = true;
          addTearDown(stateUser.destroy);
          final state = StateViewAuth()..section = 4;

          // Act
          await _pumpAuth(tester, state: state, stateUser: stateUser);

          // Assert
          expect(state.section, 0);
        },
      );

      testWidgets(
        'should clear a finished link flow when remounted while signed out',
        (WidgetTester tester) async {
          // Arrange – the email-link flow parked the page on the "check your
          // inbox" step, the visitor signed in from the link itself, and the
          // page was unmounted before the sign-in event could reach it. The
          // view state outlives the page, so signing out and returning shows
          // the stale step.
          final stateUser = _FakeStateUser();
          addTearDown(stateUser.destroy);
          final state = StateViewAuth()
            ..section = 4
            ..emailLinkSent = true
            ..email = 'visitor@example.com';

          // Act – the page mounts again while the visitor is signed out, the
          // sequence a sign-out right after sign-in produces on mobile.
          await _pumpAuth(tester, state: state, stateUser: stateUser);

          // Assert – the visitor starts on the first section, not the inbox
          // step of a flow that already completed.
          expect(state.section, 0);
          expect(state.emailLinkSent, isFalse);
          expect(state.email, isNull);
        },
      );

      testWidgets(
        'should keep a mid-flow state when remounted while signed out',
        (WidgetTester tester) async {
          // Arrange – the visitor was typing their details on the second
          // section and has not asked for a link yet.
          final stateUser = _FakeStateUser();
          addTearDown(stateUser.destroy);
          final state = StateViewAuth()
            ..section = 2
            ..email = 'visitor@example.com';

          // Act
          await _pumpAuth(tester, state: state, stateUser: stateUser);

          // Assert – the in-progress form survives the remount.
          expect(state.section, 2);
          expect(state.email, 'visitor@example.com');
        },
      );

      testWidgets(
        'should keep the view state while the visitor is signed out',
        (WidgetTester tester) async {
          // Arrange
          final stateUser = _FakeStateUser();
          addTearDown(stateUser.destroy);
          final state = StateViewAuth()..section = 2;
          await _pumpAuth(tester, state: state, stateUser: stateUser);

          // Act – a status event that does not change the signed-in flag.
          stateUser.emit(signedIn: false);
          await tester.pump();

          // Assert – a section being filled in survives.
          expect(state.section, 2);
        },
      );

      testWidgets('should only clear on the sign-in transition', (
        WidgetTester tester,
      ) async {
        // Arrange
        final stateUser = _FakeStateUser();
        addTearDown(stateUser.destroy);
        final state = StateViewAuth()..section = 2;
        await _pumpAuth(tester, state: state, stateUser: stateUser);
        stateUser.emit(signedIn: true);
        await tester.pump();

        // Act – the visitor starts a new flow, then the status repeats itself.
        state.section = 3;
        stateUser.emit(signedIn: true);
        await tester.pump();

        // Assert – a repeated event is not a second transition.
        expect(state.section, 3);
      });

      testWidgets('should stop observing the status stream once disposed', (
        WidgetTester tester,
      ) async {
        // Arrange
        final stateUser = _FakeStateUser();
        addTearDown(stateUser.destroy);
        final state = StateViewAuth();
        await _pumpAuth(tester, state: state, stateUser: stateUser);

        // Act – tear the page down, then let the stream emit again.
        await tester.pumpWidget(const SizedBox.shrink());
        state.section = 4;
        stateUser.emit(signedIn: true);
        await tester.pump();

        // Assert – the cancelled subscription left nothing behind.
        expect(state.section, 4);
      });

      testWidgets('should render without a StateUser provider', (
        WidgetTester tester,
      ) async {
        // Arrange & Act – the page is usable in a tree that never registers
        // the auth state container.
        await _pumpAuth(tester, anonymous: true);

        // Assert – it still reaches its sign-in options.
        expect(find.byType(FilledButton), findsOneWidget);
      });
    });
  });
}
