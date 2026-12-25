import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/content/milestone_content.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/today_home_assembler.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/milestone_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/ui/auth/register/bloc/register_cubit.dart';
import 'package:loving_brain/ui/auth/register/register_screen.dart';
import 'package:loving_brain/ui/auth/welcome/welcome_screen.dart';
import 'package:loving_brain/ui/calm_heads_up/bloc/calm_heads_up_cubit.dart';
import 'package:loving_brain/ui/calm_heads_up/calm_heads_up_screen.dart';
import 'package:loving_brain/ui/feeding/bloc/feeding_cubit.dart';
import 'package:loving_brain/ui/health/bloc/health_cubit.dart';
import 'package:loving_brain/ui/journey/bloc/journey_cubit.dart';
import 'package:loving_brain/ui/parent_profile_v2/bloc/parent_profile_v2_cubit.dart';
import 'package:loving_brain/ui/parent_profile_v2/parent_profile_screen.dart';
import 'package:loving_brain/ui/programs/bloc/programs_cubit.dart';
import 'package:loving_brain/ui/sleep_details/bloc/sleep_details_cubit.dart';
import 'package:loving_brain/ui/sleep_details/sleep_details_screen.dart';
import 'package:loving_brain/ui/sleep_forecast/bloc/sleep_forecast_cubit.dart';
import 'package:loving_brain/ui/sleep_low_confidence/bloc/sleep_low_confidence_cubit.dart';
import 'package:loving_brain/ui/sleep_low_confidence/sleep_low_confidence_screen.dart';
import 'package:loving_brain/ui/sleep_pattern/bloc/sleep_pattern_cubit.dart';
import 'package:loving_brain/ui/sleep_pattern/sleep_pattern_screen.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/widgets/doctor_intro_video_card.dart';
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

Future<void> _pumpLocalizedWidget(
  WidgetTester tester, {
  required String localeCode,
  required Widget child,
  bool includeScaffold = true,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    AppLocale.selectedLanguagePrefKey: localeCode,
    'locale': localeCode,
  });
  await SharedPreference.init(forceRefresh: true);
  await tester.runAsync(() async {
    await EasyLocalization.ensureInitialized();
  });

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: AppLocale.supportedLocales,
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: Locale(localeCode),
      saveLocale: false,
      useOnlyLangCode: true,
      child: MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<TodayCubit>(create: (_) => TodayCubit()),
          BlocProvider<RegisterCubit>(create: (_) => RegisterCubit()),
          BlocProvider<ParentProfileV2Cubit>(
            create: (_) => ParentProfileV2Cubit(),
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
          BlocProvider<FeedingCubit>(create: (_) => FeedingCubit()),
          BlocProvider<HealthCubit>(create: (_) => HealthCubit()),
        ],
        child: ScreenUtilInit(
          designSize: const Size(389, 844),
          minTextAdapt: true,
          builder: (BuildContext context, Widget? _) {
            return MaterialApp(
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              home: includeScaffold ? Scaffold(body: child) : child,
            );
          },
        ),
      ),
    ),
  );
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
          find.text('Get to know LovingBrain in 60 seconds.'),
          findsNothing,
        );
      },
    );

    testWidgets('VaccinationBanner localizes India UIP stage label in $code', (
      WidgetTester tester,
    ) async {
      final TodayCubit todayCubit = TodayCubit();
      final ChildCareEventModel dueStage = ChildCareEventModel(
        careEventId: '6w',
        stageId: '6w',
        displayLabel: '6-Week Vaccination & Check-up',
        careEventType: 'vaccination',
        status: CareEventStatus.dueSoon,
        visitStatus: StageVisitStatus.unknown,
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

      SharedPreferences.setMockInitialValues(<String, Object>{
        AppLocale.selectedLanguagePrefKey: code,
      });
      await SharedPreference.init(forceRefresh: true);
      await tester.runAsync(() async {
        await EasyLocalization.ensureInitialized();
      });

      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: AppLocale.supportedLocales,
          path: 'assets/translations',
          fallbackLocale: const Locale('en'),
          startLocale: Locale(code),
          saveLocale: false,
          useOnlyLangCode: true,
          child: BlocProvider<TodayCubit>.value(
            value: todayCubit,
            child: ScreenUtilInit(
              designSize: const Size(389, 844),
              builder: (BuildContext context, Widget? _) {
                return MaterialApp(
                  localizationsDelegates: context.localizationDelegates,
                  supportedLocales: context.supportedLocales,
                  locale: context.locale,
                  home: const Scaffold(body: VaccinationBanner()),
                );
              },
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      todayCubit.changeProps(
        carePartnerSnapshot: CarePartnerSnapshot(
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
        expect(
          find.text(tr[LocaleKeys.continueWithPhoneOrEmail]!),
          findsOneWidget,
        );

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
        expect(
          find.text(tr[LocaleKeys.calmHeadsUpDefaultHeadline]!),
          findsOneWidget,
        );
        expect(
          find.text(tr[LocaleKeys.calmHeadsUpDefaultReason]!),
          findsOneWidget,
        );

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
        expect(find.text(tr[LocaleKeys.sleepPatternsTitle]!), findsOneWidget);
      },
    );
  }

  testWidgets('WelcomeScreen switches runtime locale immediately when tapped', (
    WidgetTester tester,
  ) async {
    await _pumpLocalizedWidget(
      tester,
      localeCode: 'en',
      includeScaffold: false,
      child: const WelcomeScreen(),
    );

    final Map<String, String> ml = _readLocaleJson('ml');
    await tester.tap(find.text('മലയാളം'));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    expect(find.text(ml[LocaleKeys.getStarted]!), findsOneWidget);
    expect(preferences.getString(AppLocale.selectedLanguagePrefKey), 'ml');
    expect(preferences.getString('locale'), 'ml');
  });

  testWidgets(
    'ParentProfileScreen switches app locale immediately on picker tap without network save',
    (WidgetTester tester) async {
      await _pumpLocalizedWidget(
        tester,
        localeCode: 'en',
        includeScaffold: false,
        child: const ParentProfileScreen(),
      );

      expect(find.text('PREFERRED LANGUAGE'), findsOneWidget);
      await tester.tap(find.text('PREFERRED LANGUAGE'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('മലയാളം').last);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
      });
      await tester.pumpAndSettle();

      final Map<String, String> ml = _readLocaleJson('ml');
      expect(find.text(ml[LocaleKeys.preferredLanguageUpper]!), findsOneWidget);
      expect(preferences.getString(AppLocale.selectedLanguagePrefKey), 'ml');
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

        await tester.runAsync(() async {
          await MilestoneContent.ensureLoaded();
        });

        final MilestoneDefinition laugher = MilestoneContent.forKey(
          'the_laugher',
        );
        expect(laugher.title, tr['ms_the_laugher_title']);
        expect(
          laugher.storyPrompt.startsWith('Write a warm 3-paragraph story'),
          isFalse,
        );
        expect(laugher.storyPrompt.contains('{childName}'), isFalse);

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
}
