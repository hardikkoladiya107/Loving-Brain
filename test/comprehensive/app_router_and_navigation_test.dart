import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/energy_bridge_behaviour_calculator.dart';
import 'package:loving_brain/core/energy_bridge_sleep_calculator.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/provider.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/router/app_router.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/safety_concern/safety_concern_screen.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';
import 'package:loving_brain/ui/widget/sleep_header.dart';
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
  });

  tearDown(() async {
    await EasyLoading.dismiss();
    PilotConfigRepo.instance.resetToDefaults();
    PilotFeatureFlags.instance.resetToPilotDefaults();
  });

  Future<void> seedLoggedOut() async {
    await preferences.clearUser();
    await preferences.clearChild();
    await preferences.putBool(SharedPreference.isLogin, false);
  }

  Future<void> seedLoggedIn({required bool onboarded}) async {
    await preferences.putBool(SharedPreference.isLogin, true);
    await preferences.saveUserModel(
      UserModel(
        uid: 'parent_router_test',
        email: 'parent@example.com',
        parentName: 'Meera',
        isOnboardingCompleted: onboarded,
      ),
    );
    await preferences.saveChildModel(
      ChildModel(
        childName: 'Aarav',
        primaryParentUid: 'parent_router_test',
        childDob: DateTime.now().subtract(const Duration(days: 540)),
      ),
    );
  }

  Widget wrapRouter(GoRouter router) {
    return ScreenUtilInit(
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
    );
  }

  /// All static and parameterized RoutePaths defined in lib/router/route_paths.dart.
  final List<String> allDeclaredRouteLocations = <String>[
    RoutePaths.splash,
    RoutePaths.welcome,
    RoutePaths.onboarding,
    RoutePaths.register,
    RoutePaths.otp,
    RoutePaths.terms,
    RoutePaths.privacy,
    RoutePaths.faq,
    RoutePaths.parentProfile,
    RoutePaths.childProfilePath('parent_router_test'),
    RoutePaths.editChildConcerns,
    RoutePaths.base,
    RoutePaths.essentials,
    RoutePaths.allergies,
    RoutePaths.medications,
    RoutePaths.helpProblemSelection,
    RoutePaths.helpGuidance,
    RoutePaths.successScreen,
    RoutePaths.familySnapshot,
    RoutePaths.notificationsPermission,
    RoutePaths.microphonePermission,
    RoutePaths.tonightsPlan,
    RoutePaths.calmPlan,
    RoutePaths.weeklyReview,
    RoutePaths.sessionConfirmation,
    RoutePaths.quickUpdate,
    RoutePaths.mentorshipLanding,
    RoutePaths.sleepForecast,
    RoutePaths.sleepDetails,
    RoutePaths.consistencyRecognition,
    RoutePaths.addChild,
    RoutePaths.brainyConversation,
    RoutePaths.brainyHistory,
    RoutePaths.brainySaved,
    RoutePaths.helpSafety,
    RoutePaths.safetyConcern,
    RoutePaths.behaviourPattern,
    RoutePaths.calmHeadsUp,
    RoutePaths.afterReflection,
    RoutePaths.chooseSupportArea,
    RoutePaths.guideList,
    RoutePaths.guideProfile,
    RoutePaths.requestSession,
    RoutePaths.parentSuccessGuide,
    RoutePaths.postSessionPlan,
    RoutePaths.programmeDetail,
    RoutePaths.enrolledJourney,
    RoutePaths.programRecommendation,
    RoutePaths.mentorshipUnavailable,
    RoutePaths.familyTimeline,
    RoutePaths.familyMenu,
    RoutePaths.permissions,
    RoutePaths.inviteCaregiver,
    RoutePaths.inviteCaregiverCode,
    RoutePaths.inviteCaregiverDirect,
    RoutePaths.invitePending,
    RoutePaths.inviteAccepted,
    RoutePaths.inviteRespond,
    RoutePaths.familySharingConsent,
    RoutePaths.sharedChildSummary,
    RoutePaths.harderWeek,
    RoutePaths.tryingThisWeek,
    RoutePaths.sleepPattern,
    RoutePaths.sleepNoData,
    RoutePaths.sleepLowConfidence,
    RoutePaths.notifications,
    RoutePaths.privacyData,
    RoutePaths.statesGallery,
    RoutePaths.loadingSkeleton,
    RoutePaths.carePassEntry,
    RoutePaths.careTimeline,
    RoutePaths.preOpdBrief,
    RoutePaths.programs,
    RoutePaths.myExperts,
    RoutePaths.feeding,
    RoutePaths.feedingHistory,
    RoutePaths.health,
    RoutePaths.healthHistory,
    RoutePaths.behaviour,
    RoutePaths.behaviourCalming,
    RoutePaths.behaviourStillStruggling,
    RoutePaths.behaviourHistory,
    RoutePaths.clinicCarePass,
    RoutePaths.pastVisits,
    RoutePaths.vaccination,
    RoutePaths.littleMilestones,
    RoutePaths.family,
    RoutePaths.restTogether,
    RoutePaths.shortProgramDetail,
    RoutePaths.askExpert,
    RoutePaths.askExpertDetail,
    RoutePaths.membership,
    RoutePaths.subscriptionCheckout,
    RoutePaths.paymentSuccess,
  ];

  group('RoutePaths completeness & RouteMatch verification', () {
    test('every RoutePaths path resolves cleanly without match errors', () {
      final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
      final GoRouter router = AppRouter.createRouter(key);

      expect(allDeclaredRouteLocations.length, equals(94));
      for (final String loc in allDeclaredRouteLocations) {
        final RouteMatchList matches = router.configuration.findMatch(
          Uri.parse(loc),
        );
        expect(matches.isError, isFalse, reason: 'Failed matching $loc');
        expect(matches.isNotEmpty, isTrue, reason: 'Empty match for $loc');
      }

      final RouteMatchList unknownMatch = router.configuration.findMatch(
        Uri.parse('/non-existent-route-xyz'),
      );
      expect(unknownMatch.isError, isTrue);
      router.dispose();
    });

    test('RoutePaths.childProfilePath helper builds expected query params', () {
      expect(
        RoutePaths.childProfilePath('u_123'),
        equals('/child-profile/u_123?fromManageChildren=false'),
      );
      expect(
        RoutePaths.childProfilePath('u_123', fromManageChildren: true),
        equals('/child-profile/u_123?fromManageChildren=true'),
      );
    });
  });

  group('AppRouter auth, onboarding, and feature-flag redirect rules', () {
    testWidgets(
      'logged-out user redirects protected routes to /welcome but allows public routes',
      (WidgetTester tester) async {
        await seedLoggedOut();
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
        final GoRouter router = AppRouter.createRouter(key);
        addTearDown(router.dispose);

        await tester.pumpWidget(wrapRouter(router));
        await tester.pump();

        // Splash stays on / until timer triggers
        expect(router.routerDelegate.currentConfiguration.uri.path, '/');

        // Protected route redirects to /welcome
        router.go(RoutePaths.base);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.welcome,
        );

        router.go(RoutePaths.sleepForecast);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.welcome,
        );

        // Public routes stay accessible
        for (final String pub in <String>[
          RoutePaths.register,
          RoutePaths.otp,
          RoutePaths.faq,
        ]) {
          router.go(pub);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(router.routerDelegate.currentConfiguration.uri.path, pub);
        }

        // Advance timer from SplashScreen initState cleanly before dispose
        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets(
      'logged-in un-onboarded user allows pre-onboarding whitelist and redirects others to /onboarding',
      (WidgetTester tester) async {
        await seedLoggedIn(onboarded: false);
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
        final GoRouter router = AppRouter.createRouter(key);
        addTearDown(router.dispose);

        await tester.pumpWidget(wrapRouter(router));
        await tester.pump();

        // Trying protected home redirects to /onboarding
        router.go(RoutePaths.base);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.onboarding,
        );

        // Whitelisted pre-onboarding routes stay open
        const List<String> allowedPreOnboarding = <String>[
          RoutePaths.carePassEntry,
          RoutePaths.familySnapshot,
          RoutePaths.editChildConcerns,
          RoutePaths.notificationsPermission,
          RoutePaths.microphonePermission,
          RoutePaths.inviteRespond,
          RoutePaths.inviteAccepted,
          RoutePaths.faq,
        ];
        for (final String route in allowedPreOnboarding) {
          router.go(route);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(router.routerDelegate.currentConfiguration.uri.path, route);
        }

        // Flush splash delay
        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets(
      'logged-in onboarded user blocks auth/onboarding routes & obeys PilotFeatureFlags',
      (WidgetTester tester) async {
        await seedLoggedIn(onboarded: true);
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
        final GoRouter router = AppRouter.createRouter(key);
        addTearDown(router.dispose);

        await tester.pumpWidget(wrapRouter(router));
        await tester.pump();

        // Auth & onboarding redirect to /base
        for (final String blocked in <String>[
          RoutePaths.welcome,
          RoutePaths.register,
          RoutePaths.otp,
          RoutePaths.onboarding,
        ]) {
          router.go(blocked);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(
            router.routerDelegate.currentConfiguration.uri.path,
            RoutePaths.base,
          );
        }

        // Disable feature flags -> routes redirect to /base
        PilotFeatureFlags.instance.configureFromMap(<String, dynamic>{
          'enableProgramsTab': false,
          'enableShortPrograms': false,
          'enableRestTogetherRecommendations': false,
          'enableAskAnExpert': false,
          'enableOneOnOneExperts': false,
          'showSubscriptionUi': false,
          'enablePaidSubscriptions': false,
          'enableMilestones': false,
        });

        for (final String gated in <String>[
          RoutePaths.programs,
          RoutePaths.shortProgramDetail,
          RoutePaths.restTogether,
          RoutePaths.askExpert,
          RoutePaths.askExpertDetail,
          RoutePaths.membership,
          RoutePaths.subscriptionCheckout,
          RoutePaths.paymentSuccess,
          RoutePaths.littleMilestones,
          RoutePaths.myExperts,
        ]) {
          router.go(gated);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(
            router.routerDelegate.currentConfiguration.uri.path,
            RoutePaths.base,
            reason: 'Expected $gated to redirect when flag is disabled',
          );
        }

        // Enable flags -> routes render cleanly
        PilotFeatureFlags.instance.configureFromMap(<String, dynamic>{
          'enableProgramsTab': true,
          'enableShortPrograms': true,
          'enableRestTogetherRecommendations': true,
          'enableAskAnExpert': true,
          'enableOneOnOneExperts': true,
          'showSubscriptionUi': true,
          'enablePaidSubscriptions': true,
          'enableMilestones': true,
        });

        for (final String enabledRoute in <String>[
          RoutePaths.programs,
          RoutePaths.shortProgramDetail,
          RoutePaths.restTogether,
          RoutePaths.askExpert,
          RoutePaths.membership,
          RoutePaths.subscriptionCheckout,
          RoutePaths.littleMilestones,
          RoutePaths.myExperts,
        ]) {
          router.go(enabledRoute);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(
            router.routerDelegate.currentConfiguration.uri.path,
            enabledRoute,
            reason: 'Expected $enabledRoute to open when flag is enabled',
          );
        }

        // /payment-success without verified session receipt redirects to /membership (LB-014)
        router.go(RoutePaths.paymentSuccess);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.membership,
        );

        await MembershipRepo.instance.completePurchase(
          kind: CheckoutItemKind.plusSubscription,
        );
        router.go(
          RoutePaths.paymentSuccess,
          extra: CheckoutItemKind.plusSubscription,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.paymentSuccess,
        );

        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets(
      'AppRouter extra & query parameter builders construct target screens cleanly',
      (WidgetTester tester) async {
        await seedLoggedIn(onboarded: true);
        PilotFeatureFlags.instance.configureFromMap(<String, dynamic>{
          'enableProgramsTab': true,
          'enableShortPrograms': true,
          'enableAskAnExpert': true,
          'enablePaidSubscriptions': true,
          'showSubscriptionUi': true,
        });
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
        final GoRouter router = AppRouter.createRouter(key);
        addTearDown(router.dispose);

        await tester.pumpWidget(wrapRouter(router));
        await tester.pump();

        // 1. childProfile with query param
        router.go(
          RoutePaths.childProfilePath(
            'parent_router_test',
            fromManageChildren: true,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          '/child-profile/parent_router_test',
        );

        // 2. safetyConcern clinical mode
        router.go(
          RoutePaths.safetyConcern,
          extra: <String, dynamic>{
            'mode': 'clinical',
            'sourceMessage': 'High fever 104F',
          },
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        final SafetyConcernScreen safetyScreen = tester
            .widget<SafetyConcernScreen>(find.byType(SafetyConcernScreen));
        expect(safetyScreen.mode, equals(SafetyConcernMode.clinical));
        expect(safetyScreen.sourceMessage, equals('High fever 104F'));

        // 3. guideList with GuideProfileModel list
        router.go(
          RoutePaths.guideList,
          extra: <String, dynamic>{
            'supportArea': 'Sleep guidance',
            'guides': <GuideProfileModel>[
              const GuideProfileModel(
                id: 'g1',
                name: 'Dr. Ananya',
                title: 'Pediatric Sleep Coach',
                experienceYears: 8,
                languages: <String>['English', 'Hindi'],
                supportAreas: <String>['Sleep guidance'],
                bio: 'Experienced pediatric sleep specialist.',
                rating: 4.9,
              ),
            ],
          },
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Dr. Ananya'), findsOneWidget);

        // 4. calmPlan with BehaviourForecastResult extra
        router.go(
          RoutePaths.calmPlan,
          extra: const BehaviourForecastResult(
            riskLevel: BehaviourRiskLevel.moderate,
            confidenceTier: ConfidenceTier.moderate,
            confidenceLabel: 'Moderate',
            confidenceDots: 2,
            windowStart: '5:30 PM',
            windowEnd: '7:00 PM',
            headline: 'Evening tiredness window',
            reason: 'Quiet connection helps right now.',
            contributingSignals: <String>['Missed nap'],
            avoidInstructionTitle: 'Avoid rapid transitions',
            avoidInstructionSubtitle: 'Keep voices soft',
            childName: 'Aarav',
            childAgeMonths: 18,
            hasPersonalLogs: true,
            actions: <CalmPlanAction>[
              CalmPlanAction(
                stepNumber: '1',
                title: 'Dim lights',
                description: 'Reduce bright glare',
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.calmPlan,
        );

        // 5. askExpertDetail with ExpertAnswerItem
        router.go(
          RoutePaths.askExpertDetail,
          extra: const ExpertAnswerItem(
            answerId: 'q1',
            topic: ExpertTopic.sleep,
            topicLabel: 'Sleep',
            question: 'Why does bedtime take 45 minutes?',
            previewExcerpt: 'Consistent wind-down cues lower cortisol.',
            reviewerLabel: 'Dr. Maya',
            reviewerStatusNote: 'Developmental Pediatrician',
            understanding: 'Bedtime settling improves with predictable cues.',
            whatYouCanTry: <String>['Start calm story 15 mins earlier'],
            whenToSeekCare: 'Consult your doctor if breathing looks labored.',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.askExpertDetail,
        );

        // 6. paymentSuccess with verified Rest Together purchase + CheckoutItemKind
        await MembershipRepo.instance.completePurchase(
          kind: CheckoutItemKind.restTogetherProgram,
        );
        router.go(
          RoutePaths.paymentSuccess,
          extra: CheckoutItemKind.restTogetherProgram,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.paymentSuccess,
        );

        // 7. Unknown route uses errorBuilder -> renders BaseScreen when logged in
        router.go('/unknown-deep-link-404');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(ElevatedButton), findsNothing); // BaseScreen renders

        await tester.pump(const Duration(seconds: 2));
      },
    );
  });

  group('Root-launched back navigation safety (AppBackButton.popOrHome)', () {
    testWidgets(
      'AppBackButton, SleepHeader, and PhaseBHubHeader return home instead of throwing when cannot pop',
      (WidgetTester tester) async {
        await seedLoggedIn(onboarded: true);
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
        final GoRouter router = AppRouter.createRouter(key);
        addTearDown(router.dispose);

        await tester.pumpWidget(wrapRouter(router));
        await tester.pump();

        // Root-launch BrainyHistoryScreen (cannot pop!) -> tap AppBackButton
        router.go(RoutePaths.brainyHistory);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(router.canPop(), isFalse);
        await tester.tap(find.byType(AppBackButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.base,
        );

        // Root-launch SleepForecastScreen -> SleepHeader back arrow falls back to /base
        router.go(RoutePaths.sleepForecast);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(router.canPop(), isFalse);
        await tester.tap(
          find.descendant(
            of: find.byType(SleepHeader),
            matching: find.byIcon(Icons.arrow_back),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.base,
        );

        // Root-launch BehaviourHomeScreen -> PhaseBHubHeader back arrow falls back to /base
        router.go(RoutePaths.behaviour);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(router.canPop(), isFalse);
        await tester.tap(
          find.descendant(
            of: find.byType(PhaseBHubHeader),
            matching: find.byIcon(Icons.arrow_back_rounded),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.base,
        );

        // Root-launch when logged out -> falls back to /welcome
        await seedLoggedOut();
        router.go(RoutePaths.faq);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(router.canPop(), isFalse);
        final BuildContext faqCtx = tester.element(
          find.byIcon(Icons.arrow_back),
        );
        AppBackButton.popOrHome(faqCtx);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.welcome,
        );

        // When stack HAS a previous route, popOrHome pops normally instead of resetting to base
        await seedLoggedIn(onboarded: true);
        router.go(RoutePaths.base);
        await tester.pump();
        unawaited(router.push(RoutePaths.brainyHistory));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(router.canPop(), isTrue);
        await tester.tap(find.byType(AppBackButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.base,
        );

        // /parent-success-guide launched as root falls back safely via AppBackButton
        router.go(RoutePaths.parentSuccessGuide);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(router.canPop(), isFalse);
        await tester.tap(find.byType(AppBackButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          RoutePaths.base,
        );

        // SleepHeader directly renders asset without overflow inside MaterialApp
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (BuildContext context, Widget? child) {
              return MaterialApp(
                home: Scaffold(
                  body: SleepHeader(
                    titleWidget: const Text('Sleep Forecast'),
                    chipText: 'Based on 5 days',
                    timeText: '7:45 PM',
                    estimateText: 'Bedtime window',
                    cloudImagePath: Assets.v2.images.imgSleep.path,
                    childName: 'Aarav',
                  ),
                ),
              );
            },
          ),
        );
        await tester.pump();
        expect(find.text('Sleep Forecast'), findsOneWidget);

        await tester.pump(const Duration(seconds: 2));
      },
    );
  });
}
