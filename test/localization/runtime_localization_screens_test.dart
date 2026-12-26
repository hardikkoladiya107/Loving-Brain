import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:loving_brain/content/milestone_content.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/today_home_assembler.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/ui/auth/register/bloc/register_cubit.dart';
import 'package:loving_brain/ui/auth/register/register_screen.dart';
import 'package:loving_brain/ui/auth/welcome/welcome_screen.dart';
import 'package:loving_brain/ui/behaviour/behaviour_home_screen.dart';
import 'package:loving_brain/ui/behaviour/bloc/behaviour_cubit.dart';
import 'package:loving_brain/ui/brainy_home/bloc/brainy_home_cubit.dart';
import 'package:loving_brain/ui/brainy_home/brainy_home_screen.dart';
import 'package:loving_brain/ui/calm_heads_up/bloc/calm_heads_up_cubit.dart';
import 'package:loving_brain/ui/calm_heads_up/calm_heads_up_screen.dart';
import 'package:loving_brain/ui/child_profile_v2/bloc/child_profile_v2_cubit.dart';
import 'package:loving_brain/ui/child_profile_v2/child_profile_screen.dart';
import 'package:loving_brain/ui/feeding/bloc/feeding_cubit.dart';
import 'package:loving_brain/ui/feeding/feeding_home_screen.dart';
import 'package:loving_brain/ui/health/bloc/health_cubit.dart';
import 'package:loving_brain/ui/health/health_home_screen.dart';
import 'package:loving_brain/ui/invite_caregiver/bloc/invite_caregiver_cubit.dart';
import 'package:loving_brain/ui/invite_caregiver/invite_caregiver_screen.dart';
import 'package:loving_brain/ui/invite_respond/bloc/invite_respond_cubit.dart';
import 'package:loving_brain/ui/invite_respond/invite_respond_screen.dart';
import 'package:loving_brain/ui/journey/bloc/journey_cubit.dart';
import 'package:loving_brain/ui/journey/bloc/little_milestones_cubit.dart';
import 'package:loving_brain/ui/journey/journey_screen.dart';
import 'package:loving_brain/ui/journey/little_milestones_screen.dart';
import 'package:loving_brain/ui/parent_profile_v2/bloc/parent_profile_v2_cubit.dart';
import 'package:loving_brain/ui/parent_profile_v2/parent_profile_screen.dart';
import 'package:loving_brain/ui/parent_profile_v2/sheets/pilot_feedback_sheet.dart';
import 'package:loving_brain/ui/programs/bloc/programs_cubit.dart';
import 'package:loving_brain/ui/programs/programs_screen.dart';
import 'package:loving_brain/ui/sleep_details/bloc/sleep_details_cubit.dart';
import 'package:loving_brain/ui/sleep_details/sleep_details_screen.dart';
import 'package:loving_brain/ui/sleep_forecast/bloc/sleep_forecast_cubit.dart';
import 'package:loving_brain/ui/sleep_low_confidence/bloc/sleep_low_confidence_cubit.dart';
import 'package:loving_brain/ui/sleep_low_confidence/sleep_low_confidence_screen.dart';
import 'package:loving_brain/ui/sleep_pattern/bloc/sleep_pattern_cubit.dart';
import 'package:loving_brain/ui/sleep_pattern/sleep_pattern_screen.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_state.dart';
import 'package:loving_brain/ui/today_screen/widgets/doctor_intro_video_card.dart';
import 'package:loving_brain/ui/today_screen/widgets/rest_together_card.dart';
import 'package:loving_brain/ui/today_screen/widgets/vaccination_banner.dart';
import 'package:loving_brain/ui/tonights_plan/bloc/tonights_plan_cubit.dart';
import 'package:loving_brain/ui/tonights_plan/tonights_plan_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, String> _readLocaleJson(String code) {
  final File file = File('assets/translations/$code.json');
  final Map<String, dynamic> decoded =
      json.decode(file.readAsStringSync()) as Map<String, dynamic>;
  return decoded.map(
    (String key, dynamic val) => MapEntry<String, String>(key, val.toString()),
  );
}

Future<void> _waitForLoadedLocale(
  WidgetTester tester, {
  required Key hostKey,
  required String localeCode,
}) async {
  final Map<String, String> expected = _readLocaleJson(localeCode);
  final String expectedHeadline = expected[LocaleKeys.welcomeHeadline]!;
  for (int i = 0; i < 80; i++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 25));
    });
    await tester.pump();
    final Iterable<Element> hostElements = find.byKey(hostKey).evaluate();
    if (hostElements.isNotEmpty) {
      final BuildContext ctx = hostElements.first;
      if (LocaleKeys.welcomeHeadline.tr(context: ctx) == expectedHeadline &&
          AppLocale.trStatic(LocaleKeys.welcomeHeadline, '') ==
              expectedHeadline) {
        break;
      }
    }
  }
  await tester.pumpAndSettle();
}

Future<Key> _pumpLocalizedWidget(
  WidgetTester tester, {
  required String localeCode,
  required Widget child,
  bool includeScaffold = true,
  TodayCubit? todayCubitOverride,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues(<String, Object>{
    AppLocale.selectedLanguagePrefKey: localeCode,
  });
  for (final String lang in <String>['en', 'hi', 'ml', 'ta']) {
    rootBundle.evict('assets/translations/$lang.json');
  }
  await SharedPreference.init(forceRefresh: true);
  await tester.runAsync(() async {
    await EasyLocalization.ensureInitialized();
  });

  final Key hostKey = UniqueKey();

  await tester.pumpWidget(
    EasyLocalization(
      key: UniqueKey(),
      supportedLocales: AppLocale.supportedLocales,
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: Locale(localeCode),
      saveLocale: false,
      useOnlyLangCode: true,
      child: MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          if (todayCubitOverride != null)
            BlocProvider<TodayCubit>.value(value: todayCubitOverride)
          else
            BlocProvider<TodayCubit>(create: (_) => TodayCubit()),
          BlocProvider<RegisterCubit>(create: (_) => RegisterCubit()),
          BlocProvider<ParentProfileV2Cubit>(
            create: (_) => ParentProfileV2Cubit(),
          ),
          BlocProvider<ChildProfileV2Cubit>(
            create: (_) => ChildProfileV2Cubit(),
          ),
          BlocProvider<SleepForecastCubit>(create: (_) => SleepForecastCubit()),
          BlocProvider<SleepDetailsCubit>(create: (_) => SleepDetailsCubit()),
          BlocProvider<SleepLowConfidenceCubit>(
            create: (_) => SleepLowConfidenceCubit(),
          ),
          BlocProvider<SleepPatternCubit>(create: (_) => SleepPatternCubit()),
          BlocProvider<TonightsPlanCubit>(create: (_) => TonightsPlanCubit()),
          BlocProvider<CalmHeadsUpCubit>(create: (_) => CalmHeadsUpCubit()),
          BlocProvider<ProgramsCubit>(create: (_) => ProgramsCubit()),
          BlocProvider<JourneyCubit>(create: (_) => JourneyCubit()),
          BlocProvider<LittleMilestonesCubit>(
            create: (_) => LittleMilestonesCubit(),
          ),
          BlocProvider<FeedingCubit>(create: (_) => FeedingCubit()),
          BlocProvider<HealthCubit>(create: (_) => HealthCubit()),
          BlocProvider<BehaviourCubit>(create: (_) => BehaviourCubit()),
        ],
        child: ScreenUtilInit(
          designSize: const Size(389, 844),
          minTextAdapt: true,
          builder: (BuildContext context, Widget? _) {
            return MaterialApp(
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              home: KeyedSubtree(
                key: hostKey,
                child: includeScaffold
                    ? Scaffold(body: SingleChildScrollView(child: child))
                    : child,
              ),
            );
          },
        ),
      ),
    ),
  );

  await _waitForLoadedLocale(tester, hostKey: hostKey, localeCode: localeCode);
  return hostKey;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test(
    'legal HTML assets exist for all non-English locales and map cleanly',
    () async {
      for (final String code in <String>['hi', 'ml', 'ta']) {
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppLocale.selectedLanguagePrefKey: code,
        });
        await SharedPreference.init(forceRefresh: true);
        final String pp = AppLocale.legalHtmlAssetPath('privacy_policy');
        final String tc = AppLocale.legalHtmlAssetPath('terms_and_conditions');
        expect(pp, 'assets/html/privacy_policy_$code.html');
        expect(tc, 'assets/html/terms_and_conditions_$code.html');
        expect(File(pp).existsSync(), isTrue);
        expect(File(tc).existsSync(), isTrue);
        expect(File(pp).readAsStringSync().contains('lang="$code"'), isTrue);
        expect(File(tc).readAsStringSync().contains('lang="$code"'), isTrue);
      }
    },
  );

  test('TodayHomeSnapshot serializes localeCode cleanly', () {
    const TodayHomeSnapshot snapshot = TodayHomeSnapshot(
      mode: TodayMode.normal,
      sleepForecastStart: '07:45 PM',
      sleepForecastEnd: '08:15 PM',
      bedtimeEstimate: '08:10 PM',
      forecastSubtitle: 'Test sub',
      confidenceLevel: 'Moderate',
      confidenceDots: 2,
      sleepForecastReason: 'Test reason',
      hasSleepLogs: true,
      hasMultiDayPatterns: true,
      hasAnyLogs: true,
      loggedDaysCount: 5,
      showHealthHeadsUp: false,
      healthHeadsUpTitle: '',
      healthHeadsUpSubtitle: '',
      showBehaviourHeadsUp: false,
      headsUpHeadline: '',
      headsUpReason: '',
      headsUpWindowStart: '',
      headsUpWindowEnd: '',
      showNiceWork: false,
      niceWorkTitle: '',
      niceWorkSubtitle: '',
      showNoticed: false,
      noticedTitle: '',
      noticedDestination: TodayNoticedDestination.none,
      showSupportOffer: false,
      supportInconsistentDays: 0,
      onboardingFocusLine: '',
      prioritiseSleepFirst: true,
      localeCode: 'ml',
    );
    final Map<String, dynamic> raw = snapshot.toCacheMap();
    expect(raw['localeCode'], 'ml');
    expect(TodayHomeSnapshot.fromCacheMap(raw).localeCode, 'ml');
    raw.remove('localeCode');
    expect(TodayHomeSnapshot.fromCacheMap(raw).localeCode, '');
  });

  for (final String code in <String>['hi', 'ml', 'ta']) {
    final Map<String, String> tr = _readLocaleJson(code);

    testWidgets(
      'DoctorIntroVideoCard localizes default MembershipConfig in $code',
      (WidgetTester tester) async {
        await _pumpLocalizedWidget(
          tester,
          localeCode: code,
          child: const DoctorIntroVideoCard(configOverride: MembershipConfig()),
        );

        expect(
          find.text(tr[LocaleKeys.welcomeFromDoctorTitle]!),
          findsOneWidget,
        );
        expect(
          find.text(tr[LocaleKeys.getToKnowLovingBrain60s]!),
          findsOneWidget,
        );
        expect(find.text('A welcome from our doctor'), findsNothing);
        expect(
          find.text('Get to know LovingBrain in 10 seconds.'),
          findsNothing,
        );
      },
    );

    testWidgets('VaccinationBanner localizes India UIP stage label in $code', (
      WidgetTester tester,
    ) async {
      final TodayCubit todayCubit = TodayCubit();
      final ChildCareEventModel dueStage = ChildCareEventModel(
        childId: 'c1',
        familyId: 'f1',
        careEventId: '6w',
        stageId: '6w',
        displayLabel: '6-Week Vaccination & Check-up',
        careEventType: 'vaccination',
        status: CareEventStatus.dueSoon,
        visitStatus: StageVisitStatus.notBooked,
        recommendedWindowStart: DateTime.now().subtract(
          const Duration(days: 1),
        ),
        recommendedWindowEnd: DateTime.now().add(const Duration(days: 14)),
        items: const <RoutineVaccineItemModel>[
          RoutineVaccineItemModel(
            doseId: 'penta_1',
            displayName: 'Pentavalent-1',
          ),
        ],
      );

      await _pumpLocalizedWidget(
        tester,
        localeCode: code,
        todayCubitOverride: todayCubit,
        child: const VaccinationBanner(),
      );
      todayCubit.changeProps(
        carePartnerSnapshot: CarePartnerSnapshot(
          carePass: const CarePassModel(familyId: 'f1'),
          careEvents: <ChildCareEventModel>[dueStage],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining(tr[LocaleKeys.vaccStage6Weeks]!),
        findsOneWidget,
      );
      expect(
        find.textContaining('6-Week Vaccination & Check-up'),
        findsNothing,
      );
    });

    testWidgets(
      'Sleep, Calm Heads-Up, and Register screens localize Freezed defaults in $code',
      (WidgetTester tester) async {
        await _pumpLocalizedWidget(
          tester,
          localeCode: code,
          includeScaffold: false,
          child: const RegisterScreen(),
        );
        expect(find.text(tr[LocaleKeys.letsGetYouSetUp]!), findsOneWidget);

        await _pumpLocalizedWidget(
          tester,
          localeCode: code,
          includeScaffold: false,
          child: const SleepLowConfidenceScreen(),
        );
        final String expectedLow = tr[LocaleKeys.confidenceLowWord]!
            .toLowerCase();
        final String expectedConf = tr[LocaleKeys.confidenceColonValue]!
            .replaceAll('{value}', expectedLow);
        expect(find.text(expectedConf), findsOneWidget);
        expect(
          find.text(tr[LocaleKeys.wideWindowUnsettledReason]!),
          findsOneWidget,
        );

        await _pumpLocalizedWidget(
          tester,
          localeCode: code,
          includeScaffold: false,
          child: const CalmHeadsUpScreen(),
        );
        final String expectedGuideHeadline =
            tr[LocaleKeys.generalGuideForChild]!.replaceAll(
              '{childName}',
              tr[LocaleKeys.yourChild]!,
            );
        expect(find.text(expectedGuideHeadline), findsOneWidget);
        expect(
          find.text(tr[LocaleKeys.notEnoughUpdatesReason]!),
          findsNWidgets(2),
        );
        expect(find.text('A harder window may be more likely'), findsNothing);

        await _pumpLocalizedWidget(
          tester,
          localeCode: code,
          includeScaffold: false,
          child: const SleepDetailsScreen(),
        );
        final String expectedTime = tr[LocaleKeys.hoursMinutesShort]!
            .replaceAll('{hours}', '6')
            .replaceAll('{mins}', '52');
        expect(find.text(expectedTime), findsOneWidget);

        await _pumpLocalizedWidget(
          tester,
          localeCode: code,
          includeScaffold: false,
          child: const TonightsPlanScreen(),
        );
        expect(
          find.text(tr[LocaleKeys.planStepWindDownTitle]!),
          findsOneWidget,
        );

        await _pumpLocalizedWidget(
          tester,
          localeCode: code,
          includeScaffold: false,
          child: const SleepPatternScreen(),
        );
        expect(find.text(tr[LocaleKeys.sleepThisWeekTitle]!), findsOneWidget);

        await _pumpLocalizedWidget(
          tester,
          localeCode: code,
          includeScaffold: false,
          child: const ChildProfileScreen(),
        );
        expect(find.text(tr[LocaleKeys.switchChildBtn]!), findsOneWidget);
      },
    );
  }

  testWidgets('WelcomeScreen switches runtime locale immediately when tapped', (
    WidgetTester tester,
  ) async {
    final Key hostKey = await _pumpLocalizedWidget(
      tester,
      localeCode: 'en',
      includeScaffold: false,
      child: const WelcomeScreen(),
    );

    final Map<String, String> ml = _readLocaleJson('ml');
    final Finder mlTile = find.text('മലയാളം');
    await tester.ensureVisible(mlTile);
    await tester.tap(mlTile);
    await _waitForLoadedLocale(tester, hostKey: hostKey, localeCode: 'ml');

    expect(find.text(ml[LocaleKeys.getStarted]!), findsOneWidget);
    expect(preferences.getString(AppLocale.selectedLanguagePrefKey), 'ml');
    expect(preferences.getString('locale'), 'ml');
  });

  testWidgets(
    'ParentProfileScreen switches app locale immediately on picker tap without network save',
    (WidgetTester tester) async {
      final Key hostKey = await _pumpLocalizedWidget(
        tester,
        localeCode: 'en',
        includeScaffold: false,
        child: const ParentProfileScreen(),
      );

      final Finder prefLang = find.text('PREFERRED LANGUAGE');
      await tester.ensureVisible(prefLang);
      expect(prefLang, findsOneWidget);
      await tester.tap(prefLang);
      await tester.pumpAndSettle();

      await tester.tap(find.text('മലയാളം').last);
      await _waitForLoadedLocale(tester, hostKey: hostKey, localeCode: 'ml');

      final Map<String, String> ml = _readLocaleJson('ml');
      expect(find.text(ml[LocaleKeys.preferredLanguageUpper]!), findsOneWidget);
      expect(preferences.getString(AppLocale.selectedLanguagePrefKey), 'ml');

      final Finder plusBanner = find.text(
        ml[LocaleKeys.unlockLovingBrainPlus]!,
      );
      await tester.scrollUntilVisible(
        plusBanner,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(plusBanner, findsOneWidget);
      expect(find.text(ml[LocaleKeys.comingSoonBadge]!), findsOneWidget);
      expect(find.text(ml[LocaleKeys.yourMembershipTitle]!), findsNothing);
    },
  );

  for (final String code in <String>['hi', 'ml', 'ta']) {
    final Map<String, String> tr = _readLocaleJson(code);

    testWidgets(
      'MilestoneContent, UIP vaccine labels, and membership defaults localize in $code',
      (WidgetTester tester) async {
        late BuildContext capturedContext;
        await _pumpLocalizedWidget(
          tester,
          localeCode: code,
          child: Builder(
            builder: (BuildContext context) {
              capturedContext = context;
              return const SizedBox.shrink();
            },
          ),
        );

        late MilestoneDefinition? laugher;
        await tester.runAsync(() async {
          laugher = await MilestoneContent.resolveByKey(
            milestoneKey: 'the_laugher',
            ageInMonths: 6,
            childName: 'Aarav',
            parentName: 'Ananya',
          );
        });

        expect(laugher, isNotNull);
        expect(laugher!.title, tr['ms_the_laugher_title']);
        expect(
          laugher!.storyPrompt.startsWith('Write a warm 3-paragraph story'),
          isFalse,
        );
        expect(laugher!.storyPrompt.contains('{childName}'), isFalse);

        expect(
          AppLocale.localizeCareStageLabel(
            'birth',
            'Birth Vaccination & Newborn Check',
          ),
          tr[LocaleKeys.vaccStageBirth],
        );
        expect(
          AppLocale.localizeVaccineName(
            'hep_b_birth',
            'Hepatitis B birth dose',
          ),
          tr[LocaleKeys.vaccDoseHepBBirth],
        );
        expect(
          AppLocale.localizeCohortStatus(
            capturedContext,
            'Schedule to be confirmed',
          ),
          tr[LocaleKeys.scheduleToBeConfirmed],
        );
        expect(
          AppLocale.localizeReplyWindow(capturedContext, 'One working day'),
          tr[LocaleKeys.oneWorkingDayLabel],
        );
        expect(
          AppLocale.localizeReviewerNote(
            capturedContext,
            'Clinical review details · pending',
          ),
          tr[LocaleKeys.clinicalReviewDetailsPending],
        );
        expect(
          AppLocale.localizeRelationship(capturedContext, 'Co-Parent'),
          tr[LocaleKeys.roleCoParent],
        );
        expect(
          AppLocale.localizeGender(capturedContext, 'Girl'),
          tr[LocaleKeys.genderGirl],
        );
        expect(
          AppLocale.localizeConcern(capturedContext, 'Sleep'),
          tr[LocaleKeys.sleepTitle],
        );
      },
    );
  }

  testWidgets(
    'Phase B/C hubs and detached context fallback render localized Malayalam',
    (WidgetTester tester) async {
      final Map<String, String> ml = _readLocaleJson('ml');

      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        includeScaffold: false,
        child: const FeedingHomeScreen(),
      );
      expect(find.text(ml[LocaleKeys.feedingTitle]!), findsOneWidget);

      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        includeScaffold: false,
        child: const HealthHomeScreen(),
      );
      expect(find.text(ml[LocaleKeys.healthTitle]!), findsOneWidget);

      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        includeScaffold: false,
        child: const BehaviourHomeScreen(),
      );
      expect(find.text(ml[LocaleKeys.behaviourTitle]!), findsOneWidget);

      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        includeScaffold: false,
        child: const ProgramsScreen(),
      );
      expect(find.text(ml[LocaleKeys.programsTitle]!), findsOneWidget);

      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        includeScaffold: false,
        child: const JourneyScreen(),
      );
      expect(find.text(ml[LocaleKeys.navJourney]!), findsOneWidget);

      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        includeScaffold: false,
        child: const LittleMilestonesScreen(),
      );
      expect(find.text(ml[LocaleKeys.littleMilestonesTitle]!), findsOneWidget);

      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        child: Builder(
          builder: (BuildContext sheetHostContext) {
            return TextButton(
              onPressed: () => showPilotFeedbackSheet(sheetHostContext),
              child: const Text('Open pilot feedback'),
            );
          },
        ),
      );
      await tester.tap(find.text('Open pilot feedback'));
      await tester.pumpAndSettle();
      expect(find.text(ml[LocaleKeys.pilotFeedbackUpper]!), findsOneWidget);
      expect(find.text(ml[LocaleKeys.pilotFeedbackTitle]!), findsOneWidget);
      expect(find.text(ml[LocaleKeys.pilotPrivacyNote]!), findsOneWidget);
      await tester.tap(find.text('4'));
      await tester.pumpAndSettle();
      expect(find.text(ml[LocaleKeys.pilotRating4Label]!), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Verify detached BuildContext without EasyLocalizationProvider still
      // resolves localized copy via AppLocale.trStatic instead of English fallback.
      late BuildContext detachedCtx;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext ctx) {
              detachedCtx = ctx;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(
        AppLocale.tr(
          detachedCtx,
          LocaleKeys.welcomeHeadline,
          'Understand patterns.',
        ),
        ml[LocaleKeys.welcomeHeadline],
      );
    },
  );

  testWidgets(
    'InviteCaregiverScreen & InviteRespondScreen render localized recovery states in Malayalam without overflow',
    (WidgetTester tester) async {
      final Map<String, String> ml = _readLocaleJson('ml');

      final _StubInviteCaregiverCubit inviteErrorCubit =
          _StubInviteCaregiverCubit();
      addTearDown(inviteErrorCubit.close);
      inviteErrorCubit.changeProps(
        childName: 'Mia',
        isPrimaryParent: true,
        partnerInviteCode: '',
        codeError: ml[LocaleKeys.partnerCodeServiceUnavailableError]!,
      );
      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        includeScaffold: false,
        child: BlocProvider<InviteCaregiverCubit>.value(
          value: inviteErrorCubit,
          child: const InviteCaregiverScreen(mode: InviteCaregiverMode.code),
        ),
      );
      expect(find.text(ml[LocaleKeys.inviteByCodeNavTitle]!), findsOneWidget);
      expect(find.text(ml[LocaleKeys.parentingIsATeamSport]!), findsOneWidget);
      expect(
        find.text(ml[LocaleKeys.partnerCodeServiceUnavailableError]!),
        findsOneWidget,
      );
      expect(find.text(ml[LocaleKeys.retryBtn]!), findsOneWidget);
      expect(find.text(ml[LocaleKeys.whatCanTheyAccessTitle]!), findsOneWidget);
      expect(
        find.text(ml[LocaleKeys.codePermissionsSubtitle]!),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      final _StubInviteCaregiverCubit directInviteCubit =
          _StubInviteCaregiverCubit();
      addTearDown(directInviteCubit.close);
      directInviteCubit.changeProps(childName: 'Mia', isPrimaryParent: true);
      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        includeScaffold: false,
        child: BlocProvider<InviteCaregiverCubit>.value(
          value: directInviteCubit,
          child: const InviteCaregiverScreen(mode: InviteCaregiverMode.direct),
        ),
      );
      expect(find.text(ml[LocaleKeys.inviteByDirectNavTitle]!), findsOneWidget);
      expect(find.text(ml[LocaleKeys.directInviteCardTitle]!), findsOneWidget);
      expect(
        find.text(ml[LocaleKeys.directInviteCardSubtitle]!),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      final _StubInviteCaregiverCubit secondaryParentCubit =
          _StubInviteCaregiverCubit();
      addTearDown(secondaryParentCubit.close);
      secondaryParentCubit.changeProps(
        childName: 'Mia',
        isPrimaryParent: false,
        partnerInviteCode: '',
      );
      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        includeScaffold: false,
        child: BlocProvider<InviteCaregiverCubit>.value(
          value: secondaryParentCubit,
          child: const InviteCaregiverScreen(mode: InviteCaregiverMode.code),
        ),
      );
      expect(
        find.text(
          ml[LocaleKeys.onlyPrimaryParentCanShareCode]!.replaceAll(
            '{childName}',
            'Mia',
          ),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      final _StubInviteRespondCubit respondErrorCubit =
          _StubInviteRespondCubit();
      addTearDown(respondErrorCubit.close);
      respondErrorCubit.changeProps(
        isLoadingPreview: false,
        previewError: 'Expired',
      );
      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        includeScaffold: false,
        child: BlocProvider<InviteRespondCubit>.value(
          value: respondErrorCubit,
          child: const InviteRespondScreen(invitationId: 'BAD123'),
        ),
      );
      expect(
        find.text(ml[LocaleKeys.inviteCodeNotValidHeading]!),
        findsOneWidget,
      );
      expect(find.text(ml[LocaleKeys.tryAnotherCodeBtn]!), findsOneWidget);
      expect(find.text(ml[LocaleKeys.goBackAction]!), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: const RestTogetherCard(),
        ),
      );
      expect(find.text(ml[LocaleKeys.recommendedForYou]!), findsOneWidget);
      expect(find.text(ml[LocaleKeys.restTogetherTitle]!), findsOneWidget);
      expect(find.text(ml[LocaleKeys.exploreProgramAction]!), findsOneWidget);
      expect(find.text(ml[LocaleKeys.notNow]!), findsOneWidget);
      expect(tester.takeException(), isNull);

      final BrainyHomeCubit brainyHomeCubit = BrainyHomeCubit();
      addTearDown(brainyHomeCubit.close);
      await _pumpLocalizedWidget(
        tester,
        localeCode: 'ml',
        includeScaffold: false,
        child: BlocProvider<BrainyHomeCubit>.value(
          value: brainyHomeCubit,
          child: const BrainyHomeScreen(),
        ),
      );
      expect(find.text(ml[LocaleKeys.topicsUpper]!), findsOneWidget);
      expect(find.text(ml[LocaleKeys.askByVoice]!), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _StubInviteCaregiverCubit extends InviteCaregiverCubit {
  @override
  void init({bool loadPartnerCode = true}) {}

  @override
  Future<String> loadOrCreatePartnerCode({
    bool forceNew = false,
    bool silentSync = false,
  }) async {
    return state.partnerInviteCode;
  }
}

class _StubInviteRespondCubit extends InviteRespondCubit {
  @override
  void init({required String invitationId}) {}

  @override
  Future<void> loadPreview() async {}
}
