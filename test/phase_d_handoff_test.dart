import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/emergency_detector.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/ui/ask_expert/ask_expert_screen.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_cubit.dart';
import 'package:loving_brain/ui/brainy_conversation/bloc/brainy_conversation_cubit.dart';
import 'package:loving_brain/ui/brainy_conversation/bloc/brainy_conversation_state.dart';
import 'package:loving_brain/ui/care_timeline/bloc/care_timeline_cubit.dart';
import 'package:loving_brain/ui/care_timeline/vaccination_screen.dart';
import 'package:loving_brain/ui/membership/bloc/membership_cubit.dart';
import 'package:loving_brain/ui/membership/payment_success_screen.dart';
import 'package:loving_brain/ui/my_experts/bloc/my_experts_cubit.dart';
import 'package:loving_brain/ui/my_experts/my_experts_screen.dart';
import 'package:loving_brain/ui/parent_profile_v2/sheets/pilot_feedback_sheet.dart';
import 'package:loving_brain/ui/programs/bloc/short_program_cubit.dart';
import 'package:loving_brain/ui/programs/short_program_detail_screen.dart';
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
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init(forceRefresh: true);
    CarePartnerRepo.instance.clearCache();
    PilotConfigRepo.instance.resetToDefaults();
    CarePartnerAnalytics.instance.clearRecordedForTest();
    await preferences.saveUserModel(
      UserModel(
        uid: 'parent_1',
        email: 'parent@example.com',
        parentName: 'Meera',
      ),
    );
    await preferences.saveChildModel(
      ChildModel(
        childName: 'Aarav',
        primaryParentUid: 'parent_1',
        childDob: DateTime.now().subtract(const Duration(days: 365)),
      ),
    );
  });

  tearDown(() {
    EasyLoading.dismiss();
    PilotConfigRepo.instance.resetToDefaults();
    CarePartnerAnalytics.instance.clearRecordedForTest();
  });

  Widget wrapWidget(Widget home, {CareTimelineCubit? careTimelineCubit}) {
    return MultiBlocProvider(
      providers: <BlocProvider<StateStreamableSource<Object?>>>[
        BlocProvider<ShortProgramCubit>(
          create: (BuildContext context) => ShortProgramCubit(),
        ),
        BlocProvider<AskExpertCubit>(
          create: (BuildContext context) => AskExpertCubit(),
        ),
        BlocProvider<MembershipCubit>(
          create: (BuildContext context) => MembershipCubit(),
        ),
        BlocProvider<MyExpertsCubit>(
          create: (BuildContext context) => MyExpertsCubit(),
        ),
        if (careTimelineCubit != null)
          BlocProvider<CareTimelineCubit>.value(value: careTimelineCubit)
        else
          BlocProvider<CareTimelineCubit>(
            create: (BuildContext context) => CareTimelineCubit(),
          ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(430, 932),
        minTextAdapt: true,
        builder: (BuildContext context, Widget? child) {
          return MaterialApp(home: home, builder: EasyLoading.init());
        },
      ),
    );
  }

  group('Phase D Entitlement Matrix & Remote Config', () {
    test(
      'Care Pass unlocks Vaccination tracking & limited Brainy AI without auto-unlocking Plus Short programs',
      () {
        const CarePartnerSnapshot carePassSnap = CarePartnerSnapshot(
          carePass: CarePassModel(
            familyId: 'fam_1',
            clinicPartnerId: 'clinic_1',
            passType: CarePassType.clinicSponsored,
            clinicSponsorName: 'Care First Clinic',
            status: CarePassStatus.active,
          ),
        );

        expect(
          MembershipRepo.instance.hasVaccinationTrackingAccess(carePassSnap),
          isTrue,
        );
        expect(MembershipRepo.instance.hasPlusContentAccess(), isFalse);
        expect(MembershipRepo.instance.dailyBrainyLimitFor(carePassSnap), 10);
        expect(MembershipRepo.instance.dailyBrainyLimitFor(null), 5);
      },
    );

    test(
      'LovingBrain Plus unlocks Vaccination tracking, Short programs, and extended Brainy AI quota',
      () async {
        await MembershipRepo.instance.completePurchase(
          kind: CheckoutItemKind.plusSubscription,
        );
        expect(
          MembershipRepo.instance.hasVaccinationTrackingAccess(null),
          isTrue,
        );
        expect(MembershipRepo.instance.hasPlusContentAccess(), isTrue);
        expect(MembershipRepo.instance.dailyBrainyLimitFor(null), 40);
      },
    );

    test(
      'PilotConfigRepo applies and persists remote flags, pricing, and limits',
      () {
        PilotConfigRepo.instance.applyConfigMap(<String, dynamic>{
          'enableProgramsTab': true,
          'enablePaidSubscriptions': true,
          'plusMonthlyPriceInr': 599,
          'restTogetherPriceInr': 5999,
          'monthlyQuestionAllowance': 4,
          'brainyDailyLimitFree': 7,
          'cohortStatusLabel': 'Cohort opens March 2027',
        });

        expect(PilotFeatureFlags.instance.enableProgramsTab, isTrue);
        expect(PilotFeatureFlags.instance.enablePaidSubscriptions, isTrue);
        expect(PilotConfigRepo.instance.activeConfig.plusMonthlyPriceInr, 599);
        expect(
          PilotConfigRepo.instance.activeConfig.monthlyQuestionAllowance,
          4,
        );
        expect(PilotConfigRepo.instance.activeConfig.brainyDailyLimitFree, 7);

        PilotFeatureFlags.instance.resetToPilotDefaults();
        PilotConfigRepo.instance.loadCached();
        expect(PilotFeatureFlags.instance.enableProgramsTab, isTrue);
      },
    );

    test(
      'PilotConfigRepo ignores stale v1 cached enableProgramsTab=false',
      () async {
        await preferences.putString(
          'lb_pilot_remote_config_v1',
          '{"enableProgramsTab": false}',
        );
        PilotFeatureFlags.instance.resetToPilotDefaults();
        PilotConfigRepo.instance.loadCached();
        expect(PilotFeatureFlags.instance.enableProgramsTab, isTrue);
      },
    );

    testWidgets(
      'ShortProgramDetailScreen requires Plus (not Care Pass alone) for full lessons',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        PilotFeatureFlags.instance.configure(paidSubscriptions: true);

        await tester.pumpWidget(
          wrapWidget(
            const ShortProgramDetailScreen(programId: 'thyroid_health'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Full guides are included with LovingBrain Plus'),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'VaccinationScreen surfaces honest Plus explanation only for free non-CarePass users when flag enabled',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        PilotFeatureFlags.instance.configure(paidSubscriptions: true);
        final _StubCareTimelineCubit freeCubit = _StubCareTimelineCubit()
          ..changeProps(
            childName: 'Aarav',
            snapshot: const CarePartnerSnapshot(
              carePass: CarePassModel(
                familyId: 'fam_1',
                passType: CarePassType.directFree,
                status: CarePassStatus.directFree,
              ),
            ),
          );
        addTearDown(freeCubit.close);

        await tester.pumpWidget(
          wrapWidget(const VaccinationScreen(), careTimelineCubit: freeCubit),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.textContaining('never covers vaccine doses'),
          250,
        );
        expect(
          find.textContaining('never covers vaccine doses'),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  });

  group('Phase D Privacy-Safe Pilot Telemetry & Multilingual Safety', () {
    test(
      'CarePartnerAnalytics strips sensitive keys/text and logs metadata-only safety incidents',
      () async {
        final Map<String, Object> scrubbed =
            CarePartnerAnalytics.sanitizeParameters(<String, Object>{
              'visit_source': 'clinic_confirmed',
              'within_24h': true,
              'symptom': 'high fever',
              'message': 'private baby note',
              'temperature': 102.5,
              'child_name': 'Aarav',
              'email': 'test@example.com',
              'long_text': 'a' * 80,
            });
        expect(scrubbed, <String, Object>{
          'visit_source': 'clinic_confirmed',
          'within_24h': true,
        });

        await CarePartnerAnalytics.instance.markAccountActivated(
          entrySource: 'clinic_invite',
        );
        await CarePartnerAnalytics.instance
            .trackFirstMeaningfulActionIfEligible(actionType: 'sleep_logged');
        await CarePartnerAnalytics.instance
            .trackFirstMeaningfulActionIfEligible(
              actionType: 'should_not_duplicate',
            );
        await CarePartnerAnalytics.instance.trackFollowUpVisitCompleted(
          source: 'clinic_confirmed',
        );
        await CarePartnerAnalytics.instance.logSafetyOrPrivacyIncident(
          category: 'ask_expert_red_flag_blocked',
          surface: 'ask_expert',
        );
        await CarePartnerAnalytics.instance.submitParentSatisfaction(rating: 5);

        expect(
          CarePartnerAnalytics.instance.recordedEventNames
              .where(
                (String e) =>
                    e == CarePartnerAnalytics.firstMeaningfulAction24h,
              )
              .length,
          1,
        );
        expect(
          CarePartnerAnalytics.instance.recordedIncidents.single['category'],
          'ask_expert_red_flag_blocked',
        );
        expect(
          CarePartnerAnalytics.instance.loadLocalSatisfactionStats().average,
          5.0,
        );
      },
    );

    test(
      'EmergencyDetector catches EN/ML/HI/TA acute red flags and Brainy keeps safety bypass active even at daily quota limit',
      () async {
        expect(
          EmergencyDetector.isEmergency('കുഞ്ഞിന് ശ്വാസതടസ്സം ഉണ്ട്'),
          isTrue,
        );
        expect(
          EmergencyDetector.isEmergency('बच्चे को सांस लेने में दिक्कत'),
          isTrue,
        );
        expect(
          EmergencyDetector.isEmergency('குழந்தைக்கு மூச்சு திணறல்'),
          isTrue,
        );
        expect(
          EmergencyDetector.isEmergency('Blue shoes for bedtime routine'),
          isFalse,
        );

        // Exhaust daily free limit (5)
        for (int i = 0; i < 5; i++) {
          await MembershipRepo.instance.recordBrainyMessageUsed();
        }
        expect(MembershipRepo.instance.remainingBrainyMessagesToday(null), 0);

        final BrainyConversationCubit cubit = BrainyConversationCubit();
        cubit.changeProps(conversationId: 'conv_test');

        // Normal non-emergency prompt hits daily limit cleanly
        await cubit.sendMessage('Why does my toddler resist naps?');
        expect(cubit.state.messages.last.chipTitle, 'Daily limit reached');

        // Emergency red-flag STILL triggers immediate safety alert!
        await cubit.sendMessage('baby stopped breathing');
        expect(cubit.state.messages.last.type, MessageType.safetyAlert);
        await cubit.close();
      },
    );
  });

  group(
    'Phase D Coming-Soon Guard, Supported Languages, Receipt & Feedback UI',
    () {
      testWidgets(
        'MyExpertsScreen shows Coming soon lock without booking when enableOneOnOneExperts is false',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(430, 932);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          await tester.pumpWidget(wrapWidget(const MyExpertsScreen()));
          await tester.pumpAndSettle();

          expect(find.text('Coming soon'), findsOneWidget);
          expect(find.text('1:1 specialist consultations'), findsOneWidget);
          expect(find.textContaining('Book & Pay'), findsNothing);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );

      test(
        'MembershipRepo.clearSessionCache notifies listeners cleanly',
        () {
          int notifications = 0;
          void listener() => notifications += 1;
          MembershipRepo.instance.changes.addListener(listener);
          addTearDown(
            () => MembershipRepo.instance.changes.removeListener(listener),
          );

          MembershipRepo.instance.clearSessionCache();
          expect(notifications, equals(1));
        },
      );

      test('MembershipRepo.clearSessionCache notifies listeners cleanly', () {
        int notifications = 0;
        void listener() => notifications += 1;
        MembershipRepo.instance.changes.addListener(listener);
        addTearDown(
          () => MembershipRepo.instance.changes.removeListener(listener),
        );

        MembershipRepo.instance.clearSessionCache();
        expect(notifications, equals(1));
      });

      testWidgets(
        'AskExpertScreen advertises supported reply languages honestly',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(430, 932);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          await tester.pumpWidget(wrapWidget(const AskExpertScreen()));
          await tester.pumpAndSettle();

          expect(
            find.text(
              'Mentor replies supported in: English, Malayalam, Hindi, Tamil',
            ),
            findsOneWidget,
          );

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );

      testWidgets(
        'PaymentSuccessScreen opens View receipt sheet and PilotFeedbackSheet submits 1-5 rating',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(430, 932);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          await MembershipRepo.instance.completePurchase(
            kind: CheckoutItemKind.plusSubscription,
          );

          await tester.pumpWidget(
            wrapWidget(
              const PaymentSuccessScreen(
                itemKind: CheckoutItemKind.plusSubscription,
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('View receipt'));
          await tester.pumpAndSettle();
          expect(find.text('Payment receipt'), findsOneWidget);
          expect(find.text('₹499'), findsOneWidget);

          await tester.tap(find.text('Close'));
          await tester.pumpAndSettle();

          await tester.pumpWidget(
            wrapWidget(
              Builder(
                builder: (BuildContext context) {
                  return Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () => showPilotFeedbackSheet(context),
                        child: const Text('Open feedback'),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Open feedback'));
          await tester.pumpAndSettle();
          expect(find.text('PILOT FEEDBACK'), findsOneWidget);
          expect(find.text('Tap a star from 1 to 5'), findsOneWidget);
          await tester.tap(find.text('5'));
          await tester.pumpAndSettle();
          expect(find.text('Very helpful'), findsNWidgets(2));
          await tester.tap(find.text('Submit rating'));
          await tester.pumpAndSettle();

          expect(
            CarePartnerAnalytics.instance.loadLocalSatisfactionStats().count,
            1,
          );
          expect(
            CarePartnerAnalytics.instance.loadLocalSatisfactionStats().average,
            5.0,
          );

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    },
  );
}

class _StubCareTimelineCubit extends CareTimelineCubit {
  @override
  Future<void> init({bool syncSchedule = true}) async {}
}
