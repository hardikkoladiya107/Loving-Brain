import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/core/pre_opd_formatter.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/ui/behaviour/behaviour_calming_screen.dart';
import 'package:loving_brain/ui/behaviour/behaviour_history_screen.dart';
import 'package:loving_brain/ui/behaviour/behaviour_home_screen.dart';
import 'package:loving_brain/ui/behaviour/behaviour_still_struggling_screen.dart';
import 'package:loving_brain/ui/behaviour/bloc/behaviour_cubit.dart';
import 'package:loving_brain/ui/care_timeline/bloc/care_timeline_cubit.dart';
import 'package:loving_brain/ui/care_timeline/clinic_care_pass_screen.dart';
import 'package:loving_brain/ui/care_timeline/past_visits_screen.dart';
import 'package:loving_brain/ui/care_timeline/vaccination_screen.dart';
import 'package:loving_brain/ui/feeding/bloc/feeding_cubit.dart';
import 'package:loving_brain/ui/feeding/feeding_history_screen.dart';
import 'package:loving_brain/ui/feeding/feeding_home_screen.dart';
import 'package:loving_brain/ui/health/bloc/health_cubit.dart';
import 'package:loving_brain/ui/health/health_history_screen.dart';
import 'package:loving_brain/ui/health/health_home_screen.dart';
import 'package:loving_brain/ui/pre_opd_brief/bloc/pre_opd_brief_cubit.dart';
import 'package:loving_brain/ui/pre_opd_brief/pre_opd_brief_screen.dart';
import 'package:loving_brain/ui/sleep_forecast/bloc/sleep_forecast_cubit.dart';
import 'package:loving_brain/ui/sleep_forecast/sheets/add_sleep_popup_sheet.dart';
import 'package:loving_brain/ui/sleep_forecast/sleep_forecast_screen.dart';
import 'package:loving_brain/ui/sleep_pattern/bloc/sleep_pattern_cubit.dart';
import 'package:loving_brain/ui/sleep_pattern/sleep_pattern_screen.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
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

  group('Phase B Sleep Redesign (Forecast, Pattern, Add Sleep Popup)', () {
    test(
      'SleepPatternCubit never invents bedtimes when empty and computes real earliest/latest bedtimes',
      () {
        final SleepPatternCubit cubit = SleepPatternCubit();

        cubit.applyLoadedSleepLogs(
          childName: 'Aarav',
          sleepLogs: const <SleepLogModel>[],
        );
        expect(cubit.state.hasData, isFalse);
        expect(cubit.state.earliestBedtime, isEmpty);
        expect(cubit.state.latestBedtime, isEmpty);

        final DateTime now = DateTime.now();
        final List<SleepLogModel> logs = <SleepLogModel>[
          SleepLogModel(
            id: 's1',
            date: now.subtract(const Duration(days: 2)),
            bedTime: DateTime(now.year, now.month, now.day - 2, 19, 45),
            wakeTime: DateTime(now.year, now.month, now.day - 1, 6, 30),
            durationMinutes: 645,
          ),
          SleepLogModel(
            id: 's2',
            date: now.subtract(const Duration(days: 1)),
            bedTime: DateTime(now.year, now.month, now.day - 1, 20, 45),
            wakeTime: DateTime(now.year, now.month, now.day, 6, 45),
            durationMinutes: 600,
          ),
          SleepLogModel(
            id: 'nap1',
            date: now,
            bedTime: DateTime(now.year, now.month, now.day, 13, 0),
            wakeTime: DateTime(now.year, now.month, now.day, 13, 0),
            isExplicitNap: true,
            isStillSleeping: true,
          ),
        ];

        cubit.applyLoadedSleepLogs(childName: 'Aarav', sleepLogs: logs);
        expect(cubit.state.hasData, isTrue);
        expect(cubit.state.earliestBedtime, '7:45 PM');
        expect(cubit.state.latestBedtime, '8:45 PM');
        cubit.close();
      },
    );

    testWidgets(
      'SleepForecastScreen matches Page 5 simplified layout and hides forecast window when no sleep logs exist',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final DateTime now = DateTime.now();
        final _StubSleepForecastCubit cubit = _StubSleepForecastCubit()
          ..changeProps(
            childName: 'Aarav',
            hasRealLogs: true,
            windowStart: '7:45 PM',
            windowEnd: '8:15 PM',
            bedtimeEstimate: '8:00 PM',
            lastNapLog: SleepLogModel(
              id: 'nap1',
              date: now,
              bedTime: DateTime(now.year, now.month, now.day, 13, 15),
              wakeTime: DateTime(now.year, now.month, now.day, 14, 15),
              isExplicitNap: true,
              durationMinutes: 60,
            ),
          );
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<SleepForecastCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                home: const SleepForecastScreen(),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sleep'), findsOneWidget);
        expect(find.text('Sleep Forecast'), findsOneWidget);
        expect(find.text('7:45 PM – 8:15 PM'), findsOneWidget);
        expect(
          find.text('Likely bedtime · Estimate may change.'),
          findsOneWidget,
        );
        expect(find.text('Last nap'), findsOneWidget);
        expect(find.text('Edit'), findsOneWidget);
        expect(find.text('Add sleep'), findsOneWidget);
        expect(find.text('Tonight’s plan'), findsOneWidget);
        expect(find.textContaining('Sleep this week'), findsOneWidget);

        // Old V1 clutter must stay removed.
        expect(find.text('View details'), findsNothing);
        expect(find.text('Why this window'), findsNothing);

        // Missing sleep logs should prompt for an update instead of showing a precise forecast.
        cubit.changeProps(hasRealLogs: false);
        await tester.pumpAndSettle();
        expect(find.text('Let’s learn your child’s sleep'), findsOneWidget);
        expect(
          find.text('Add a sleep update to see a likely bedtime window.'),
          findsOneWidget,
        );
        expect(find.text('7:45 PM – 8:15 PM'), findsNothing);
      },
    );

    testWidgets(
      'AddSleepPopupSheet toggles Still sleeping to hide Woke up at',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _StubTodayCubit todayCubit = _StubTodayCubit();
        addTearDown(todayCubit.close);

        await tester.pumpWidget(
          BlocProvider<TodayCubit>.value(
            value: todayCubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                home: Builder(
                  builder: (BuildContext context) {
                    return Scaffold(
                      body: Center(
                        child: ElevatedButton(
                          onPressed: () => showPhaseBAddSleepSheet(context),
                          child: const Text('Open Sleep'),
                        ),
                      ),
                    );
                  },
                ),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Sleep'));
        await tester.pumpAndSettle();

        expect(find.text('Nap'), findsOneWidget);
        expect(find.text('Night sleep'), findsOneWidget);
        expect(find.text('Fell asleep at'), findsOneWidget);
        expect(find.text('Still sleeping'), findsOneWidget);
        expect(find.text('Woke up at'), findsOneWidget);
        expect(find.byType(Checkbox), findsNothing);
        expect(find.byIcon(Icons.check_rounded), findsNothing);

        await tester.tap(find.text('Still sleeping'));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.check_rounded), findsOneWidget);
        expect(find.text('Woke up at'), findsNothing);

        await tester.tap(find.text('Still sleeping'));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.check_rounded), findsNothing);
        expect(find.text('Woke up at'), findsOneWidget);
      },
    );

    testWidgets(
      'SleepPatternScreen displays earliest/latest bedtimes, expandable entries, and flag-gated Rest Together',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final DateTime now = DateTime.now();
        final _StubSleepPatternCubit cubit = _StubSleepPatternCubit()
          ..applyLoadedSleepLogs(
            childName: 'Aarav',
            sleepLogs: <SleepLogModel>[
              SleepLogModel(
                id: 's1',
                date: now.subtract(const Duration(days: 1)),
                bedTime: DateTime(now.year, now.month, now.day - 1, 19, 30),
                wakeTime: DateTime(now.year, now.month, now.day, 6, 30),
                durationMinutes: 660,
              ),
              SleepLogModel(
                id: 's2',
                date: now,
                bedTime: DateTime(now.year, now.month, now.day, 20, 15),
                wakeTime: DateTime(now.year, now.month, now.day + 1, 6, 30),
                durationMinutes: 615,
              ),
            ],
          );
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<SleepPatternCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                home: const SleepPatternScreen(),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Earliest bedtime'), findsOneWidget);
        expect(find.text('Latest bedtime'), findsOneWidget);
        expect(find.text('7:30 PM'), findsOneWidget);
        expect(find.text('8:15 PM'), findsOneWidget);
        expect(find.text('See all sleep entries'), findsOneWidget);
        expect(find.text('What you can try'), findsOneWidget);
        expect(find.text('Rest Together'), findsNothing);

        await tester.tap(find.text('See all sleep entries'));
        await tester.pumpAndSettle();
        expect(find.text('Edit'), findsAtLeastNWidgets(1));
      },
    );
  });

  group('Phase B Feeding Tracking Feature', () {
    test(
      'FeedingLogModel roundtrip and formatDetailSummary across all 3 types',
      () {
        final DateTime now = DateTime(2026, 12, 18, 10, 30);

        final FeedingLogModel bf = FeedingLogModel(
          id: 'f1',
          type: FeedingType.breastfeed,
          timestamp: now,
          breastSide: BreastSide.left,
          durationMinutes: 15,
          caregiverName: 'Meera',
        );
        final FeedingLogModel bfDecoded = FeedingLogModel.fromMap(
          bf.toMap(),
          id: 'f1',
        );
        expect(bfDecoded.type, FeedingType.breastfeed);
        expect(bfDecoded.breastSide, BreastSide.left);
        expect(bfDecoded.durationMinutes, 15);
        expect(bfDecoded.formatDetailSummary(), 'Left side · 15 min');

        final FeedingLogModel bottle = FeedingLogModel(
          id: 'f2',
          type: FeedingType.bottle,
          timestamp: now,
          milkType: MilkType.formula,
          bottleAmountMl: 120,
        );
        final FeedingLogModel bottleDecoded = FeedingLogModel.fromMap(
          bottle.toMap(),
          id: 'f2',
        );
        expect(bottleDecoded.milkType, MilkType.formula);
        expect(bottleDecoded.bottleAmountMl, 120);
        expect(bottleDecoded.formatDetailSummary(), '120 ml · Formula');

        final FeedingLogModel food = FeedingLogModel(
          id: 'f3',
          type: FeedingType.food,
          timestamp: now,
          mealType: MealType.lunch,
          foodItems: const <String>['Khichdi', 'Curd'],
          foodAmount: FoodAmount.most,
        );
        final FeedingLogModel foodDecoded = FeedingLogModel.fromMap(
          food.toMap(),
          id: 'f3',
        );
        expect(foodDecoded.mealType, MealType.lunch);
        expect(foodDecoded.foodItems, <String>['Khichdi', 'Curd']);
        expect(foodDecoded.formatDetailSummary(), 'Khichdi, Curd · Most');
      },
    );

    test(
      'FeedingCubit summarizes weekly counts, last bottle, and date-filtered history',
      () {
        final DateTime now = DateTime.now();
        final FeedingCubit cubit = FeedingCubit();
        cubit.changeProps(
          selectedHistoryDate: DateTime(now.year, now.month, now.day),
        );
        cubit.applyLoadedLogs(<FeedingLogModel>[
          FeedingLogModel(
            id: '1',
            type: FeedingType.breastfeed,
            timestamp: now.subtract(const Duration(minutes: 20)),
            breastSide: BreastSide.right,
            durationMinutes: 12,
          ),
          FeedingLogModel(
            id: '2',
            type: FeedingType.bottle,
            timestamp: now.subtract(const Duration(hours: 3)),
            milkType: MilkType.breastMilk,
            bottleAmountMl: 110,
          ),
          FeedingLogModel(
            id: '3',
            type: FeedingType.food,
            timestamp: now.subtract(const Duration(days: 2)),
            mealType: MealType.breakfast,
            foodItems: const <String>['Idli'],
          ),
        ]);

        expect(cubit.state.weeklyBreastfeeds, 1);
        expect(cubit.state.weeklyBottles, 1);
        expect(cubit.state.weeklyMealsSnacks, 1);
        expect(cubit.latestFeed?.id, '1');
        expect(cubit.lastBottleFeed?.bottleAmountMl, 110);
        expect(cubit.lastBreastSideLabel, 'Right');
        expect(cubit.logsForSelectedDate().length, 2);
        cubit.close();
      },
    );

    testWidgets(
      'FeedingHomeScreen, AddFeedingSheet tabs, and FeedingHistoryScreen render cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final DateTime now = DateTime.now();
        final _StubFeedingCubit cubit = _StubFeedingCubit()
          ..changeProps(
            childName: 'Aarav',
            childAgeMonths: 10,
            selectedHistoryDate: DateTime(now.year, now.month, now.day),
          )
          ..applyLoadedLogs(<FeedingLogModel>[
            FeedingLogModel(
              id: 'b1',
              type: FeedingType.bottle,
              timestamp: now.subtract(const Duration(hours: 1)),
              milkType: MilkType.formula,
              bottleAmountMl: 120,
              caregiverName: 'Meera',
            ),
          ]);
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<FeedingCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                home: const FeedingHomeScreen(),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Feeding'), findsOneWidget);
        expect(find.textContaining('Last feeding'), findsOneWidget);
        expect(find.text('Need help with feeding?'), findsOneWidget);

        await tester.tap(find.textContaining('Explore food ideas'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Food ideas'), findsOneWidget);
        Navigator.of(tester.element(find.textContaining('Food ideas'))).pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text('+ Add feeding'));
        await tester.pumpAndSettle();
        expect(find.text('Breastfeed'), findsOneWidget);
        expect(find.text('Bottle'), findsOneWidget);
        expect(find.text('Food'), findsOneWidget);

        await tester.tap(find.text('Food'));
        await tester.pumpAndSettle();
        expect(find.text('Khichdi'), findsOneWidget);
        Navigator.of(tester.element(find.text('Khichdi'))).pop();
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          BlocProvider<FeedingCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                home: const FeedingHistoryScreen(),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('This week'), findsOneWidget);
        expect(find.text('Breastfeeds'), findsOneWidget);
        expect(find.text('Bottles'), findsOneWidget);
        expect(find.text('Meals / snacks'), findsOneWidget);
      },
    );
  });

  group('Phase B Health Hub, Symptom Log & History', () {
    test(
      'HealthCubit.isUrgentRedFlag catches high fever and breathing distress',
      () {
        expect(
          HealthCubit.isUrgentRedFlag(
            issues: const <String>['Fever'],
            temperatureCelsius: 40.2,
            notes: '',
          ),
          isTrue,
        );
        expect(
          HealthCubit.isUrgentRedFlag(
            issues: const <String>['Difficulty breathing'],
            temperatureCelsius: null,
            notes: '',
          ),
          isTrue,
        );
        expect(
          HealthCubit.isUrgentRedFlag(
            issues: const <String>['Fever'],
            temperatureCelsius: 38.2,
            notes: 'mild warmth',
          ),
          isFalse,
        );
      },
    );

    testWidgets(
      'HealthHomeScreen, RecordSymptomSheet fever stepper, and HealthHistoryScreen render properly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _StubHealthCubit cubit = _StubHealthCubit()
          ..changeProps(
            childName: 'Aarav',
            logs: <HealthLogModel>[
              HealthLogModel(
                id: 'h1',
                issues: const <String>['Fever'],
                notes: 'Warm forehead',
                timestamp: DateTime.now(),
                temperatureCelsius: 38.4,
                onsetLabel: 'Started today',
                caregiverName: 'Meera',
              ),
            ],
          );
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<HealthCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                home: const HealthHomeScreen(),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Quick health update'), findsOneWidget);
        expect(find.text('Fever'), findsAtLeastNWidgets(1));
        expect(find.text('Cough'), findsOneWidget);
        expect(find.text('Doctor visit summary'), findsOneWidget);

        await tester.tap(find.text('Fever').first);
        await tester.pumpAndSettle();
        expect(find.text('Record fever'), findsOneWidget);
        expect(find.textContaining('°C'), findsOneWidget);

        Navigator.of(tester.element(find.text('Record fever'))).pop();
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          BlocProvider<HealthCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                home: const HealthHistoryScreen(),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Health history'), findsOneWidget);
        expect(find.textContaining('Started today'), findsOneWidget);
      },
    );
  });

  group('Phase B Behaviour Hub, Calming Steps & Still Struggling', () {
    test(
      'BehaviourCubit hides patterns under 5 logs and generates plain-language insights with >= 5 logs',
      () {
        final DateTime now = DateTime.now();
        final BehaviourCubit cubit = BehaviourCubit();

        cubit.applyLoadedLogs(<TantrumLogModel>[
          TantrumLogModel(
            id: 't1',
            whatHappened: 'Cry before bed',
            timestamp: DateTime(now.year, now.month, now.day, 18, 0),
            intensity: 3.0,
            triggers: const <String>['Tired'],
            whatHelped: 'Holding close',
          ),
        ]);
        expect(cubit.state.hasSufficientPatterns, isFalse);

        final List<TantrumLogModel> clustered = List<TantrumLogModel>.generate(
          5,
          (int i) => TantrumLogModel(
            id: 'e$i',
            whatHappened: 'Evening fussiness',
            timestamp: DateTime(now.year, now.month, now.day - i, 18, 30),
            intensity: 4.0,
            triggers: const <String>['Tired'],
            whatHelped: i < 3 ? 'Quiet space' : 'Distraction',
          ),
        );
        cubit.applyLoadedLogs(clustered);

        expect(cubit.state.hasSufficientPatterns, isTrue);
        expect(cubit.state.timePatternTitle, 'Evenings have been harder');
        expect(cubit.state.whatHelpedSummary, 'Quiet space · recorded 3 times');
        cubit.close();
      },
    );

    testWidgets(
      'BehaviourHomeScreen, BehaviourCalmingScreen, BehaviourStillStrugglingScreen (Coming soon 1:1 experts), and BehaviourHistoryScreen render accurately',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _StubBehaviourCubit cubit = _StubBehaviourCubit()
          ..changeProps(childName: 'Aarav');
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<BehaviourCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                home: const BehaviourHomeScreen(),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Help my child calm down'), findsOneWidget);
        expect(find.text('Log a difficult moment'), findsOneWidget);
        expect(find.text('Patterns you’ve noticed'), findsOneWidget);
        expect(find.text('History'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) =>
                const MaterialApp(home: BehaviourCalmingScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Let’s take a moment'), findsOneWidget);

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) =>
                const MaterialApp(home: BehaviourStillStrugglingScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Still struggling?'), findsOneWidget);
        expect(find.text('Coming soon'), findsOneWidget);
        expect(find.text('Booking not yet available'), findsOneWidget);
        expect(find.text('Worried about safety?'), findsOneWidget);

        await tester.pumpWidget(
          BlocProvider<BehaviourCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                home: const BehaviourHistoryScreen(),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Behaviour history'), findsOneWidget);
      },
    );
  });

  group(
    'Phase B Clinic Care Pass, Past Visits, Visit Summary & Standalone Vaccination',
    () {
      test(
        'PreOpdFormatter.summarizeLast7Days accurately reports empty vs real logs without inventing data',
        () {
          final DateTime now = DateTime(2026, 12, 18, 12, 0);
          final PreOpdSevenDayHighlights empty =
              PreOpdFormatter.summarizeLast7Days(
                sleepLogs: const <SleepLogModel>[],
                feedingLogs: const <FeedingLogModel>[],
                healthLogs: const <HealthLogModel>[],
                behaviourLogs: const <TantrumLogModel>[],
                now: now,
              );
          expect(
            empty.sleepLine,
            'No sleep updates logged in the last 7 days.',
          );
          expect(
            empty.feedingLine,
            'No feeding updates logged in the last 7 days.',
          );
          expect(
            empty.healthLine,
            'No health symptoms logged in the last 7 days.',
          );

          final PreOpdSevenDayHighlights filled =
              PreOpdFormatter.summarizeLast7Days(
                sleepLogs: <SleepLogModel>[
                  SleepLogModel(
                    id: 's1',
                    date: now.subtract(const Duration(days: 1)),
                    bedTime: now.subtract(const Duration(days: 1)),
                    wakeTime: now,
                    isNightWaking: true,
                  ),
                ],
                feedingLogs: <FeedingLogModel>[
                  FeedingLogModel(
                    id: 'f1',
                    type: FeedingType.bottle,
                    timestamp: now.subtract(const Duration(hours: 4)),
                  ),
                ],
                healthLogs: <HealthLogModel>[
                  HealthLogModel(
                    id: 'h1',
                    issues: const <String>['Fever'],
                    notes: '',
                    timestamp: now.subtract(const Duration(days: 1)),
                    temperatureCelsius: 38.5,
                  ),
                ],
                behaviourLogs: const <TantrumLogModel>[],
                now: now,
              );
          expect(filled.sleepLine, contains('1 sleep logs recorded'));
          expect(filled.sleepLine, contains('Woke during 1 night'));
          expect(filled.feedingLine, contains('1 feeding'));
          expect(filled.healthLine, contains('Fever'));
        },
      );

      testWidgets(
        'PreOpdBriefScreen shows Visit summary, Question for your doctor, and Share summary',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          final _StubPreOpdBriefCubit cubit = _StubPreOpdBriefCubit()
            ..changeProps(
              childName: 'Aarav',
              sleepObservation: '2 sleep updates logged in the last 7 days.',
              feedingObservation: '3 bottles logged.',
              healthObservation: 'Fever 38.5°C',
              topQuestion: 'Should we repeat ear check?',
            );
          addTearDown(cubit.close);

          await tester.pumpWidget(
            BlocProvider<PreOpdBriefCubit>.value(
              value: cubit,
              child: ScreenUtilInit(
                designSize: const Size(390, 844),
                builder: (_, _) => MaterialApp(
                  home: const PreOpdBriefScreen(),
                  builder: EasyLoading.init(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Visit summary'), findsOneWidget);
          expect(find.text('Question for your doctor'), findsOneWidget);
          expect(find.text('Share summary'), findsOneWidget);
          expect(find.text('Should we repeat ear check?'), findsOneWidget);
        },
      );

      testWidgets(
        'ClinicCarePassScreen separates doctor-suggested date from confirmed appointment and PastVisitsScreen shows disclaimer',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          final _StubCareTimelineCubit cubit = _StubCareTimelineCubit()
            ..changeProps(
              childName: 'Aarav',
              snapshot: CarePartnerSnapshot(
                carePass: CarePassModel(
                  familyId: 'f1',
                  passType: CarePassType.clinicSponsored,
                  status: CarePassStatus.active,
                  clinicPartnerId: 'c1',
                  expiresAt: DateTime(2027, 3, 1),
                ),
                clinicPartner: const ClinicPartnerModel(
                  clinicPartnerId: 'c1',
                  name: 'Rainbow Clinic',
                  doctorName: 'Dr. Nair',
                ),
                visits: <ClinicVisitModel>[
                  ClinicVisitModel(
                    visitId: 'v1',
                    familyId: 'f1',
                    childId: 'child1',
                    title: 'Fever check',
                    completedAt: DateTime(2026, 12, 10),
                    suggestedNextVisitAt: DateTime(2026, 12, 24),
                    status: 'completed',
                    source: 'parent',
                    doctorAdvice: 'Hydration and rest',
                  ),
                ],
              ),
            );
          addTearDown(cubit.close);

          await tester.pumpWidget(
            BlocProvider<CareTimelineCubit>.value(
              value: cubit,
              child: ScreenUtilInit(
                designSize: const Size(390, 844),
                builder: (_, _) => MaterialApp(
                  home: const ClinicCarePassScreen(),
                  builder: EasyLoading.init(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Clinic Care Pass'), findsOneWidget);
          expect(find.text('Date suggested by your doctor'), findsOneWidget);
          expect(find.text('Added by you'), findsOneWidget);
          expect(find.text('No appointment saved'), findsOneWidget);

          await tester.pumpWidget(
            BlocProvider<CareTimelineCubit>.value(
              value: cubit,
              child: ScreenUtilInit(
                designSize: const Size(390, 844),
                builder: (_, _) => MaterialApp(
                  home: const PastVisitsScreen(),
                  builder: EasyLoading.init(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Past visits'), findsOneWidget);
          expect(find.text('Fever check'), findsOneWidget);
          expect(
            find.text('These are your own notes, not official clinic records.'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'VaccinationScreen handles Schedule/My records tabs, Direct vs Care Pass CTA, and 3 explicit Record choices',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          final ChildCareEventModel stage = ChildCareEventModel(
            childId: 'child1',
            familyId: 'f1',
            careEventId: 'ev_14w',
            careEventType: 'vaccination',
            displayLabel: '14 Weeks',
            recommendedWindowStart: DateTime(2026, 12, 20),
            items: const <RoutineVaccineItemModel>[
              RoutineVaccineItemModel(
                doseId: 'penta_3',
                displayName: 'Pentavalent 3',
              ),
            ],
          );

          final _StubCareTimelineCubit directCubit = _StubCareTimelineCubit()
            ..changeProps(
              childName: 'Aarav',
              snapshot: CarePartnerSnapshot(
                carePass: const CarePassModel(
                  familyId: 'f1',
                  passType: CarePassType.directFree,
                  status: CarePassStatus.directFree,
                ),
                careEvents: <ChildCareEventModel>[stage],
              ),
            );
          addTearDown(directCubit.close);

          await tester.pumpWidget(
            BlocProvider<CareTimelineCubit>.value(
              value: directCubit,
              child: ScreenUtilInit(
                designSize: const Size(390, 844),
                builder: (_, _) => MaterialApp(
                  home: const VaccinationScreen(),
                  builder: EasyLoading.init(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Vaccination'), findsOneWidget);
          expect(find.text('Schedule'), findsOneWidget);
          expect(find.text('My records'), findsOneWidget);
          expect(find.text('View upcoming vaccines'), findsOneWidget);
          expect(find.text('Book clinic visit'), findsNothing);

          await tester.tap(find.text('View upcoming vaccines'));
          await tester.pumpAndSettle();
          expect(find.text('Pentavalent 3'), findsOneWidget);
          await tester.tap(find.text('Record vaccination'));
          await tester.pumpAndSettle();

          expect(find.text('Dose received'), findsOneWidget);
          expect(find.text('Appointment scheduled'), findsOneWidget);
          expect(find.text('Not sure'), findsOneWidget);

          Navigator.of(tester.element(find.text('Dose received'))).pop();
          await tester.pumpAndSettle();

          final _StubCareTimelineCubit clinicCubit = _StubCareTimelineCubit()
            ..changeProps(
              childName: 'Aarav',
              snapshot: CarePartnerSnapshot(
                carePass: CarePassModel(
                  familyId: 'f1',
                  passType: CarePassType.clinicSponsored,
                  status: CarePassStatus.active,
                  clinicPartnerId: 'c1',
                  expiresAt: DateTime(2027, 3, 1),
                ),
                clinicPartner: const ClinicPartnerModel(
                  clinicPartnerId: 'c1',
                  name: 'Rainbow Clinic',
                  doctorName: 'Dr. Nair',
                ),
                careEvents: <ChildCareEventModel>[stage],
              ),
            );
          addTearDown(clinicCubit.close);

          await tester.pumpWidget(
            BlocProvider<CareTimelineCubit>.value(
              value: clinicCubit,
              child: ScreenUtilInit(
                designSize: const Size(390, 844),
                builder: (_, _) => MaterialApp(
                  home: const VaccinationScreen(),
                  builder: EasyLoading.init(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Book clinic visit'), findsOneWidget);
          expect(find.text('Rainbow Clinic'), findsOneWidget);
          await tester.tap(find.text('My records'));
          await tester.pumpAndSettle();
          expect(find.text('Digital vaccination card'), findsOneWidget);
        },
      );
    },
  );
}

class _StubTodayCubit extends TodayCubit {
  @override
  Future<void> init() async {}
}

class _StubSleepForecastCubit extends SleepForecastCubit {
  @override
  Future<void> init() async {}
}

class _StubSleepPatternCubit extends SleepPatternCubit {
  @override
  Future<void> init() async {}
}

class _StubFeedingCubit extends FeedingCubit {
  @override
  Future<void> init() async {}
}

class _StubHealthCubit extends HealthCubit {
  @override
  Future<void> init() async {}
}

class _StubBehaviourCubit extends BehaviourCubit {
  @override
  Future<void> init() async {}
}

class _StubPreOpdBriefCubit extends PreOpdBriefCubit {
  @override
  Future<void> init() async {}
}

class _StubCareTimelineCubit extends CareTimelineCubit {
  @override
  Future<void> init({bool syncSchedule = true}) async {}
}
