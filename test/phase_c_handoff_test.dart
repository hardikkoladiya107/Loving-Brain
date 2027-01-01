import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/core/payment_provider.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/caregiver_permissions_model.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/milestone_model.dart';
import 'package:loving_brain/model/quick_note_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/ask_expert_repo.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/milestone_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/ask_expert/ask_expert_screen.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_cubit.dart';
import 'package:loving_brain/ui/ask_expert/expert_answer_detail_screen.dart';
import 'package:loving_brain/ui/family_menu/bloc/family_home_cubit.dart';
import 'package:loving_brain/ui/family_menu/bloc/family_menu_cubit.dart';
import 'package:loving_brain/ui/family_menu/family_home_screen.dart';
import 'package:loving_brain/ui/family_menu/family_menu_screen.dart';
import 'package:loving_brain/ui/invite_caregiver/bloc/invite_caregiver_cubit.dart';
import 'package:loving_brain/ui/invite_caregiver/invite_caregiver_screen.dart';
import 'package:loving_brain/ui/journey/bloc/journey_cubit.dart';
import 'package:loving_brain/ui/journey/bloc/little_milestones_cubit.dart';
import 'package:loving_brain/ui/journey/journey_screen.dart';
import 'package:loving_brain/ui/journey/little_milestones_screen.dart';
import 'package:loving_brain/ui/membership/bloc/membership_cubit.dart';
import 'package:loving_brain/ui/membership/checkout_screen.dart';
import 'package:loving_brain/ui/membership/membership_screen.dart';
import 'package:loving_brain/ui/membership/payment_success_screen.dart';
import 'package:loving_brain/ui/programs/bloc/programs_cubit.dart';
import 'package:loving_brain/ui/programs/bloc/rest_together_cubit.dart';
import 'package:loving_brain/ui/programs/bloc/short_program_cubit.dart';
import 'package:loving_brain/ui/programs/programs_screen.dart';
import 'package:loving_brain/ui/programs/rest_together_screen.dart';
import 'package:loving_brain/ui/programs/short_program_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init(forceRefresh: true);
    CarePartnerRepo.instance.clearCache();
    PilotFeatureFlags.instance.resetToPilotDefaults();
    MembershipRepo.instance.setPaymentProvider(
      const StubExternalPaymentProvider(),
    );
    await preferences.saveUserModel(
      UserModel(
        uid: 'parent_1',
        email: 'parent@example.com',
        parentName: 'Meera',
        relationshipToChild: 'Mother',
      ),
    );
    await preferences.saveChildModel(
      ChildModel(
        childName: 'Aarav',
        primaryParentUid: 'parent_1',
        parentReferenceIds: <String>['parent_1', 'cg_1'],
        childDob: DateTime.now().subtract(const Duration(days: 365)),
      ),
    );
  });

  tearDown(() {
    EasyLoading.dismiss();
    PilotFeatureFlags.instance.resetToPilotDefaults();
    MembershipRepo.instance.setPaymentProvider(
      const StubExternalPaymentProvider(),
    );
  });

  Widget buildApp(Widget home, {MembershipCubit? membershipCubit}) {
    final GoRouter router = GoRouter(
      initialLocation: '/',
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (BuildContext context, GoRouterState state) => home,
        ),
        GoRoute(
          path: RoutePaths.safetyConcern,
          builder: (BuildContext context, GoRouterState state) =>
              const Scaffold(body: Center(child: Text('Safety Concern Route'))),
        ),
        GoRoute(
          path: RoutePaths.restTogether,
          builder: (BuildContext context, GoRouterState state) =>
              const RestTogetherScreen(),
        ),
        GoRoute(
          path: RoutePaths.subscriptionCheckout,
          builder: (BuildContext context, GoRouterState state) =>
              CheckoutScreen(
                itemKind: state.extra is CheckoutItemKind
                    ? state.extra as CheckoutItemKind
                    : CheckoutItemKind.plusSubscription,
              ),
        ),
        GoRoute(
          path: RoutePaths.paymentSuccess,
          builder: (BuildContext context, GoRouterState state) =>
              PaymentSuccessScreen(
                itemKind: state.extra is CheckoutItemKind
                    ? state.extra as CheckoutItemKind
                    : CheckoutItemKind.plusSubscription,
              ),
        ),
        GoRoute(
          path: RoutePaths.base,
          builder: (BuildContext context, GoRouterState state) =>
              const Scaffold(body: Center(child: Text('Today Root'))),
        ),
        GoRoute(
          path: RoutePaths.membership,
          builder: (BuildContext context, GoRouterState state) =>
              const MembershipScreen(),
        ),
        GoRoute(
          path: RoutePaths.askExpertDetail,
          builder: (BuildContext context, GoRouterState state) =>
              ExpertAnswerDetailScreen(
                answer: state.extra is ExpertAnswerItem
                    ? state.extra as ExpertAnswerItem
                    : null,
              ),
        ),
      ],
    );

    return MultiBlocProvider(
      providers: <BlocProvider<StateStreamableSource<Object?>>>[
        BlocProvider<LittleMilestonesCubit>(
          create: (BuildContext context) => LittleMilestonesCubit(),
        ),
        BlocProvider<JourneyCubit>(
          create: (BuildContext context) => JourneyCubit(),
        ),
        BlocProvider<FamilyHomeCubit>(
          create: (BuildContext context) => FamilyHomeCubit(),
        ),
        BlocProvider<FamilyMenuCubit>(
          create: (BuildContext context) => FamilyMenuCubit(),
        ),
        BlocProvider<InviteCaregiverCubit>(
          create: (BuildContext context) => InviteCaregiverCubit(),
        ),
        BlocProvider<ProgramsCubit>(
          create: (BuildContext context) => ProgramsCubit(),
        ),
        BlocProvider<RestTogetherCubit>(
          create: (BuildContext context) => RestTogetherCubit(),
        ),
        BlocProvider<ShortProgramCubit>(
          create: (BuildContext context) => ShortProgramCubit(),
        ),
        BlocProvider<AskExpertCubit>(
          create: (BuildContext context) => AskExpertCubit(),
        ),
        if (membershipCubit != null)
          BlocProvider<MembershipCubit>.value(value: membershipCubit)
        else
          BlocProvider<MembershipCubit>(
            create: (BuildContext context) => MembershipCubit(),
          ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(430, 932),
        minTextAdapt: true,
        builder: (BuildContext context, Widget? child) {
          return MaterialApp.router(
            routerConfig: router,
            builder: EasyLoading.init(),
          );
        },
      ),
    );
  }

  group('Phase C Little Milestones & Journey', () {
    test(
      'Milestones start Not answered even for 12-month child and only change on explicit parent input',
      () async {
        final LittleMilestonesCubit cubit = LittleMilestonesCubit();
        await cubit.init();
        expect(cubit.state.prompts, isNotEmpty);
        expect(
          cubit.state.observations.values.every(
            (MilestoneObservationModel obs) =>
                obs.status == MilestoneObservationStatus.notAnswered,
          ),
          isTrue,
        );

        final String firstKey = cubit.state.prompts.first.key;
        await cubit.recordObservation(
          milestoneKey: firstKey,
          status: MilestoneObservationStatus.noticed,
        );

        expect(
          cubit.state.observations[firstKey]?.status,
          MilestoneObservationStatus.noticed,
        );
        final Map<String, MilestoneObservationModel> reloaded =
            await MilestoneRepo.instance.fetchObservations(
              childId: 'local_child',
            );
        expect(reloaded[firstKey]?.status, MilestoneObservationStatus.noticed);
        await cubit.close();
      },
    );

    testWidgets(
      'JourneyScreen hides archived Little Milestones & 1:1 My Experts by default and shows Milestones when enabled',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildApp(const JourneyScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Little Milestones'), findsNothing);
        expect(find.text('Sleep & behaviour patterns'), findsOneWidget);
        expect(find.text('Saved guidance'), findsOneWidget);
        expect(find.text('Family'), findsOneWidget);
        expect(find.text('Consistency recognition'), findsOneWidget);
        expect(find.text('1:1 Specialist'), findsNothing);

        PilotFeatureFlags.instance.configure(milestones: true);
        await tester.pumpAndSettle();
        expect(find.text('Little Milestones'), findsOneWidget);
        PilotFeatureFlags.instance.resetToPilotDefaults();

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'LittleMilestonesScreen filters by domain and opens observation sheet',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildApp(const LittleMilestonesScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Little Milestones'), findsOneWidget);
        expect(find.text('Not answered'), findsWidgets);

        await tester.tap(find.text('Communication'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Not answered').first);
        await tester.pumpAndSettle();

        expect(find.text('Yes, I’ve noticed this!'), findsOneWidget);
        expect(find.text('Not yet'), findsOneWidget);
        expect(find.text('I’m not sure'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  });

  group('Phase C Family, Privacy & Invite Controls', () {
    test(
      'Shared family notes strictly exclude private parent QuickNotes and caregiver permission gates feeding & family notes',
      () async {
        final QuickNoteModel privateNote = QuickNoteModel(
          note: 'Private overwhelmed midnight feeling',
          timestamp: DateTime.now(),
        );
        final QuickNoteModel sharedNote = QuickNoteModel(
          note: 'Aarav slept smoothly after warm milk',
          timestamp: DateTime.now(),
          authorName: 'Meera',
          isSharedFamilyNote: true,
        );

        final List<QuickNoteModel> filtered = <QuickNoteModel>[
          privateNote,
          sharedNote,
        ].where((QuickNoteModel n) => n.isSharedFamilyNote).toList();
        expect(filtered.length, 1);
        expect(filtered.first.note, 'Aarav slept smoothly after warm milk');

        // Secondary caregiver logged in with feeding & family notes denied
        await preferences.saveUserModel(
          UserModel(
            uid: 'cg_1',
            email: 'grandma@example.com',
            parentName: 'Grandma',
            relationshipToChild: 'Grandparent',
          ),
        );
        await preferences.saveCaregiverPermissions(
          const CaregiverPermissionsModel(
            caregiverEmail: 'grandma@example.com',
            name: 'Grandma',
            canViewFeeding: false,
            canViewFamilyNotes: false,
          ).toMap(),
        );

        expect(TodayLogRepo.instance.canCurrentCaregiverViewFeeding(), isFalse);
        expect(
          TodayLogRepo.instance.canCurrentCaregiverViewFamilyNotes(),
          isFalse,
        );
        final ApiResultStatus<List<QuickNoteModel>> gatedRes =
            await TodayLogRepo.instance.getSharedFamilyNotes('child_1');
        expect(gatedRes, isA<Data<List<QuickNoteModel>>>());
        expect((gatedRes as Data<List<QuickNoteModel>>).data, isEmpty);
      },
    );

    testWidgets(
      'FamilyHomeScreen, FamilyMenuScreen, and InviteCaregiverScreen render Phase C controls cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildApp(const FamilyHomeScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Shared child updates'), findsOneWidget);
        expect(find.text('Note for the family'), findsOneWidget);
        expect(find.text('Child essentials'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        await tester.pumpWidget(buildApp(const FamilyMenuScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Manage family'), findsOneWidget);
        expect(find.text('You control what is shared'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        await tester.pumpWidget(
          buildApp(const InviteCaregiverScreen(mode: InviteCaregiverMode.code)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Parenting is a team sport'), findsOneWidget);
        expect(find.text('What can they access?'), findsOneWidget);
        expect(find.text('Phone number or email'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        await tester.pumpWidget(
          buildApp(
            const InviteCaregiverScreen(mode: InviteCaregiverMode.direct),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Phone number or email'), findsOneWidget);
        expect(find.text('What can they access?'), findsOneWidget);
        expect(find.text('Parenting is a team sport'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  });

  group('Phase C Programs, Rest Together & Short Programs', () {
    testWidgets(
      'ProgramsScreen renders Rest Together ₹5499, Ask an Expert, and 4 editorial Short programs when Priority 2 flags enabled',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        PilotFeatureFlags.instance.configure(
          programsTab: true,
          restTogetherRecommendations: true,
          shortPrograms: true,
          askAnExpert: true,
          paidSubscriptions: true,
        );

        await tester.pumpWidget(buildApp(const ProgramsScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Programs'), findsOneWidget);
        expect(find.text('My learning'), findsOneWidget);
        expect(find.text('Sample portraits · review pending'), findsOneWidget);
        expect(find.text('Rest Together'), findsOneWidget);
        expect(find.text('₹5499'), findsOneWidget);
        expect(find.text('Ask an Expert'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('Thyroid Health'), 300);
        expect(find.text('Thyroid Health'), findsOneWidget);
        expect(find.text('Better Sleep for Parents'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Manage Everyday Stress'),
          300,
        );
        expect(find.text('Manage Everyday Stress'), findsOneWidget);
        expect(find.text('Feeding & Nutrition'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'ProgramsScreen clearly marks unready Priority 2 sections as Coming soon under Core Pilot defaults',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        PilotFeatureFlags.instance.configure(
          restTogetherRecommendations: false,
        );

        await tester.pumpWidget(buildApp(const ProgramsScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Programs'), findsOneWidget);
        expect(find.text('Rest Together'), findsNothing);
        expect(find.text('Ask an Expert'), findsOneWidget);
        expect(find.text('Explore Q&A'), findsNothing);
        expect(find.text('Coming soon'), findsWidgets);
        await tester.scrollUntilVisible(find.text('Thyroid Health'), 300);
        expect(find.text('Thyroid Health'), findsOneWidget);
        expect(find.text('View all'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'RestTogetherScreen shows Schedule to be confirmed overview then My program checklist after purchase',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        PilotFeatureFlags.instance.configure(paidSubscriptions: true);

        await tester.pumpWidget(buildApp(const RestTogetherScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Rest Together'), findsOneWidget);
        expect(find.text('Schedule to be confirmed'), findsWidgets);
        expect(find.text('Join program · ₹5499'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        await MembershipRepo.instance.completePurchase(
          kind: CheckoutItemKind.restTogetherProgram,
        );
        await tester.pumpWidget(buildApp(const RestTogetherScreen()));
        await tester.pumpAndSettle();

        expect(find.textContaining('Day 1 of 21'), findsOneWidget);
        expect(find.textContaining('0 of 9 steps completed'), findsOneWidget);
        expect(find.text('My plan'), findsOneWidget);
        expect(find.text('Sessions'), findsOneWidget);
        expect(find.text('Mentor Q&A'), findsOneWidget);

        await tester.tap(
          find.text('Understanding overtiredness (Video · 6 min)'),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Day 1 of 21'), findsOneWidget);
        expect(find.textContaining('1 of 9 steps completed'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'ShortProgramDetailScreen shows pending review disclosure and persists completed lessons',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildApp(const ShortProgramDetailScreen(programId: 'thyroid_health')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Thyroid Health'), findsOneWidget);
        expect(find.text('Clinical review details · pending'), findsOneWidget);
        expect(find.text('Preview a lesson'), findsOneWidget);

        await tester.ensureVisible(find.text('Start program'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Start program'));
        await tester.pumpAndSettle();
        expect(find.text('Continue lesson'), findsOneWidget);

        await tester.ensureVisible(find.text('Continue lesson'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue lesson'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mark lesson complete'));
        await tester.pumpAndSettle();

        expect(find.textContaining('1 of 4 lessons completed'), findsOneWidget);
        expect(
          MembershipRepo.instance.loadCompletedLessons('thyroid_health'),
          contains('th_1'),
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  });

  group('Phase C Ask an Expert & Multilingual Safety Filter', () {
    test(
      'AskExpertSafetyFilter catches red flags in English, Malayalam, Hindi, Tamil and strips contact info',
      () {
        expect(
          AskExpertSafetyFilter.evaluate(
            'Baby has trouble breathing',
          ).isUrgentRedFlag,
          isTrue,
        );
        expect(
          AskExpertSafetyFilter.evaluate(
            'കുഞ്ഞിന് ശ്വാസതടസ്സം ഉണ്ട്',
          ).isUrgentRedFlag,
          isTrue,
        );
        expect(
          AskExpertSafetyFilter.evaluate(
            'बच्चे को सांस लेने में दिक्कत है',
          ).isUrgentRedFlag,
          isTrue,
        );
        expect(
          AskExpertSafetyFilter.evaluate(
            'குழந்தைக்கு மூச்சு திணறல்',
          ).isUrgentRedFlag,
          isTrue,
        );
        expect(
          AskExpertSafetyFilter.evaluate(
            'Call me at +91 9876543210',
          ).hasContactDetails,
          isTrue,
        );
        expect(
          AskExpertSafetyFilter.evaluate(
            'Email test@example.com for sleep',
          ).hasContactDetails,
          isTrue,
        );
        expect(
          AskExpertSafetyFilter.evaluate(
            'Why does my toddler resist naps after 2pm?',
          ).blocksQueue,
          isFalse,
        );
      },
    );

    test(
      'AskExpertRepo blocks urgent symptom submission cleanly and queues valid question privately',
      () async {
        final ApiResultStatus<ExpertQuestionItem> blocked = await AskExpertRepo
            .instance
            .submitQuestion(
              topicLabel: 'Sleep & routines',
              questionText: 'My baby has trouble breathing tonight',
            );
        expect(blocked, isA<Error<ExpertQuestionItem>>());
        expect(AskExpertRepo.instance.loadQuestions(), isEmpty);

        final ApiResultStatus<ExpertQuestionItem> allowed = await AskExpertRepo
            .instance
            .submitQuestion(
              topicLabel: 'Sleep & routines',
              questionText: 'How can I ease overtired bedtime battles cleanly?',
            );
        expect(allowed, isA<Data<ExpertQuestionItem>>());
        expect(AskExpertRepo.instance.loadQuestions().length, 1);
        expect(
          AskExpertRepo.instance.loadQuestions().first.allowAnonymisedLibrary,
          isFalse,
        );
        expect(AskExpertRepo.instance.remainingMonthlyAllowance(), 1);
      },
    );

    testWidgets(
      'AskExpertScreen and AskQuestionSheet block red flags live with Seek urgent medical help banner',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildApp(const AskExpertScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Ask an Expert'), findsOneWidget);
        expect(
          find.text('Why does my toddler resist bedtime?'),
          findsOneWidget,
        );

        await tester.tap(find.text('Ask a question'));
        await tester.pumpAndSettle();

        expect(find.byType(CheckboxListTile), findsNothing);
        expect(find.byType(Checkbox), findsNothing);
        expect(find.text('Include child age context'), findsOneWidget);
        await tester.tap(find.text('Include child age context'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField).last,
          'Child turning blue around lips',
        );
        await tester.pumpAndSettle();

        expect(find.text('Seek urgent medical help'), findsOneWidget);
        expect(find.text('Open urgent help options'), findsOneWidget);

        await tester.tap(find.text('Send private question'));
        await tester.pumpAndSettle();
        expect(AskExpertRepo.instance.loadQuestions(), isEmpty);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'ExpertAnswerDetailScreen renders structured clinical sections and toggles helpful vote',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildApp(
            ExpertAnswerDetailScreen(
              answer: ProgramsAndExpertContent.reviewedLibraryAnswers.first,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Understanding the concern'), findsOneWidget);
        expect(find.text('What you can try'), findsOneWidget);
        expect(find.text('When to seek professional care'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('Yes'), 250);
        expect(find.textContaining('24 helpful'), findsOneWidget);

        await tester.tap(find.text('Yes'));
        await tester.pumpAndSettle();
        expect(find.textContaining('25 helpful'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  });

  group('Phase C Membership, Checkout & Payment Success', () {
    testWidgets(
      'MembershipScreen respects Clinic Care Pass benefits without forcing LovingBrain Plus',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final MembershipCubit cubit = MembershipCubit();
        cubit.changeProps(
          carePartnerSnapshot: const CarePartnerSnapshot(
            carePass: CarePassModel(
              familyId: 'fam_1',
              clinicPartnerId: 'clinic_1',
              passType: CarePassType.clinicSponsored,
              clinicSponsorName: 'Sunshine Kids Clinic',
              status: CarePassStatus.active,
            ),
          ),
        );

        await tester.pumpWidget(
          buildApp(const MembershipScreen(), membershipCubit: cubit),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Included with Sunshine Kids Clinic Care Pass'),
          findsOneWidget,
        );
        expect(find.textContaining('₹499 / month'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await cubit.close();
      },
    );

    test(
      'Failed checkout leaves membership unchanged and allows clean retry',
      () async {
        MembershipRepo.instance.setPaymentProvider(_FailingPaymentProvider());
        final ApiResultStatus<MembershipStateData> fail = await MembershipRepo
            .instance
            .completePurchase(kind: CheckoutItemKind.restTogetherProgram);
        expect(fail, isA<Error<MembershipStateData>>());
        expect(
          MembershipRepo.instance.loadState().restTogetherEnrolled,
          isFalse,
        );

        MembershipRepo.instance.setPaymentProvider(
          const StubExternalPaymentProvider(),
        );
        final ApiResultStatus<MembershipStateData> ok = await MembershipRepo
            .instance
            .completePurchase(kind: CheckoutItemKind.restTogetherProgram);
        expect(ok, isA<Data<MembershipStateData>>());
        expect(
          MembershipRepo.instance.loadState().restTogetherEnrolled,
          isTrue,
        );
      },
    );

    testWidgets(
      'Rest Together checkout shows No recurring charge and Success shows Go to program',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildApp(
            const CheckoutScreen(
              itemKind: CheckoutItemKind.restTogetherProgram,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Review your purchase'), findsOneWidget);
        expect(find.text('Rest Together'), findsOneWidget);
        expect(find.text('₹5499'), findsOneWidget);
        expect(find.textContaining('No recurring charge'), findsOneWidget);

        await tester.tap(find.text('Continue to payment'));
        await tester.pumpAndSettle();

        expect(find.text('Payment successful'), findsOneWidget);
        expect(
          find.text('One-time purchase · No monthly renewal'),
          findsOneWidget,
        );
        expect(find.text('Go to program'), findsOneWidget);
        expect(find.textContaining('Next renewal'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'LovingBrain Plus success shows Next renewal and MembershipScreen allows cancelling renewal',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await MembershipRepo.instance.completePurchase(
          kind: CheckoutItemKind.plusSubscription,
        );

        await tester.pumpWidget(
          buildApp(
            const PaymentSuccessScreen(
              itemKind: CheckoutItemKind.plusSubscription,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Next renewal'), findsOneWidget);
        expect(find.text('Manage subscription'), findsOneWidget);

        await tester.tap(find.text('Manage subscription'));
        await tester.pumpAndSettle();

        expect(find.text('Cancel future renewal'), findsOneWidget);
        await tester.tap(find.text('Cancel future renewal'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel renewal'));
        await tester.pumpAndSettle();

        expect(
          MembershipRepo.instance.loadState().willCancelAtPeriodEnd,
          isTrue,
        );
        expect(MembershipRepo.instance.loadState().isPlusActive, isTrue);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  });
}

class _FailingPaymentProvider implements PaymentProvider {
  @override
  Future<PaymentCheckoutResult> startCheckout(
    PaymentCheckoutRequest request,
  ) async {
    return const PaymentCheckoutResult(
      succeeded: false,
      paymentStatus: 'cancelled',
      message: 'Payment cancelled by user.',
    );
  }
}
