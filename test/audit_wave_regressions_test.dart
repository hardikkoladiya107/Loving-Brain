import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/content/milestone_content.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/content/programs_catalog.dart';
import 'package:loving_brain/core/age_utils.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/emergency_detector.dart';
import 'package:loving_brain/core/energy_bridge_sleep_calculator.dart';
import 'package:loving_brain/core/payment_provider.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/caregiver_permissions_model.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/model/milestone_model.dart';
import 'package:loving_brain/model/notification_preferences_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/timeline_event_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/app_session_manager.dart';
import 'package:loving_brain/other/co_parent_invitation_helpers.dart';
import 'package:loving_brain/other/family_membership_helpers.dart';
import 'package:loving_brain/other/notification_util.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/ask_expert_repo.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/milestone_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/ask_expert/ask_expert_screen.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_cubit.dart';
import 'package:loving_brain/ui/brainy_home/bloc/brainy_home_cubit.dart';
import 'package:loving_brain/ui/care_timeline/bloc/care_timeline_cubit.dart';
import 'package:loving_brain/ui/enrolled_journey_home/bloc/enrolled_journey_home_cubit.dart';
import 'package:loving_brain/ui/family_timeline/bloc/family_timeline_cubit.dart';
import 'package:loving_brain/ui/journey/bloc/journey_cubit.dart';
import 'package:loving_brain/ui/journey/sheets/milestone_observation_sheet.dart';
import 'package:loving_brain/ui/membership/bloc/membership_cubit.dart';
import 'package:loving_brain/ui/membership/checkout_screen.dart';
import 'package:loving_brain/ui/membership/membership_screen.dart';
import 'package:loving_brain/ui/membership/payment_success_screen.dart';
import 'package:loving_brain/ui/my_experts/bloc/my_experts_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/widgets/noticed_row.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init(forceRefresh: true);
    CarePartnerRepo.instance.clearCache();
    PilotConfigRepo.instance.resetToDefaults();
    PilotFeatureFlags.instance.resetToPilotDefaults();
    MembershipRepo.instance.setPaymentProvider(
      const StubExternalPaymentProvider(),
    );
    CarePartnerAnalytics.instance.clearRecordedForTest();
    await preferences.saveUserModel(
      UserModel(
        uid: 'parent_a',
        email: 'parent@example.com',
        parentName: 'Meera',
        location: 'Bengaluru, India',
      ),
    );
    await preferences.saveChildModel(
      ChildModel(
        childName: 'Aarav',
        primaryParentUid: 'parent_a',
        parentReferenceIds: <String>['parent_a', 'cg_1'],
        childDob: DateTime.now().subtract(const Duration(days: 365)),
      ),
    );
  });

  tearDown(() {
    EasyLoading.dismiss();
    PilotConfigRepo.instance.resetToDefaults();
    PilotFeatureFlags.instance.resetToPilotDefaults();
    MembershipRepo.instance.setPaymentProvider(
      const StubExternalPaymentProvider(),
    );
  });

  group('Wave 2: Safety filters, analytics & session scoping', () {
    test(
      'EmergencyDetector handles negations, boundaries & Hindi/regional strings',
      () async {
        expect(EmergencyDetector.isEmergency('crash during nap time'), isFalse);
        expect(
          EmergencyDetector.isEmergency('no fever and playing well'),
          isFalse,
        );
        expect(
          EmergencyDetector.isConcerningHealth(
            'new spreading rash and pale lips',
          ),
          isTrue,
        );
        expect(
          EmergencyDetector.isEmergency(
            'baby has blue lips and trouble breathing',
          ),
          isTrue,
        );
        expect(
          EmergencyDetector.isEmergency('baby ko saans nahi aa rahi'),
          isTrue,
        );
        expect(
          EmergencyDetector.isConcerningHealth('temperature is 100.6 f'),
          isTrue,
        );

        await preferences.saveUserModel(
          UserModel(uid: 'u_uk', location: 'London, United Kingdom'),
        );
        expect(EmergencyDetector.getEmergencyDisplayNumber(), '999');

        await preferences.saveUserModel(
          UserModel(uid: 'u_au', location: 'Sydney, Australia'),
        );
        expect(EmergencyDetector.getEmergencyDisplayNumber(), '000');
      },
    );

    test(
      'AskExpertSafetyFilter avoids false positives on benefits, dates & well.In',
      () {
        expect(
          AskExpertSafetyFilter.evaluate(
            'What are the benefits of earlier bedtime on 2025-01-01?',
          ).blocksQueue,
          isFalse,
        );
        expect(
          AskExpertSafetyFilter.evaluate(
            'Baby slept well.In the evening she woke once',
          ).blocksQueue,
          isFalse,
        );
        expect(
          AskExpertSafetyFilter.evaluate(
            'Visit https://example.com or email a@b.com',
          ).hasContactDetails,
          isTrue,
        );
        expect(
          AskExpertSafetyFilter.evaluate(
            'Baby had sudden fits twice today',
          ).isUrgentRedFlag,
          isTrue,
        );
      },
    );

    test(
      'CarePartnerAnalytics recursively scrubs nested maps and infinite numbers',
      () async {
        await CarePartnerAnalytics.instance.logEvent(
          'test_event',
          parameters: <String, Object>{
            'attempt_count': 2,
            'template_id': 't1',
            'parent_name': 'Meera',
            'summary': 'Private text',
            'advice': 'Private advice',
            'nested': <String, Object>{'phone': '+919876543210', 'step': 1},
            'bad_float': double.infinity,
          },
        );

        final Map<String, Object> params =
            CarePartnerAnalytics.instance.recordedParameters.last;
        expect(params['attempt_count'], 2);
        expect(params['template_id'], 't1');
        expect(params.containsKey('parent_name'), isFalse);
        expect(params.containsKey('summary'), isFalse);
        expect(params.containsKey('advice'), isFalse);
        expect(params.containsKey('bad_float'), isFalse);
        expect(params['nested'], <String, Object>{'step': 1});
      },
    );

    test(
      'clearAllSessionStates wipes feature-prefixed local caches cleanly',
      () async {
        await MembershipRepo.instance.completePurchase(
          kind: CheckoutItemKind.plusSubscription,
        );
        await AskExpertRepo.instance.submitQuestion(
          topicLabel: 'Sleep & routines',
          questionText: 'How can I make naps consistent for my baby?',
        );
        expect(MembershipRepo.instance.loadState().isPlusActive, isTrue);
        expect(AskExpertRepo.instance.loadQuestions().length, 1);

        await AppSessionManager.instance.clearAllSessionStates();

        expect(MembershipRepo.instance.loadState().isPlusActive, isFalse);
        expect(AskExpertRepo.instance.loadQuestions(), isEmpty);
      },
    );
  });

  group('Wave 3: Invites, Permissions & Little Milestones', () {
    test(
      'CoParentInvitationHelpers matches normalized phone numbers and emails',
      () {
        expect(
          CoParentInvitationHelpers.recipientsMatch(
            invitedRecipient: '+91 98765-43210',
            loggedPhone: '+919876543210',
          ),
          isTrue,
        );
        expect(
          CoParentInvitationHelpers.recipientsMatch(
            invitedRecipient: ' Parent@Example.COM ',
            loggedEmail: 'parent@example.com',
          ),
          isTrue,
        );
        expect(
          CoParentInvitationHelpers.recipientsMatch(
            invitedRecipient: '9876543210',
            loggedPhone: '9999900000',
          ),
          isFalse,
        );
      },
    );

    test(
      'CaregiverPermissionsModel and FamilyMembershipHelpers enforce all 9 flags cleanly',
      () {
        final CaregiverPermissionsModel perms =
            CaregiverPermissionsModel.fromMap(<String, dynamic>{
              'can_view_sleep': true,
              'can_view_feeding': false,
              'can_view_behaviour': false,
              'can_view_health_notes': false,
              'can_view_vaccination': true,
              'can_view_plans': false,
              'can_view_child_essentials': true,
              'can_view_family_notes': false,
              'can_view_mentor_summaries': true,
            });
        expect(perms.canViewVaccination, isTrue);
        expect(perms.canViewPlans, isFalse);
        expect(perms.canViewChildEssentials, isTrue);
        expect(perms.canViewFamilyNotes, isFalse);
        expect(perms.canViewMentorSummaries, isTrue);

        final List<String> kept =
            FamilyMembershipHelpers.filterPermittedTimelineEvents<String>(
              events: const <String>[
                'sleep_log',
                'feeding_log',
                'tantrum_log',
                'health_log',
                'quick_note',
              ],
              canViewSleep: perms.canViewSleep,
              canViewFeeding: perms.canViewFeeding,
              canViewBehaviour: perms.canViewBehaviour,
              canViewHealth: perms.canViewHealthNotes,
              canViewFamilyNotes: perms.canViewFamilyNotes,
              typeOf: (String s) => s,
            );
        expect(kept, <String>['sleep_log']);
      },
    );

    test(
      'MilestoneContent handles null DOB and rejects empty/phantom child writes',
      () async {
        expect(AgeUtils.ageInMonthsFromDob(null), isNull);
        expect(
          await MilestoneContent.promptsForAgeMonths(
            childName: 'Aarav',
            ageInMonths: null,
          ),
          isNotEmpty,
        );

        final ApiResultStatus<MilestoneObservationModel> emptyChildRes =
            await MilestoneRepo.instance.saveObservation(
              childId: '',
              observation: MilestoneObservationModel(
                milestoneKey: 'ms_test',
                status: MilestoneObservationStatus.noticed,
              ),
            );
        expect(emptyChildRes, isA<Error<MilestoneObservationModel>>());

        final ApiResultStatus<MilestoneObservationModel> localChildRes =
            await MilestoneRepo.instance.saveObservation(
              childId: 'local_child',
              observation: MilestoneObservationModel(
                milestoneKey: 'ms_test',
                status: MilestoneObservationStatus.noticed,
              ),
            );
        expect(localChildRes, isA<Data<MilestoneObservationModel>>());
      },
    );

    testWidgets(
      'MilestoneObservationSheet keeps radios unselected for notAnswered',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final List<MilestoneDefinition> prompts =
            await MilestoneContent.promptsForAgeMonths(
              childName: 'Aarav',
              ageInMonths: 12,
            );
        final MilestoneDefinition prompt = prompts.first;

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(430, 932),
            builder: (BuildContext context, Widget? child) {
              return MaterialApp(
                home: Scaffold(
                  body: Builder(
                    builder: (BuildContext btnCtx) => TextButton(
                      onPressed: () {
                        showMilestoneObservationSheet(
                          btnCtx,
                          prompt: prompt,
                          childName: 'Aarav',
                          ageMonths: 12,
                          initialStatus: MilestoneObservationStatus.notAnswered,
                        );
                      },
                      child: const Text('Open sheet'),
                    ),
                  ),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open sheet'));
        await tester.pumpAndSettle();

        expect(
          find.byIcon(Icons.radio_button_unchecked_rounded),
          findsNWidgets(3),
        );
        expect(find.byIcon(Icons.radio_button_checked_rounded), findsNothing);
        await tester.ensureVisible(find.text('Save observation'));
        await tester.tap(find.text('Save observation'));
        await tester.pumpAndSettle();
        expect(find.text('Save observation'), findsOneWidget);
      },
    );
  });

  group('Wave 4 & 5: Sleep, Dates, Membership, AskExpert & Layout regressions', () {
    test(
      'EnergyBridgeSleepCalculator ignores active isStillSleeping sessions',
      () {
        final ChildModel child = ChildModel(
          childName: 'Aarav',
          childDob: DateTime(2025, 1, 1),
          usualBedtime: '8:30 PM',
        );
        final List<SleepLogModel> logs = <SleepLogModel>[
          SleepLogModel(
            id: 'active_sleep',
            date: DateTime(2026, 6, 15),
            bedTime: DateTime(2026, 6, 15, 20, 30),
            wakeTime: DateTime(2026, 6, 15, 20, 30),
            isStillSleeping: true,
          ),
        ];
        final SleepForecastResult result =
            EnergyBridgeSleepCalculator.calculate(
              child: child,
              sleepLogs: logs,
              referenceNow: DateTime(2026, 6, 16),
            );
        expect(result.hasPersonalLogs, isFalse);
        expect(result.confidenceTier, ConfidenceTier.none);
      },
    );

    test('clampPickerDate prevents out-of-bounds assertion crashes', () {
      final DateTime first = DateTime(2025, 1, 1);
      final DateTime last = DateTime(2026, 12, 31);
      expect(clampPickerDate(DateTime(2024, 5, 1), first, last), first);
      expect(clampPickerDate(DateTime(2028, 1, 1), first, last), last);
      expect(clampPickerDate(DateTime(2026, 6, 1), last, first), first);
    });

    test(
      'MembershipRepo expires past renewal and rejects punctuation-only AskExpert input',
      () async {
        await MembershipRepo.instance.saveState(
          MembershipStateData(
            tier: SubscriptionTier.lovingBrainPlus,
            nextRenewalAt: DateTime.now().subtract(const Duration(days: 1)),
            lastReceiptId: 'rec_old',
          ),
        );
        expect(MembershipRepo.instance.loadState().isPlusActive, isFalse);

        PilotFeatureFlags.instance.configure(paidSubscriptions: true);
        final ApiResultStatus<ExpertQuestionItem> gated = await AskExpertRepo
            .instance
            .submitQuestion(
              topicLabel: 'Sleep & routines',
              questionText: 'How can I help my toddler fall asleep calmer?',
            );
        expect(gated, isA<Error<ExpertQuestionItem>>());

        await MembershipRepo.instance.completePurchase(
          kind: CheckoutItemKind.plusSubscription,
        );
        final ApiResultStatus<ExpertQuestionItem> punctuationOnly =
            await AskExpertRepo.instance.submitQuestion(
              topicLabel: 'Sleep & routines',
              questionText: '??? !!! ... ---   ',
            );
        expect(punctuationOnly, isA<Error<ExpertQuestionItem>>());
      },
    );

    testWidgets(
      'AskExpertScreen gates submissions cleanly when paid flag is on and unlocks for Plus',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        PilotFeatureFlags.instance.configure(paidSubscriptions: true);

        await tester.pumpWidget(
          BlocProvider<AskExpertCubit>(
            create: (_) => AskExpertCubit(),
            child: ScreenUtilInit(
              designSize: const Size(430, 932),
              builder: (BuildContext context, Widget? child) {
                return const MaterialApp(home: AskExpertScreen());
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Unlock with LovingBrain Plus'),
          findsOneWidget,
        );

        await MembershipRepo.instance.completePurchase(
          kind: CheckoutItemKind.plusSubscription,
        );
        final AskExpertCubit cubit = AskExpertCubit();
        await cubit.submitQuestion(
          topicLabel: 'Sleep & routines',
          questionText: 'Gentle steps for early morning wake ups at 5am?',
        );
        expect(AskExpertRepo.instance.loadQuestions().length, 1);

        await tester.pumpWidget(
          BlocProvider<AskExpertCubit>(
            create: (_) => AskExpertCubit(),
            child: ScreenUtilInit(
              designSize: const Size(430, 932),
              builder: (BuildContext context, Widget? child) {
                return const MaterialApp(home: AskExpertScreen());
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Ask a question'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await cubit.close();
      },
    );

    testWidgets(
      'CheckoutScreen prevents double submission and Rest Together success has View receipt',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final _CountingSlowPaymentProvider slowProvider =
            _CountingSlowPaymentProvider();
        MembershipRepo.instance.setPaymentProvider(slowProvider);

        final GoRouter router = GoRouter(
          initialLocation: '/',
          routes: <RouteBase>[
            GoRoute(
              path: '/',
              builder: (BuildContext context, GoRouterState state) =>
                  const CheckoutScreen(
                    itemKind: CheckoutItemKind.restTogetherProgram,
                  ),
            ),
            GoRoute(
              path: RoutePaths.paymentSuccess,
              builder: (BuildContext context, GoRouterState state) =>
                  const PaymentSuccessScreen(
                    itemKind: CheckoutItemKind.restTogetherProgram,
                  ),
            ),
            GoRoute(
              path: RoutePaths.base,
              builder: (BuildContext context, GoRouterState state) =>
                  const Scaffold(body: Text('Today')),
            ),
          ],
        );

        await tester.pumpWidget(
          BlocProvider<MembershipCubit>(
            create: (_) => MembershipCubit(),
            child: ScreenUtilInit(
              designSize: const Size(430, 932),
              builder: (BuildContext context, Widget? child) {
                return MaterialApp.router(
                  routerConfig: router,
                  builder: EasyLoading.init(),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue to payment'));
        await tester.pump(const Duration(milliseconds: 20));
        await tester.tap(find.byType(AppButton).last);
        await tester.pumpAndSettle();

        expect(slowProvider.calls, 1);
        expect(find.text('View receipt'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets('NoticedRow handles long copy without RenderFlex overflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final TodayCubit todayCubit = TodayCubit();
      todayCubit.changeProps(
        showBehaviourHeadsUp: true,
        headsUpHeadline:
            'Slightly more unsettled evening expected after shorter daytime naps',
        showNoticed: true,
        noticedTitle:
            'Bedtime shifted earlier over the last 3 nights with calm wind down',
      );

      await tester.pumpWidget(
        BlocProvider<TodayCubit>.value(
          value: todayCubit,
          child: ScreenUtilInit(
            designSize: const Size(430, 932),
            builder: (BuildContext context, Widget? child) {
              return const MaterialApp(
                home: Scaffold(
                  body: SingleChildScrollView(child: NoticedRow()),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await todayCubit.close();
    });
  });

  group('Waves 3-5 Regression Fixes', () {
    test(
      'NotificationPreferencesModel decouples carePartnerReminders & routes cancelled mentorship',
      () {
        const NotificationPreferencesModel prefs = NotificationPreferencesModel(
          carePartnerReminders: true,
          checkInReminders: false,
        );
        expect(prefs.isNotificationAllowed(type: 'vaccination_due'), isTrue);
        expect(prefs.isNotificationAllowed(type: 'prepare_for_visit'), isTrue);
        expect(prefs.isNotificationAllowed(type: 'check_in'), isFalse);

        expect(
          NotificationUtil.resolveRouteForPayload(
            'mentorship_booking:cancelled',
          ),
          equals(RoutePaths.parentSuccessGuide),
        );
        expect(
          NotificationUtil.resolveRouteForPayload('mentorship_booking'),
          equals(RoutePaths.sessionConfirmation),
        );
      },
    );

    test(
      'CaregiverPermissionsModel.fromMap uses role defaults for omitted keys',
      () {
        final CaregiverPermissionsModel gp = CaregiverPermissionsModel.fromMap(
          <String, dynamic>{
            'caregiverEmail': 'nana@example.com',
            'role': 'grandparent',
          },
        );
        expect(gp.canViewSleep, isTrue);
        expect(gp.canViewBehaviour, isFalse);
        expect(gp.canViewHealthNotes, isFalse);
        expect(gp.canViewFeeding, isFalse);
      },
    );

    test(
      'CareTimelineCubit.stripClinicPrefix avoids stacked Clinic labels',
      () {
        expect(
          CareTimelineCubit.stripClinicPrefix('Clinic: Clinic: Apollo'),
          equals('Apollo'),
        );
        expect(
          CareTimelineCubit.stripClinicPrefix('Rainbow'),
          equals('Rainbow'),
        );
      },
    );

    test(
      'GuideProfileModel parses availableSlots & MyExpertsCubit filters unavailable guides',
      () {
        final GuideProfileModel g1 = GuideProfileModel.fromMap(
          <String, dynamic>{
            'id': 'g_avail',
            'name': 'Dr. Active',
            'bio': 'Available guide',
            'isAvailable': true,
            'isActive': true,
            'availableSlots': <String>['Tue 10:00 AM', 'Thu 4:00 PM'],
          },
        );
        final GuideProfileModel g2 =
            GuideProfileModel.fromMap(<String, dynamic>{
              'id': 'g_busy',
              'name': 'Dr. Unavailable',
              'bio': 'Busy',
              'isAvailable': false,
              'isActive': true,
            });
        expect(
          g1.availableSlots,
          equals(<String>['Tue 10:00 AM', 'Thu 4:00 PM']),
        );

        final MyExpertsCubit cubit = MyExpertsCubit();
        cubit.changeProps(specialists: <GuideProfileModel>[g1, g2]);
        expect(
          cubit.filteredSpecialists().map((GuideProfileModel g) => g.id),
          equals(<String>['g_avail']),
        );
        cubit.close();
      },
    );

    test(
      'EnrolledJourneyHomeCubit opens Care Pass catalog program cleanly',
      () async {
        final EnrolledJourneyHomeCubit cubit = EnrolledJourneyHomeCubit();
        await cubit.openCatalogProgram(
          programId: ProgramsCatalog.foundationsProgramId,
        );
        expect(cubit.state.catalogProgram, isNotNull);
        expect(
          cubit.state.catalogProgram!.programId,
          equals(ProgramsCatalog.foundationsProgramId),
        );
        expect(cubit.state.canViewPlans, isTrue);
        await cubit.close();
      },
    );

    test(
      'Archived milestones remain hidden in FamilyTimelineCubit and BrainyHomeCubit unless enabled',
      () {
        final FamilyTimelineCubit timelineCubit = FamilyTimelineCubit();
        final List<TimelineEventModel> events = <TimelineEventModel>[
          TimelineEventModel(
            id: '1',
            type: 'sleep_night',
            title: 'Night sleep',
            subtitle: 'Slept 10h',
            timestamp: DateTime(2026, 12, 30),
          ),
          TimelineEventModel(
            id: '2',
            type: 'milestone',
            title: 'First steps',
            subtitle: 'Walked across room',
            timestamp: DateTime(2026, 12, 30),
          ),
        ];
        timelineCubit.changeProps(allEvents: events, filteredEvents: events);
        timelineCubit.setFilter('All');
        expect(timelineCubit.state.filteredEvents.length, equals(1));
        expect(timelineCubit.state.filteredEvents.first.id, equals('1'));

        PilotFeatureFlags.instance.configure(milestones: true);
        timelineCubit.setFilter('All');
        expect(timelineCubit.state.filteredEvents.length, equals(2));
        PilotFeatureFlags.instance.resetToPilotDefaults();
        timelineCubit.close();

        final BrainyHomeCubit brainyCubit = BrainyHomeCubit();
        brainyCubit.setTopic('Milestones');
        expect(brainyCubit.state.selectedTopic, isEmpty);
        brainyCubit.close();
      },
    );

    test(
      'PaymentProviderHub and gateway proof fields wire into MembershipRepo and restorePurchases',
      () async {
        final _GatewayProofProvider fakeGateway = _GatewayProofProvider();
        PaymentProviderHub.instance.setProvider(fakeGateway);
        MembershipRepo.instance.setPaymentProvider(null);
        addTearDown(() {
          PaymentProviderHub.instance.reset();
          MembershipRepo.instance.setPaymentProvider(
            const StubExternalPaymentProvider(),
          );
        });

        final ApiResultStatus<MembershipStateData> res = await MembershipRepo
            .instance
            .completePurchase(kind: CheckoutItemKind.plusSubscription);
        expect(res, isA<Data<MembershipStateData>>());
        expect(fakeGateway.lastRequest?.uid, equals('parent_a'));
        expect(
          fakeGateway.lastRequest?.itemId,
          equals('lovingbrain_plus_monthly'),
        );
        expect(
          MembershipRepo.instance.loadState().lastReceiptId,
          equals('pay_gateway_99'),
        );

        final ApiResultStatus<MembershipStateData> restored =
            await MembershipRepo.instance.restorePurchases();
        expect(restored, isA<Data<MembershipStateData>>());
        expect(
          (restored as Data<MembershipStateData>).data.isPlusActive,
          isTrue,
        );
      },
    );

    testWidgets(
      'MembershipScreen updates reactively when admin enables paid subscriptions and shows Restore purchases',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(430, 932),
            builder: (BuildContext _, Widget? _) => MaterialApp(
              home: BlocProvider<MembershipCubit>(
                create: (BuildContext _) => MembershipCubit(),
                child: const MembershipScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Restore purchases', skipOffstage: false),
          findsNothing,
        );

        PilotFeatureFlags.instance.configure(paidSubscriptions: true);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Restore purchases'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Restore purchases'), findsOneWidget);
        PilotFeatureFlags.instance.resetToPilotDefaults();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    test(
      'MembershipRepo.changes notifies listeners and JourneyCubit loads milestone preview lazily when flag enables',
      () async {
        int notifyCount = 0;
        void onChange() {
          notifyCount += 1;
        }

        MembershipRepo.instance.changes.addListener(onChange);
        addTearDown(() {
          MembershipRepo.instance.changes.removeListener(onChange);
        });

        await MembershipRepo.instance.completePurchase(
          kind: CheckoutItemKind.restTogetherProgram,
        );
        expect(notifyCount, greaterThan(0));

        PilotFeatureFlags.instance.configure(milestones: false);
        final JourneyCubit journeyCubit = JourneyCubit();
        await journeyCubit.loadMilestonePreviewIfNeeded();
        expect(journeyCubit.state.milestonePrompts, isEmpty);

        PilotFeatureFlags.instance.configure(milestones: true);
        await journeyCubit.loadMilestonePreviewIfNeeded();
        expect(journeyCubit.state.milestonePrompts, isNotEmpty);
        await journeyCubit.close();
      },
    );
  });
}

class _GatewayProofProvider implements PaymentProvider {
  PaymentCheckoutRequest? lastRequest;

  @override
  Future<PaymentCheckoutResult> startCheckout(
    PaymentCheckoutRequest request,
  ) async {
    lastRequest = request;
    return const PaymentCheckoutResult(
      succeeded: true,
      paymentStatus: 'paid',
      referenceId: 'pay_gateway_99',
      gateway: 'razorpay',
      orderId: 'ord_test_1',
      paymentId: 'pay_gateway_99',
      signature: 'sig_hmac_abc',
    );
  }
}

class _CountingSlowPaymentProvider implements PaymentProvider {
  int calls = 0;

  @override
  Future<PaymentCheckoutResult> startCheckout(
    PaymentCheckoutRequest request,
  ) async {
    calls += 1;
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return const PaymentCheckoutResult(
      succeeded: true,
      paymentStatus: 'paid',
      referenceId: 'rec_slow_1',
    );
  }
}
