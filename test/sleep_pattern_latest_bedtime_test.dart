import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/ui/sleep_pattern/bloc/sleep_pattern_cubit.dart';
import 'package:loving_brain/ui/sleep_pattern/sleep_pattern_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubSleepPatternCubit extends SleepPatternCubit {
  @override
  Future<void> init() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init();
  });

  group('SleepPatternCubit latest bedtime nearest to current date', () {
    test(
      'keeps 1 Jan night sleep as latestBedtime when 31 Dec sleep is backfilled later',
      () {
        final DateTime now = DateTime(2027, 1, 2, 11, 2);
        final SleepPatternCubit cubit = SleepPatternCubit();

        final SleepLogModel backfilledDec31 = SleepLogModel(
          id: 'dec31',
          date: DateTime(2026, 12, 31),
          bedTime: DateTime(2026, 12, 31, 22, 0),
          wakeTime: DateTime(2027, 1, 1, 7, 0),
          durationMinutes: 540,
          createdAt: DateTime(2027, 1, 2, 10, 55),
        );
        final SleepLogModel jan1Night = SleepLogModel(
          id: 'jan1',
          date: DateTime(2027, 1, 1),
          bedTime: DateTime(2027, 1, 1, 20, 30),
          wakeTime: DateTime(2027, 1, 2, 6, 30),
          durationMinutes: 600,
          createdAt: DateTime(2027, 1, 2, 7, 0),
        );
        final SleepLogModel dec30Night = SleepLogModel(
          id: 'dec30',
          date: DateTime(2026, 12, 30),
          bedTime: DateTime(2026, 12, 30, 19, 30),
          wakeTime: DateTime(2026, 12, 31, 6, 15),
          durationMinutes: 645,
          createdAt: DateTime(2026, 12, 31, 6, 30),
        );

        cubit.applyLoadedSleepLogs(
          childName: 'Aarav',
          sleepLogs: <SleepLogModel>[backfilledDec31, dec30Night, jan1Night],
          now: now,
        );

        expect(cubit.state.earliestBedtime, equals('7:30 PM'));
        expect(cubit.state.latestBedtime, equals('8:30 PM'));
        expect(
          cubit.state.recordedSleepLogs
              .map((SleepLogModel l) => l.id)
              .toList(),
          equals(<String?>['jan1', 'dec31', 'dec30']),
        );

        cubit.close();
      },
    );

    test(
      'selects after-midnight 1 Jan night sleep and ignores daytime naps for latestBedtime',
      () {
        final DateTime now = DateTime(2027, 1, 2, 11, 2);
        final SleepPatternCubit cubit = SleepPatternCubit();

        final SleepLogModel dec31Night = SleepLogModel(
          id: 'dec31',
          date: DateTime(2026, 12, 31),
          bedTime: DateTime(2026, 12, 31, 23, 0),
          wakeTime: DateTime(2027, 1, 1, 6, 45),
          durationMinutes: 465,
        );
        final SleepLogModel jan1AfterMidnight = SleepLogModel(
          id: 'jan1_late',
          date: DateTime(2027, 1, 2),
          bedTime: DateTime(2027, 1, 2, 0, 30),
          wakeTime: DateTime(2027, 1, 2, 7, 15),
          durationMinutes: 405,
        );
        final SleepLogModel jan2Nap = SleepLogModel(
          id: 'nap_today',
          date: DateTime(2027, 1, 2),
          bedTime: DateTime(2027, 1, 2, 9, 45),
          wakeTime: DateTime(2027, 1, 2, 10, 30),
          isExplicitNap: true,
          durationMinutes: 45,
        );

        cubit.applyLoadedSleepLogs(
          childName: 'Aarav',
          sleepLogs: <SleepLogModel>[dec31Night, jan2Nap, jan1AfterMidnight],
          now: now,
        );

        expect(cubit.state.earliestBedtime, equals('11:00 PM'));
        expect(cubit.state.latestBedtime, equals('12:30 AM'));

        cubit.close();
      },
    );

    testWidgets(
      'SleepPatternScreen displays nearest night bedtime in Latest bedtime card',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final DateTime now = DateTime(2027, 1, 2, 11, 2);
        final _StubSleepPatternCubit cubit = _StubSleepPatternCubit()
          ..applyLoadedSleepLogs(
            childName: 'Aarav',
            sleepLogs: <SleepLogModel>[
              SleepLogModel(
                id: 'dec31',
                date: DateTime(2026, 12, 31),
                bedTime: DateTime(2026, 12, 31, 22, 15),
                wakeTime: DateTime(2027, 1, 1, 7, 0),
                durationMinutes: 525,
                createdAt: DateTime(2027, 1, 2, 11, 0),
              ),
              SleepLogModel(
                id: 'dec30',
                date: DateTime(2026, 12, 30),
                bedTime: DateTime(2026, 12, 30, 19, 45),
                wakeTime: DateTime(2026, 12, 31, 6, 15),
                durationMinutes: 630,
              ),
              SleepLogModel(
                id: 'jan1',
                date: DateTime(2027, 1, 1),
                bedTime: DateTime(2027, 1, 1, 20, 30),
                wakeTime: DateTime(2027, 1, 2, 6, 30),
                durationMinutes: 600,
              ),
            ],
            now: now,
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
        expect(find.text('7:45 PM'), findsOneWidget);
        expect(find.text('8:30 PM'), findsOneWidget);
        expect(find.text('10:15 PM'), findsNothing);
      },
    );
  });
}
