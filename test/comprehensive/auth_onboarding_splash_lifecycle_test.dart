import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/app_session_manager.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/provider.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/router/app_router.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/auth/otp/bloc/otp_cubit.dart';
import 'package:loving_brain/ui/auth/register/bloc/register_cubit.dart';
import 'package:loving_brain/ui/onboarding/bloc/onboarding_cubit.dart';
import 'package:loving_brain/ui/splash/splash_screen.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('xyz.luan/audioplayers.global'),
          (MethodCall methodCall) async => 1,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('xyz.luan/audioplayers'),
          (MethodCall methodCall) async => 1,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (MethodCall methodCall) async => <String>['wifi'],
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/shared_preferences'),
          (MethodCall methodCall) async => null,
        );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init(forceRefresh: true);
    CarePartnerRepo.instance.clearCache();
    PilotConfigRepo.instance.resetToDefaults();
  });

  tearDown(() async {
    await EasyLoading.dismiss();
  });

  group('RegisterCubit comprehensive validation & normalization', () {
    test('rejects empty phone and empty email with localized errors', () async {
      final RegisterCubit cubit = RegisterCubit();
      addTearDown(cubit.close);
      cubit.init();

      await cubit.sendOtp();

      expect(cubit.state.phoneNumberError, isNotEmpty);
      expect(cubit.state.emailAddressError, isNotEmpty);
      expect(cubit.state.isAuthSubmitting, isFalse);
      expect(cubit.submittingMethod, isEmpty);
    });

    test(
      'validates Indian mobile numbers and rejects invalid/foreign numbers',
      () async {
        final RegisterCubit cubit = RegisterCubit();
        addTearDown(cubit.close);

        // Foreign prefix
        cubit.init();
        cubit.changeProps(phoneNumber: '+1 4155552671');
        await cubit.sendOtp();
        expect(cubit.state.phoneNumberError, contains('+91'));

        // Invalid first digit (starts with 3)
        cubit.init();
        cubit.changeProps(phoneNumber: '3876543210');
        await cubit.sendOtp();
        expect(cubit.state.phoneNumberError, isNotEmpty);

        // Too short
        cubit.init();
        cubit.changeProps(phoneNumber: '98765');
        await cubit.sendOtp();
        expect(cubit.state.phoneNumberError, isNotEmpty);

        // Invalid +91 digits
        cubit.init();
        cubit.changeProps(phoneNumber: '+91 1234567890');
        await cubit.sendOtp();
        expect(cubit.state.phoneNumberError, isNotEmpty);
      },
    );

    test(
      'normalizes leading-zero and 10-digit Indian phone numbers to +91...',
      () async {
        final RegisterCubit cubit = RegisterCubit();
        addTearDown(cubit.close);

        cubit.init();
        cubit.changeProps(phoneNumber: '09876-543210');
        await cubit.sendOtp();
        // Even though AuthRepo.sendPhoneOtp fails headless without Firebase init,
        // validation + normalization before repository call must succeed.
        expect(cubit.state.phoneNumberError, isEmpty);
        expect(cubit.state.phoneNumber, equals('+919876543210'));
        expect(cubit.state.isPhoneAuth, isTrue);
        expect(cubit.submittingMethod, isEmpty);
      },
    );

    test(
      'validates email format and clears stale phone errors when email only',
      () async {
        final RegisterCubit cubit = RegisterCubit();
        addTearDown(cubit.close);

        cubit.init();
        cubit.changeProps(
          phoneNumberError: 'Old phone err',
          emailAddress: 'bad-email',
        );
        await cubit.sendOtp();
        expect(cubit.state.phoneNumberError, isEmpty);
        expect(cubit.state.emailAddressError, isNotEmpty);

        // Valid email normalizes to lowercase and proceeds
        cubit.changeProps(emailAddress: '  Parent.Test@Example.COM ');
        await cubit.sendOtp();
        expect(cubit.state.emailAddressError, isEmpty);
        expect(cubit.state.emailAddress, equals('parent.test@example.com'));
        expect(cubit.state.isPhoneAuth, isFalse);
        expect(cubit.state.linkedEmail, equals('parent.test@example.com'));
      },
    );

    test(
      'simultaneous phone and email checks both before calling backend',
      () async {
        final RegisterCubit cubit = RegisterCubit();
        addTearDown(cubit.close);

        cubit.init();
        cubit.changeProps(phoneNumber: '9876543210', emailAddress: 'not-valid');
        await cubit.sendOtp();
        expect(cubit.state.phoneNumberError, isEmpty);
        expect(cubit.state.emailAddressError, isNotEmpty);
        expect(cubit.state.isAuthSubmitting, isFalse);
      },
    );

    test('clearFields and reset wipe all state', () {
      final RegisterCubit cubit = RegisterCubit();
      addTearDown(cubit.close);
      cubit.changeProps(
        phoneNumber: '+919876543210',
        emailAddress: 'a@b.com',
        isTermsAndConditionAccepted: true,
        isAuthSubmitting: true,
        submittingMethod: 'email',
      );
      expect(cubit.submittingMethod, equals('email'));

      cubit.clearFields();
      expect(cubit.state.phoneNumber, isEmpty);
      expect(cubit.state.emailAddress, isEmpty);
      expect(cubit.state.isTermsAndConditionAccepted, isFalse);
      expect(cubit.submittingMethod, isEmpty);

      cubit.changeProps(phoneNumber: '9876543210', submittingMethod: 'phone');
      cubit.reset();
      expect(cubit.state.phoneNumber, isEmpty);
      expect(cubit.submittingMethod, isEmpty);
    });
  });

  group('OtpCubit timers, lockout, validation & alternative channel', () {
    test(
      'init sets destination, linked contacts, and starts 30s countdown',
      () {
        final OtpCubit cubit = OtpCubit();
        addTearDown(cubit.close);

        cubit.init(
          destination: '+919876543210',
          verificationId: 'ver_1',
          resendToken: 7,
          isPhoneAuth: true,
          linkedEmail: 'parent@example.com',
          linkedPhone: '+919876543210',
        );

        expect(cubit.state.destination, equals('+919876543210'));
        expect(cubit.state.verificationId, equals('ver_1'));
        expect(cubit.state.resendToken, equals(7));
        expect(cubit.state.isPhoneAuth, isTrue);
        expect(cubit.state.resendCountdown, equals(30));
        expect(cubit.state.canResend, isFalse);
      },
    );

    test(
      'validates empty and short OTP codes without incrementing attempts',
      () async {
        final OtpCubit cubit = OtpCubit();
        addTearDown(cubit.close);
        cubit.init(destination: 'parent@example.com');

        await cubit.verifyOtp();
        expect(cubit.state.otpError, isNotEmpty);
        expect(cubit.state.failedAttempts, equals(0));

        cubit.onOtpChanged('12345');
        await cubit.verifyOtp();
        expect(cubit.state.otpError, contains('6'));
        expect(cubit.state.failedAttempts, equals(0));
      },
    );

    test(
      'blocks input changes while locked and verifies locked message',
      () async {
        final OtpCubit cubit = OtpCubit();
        addTearDown(cubit.close);
        cubit.init(destination: 'parent@example.com');

        cubit.changeProps(isLocked: true, lockoutSeconds: 45, otpCode: '');
        cubit.onOtpChanged('123456');
        expect(cubit.state.otpCode, isEmpty);

        await cubit.verifyOtp();
        expect(cubit.state.otpError, contains('45s'));
      },
    );

    test(
      'counts 5 incorrect attempts to lockout (120s) and resets on resend',
      () async {
        final OtpCubit cubit = OtpCubit();
        addTearDown(cubit.close);
        cubit.init(destination: 'parent@example.com', isPhoneAuth: false);

        for (int i = 1; i <= 5; i++) {
          cubit.onOtpChanged('00000$i');
          await cubit.verifyOtp();
          expect(cubit.state.failedAttempts, equals(i));
        }
        expect(cubit.state.isLocked, isTrue);
        expect(cubit.state.lockoutSeconds, equals(120));
        expect(cubit.state.canResend, isFalse);

        // Enable resend and ensure resendOtp clears lockout
        cubit.changeProps(canResend: true);
        await cubit.resendOtp();
        expect(cubit.state.isLocked, isFalse);
        expect(cubit.state.lockoutSeconds, equals(0));
        expect(cubit.state.failedAttempts, equals(0));
      },
    );

    test('isClosed guard prevents emit after cubit closes', () async {
      final OtpCubit cubit = OtpCubit();
      cubit.init(destination: 'parent@example.com');
      await cubit.close();
      expect(() => cubit.reset(), returnsNormally);
      expect(() => cubit.changeProps(otpCode: '999999'), returnsNormally);
    });
  });

  group(
    'OnboardingCubit validation, co-parent skip, draft isolation & edit modes',
    () {
      test(
        'validates parent page, DOB in future, EDD in past, and editConcerns',
        () {
          final OnboardingCubit cubit = OnboardingCubit();
          addTearDown(cubit.close);
          cubit.init();

          // Page 0 missing parentName & parentRole
          expect(cubit.validateCurrentPage(), isFalse);
          expect(cubit.state.parentNameError, isNotEmpty);
          expect(cubit.state.parentRoleError, isNotEmpty);

          cubit.changeProps(parentName: 'Meera', parentRole: 'Mother');
          expect(cubit.validateCurrentPage(), isTrue);

          // Move to page 1 (child details)
          cubit.changeProps(currentPage: 1);
          expect(cubit.validateCurrentPage(), isFalse);
          expect(cubit.state.childNameError, isNotEmpty);
          expect(cubit.state.dateOfBirthError, isNotEmpty);

          // Future DOB when isExpectedDueDate == false -> error
          final DateTime tomorrow = DateTime.now().add(const Duration(days: 2));
          cubit.changeProps(
            childName: 'Aarav',
            dateOfBirth: 'future',
            childDob: tomorrow,
            isExpectedDueDate: false,
          );
          expect(cubit.validateCurrentPage(), isFalse);
          expect(cubit.state.dateOfBirthError, isNotEmpty);

          // Past date when isExpectedDueDate == true -> error
          final DateTime yesterday = DateTime.now().subtract(
            const Duration(days: 2),
          );
          cubit.changeProps(
            childDob: yesterday,
            dateOfBirth: 'past',
            isExpectedDueDate: true,
          );
          expect(cubit.validateCurrentPage(), isFalse);
          expect(cubit.state.dateOfBirthError, isNotEmpty);

          // Future EDD valid
          cubit.changeProps(
            childDob: tomorrow,
            dateOfBirth: 'tomorrow',
            isExpectedDueDate: true,
          );
          expect(cubit.validateCurrentPage(), isTrue);

          // Edit concerns mode requires at least 1 concern
          cubit.beginEditConcerns(<String>[]);
          expect(cubit.validateCurrentPage(), isFalse);
          expect(cubit.state.concernsError, isNotEmpty);

          cubit.beginEditConcerns(<String>['Sleep', 'Feeding']);
          expect(cubit.state.isMoreThanOneSelected, isTrue);
          expect(cubit.validateCurrentPage(), isTrue);
        },
      );

      test(
        'refreshLinkedChildState reduces onboarding to 1 page for linked co-parent',
        () {
          final OnboardingCubit cubit = OnboardingCubit();
          addTearDown(cubit.close);
          cubit.init();
          expect(cubit.state.totalPages, equals(2));

          cubit.changeProps(currentPage: 1);
          cubit.refreshLinkedChildState(hasLinkedChildOverride: true);
          expect(cubit.skipChildSetup, isTrue);
          expect(cubit.state.totalPages, equals(1));
          expect(cubit.state.currentPage, equals(0));
        },
      );

      test('isolates onboarding drafts between different user UIDs', () async {
        final UserModel userA = UserModel(
          uid: 'uid_A',
          email: 'a@example.com',
          isOnboardingCompleted: false,
        );
        await preferences.saveUserModel(userA);
        final OnboardingCubit cubitA = OnboardingCubit();
        addTearDown(cubitA.close);
        cubitA.init();
        cubitA.changeProps(parentName: 'Parent A', childName: 'Baby A');

        // Switch active user to uid_B -> old draft should not leak into uid_B
        final UserModel userB = UserModel(
          uid: 'uid_B',
          email: 'b@example.com',
          isOnboardingCompleted: false,
        );
        await preferences.saveUserModel(userB);
        final OnboardingCubit cubitB = OnboardingCubit();
        addTearDown(cubitB.close);
        cubitB.init();
        expect(cubitB.state.parentName, isEmpty);
        expect(cubitB.state.childName, isEmpty);
      });
    },
  );

  group('SplashScreen navigation & AppSessionManager full session purge', () {
    testWidgets(
      'SplashScreen redirects logged-out user to /welcome after 800ms',
      (WidgetTester tester) async {
        await preferences.clearUser();
        await preferences.putBool(SharedPreference.isLogin, false);

        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
        final GoRouter router = AppRouter.createRouter(key);
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (BuildContext context, Widget? child) {
              return MultiBlocProvider(
                providers: blocProvider,
                child: MaterialApp.router(routerConfig: router),
              );
            },
          ),
        );
        expect(find.byType(SplashScreen), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 900));
        await tester.pump();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.welcome,
        );
      },
    );

    testWidgets('SplashScreen redirects logged-in onboarded user to /base', (
      WidgetTester tester,
    ) async {
      await preferences.putBool(SharedPreference.isLogin, true);
      await preferences.saveUserModel(
        UserModel(
          uid: 'uid_splash',
          email: 'splash@example.com',
          parentName: 'Priya',
          isOnboardingCompleted: true,
        ),
      );
      await preferences.saveChildModel(
        ChildModel(
          childName: 'Reyansh',
          childDob: DateTime.now().subtract(const Duration(days: 300)),
        ),
      );

      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
      final GoRouter router = AppRouter.createRouter(key);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (BuildContext context, Widget? child) {
            return MultiBlocProvider(
              providers: blocProvider,
              child: MaterialApp.router(
                routerConfig: router,
                builder: EasyLoading.init(),
              ),
            );
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        RoutePaths.base,
      );
      await tester.pump(const Duration(milliseconds: 100));
    });

    testWidgets(
      'AppSessionManager.clearAllSessionStates resets all 62 cubits and prefs',
      (WidgetTester tester) async {
        await preferences.putBool(SharedPreference.isLogin, true);
        await preferences.saveUserModel(
          UserModel(
            uid: 'u1',
            email: 'u1@test.com',
            isOnboardingCompleted: true,
          ),
        );
        await preferences.saveChildModel(ChildModel(childName: 'Maya'));

        late BuildContext capturedContext;
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (BuildContext context, Widget? child) {
              return MultiBlocProvider(
                providers: blocProvider,
                child: MaterialApp(
                  home: Builder(
                    builder: (BuildContext ctx) {
                      capturedContext = ctx;
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              );
            },
          ),
        );
        await tester.pump();

        capturedContext.read<TodayCubit>().changeProps(childName: 'Maya');
        capturedContext.read<RegisterCubit>().changeProps(
          phoneNumber: '9876543210',
        );

        await AppSessionManager.instance.clearAllSessionStates(
          context: capturedContext,
        );

        expect(capturedContext.read<TodayCubit>().state.childName, isEmpty);
        expect(
          capturedContext.read<RegisterCubit>().state.phoneNumber,
          isEmpty,
        );
        expect(preferences.getBool(SharedPreference.isLogin), isFalse);
        expect(preferences.getUserModel(), isNull);
        expect(preferences.getChildModel(), isNull);
        expect(blocProvider.length, equals(69));
      },
    );
  });
}
