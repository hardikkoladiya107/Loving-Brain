import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/auth/welcome/welcome_screen.dart';
import 'package:loving_brain/ui/base_screen/base_screen.dart';
import 'package:loving_brain/ui/base_screen/bloc/base_cubit.dart';
import 'package:loving_brain/ui/brainy_home/bloc/brainy_home_cubit.dart';
import 'package:loving_brain/ui/care_pass_entry/bloc/care_pass_entry_cubit.dart';
import 'package:loving_brain/ui/care_pass_entry/care_pass_entry_screen.dart';
import 'package:loving_brain/ui/journey/bloc/journey_cubit.dart';
import 'package:loving_brain/ui/onboarding/bloc/onboarding_cubit.dart';
import 'package:loving_brain/ui/onboarding/onboarding_screen.dart';
import 'package:loving_brain/ui/programs/bloc/programs_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/today_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init();
    await CarePartnerRepo.instance.clearPendingPartnerInvite();
    PilotFeatureFlags.instance.resetToPilotDefaults();
  });

  tearDown(() {
    PilotFeatureFlags.instance.resetToPilotDefaults();
  });

  group('Phase A Feature Flags & Multilingual Foundation', () {
    test('PilotFeatureFlags defaults keep core pilot gating clean', () {
      final PilotFeatureFlags flags = PilotFeatureFlags.instance;
      expect(flags.enableProgramsTab, isFalse);
      expect(flags.enableRestTogetherRecommendations, isTrue);
      expect(flags.enableShortPrograms, isFalse);
      expect(flags.enableAskAnExpert, isFalse);
      expect(flags.enablePaidSubscriptions, isFalse);
      expect(flags.showSubscriptionUi, isTrue);
      expect(flags.enableOneOnOneExperts, isFalse);

      flags.configure(programsTab: true);
      expect(flags.enableProgramsTab, isTrue);
      flags.resetToPilotDefaults();
      expect(flags.enableProgramsTab, isFalse);
    });

    test('AppLocale resolves en, ml, hi, and ta options cleanly', () {
      expect(AppLocale.supportedOptions.length, 4);
      expect(AppLocale.optionFor('ml').canonicalName, 'Malayalam');
      expect(AppLocale.optionFor('മലയാളം').code, 'ml');
      expect(AppLocale.optionFor('Hindi').code, 'hi');
      expect(AppLocale.optionFor('ta').nativeLabel, 'தமிழ்');
      expect(AppLocale.isSupported('Malayalam'), isTrue);
      expect(AppLocale.isSupported('French'), isFalse);
    });
  });

  group('WelcomeScreen Language Grid & Clinic Invite Banner', () {
    testWidgets(
      'WelcomeScreen renders 4 languages cleanly and shows clinic invite banner when pending',
      (WidgetTester tester) async {
        await preferences.putString(
          SharedPreference.pendingPartnerClinicName,
          "Dr. Arun's Child Care Clinic",
        );
        await preferences.putString(
          SharedPreference.pendingPartnerClinicLocation,
          'Kochi',
        );

        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(360, 780),
            builder: (_, _) => const MaterialApp(home: WelcomeScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('English'), findsOneWidget);
        expect(find.text('മലയാളം'), findsOneWidget);
        expect(find.text('हिन्दी'), findsOneWidget);
        expect(find.text('தமிழ்'), findsOneWidget);
        expect(
          find.textContaining("Dr. Arun's Child Care Clinic"),
          findsOneWidget,
        );
        expect(find.text('Get Started'), findsOneWidget);
        expect(find.text('I already have an account'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('2-Step Onboarding & Care Pass Routing', () {
    testWidgets(
      'OnboardingScreen completes in 2 steps without mandatory gender and routes straight to Base when uninvited',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _TestOnboardingCubit cubit = _TestOnboardingCubit();
        addTearDown(cubit.close);

        final GoRouter router = GoRouter(
          initialLocation: RoutePaths.onboarding,
          routes: <RouteBase>[
            GoRoute(
              path: RoutePaths.onboarding,
              builder: (_, _) => const OnboardingScreen(),
            ),
            GoRoute(
              path: RoutePaths.base,
              builder: (_, _) => const Scaffold(body: Text('Today Home Route')),
            ),
            GoRoute(
              path: RoutePaths.carePassEntry,
              builder: (_, _) =>
                  const Scaffold(body: Text('Connect Clinic Route')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          BlocProvider<OnboardingCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp.router(
                routerConfig: router,
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('About you'), findsOneWidget);
        expect(find.text('Step 1 of 2'), findsOneWidget);

        await tester.enterText(find.byType(TextField).first, 'Meera');
        await tester.pump();
        await tester.ensureVisible(find.text('Mother'));
        await tester.tap(find.text('Mother'));
        await tester.pump();

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('About your child'), findsOneWidget);
        expect(find.text('Step 2 of 2'), findsOneWidget);
        expect(find.text('Gender (optional)'), findsOneWidget);

        await tester.enterText(find.byType(TextField).last, 'Aarav');
        await tester.pump();
        cubit.updateChildDob(
          formattedDate: '01 / 01 / 2025',
          dob: DateTime(2025, 1, 1),
        );
        await tester.pump();

        // Tap Go to Today without selecting gender.
        await tester.tap(find.text('Go to Today'));
        await tester.pumpAndSettle();

        expect(cubit.state.childGender, isEmpty);
        expect(find.text('Today Home Route'), findsOneWidget);
      },
    );

    testWidgets(
      'OnboardingScreen routes to Connect your clinic when pendingPartnerCode exists',
      (WidgetTester tester) async {
        await preferences.putString(
          SharedPreference.pendingPartnerCode,
          'KOCHI-ARUN150',
        );

        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _TestOnboardingCubit cubit = _TestOnboardingCubit();
        addTearDown(cubit.close);

        String? pushedInitialCode;
        bool? pushedFromOnboarding;

        final GoRouter router = GoRouter(
          initialLocation: RoutePaths.onboarding,
          routes: <RouteBase>[
            GoRoute(
              path: RoutePaths.onboarding,
              builder: (_, _) => const OnboardingScreen(),
            ),
            GoRoute(
              path: RoutePaths.base,
              builder: (_, _) => const Scaffold(body: Text('Today Home Route')),
            ),
            GoRoute(
              path: RoutePaths.carePassEntry,
              builder: (_, GoRouterState state) {
                final Map<String, dynamic> extra =
                    (state.extra as Map<String, dynamic>?) ??
                    <String, dynamic>{};
                pushedInitialCode = extra['initialCode']?.toString();
                pushedFromOnboarding = extra['fromOnboarding'] as bool?;
                return const Scaffold(body: Text('Connect Clinic Route'));
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          BlocProvider<OnboardingCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp.router(
                routerConfig: router,
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'Meera');
        await tester.pump();
        await tester.ensureVisible(find.text('Mother'));
        await tester.tap(find.text('Mother'));
        await tester.pump();
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).last, 'Aarav');
        await tester.pump();
        cubit.updateChildDob(
          formattedDate: '01 / 01 / 2025',
          dob: DateTime(2025, 1, 1),
        );
        await tester.pump();

        await tester.tap(find.text('Go to Today'));
        await tester.pumpAndSettle();

        expect(find.text('Connect Clinic Route'), findsOneWidget);
        expect(pushedInitialCode, 'KOCHI-ARUN150');
        expect(pushedFromOnboarding, isTrue);
      },
    );
  });

  group('CarePassEntryScreen Confirmation Mode', () {
    testWidgets(
      'Displays Connect your clinic card, multi-child selector, privacy guarantee, and Not now decline action',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _StubPreviewCarePassCubit cubit = _StubPreviewCarePassCubit();
        addTearDown(cubit.close);

        final GoRouter router = GoRouter(
          initialLocation: RoutePaths.carePassEntry,
          routes: <RouteBase>[
            GoRoute(
              path: RoutePaths.carePassEntry,
              builder: (_, _) => const CarePassEntryScreen(
                fromOnboarding: true,
                initialCode: 'KOCHI-ARUN150',
              ),
            ),
            GoRoute(
              path: RoutePaths.base,
              builder: (_, _) =>
                  const Scaffold(body: Text('Today Destination')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          BlocProvider<CarePassEntryCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp.router(
                routerConfig: router,
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Connect your clinic'), findsOneWidget);
        expect(find.text("Dr. Arun's Child Care Clinic"), findsOneWidget);
        expect(find.text('Child: Aarav'), findsOneWidget);
        expect(find.text('Maya'), findsOneWidget);
        expect(find.text('You control what is shared'), findsOneWidget);
        expect(find.text('Activate Care Pass'), findsOneWidget);
        expect(find.text('Not now'), findsOneWidget);

        await tester.tap(find.text('Maya'));
        await tester.pump();
        expect(find.text('Child: Maya'), findsOneWidget);

        await tester.tap(find.text('Not now'));
        await tester.pumpAndSettle();

        expect(find.text('Today Destination'), findsOneWidget);
        expect(cubit.declined, isTrue);
      },
    );
  });

  group('BaseScreen Feature-Flagged Navigation & TodayScreen Redesign', () {
    testWidgets(
      'BaseScreen shows 3 tabs under pilot flags and 4 tabs when enableProgramsTab is true',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        Widget buildShell({
          required Key shellKey,
          required _StubBaseCubit baseCubit,
          required _StubTodayCubit todayCubit,
          required _StubBrainyHomeCubit brainyCubit,
          required _StubJourneyCubit journeyCubit,
          required _StubProgramsCubit programsCubit,
        }) {
          return MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<BaseCubit>.value(value: baseCubit),
              BlocProvider<TodayCubit>.value(value: todayCubit),
              BlocProvider<BrainyHomeCubit>.value(value: brainyCubit),
              BlocProvider<JourneyCubit>.value(value: journeyCubit),
              BlocProvider<ProgramsCubit>.value(value: programsCubit),
            ],
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(home: BaseScreen(key: shellKey)),
            ),
          );
        }

        final _StubBaseCubit baseCubit1 = _StubBaseCubit();
        final _StubTodayCubit todayCubit1 = _StubTodayCubit()
          ..changeProps(activeChildId: 'c1', childName: 'Aarav');
        final _StubBrainyHomeCubit brainy1 = _StubBrainyHomeCubit();
        final _StubJourneyCubit journey1 = _StubJourneyCubit();
        final _StubProgramsCubit programs1 = _StubProgramsCubit();
        addTearDown(() async {
          await baseCubit1.close();
          await todayCubit1.close();
          await brainy1.close();
          await journey1.close();
          await programs1.close();
        });

        await tester.pumpWidget(
          buildShell(
            shellKey: const ValueKey<String>('shell_pilot'),
            baseCubit: baseCubit1,
            todayCubit: todayCubit1,
            brainyCubit: brainy1,
            journeyCubit: journey1,
            programsCubit: programs1,
          ),
        );
        await tester.pump();

        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Brainy AI'), findsOneWidget);
        expect(find.text('Programs'), findsNothing);
        expect(find.text('Journey'), findsOneWidget);

        // Enable Priority 2 Programs tab via flag override.
        PilotFeatureFlags.instance.configure(programsTab: true);
        final _StubBaseCubit baseCubit2 = _StubBaseCubit();
        final _StubTodayCubit todayCubit2 = _StubTodayCubit()
          ..changeProps(activeChildId: 'c1', childName: 'Aarav');
        final _StubBrainyHomeCubit brainy2 = _StubBrainyHomeCubit();
        final _StubJourneyCubit journey2 = _StubJourneyCubit();
        final _StubProgramsCubit programs2 = _StubProgramsCubit();
        addTearDown(() async {
          await baseCubit2.close();
          await todayCubit2.close();
          await brainy2.close();
          await journey2.close();
          await programs2.close();
        });

        await tester.pumpWidget(
          buildShell(
            shellKey: const ValueKey<String>('shell_programs'),
            baseCubit: baseCubit2,
            todayCubit: todayCubit2,
            brainyCubit: brainy2,
            journeyCubit: journey2,
            programsCubit: programs2,
          ),
        );
        await tester.pump();

        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Brainy AI'), findsOneWidget);
        expect(find.text('Programs'), findsOneWidget);
        expect(find.text('Journey'), findsOneWidget);
      },
    );

    testWidgets(
      'TodayScreen empty sleep state renders 5 quick updates, lavender sleep card, standalone Vaccination, and hides flagged Rest Together card',
      (WidgetTester tester) async {
        PilotFeatureFlags.instance.configure(
          restTogetherRecommendations: false,
        );

        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _StubTodayCubit todayCubit = _StubTodayCubit();
        todayCubit.changeProps(
          activeChildId: 'c1',
          childName: 'Aarav',
          parentName: 'Meera',
          hasSleepLogs: false,
          showSupportOffer: true,
          supportInconsistentDays: 4,
          carePartnerSnapshot: const CarePartnerSnapshot(
            carePass: CarePassModel(
              familyId: 'u1',
              passType: CarePassType.directFree,
              status: CarePassStatus.directFree,
            ),
          ),
        );
        addTearDown(todayCubit.close);

        final GoRouter router = GoRouter(
          initialLocation: RoutePaths.base,
          routes: <RouteBase>[
            GoRoute(
              path: RoutePaths.base,
              builder: (BuildContext context, GoRouterState state) =>
                  const TodayScreen(),
            ),
            GoRoute(
              path: RoutePaths.feeding,
              builder: (BuildContext context, GoRouterState state) =>
                  const Scaffold(body: Text('feeding-screen-route')),
            ),
          ],
        );

        await tester.pumpWidget(
          BlocProvider<TodayCubit>.value(
            value: todayCubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp.router(
                routerConfig: router,
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text("Let’s learn your child’s sleep"), findsOneWidget);
        expect(find.text('Add sleep update'), findsOneWidget);
        expect(find.text('Quick updates'), findsOneWidget);
        expect(find.text('Sleep'), findsOneWidget);
        expect(find.text('Feeding'), findsOneWidget);
        expect(find.text('Mood'), findsOneWidget);
        expect(find.text('Behaviour'), findsOneWidget);
        expect(find.text('Health'), findsOneWidget);
        expect(find.text('Vaccination'), findsOneWidget);
        expect(find.text('Still learning your child'), findsNothing);
        expect(find.text('Book OPD'), findsNothing);
        expect(find.text('Rest Together'), findsNothing);

        // Phase B: tapping Feeding navigates directly to the Feeding hub.
        await tester.tap(find.text('Feeding'));
        await tester.pumpAndSettle();
        expect(find.text('feeding-screen-route'), findsOneWidget);
      },
    );

    testWidgets(
      'TodayScreen shows Rest Together recommendation when feature flag is enabled',
      (WidgetTester tester) async {
        PilotFeatureFlags.instance.configure(restTogetherRecommendations: true);

        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _StubTodayCubit todayCubit = _StubTodayCubit();
        todayCubit.changeProps(
          activeChildId: 'c1',
          childName: 'Aarav',
          parentName: 'Meera',
          hasSleepLogs: true,
          sleepForecastStart: '7:45 PM',
          sleepForecastEnd: '8:15 PM',
          bedtimeEstimate: '8:00 PM',
          confidenceLevel: 'moderate',
          confidenceDots: 2,
          showSupportOffer: true,
          supportInconsistentDays: 4,
          carePartnerSnapshot: CarePartnerSnapshot(
            carePass: CarePassModel(
              familyId: 'u1',
              clinicPartnerId: 'clinic_1',
              passType: CarePassType.clinicSponsored,
              expiresAt: DateTime.now().add(const Duration(days: 60)),
              status: CarePassStatus.active,
            ),
            clinicPartner: const ClinicPartnerModel(
              clinicPartnerId: 'clinic_1',
              name: "Dr. Arun's Child Care Clinic",
              location: 'Kochi',
            ),
          ),
        );
        addTearDown(todayCubit.close);

        await tester.pumpWidget(
          BlocProvider<TodayCubit>.value(
            value: todayCubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                home: const TodayScreen(),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text("Dr. Arun's Child Care Clinic"), findsOneWidget);
        expect(find.text('Care Pass active'), findsOneWidget);
        expect(find.text('Book OPD'), findsOneWidget);
        expect(find.text('Pre-OPD Summary'), findsOneWidget);
        expect(find.text('View sleep plan'), findsOneWidget);
        expect(find.text('Rest Together'), findsOneWidget);
        expect(find.text('Explore program'), findsOneWidget);
      },
    );
  });
}

class _TestOnboardingCubit extends OnboardingCubit {
  @override
  void init({
    bool addAnotherChild = false,
    bool editConcerns = false,
    bool skipChildSetup = false,
  }) {
    changeProps(
      currentPage: addAnotherChild ? 1 : 0,
      totalPages: addAnotherChild ? 1 : 2,
    );
  }

  @override
  Future<void> completeOnboarding({bool skipChildProfile = false}) async {
    changeProps(completeStatus: const ApiResultStatus<bool>.data(data: true));
  }
}

class _StubPreviewCarePassCubit extends CarePassEntryCubit {
  bool declined = false;

  @override
  Future<void> init({
    bool fromOnboarding = false,
    String initialCode = '',
  }) async {
    changeProps(
      fromOnboarding: fromOnboarding,
      codeInput: initialCode,
      previewClinic: const ClinicPartnerModel(
        clinicPartnerId: 'clinic_kochi_arun',
        name: "Dr. Arun's Child Care Clinic",
        location: 'Panampilly Nagar, Kochi',
      ),
      previewExpiresAt: DateTime(2027, 6, 18),
      selectedChildId: 'c1',
      selectedChildName: 'Aarav',
      children: <ChildModel>[
        ChildModel(childName: 'Aarav'),
        ChildModel(childName: 'Maya'),
      ],
    );
  }

  @override
  void selectChild(ChildModel child) {
    final String name = child.childName ?? '';
    changeProps(
      selectedChildId: name == 'Maya' ? 'c2' : 'c1',
      selectedChildName: name,
    );
  }

  @override
  Future<void> declinePendingInvite() async {
    declined = true;
    changeProps(clearPreview: true, codeInput: '');
  }
}

class _StubBaseCubit extends BaseCubit {
  @override
  void init() {}
}

class _StubTodayCubit extends TodayCubit {
  @override
  Future<void> init() async {}

  @override
  Future<void> refreshCarePartnerSnapshot({
    String? childId,
    bool syncCareSchedule = true,
  }) async {}
}

class _StubBrainyHomeCubit extends BrainyHomeCubit {
  @override
  Future<void> init() async {}
}

class _StubJourneyCubit extends JourneyCubit {
  @override
  void init() {}
}

class _StubProgramsCubit extends ProgramsCubit {
  @override
  Future<void> init({String initialProgramId = ''}) async {}
}
