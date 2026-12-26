import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/home_time_greeting.dart';
import 'package:loving_brain/core/locale_refresh.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/main.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/model/pending_local_update_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/co_parent_invitation_helpers.dart';
import 'package:loving_brain/other/energy_bridge_notification_helper.dart';
import 'package:loving_brain/other/extra_methods.dart';
import 'package:loving_brain/other/fcm_token_guard.dart';
import 'package:loving_brain/other/fcm_token_service.dart';
import 'package:loving_brain/other/legal_urls.dart';
import 'package:loving_brain/other/pending_invitation_manager.dart';
import 'package:loving_brain/other/pending_invitation_nav.dart';
import 'package:loving_brain/other/permission_helper.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/provider.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/router/app_router.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.llfbandit.record/messages'),
          (MethodCall methodCall) async => false,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (MethodCall methodCall) async => false,
        );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init(forceRefresh: true);
    await OfflineSyncRepo.instance.clearQueue();
    await PendingInvitationManager.clear();
  });

  group('homeGreetingLocaleKey 24-hour boundary tests', () {
    test('returns expected greeting key at every hour 0..23', () {
      for (int hour = 0; hour < 24; hour++) {
        final String key = homeGreetingLocaleKey(
          DateTime(2026, 12, 25, hour, 30),
        );
        if (hour >= 5 && hour < 12) {
          expect(
            key,
            equals(LocaleKeys.homeGreetingGoodMorning),
            reason: 'Hour $hour',
          );
        } else if (hour >= 12 && hour < 17) {
          expect(
            key,
            equals(LocaleKeys.homeGreetingGoodAfternoon),
            reason: 'Hour $hour',
          );
        } else if (hour >= 17 && hour < 21) {
          expect(
            key,
            equals(LocaleKeys.homeGreetingGoodEvening),
            reason: 'Hour $hour',
          );
        } else {
          expect(
            key,
            equals(LocaleKeys.homeGreetingGoodNight),
            reason: 'Hour $hour',
          );
        }
      }
    });
  });

  group(
    'extra_methods.dart date, FirebaseException mapping, and formatters',
    () {
      test('isSameDate & isBeforeYesterday edge boundaries', () {
        final DateTime now = DateTime.now();
        final DateTime todayMorning = DateTime(
          now.year,
          now.month,
          now.day,
          6,
          0,
        );
        final DateTime todayNight = DateTime(
          now.year,
          now.month,
          now.day,
          23,
          59,
        );
        final DateTime yesterday = todayMorning.subtract(
          const Duration(days: 1),
        );
        final DateTime twoDaysAgo = todayMorning.subtract(
          const Duration(days: 2),
        );

        expect(isSameDate(todayMorning, todayNight), isTrue);
        expect(isSameDate(todayMorning, yesterday), isFalse);
        expect(isBeforeYesterday(todayMorning), isFalse);
        expect(isBeforeYesterday(yesterday), isFalse);
        expect(isBeforeYesterday(twoDaysAgo), isTrue);
      });

      test('date formatting helpers handle nulls and valid dates', () {
        expect(getStringDate(null), isEmpty);
        expect(getStringDateTime(null), isEmpty);
        expect(getStringTime(null), isEmpty);
        expect(convertToMMMMDYYYY(null), isEmpty);
        expect(coParentScheduleTime(null), isEmpty);
        expect(coParentEventDetailTime(null), isEmpty);

        final DateTime dt = DateTime(2026, 6, 15, 14, 5);
        expect(formatDate(dt), equals('2026-06-15'));
        expect(getStringDate(dt), equals('2026-06-15'));
        expect(getStringDateTime(dt), equals('2026-06-15 02:05 PM'));
        expect(getStringTime(dt), isNotEmpty);
        expect(convertToMMMMDYYYY(dt), isNotEmpty);
        expect(coParentScheduleTime(dt), isNotEmpty);
        expect(coParentEventDetailTime(dt), isNotEmpty);
      });

      test('onFirebaseException maps all standard error codes safely', () {
        const List<String> codes = <String>[
          'permission-denied',
          'unavailable',
          'not-found',
          'invalid-email',
          'user-disabled',
          'user-not-found',
          'wrong-password',
          'email-already-in-use',
          'weak-password',
          'invalid-credential',
          'requires-recent-login',
          'custom-unmapped',
        ];
        for (final String code in codes) {
          final ApiResultStatus res = onFirebaseException(
            FirebaseException(
              plugin: 'firebase_auth',
              code: code,
              message: code == 'custom-unmapped' ? 'Custom server msg' : null,
            ),
          );
          expect(res, isA<Error<dynamic>>());
          if (code == 'custom-unmapped') {
            expect(
              (res as Error<dynamic>).error.toString(),
              contains('Custom server msg'),
            );
          }
        }
      });
    },
  );

  group(
    'Legal URLs, EnergyBridgeNotificationHelper, FcmTokenService & Permissions',
    () {
      test('legal URLs point to HTTPS legal endpoints', () {
        expect(privacyPolicyUrl, startsWith('https://'));
        expect(termsOfUseWebUrl, startsWith('https://'));
        expect(privacyPolicyUrl, contains('privacy_policy'));
        expect(termsOfUseWebUrl, contains('terms_and_conditions'));
      });

      test(
        'EnergyBridgeNotificationHelper produces stable deterministic child notification IDs',
        () {
          final int idA = EnergyBridgeNotificationHelper.notificationIdForChild(
            'child_abc',
          );
          final int idB = EnergyBridgeNotificationHelper.notificationIdForChild(
            'child_abc',
          );
          expect(idA, equals(idB));
          expect(idA, greaterThanOrEqualTo(900000));
          expect(idA, lessThan(1000000));
        },
      );

      test(
        'FcmTokenService.sessionIsLoggedIn & FcmTokenGuard handle logout/wipe safely',
        () async {
          await preferences.putBool(SharedPreference.isLogin, false);
          expect(FcmTokenService.sessionIsLoggedIn(), isFalse);
          expect(
            FcmTokenGuard.shouldDetachOnColdStart(
              isLoginFlag: false,
              prefsUid: null,
            ),
            isTrue,
          );
          expect(
            FcmTokenGuard.remoteUidToClear(
              isLoginFlag: false,
              prefsUid: '',
              authUid: 'leftover_uid',
            ),
            equals('leftover_uid'),
          );

          await preferences.putBool(SharedPreference.isLogin, true);
          await preferences.saveUserModel(UserModel(uid: 'active_uid'));
          expect(FcmTokenService.sessionIsLoggedIn(), isTrue);
          expect(
            FcmTokenGuard.remoteUidToClear(
              isLoginFlag: true,
              prefsUid: 'active_uid',
              authUid: 'active_uid',
            ),
            isNull,
          );
        },
      );

      test(
        'PermissionHelper safely returns false when platform channels are ungranted',
        () async {
          expect(
            await PermissionHelper.isMicrophonePermissionGranted(),
            isFalse,
          );
          expect(
            await PermissionHelper.isNotificationPermissionGranted(),
            isFalse,
          );
        },
      );
    },
  );

  group(
    'PendingInvitationManager, CoParentInvitationHelpers & navigation helper',
    () {
      test('drops masked emails and validates recipient matching', () async {
        await PendingInvitationManager.save(
          invitationId: 'inv_123',
          invitationEmail: 'u***@yopmail.com',
        );
        expect(PendingInvitationManager.hasPending(), isTrue);
        expect(PendingInvitationManager.getId(), equals('inv_123'));
        expect(PendingInvitationManager.getEmail(), isEmpty);

        await PendingInvitationManager.save(
          invitationId: 'inv_456',
          invitationEmail: 'Partner@Example.COM',
        );
        expect(
          PendingInvitationManager.matchesEmail('partner@example.com'),
          isTrue,
        );
        expect(
          PendingInvitationManager.matchesEmail('other@example.com'),
          isFalse,
        );

        expect(
          CoParentInvitationHelpers.parseInvitationIdFromUri(
            Uri.parse('https://www.lovingbrain.com/invite/abc999'),
          ),
          equals('abc999'),
        );
        expect(
          CoParentInvitationHelpers.parseInvitationIdFromUri(
            Uri.parse('https://www.lovingbrain.com/privacy'),
          ),
          isNull,
        );
        expect(
          CoParentInvitationHelpers.parseInvitationIdFromUri(
            Uri.parse('lovingbrain://invite/xyz123'),
          ),
          equals('xyz123'),
        );
      });

      testWidgets(
        'navigateForPendingInvitation clears mismatched email and navigates when matched',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(1170, 2532);
          tester.view.devicePixelRatio = 3.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          await preferences.putBool(SharedPreference.isLogin, true);
          final UserModel user = UserModel(
            uid: 'u_nav',
            email: 'right@example.com',
            isOnboardingCompleted: false,
          );
          await preferences.saveUserModel(user);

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
                    scaffoldMessengerKey: scaffoldMessengerKey,
                  ),
                );
              },
            ),
          );
          await tester.pump();
          final BuildContext ctx = tester.element(find.byType(Navigator));

          // 1. Mismatched pending email clears pending invite & returns false
          await PendingInvitationManager.save(
            invitationId: 'inv_mismatch',
            invitationEmail: 'someoneelse@example.com',
          );
          final bool mismatched = await navigateForPendingInvitation(
            context: ctx,
            userModel: user,
            router: router,
          );
          expect(mismatched, isFalse);
          expect(PendingInvitationManager.hasPending(), isFalse);

          // 2. Matching email navigates to RoutePaths.inviteRespond
          await PendingInvitationManager.save(
            invitationId: 'inv_match',
            invitationEmail: 'right@example.com',
          );
          final bool matched = await navigateForPendingInvitation(
            context: ctx,
            userModel: user,
            router: router,
          );
          expect(matched, isTrue);
          await tester.pump();
          expect(
            router.routerDelegate.currentConfiguration.uri.path,
            RoutePaths.inviteRespond,
          );

          // 3. Phone-targeted invite also matches signed-in phone user cleanly
          final UserModel phoneUser = UserModel(
            uid: 'u_phone_nav',
            phoneNumber: '+919876543210',
            isOnboardingCompleted: false,
          );
          await PendingInvitationManager.save(
            invitationId: 'inv_phone_match',
            invitationEmail: '+919876543210',
          );
          final bool phoneMatched = await navigateForPendingInvitation(
            context: ctx,
            userModel: phoneUser,
            router: router,
          );
          expect(phoneMatched, isTrue);

          await tester.pump(const Duration(seconds: 2));
        },
      );
    },
  );

  group(
    'OfflineSyncRepo feeding parity, sanitizeForJson & export/import roundtrip',
    () {
      test(
        'sanitizeForJson converts Timestamp, DateTime, nested Maps and Lists',
        () {
          final DateTime now = DateTime.utc(2026, 12, 25, 10, 30);
          final Map<String, dynamic> raw = <String, dynamic>{
            'ts': Timestamp.fromDate(now),
            'dt': now,
            'nested': <String, dynamic>{
              'list': <dynamic>[Timestamp.fromDate(now), 42, 'ok'],
            },
          };
          final Map<String, dynamic> sanitized = Map<String, dynamic>.from(
            OfflineSyncRepo.sanitizeForJson(raw) as Map,
          );
          final String expectedTsIso = Timestamp.fromDate(
            now,
          ).toDate().toIso8601String();
          expect(sanitized['ts'], equals(expectedTsIso));
          expect(sanitized['dt'], equals(now.toIso8601String()));
          expect(
            ((sanitized['nested'] as Map)['list'] as List).first,
            equals(expectedTsIso),
          );
        },
      );

      test(
        'exportUserData includes feeding_logs and importUserData queues feeding offline fallback',
        () async {
          await preferences.saveUserModel(
            UserModel(uid: 'offline_user', email: 'offline@example.com'),
          );
          await preferences.saveChildModel(ChildModel(childName: 'Aarav'));

          final FeedingLogModel feed = FeedingLogModel(
            type: FeedingType.bottle,
            bottleAmountMl: 150,
            milkType: MilkType.formula,
            caregiverName: 'Meera',
            timestamp: DateTime(2026, 12, 25, 9, 0),
            userId: 'offline_user',
            childId: 'c1',
          );
          expect(feed.displayTitle, equals('Bottle'));
          expect(feed.formatDetailSummary(), contains('150 ml'));

          final ApiResultStatus<Map<String, dynamic>> exportRes =
              await OfflineSyncRepo.instance.exportUserData(
                userId: 'offline_user',
              );
          expect(exportRes, isA<Data<Map<String, dynamic>>>());
          final Map<String, dynamic> exported =
              (exportRes as Data<Map<String, dynamic>>).data;
          expect(exported.containsKey('feeding_logs'), isTrue);
          expect(exported.containsKey('sleep_logs'), isTrue);
          expect(exported.containsKey('tantrum_logs'), isTrue);
          expect(exported.containsKey('health_logs'), isTrue);
          expect(exported.containsKey('mood_logs'), isTrue);
          expect(exported.containsKey('quick_notes'), isTrue);

          // Simulate import when Firestore is offline -> queues feeding & sleep locally
          final Map<String, dynamic> backupPayload = <String, dynamic>{
            'feeding_logs': <Map<String, dynamic>>[
              OfflineSyncRepo.sanitizeForJson(feed.toMap())
                  as Map<String, dynamic>,
            ],
            'sleep_logs': <Map<String, dynamic>>[
              <String, dynamic>{
                'date': DateTime(2026, 12, 25).toIso8601String(),
                'bedTime': DateTime(2026, 12, 24, 20, 0).toIso8601String(),
                'wakeTime': DateTime(2026, 12, 25, 6, 30).toIso8601String(),
                'notes': 'Slept well',
              },
            ],
          };

          final ApiResultStatus<int> importRes = await OfflineSyncRepo.instance
              .importUserData(payload: backupPayload);
          expect(importRes, isA<Data<int>>());
          expect((importRes as Data<int>).data, equals(2));

          final List<PendingLocalUpdateModel> pending = await OfflineSyncRepo
              .instance
              .getPendingUpdates();
          expect(pending.length, equals(2));
          expect(
            pending.any((PendingLocalUpdateModel u) => u.type == 'feeding'),
            isTrue,
          );
          expect(
            pending.any((PendingLocalUpdateModel u) => u.type == 'sleep'),
            isTrue,
          );
        },
      );
    },
  );

  group('LocaleRefresh & snack_bar smoke tests', () {
    testWidgets(
      'LocaleRefresh.refreshAll handles partial trees and full MultiBlocProvider cleanly',
      (WidgetTester tester) async {
        late BuildContext partialCtx;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (BuildContext ctx) {
                partialCtx = ctx;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        // Safe no-op when no BlocProviders are mounted
        expect(() => LocaleRefresh.refreshAll(partialCtx), returnsNormally);

        // With global blocProvider mounted + scaffoldMessengerKey attached
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (BuildContext context, Widget? child) {
              return MultiBlocProvider(
                providers: blocProvider,
                child: MaterialApp(
                  scaffoldMessengerKey: scaffoldMessengerKey,
                  home: const Scaffold(body: SizedBox.shrink()),
                ),
              );
            },
          ),
        );
        await tester.pump();
        final BuildContext fullCtx = tester.element(find.byType(Scaffold));
        LocaleRefresh.refreshAll(fullCtx);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
      },
    );

    testWidgets('showSnackBar renders SUCCESS, ERROR and None variants cleanly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (BuildContext context, Widget? child) {
            return MaterialApp(
              scaffoldMessengerKey: scaffoldMessengerKey,
              home: const Scaffold(body: SizedBox(child: Text('Host'))),
            );
          },
        ),
      );
      await tester.pump();
      expect(scaffoldMessengerKey.currentState, isNotNull);

      await showSnackBar(message: 'Saved cleanly', type: SnackBarType.SUCCESS);
      // PostFrameCallback executes on next frame, then entrance animation runs.
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Saved cleanly'), findsOneWidget);

      await showSnackBar(message: 'Failed action', type: SnackBarType.ERROR);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Failed action'), findsOneWidget);

      await showSnackBar(message: 'Neutral info', type: SnackBarType.None);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Neutral info'), findsOneWidget);

      // Drain 3s SnackBar dismissal timer cleanly before teardown.
      await tester.pump(const Duration(seconds: 4));
    });
  });
}
