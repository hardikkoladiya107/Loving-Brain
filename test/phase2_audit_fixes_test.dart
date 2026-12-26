import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/model/api_result_status.dart' as api;
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/essential_model.dart';
import 'package:loving_brain/model/membership_models.dart';
import 'package:loving_brain/model/mood_log_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/provider.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_cubit.dart';
import 'package:loving_brain/ui/ask_expert/expert_answer_detail_screen.dart';
import 'package:loving_brain/ui/base_screen/base_screen.dart';
import 'package:loving_brain/ui/base_screen/bloc/base_cubit.dart';
import 'package:loving_brain/ui/child_profile_v2/bloc/child_profile_v2_cubit.dart';
import 'package:loving_brain/ui/membership/bloc/membership_cubit.dart';
import 'package:loving_brain/ui/membership/payment_success_screen.dart';
import 'package:loving_brain/ui/notifications/bloc/notifications_state.dart';
import 'package:loving_brain/ui/programs/bloc/short_program_cubit.dart';
import 'package:loving_brain/ui/programs/short_program_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDocRef implements DocumentReference<Object?> {
  _FakeDocRef(this._id);
  final String _id;

  @override
  String get id => _id;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDocSnap implements DocumentSnapshot<Object?> {
  _FakeDocSnap(this._id, this._data, this._ref);
  final String _id;
  final Map<String, dynamic>? _data;
  final DocumentReference<Object?> _ref;

  @override
  String get id => _id;

  @override
  DocumentReference<Object?> get reference => _ref;

  @override
  Object? data() => _data;

  @override
  bool get exists => _data != null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall methodCall) async => Directory.systemTemp.path,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.llfbandit.record/messages'),
          (MethodCall methodCall) async => false,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (MethodCall methodCall) async => true,
        );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init(forceRefresh: true);
    CarePartnerRepo.instance.clearCache();
    PilotConfigRepo.instance.resetToDefaults();
    PilotFeatureFlags.instance.resetToPilotDefaults();
    await preferences.saveUserModel(
      UserModel(
        uid: 'parent_a',
        email: 'parent@example.com',
        parentName: 'Meera',
        childName: 'Mia',
        isOnboardingCompleted: true,
      ),
    );
    await preferences.saveChildModel(
      ChildModel(
        childName: 'Mia',
        childAge: '2 years',
        primaryParentUid: 'parent_a',
        parentReferenceIds: <String>['parent_a'],
      ),
    );
  });

  tearDown(() async {
    await EasyLoading.dismiss();
    PilotConfigRepo.instance.resetToDefaults();
    PilotFeatureFlags.instance.resetToPilotDefaults();
  });

  testWidgets(
    'LB-013 proof: BaseScreen + BrainyHomeScreen keeps Ask Brainy composer above keyboard',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (BuildContext context, Widget? child) {
            return MultiBlocProvider(
              providers: blocProvider,
              child: MaterialApp(
                builder: EasyLoading.init(),
                home: const MediaQuery(
                  data: MediaQueryData(
                    size: Size(390, 844),
                    viewInsets: EdgeInsets.only(bottom: 320),
                  ),
                  child: BaseScreen(),
                ),
              ),
            );
          },
        ),
      );
      await tester.pump();
      tester
          .element(find.byType(BaseScreen))
          .read<BaseCubit>()
          .changeProps(bottomNavigationIndex: 1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final Finder askField = find.byType(TextField).first;
      expect(askField, findsOneWidget);
      final Rect fieldRect = tester.getRect(askField);
      // Screen height is 844 and keyboard inset is 320 -> visible bottom is 524.
      expect(fieldRect.bottom, lessThanOrEqualTo(844.0 - 320.0));
      // Bottom navigation labels are hidden while keyboard is open.
      expect(find.text('Today'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'LB-014: PaymentSuccessScreen renders empty state instead of fabricated receipt IDs when unpaid',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final MembershipCubit cubit = MembershipCubit();
      addTearDown(cubit.close);

      await tester.pumpWidget(
        BlocProvider<MembershipCubit>.value(
          value: cubit,
          child: ScreenUtilInit(
            designSize: const Size(430, 932),
            builder: (BuildContext context, Widget? _) {
              return MaterialApp(
                builder: EasyLoading.init(),
                home: const PaymentSuccessScreen(
                  itemKind: CheckoutItemKind.plusSubscription,
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No recent purchase receipt'), findsOneWidget);
      expect(find.text('Payment successful'), findsNothing);
      expect(find.textContaining('LB-RECEIPT'), findsNothing);
      expect(find.textContaining('RT-RECEIPT'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'LB-022: ShortProgramDetailScreen shows empty state when programId is empty or unknown',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ShortProgramCubit cubit = ShortProgramCubit();
      addTearDown(cubit.close);

      await tester.pumpWidget(
        BlocProvider<ShortProgramCubit>.value(
          value: cubit,
          child: ScreenUtilInit(
            designSize: const Size(430, 932),
            builder: (BuildContext context, Widget? _) {
              return const MaterialApp(
                home: ShortProgramDetailScreen(programId: ''),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Program not available'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'LB-024: ExpertAnswerDetailScreen shows empty state when answer is null',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final AskExpertCubit cubit = AskExpertCubit();
      addTearDown(cubit.close);

      await tester.pumpWidget(
        BlocProvider<AskExpertCubit>.value(
          value: cubit,
          child: ScreenUtilInit(
            designSize: const Size(430, 932),
            builder: (BuildContext context, Widget? _) {
              return const MaterialApp(
                home: ExpertAnswerDetailScreen(answer: null),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Answer not found'), findsOneWidget);
      expect(find.text('Understanding the concern'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  test(
    'LB-023: ChildProfileV2Cubit rejects mismatched targetId and resets state in createNew mode',
    () async {
      final ChildProfileV2Cubit cubit = ChildProfileV2Cubit();
      addTearDown(cubit.close);

      // Default / matching parent UID loads cached Mia.
      await cubit.init(createNew: false, targetId: 'parent_a');
      expect(cubit.state.name, 'Mia');
      expect(cubit.state.isCreateMode, isFalse);

      // Unknown child ID must not load cached Mia silently.
      await cubit.init(createNew: false, targetId: 'foreign_child_999');
      expect(cubit.state.childModel, isNull);
      expect(cubit.state.name, isEmpty);
      expect(cubit.state.saveStatus, isA<api.Error<dynamic>>());

      // createNew mode resets stale childModel and enters create mode cleanly.
      await cubit.init(createNew: false, targetId: 'parent_a');
      expect(cubit.state.name, 'Mia');
      await cubit.init(createNew: true);
      expect(cubit.state.childModel, isNull);
      expect(cubit.state.name, isEmpty);
      expect(cubit.state.isCreateMode, isTrue);
      expect(cubit.managedChildId, isNull);
    },
  );

  test(
    'LB-025/026/032/047: Model parsers coerce legacy dynamic types without throwing',
    () {
      final MoodLogModel mood = MoodLogModel.fromMap(<String, dynamic>{
        'child_mood': 42,
        'child_mood_index': 2.0,
        'parent_mood': true,
        'log_time': '2026-12-20T10:30:00Z',
        'createdAt': '2026-12-20T10:31:00Z',
        'userId': 123,
        'childId': 456,
      }, id: 'm1');
      expect(mood.childMood, '42');
      expect(mood.childMoodIndex, 2);
      expect(mood.parentMood, 'true');
      expect(mood.userId, '123');
      expect(mood.childId, '456');
      expect(mood.createdAt, isNotNull);

      final SleepLogModel sleep = SleepLogModel.fromDoc(
        _FakeDocSnap(
          's1',
          <String, dynamic>{
            'date': '2026-12-20T00:00:00Z',
            'bedTime': '2026-12-20T20:00:00Z',
            'wakeTime': '2026-12-21T06:00:00Z',
            'sleepQualityIndex': 4.0,
            'durationMinutes': 600.0,
            'isNightWaking': 1,
            'isStillSleeping': 'false',
            'isExplicitNap': 'true',
            'caregiverName': 77,
          },
          _FakeDocRef('s1'),
        ),
      );
      expect(sleep.sleepQualityIndex, 4);
      expect(sleep.durationMinutes, 600);
      expect(sleep.isNightWaking, isTrue);
      expect(sleep.isStillSleeping, isFalse);
      expect(sleep.isExplicitNap, isTrue);
      expect(sleep.caregiverName, '77');

      final UserModel user = UserModel.fromJson(<String, dynamic>{
        'uid': 9001,
        'streak': 5.0,
        'is_onboarding_completed': 'true',
        'is_active_logger': 1,
        'is_notification': 'false',
      });
      expect(user.uid, '9001');
      expect(user.streak, 5);
      expect(user.isOnboardingCompleted, isTrue);
      expect(user.isActiveLogger, isTrue);
      expect(user.isNotification, isFalse);

      final EssentialModel essential = EssentialModel.fromJson(<String, dynamic>{
        'notes': <dynamic>[
          <String, dynamic>{'title': 10, 'description': false},
          'malformed_entry',
        ],
        'attachments': <dynamic>[123, 'https://example.com/note.pdf'],
      });
      expect(essential.notes, hasLength(1));
      expect(essential.notes!.first.title, '10');
      expect(essential.notes!.first.description, 'false');
      expect(essential.attachments, <String>[
        '123',
        'https://example.com/note.pdf',
      ]);
    },
  );

  test(
    'LB-040 & LB-020: Phone OTP and Delete Account fail closed without mock fallbacks',
    () async {
      bool mockSent = false;
      Exception? capturedError;
      await AuthRepo.instance.sendPhoneOtp(
        phoneNumber: '+919999999999',
        onCodeSent: (String id, int? token) {
          mockSent = true;
        },
        onError: (Exception error) {
          capturedError = error;
        },
        onAutoVerified: (UserModel _) {},
      );
      expect(mockSent, isFalse);
      expect(capturedError, isNotNull);

      final api.ApiResultStatus<dynamic> deleteResult = await AuthRepo.instance
          .deleteAccount();
      expect(deleteResult, isA<api.Error<dynamic>>());
    },
  );

  test('LB-037: NotificationsState defaults keep exact-alarm flag clean', () {
    const NotificationsState state = NotificationsState(
      isExactAlarmDenied: true,
    );
    expect(state.isExactAlarmDenied, isTrue);
    expect(state.isPermissionDenied, isFalse);
  });
}
