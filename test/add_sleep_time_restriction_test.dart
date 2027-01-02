import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/ui/sleep_forecast/sheets/add_sleep_popup_sheet.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/widget/app_time_picker_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubTodayCubit extends TodayCubit {
  @override
  Future<void> init() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init();
  });

  group('isSelectedDateTimeInFuture', () {
    final DateTime fixedNow = DateTime(2027, 1, 2, 10, 47, 35);

    test('allows any time on a previous calendar day', () {
      expect(
        isSelectedDateTimeInFuture(
          selectedDate: DateTime(2027, 1, 1),
          selectedTime: const TimeOfDay(hour: 23, minute: 59),
          now: fixedNow,
        ),
        isFalse,
      );
    });

    test('allows past times and exact current minute on today', () {
      expect(
        isSelectedDateTimeInFuture(
          selectedDate: DateTime(2027, 1, 2),
          selectedTime: const TimeOfDay(hour: 10, minute: 15),
          now: fixedNow,
        ),
        isFalse,
      );
      expect(
        isSelectedDateTimeInFuture(
          selectedDate: DateTime(2027, 1, 2),
          selectedTime: const TimeOfDay(hour: 10, minute: 47),
          now: fixedNow,
        ),
        isFalse,
      );
    });

    test('flags next minute and later hours on today as future', () {
      expect(
        isSelectedDateTimeInFuture(
          selectedDate: DateTime(2027, 1, 2),
          selectedTime: const TimeOfDay(hour: 10, minute: 48),
          now: fixedNow,
        ),
        isTrue,
      );
      expect(
        isSelectedDateTimeInFuture(
          selectedDate: DateTime(2027, 1, 2),
          selectedTime: const TimeOfDay(hour: 14, minute: 0),
          now: fixedNow,
        ),
        isTrue,
      );
    });
  });

  group('AppTimePickerDialog future time restriction', () {
    testWidgets(
      'disables OK and displays app error theme message when future time is chosen in dial or input mode',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final DateTime fixedNow = DateTime(2027, 1, 2, 10, 47);
        TimeOfDay? pickedResult;

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) => MaterialApp(
              home: Builder(
                builder: (BuildContext context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        pickedResult = await showAppTimePicker(
                          context: context,
                          initialTime: const TimeOfDay(hour: 10, minute: 15),
                          selectedDate: DateTime(2027, 1, 2),
                          nowProvider: () => fixedNow,
                          use24HourFormat: false,
                          futureErrorMessage:
                              'Fell asleep time cannot be in the future.',
                        );
                      },
                      child: const Text('Pick Time'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pick Time'));
        await tester.pumpAndSettle();

        expect(find.text('Select time'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('app_time_picker_error_box')),
          findsNothing,
        );

        // Switch to PM -> 10:15 PM is in the future relative to 10:47 AM.
        await tester.tap(find.text('PM'));
        await tester.pumpAndSettle();

        final Finder errorBox = find.byKey(
          const ValueKey<String>('app_time_picker_error_box'),
        );
        expect(errorBox, findsOneWidget);
        expect(
          find.text('Fell asleep time cannot be in the future.'),
          findsOneWidget,
        );

        final Container errorContainer = tester.widget<Container>(errorBox);
        final BoxDecoration decoration =
            errorContainer.decoration! as BoxDecoration;
        expect(decoration.color, equals(const Color(0xFFFBE9E7)));

        final Text errorTextWidget = tester.widget<Text>(
          find.text('Fell asleep time cannot be in the future.'),
        );
        expect(errorTextWidget.style?.color, equals(const Color(0xFFD84315)));

        final TextButton okButton = tester.widget<TextButton>(
          find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
        );
        expect(okButton.onPressed, isNull);

        // Tapping OK while restricted must NOT close the dialog.
        await tester.tap(
          find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Select time'), findsOneWidget);
        expect(pickedResult, isNull);

        // Switch to keyboard input mode and enter an invalid future AM time (11:30 AM).
        await tester.tap(
          find.byKey(const ValueKey<String>('app_time_picker_mode_toggle')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('AM'));
        await tester.pumpAndSettle();
        expect(errorBox, findsNothing);

        await tester.enterText(
          find.byKey(const ValueKey<String>('app_time_picker_hour_field')),
          '11',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('app_time_picker_minute_field')),
          '30',
        );
        await tester.pumpAndSettle();

        expect(errorBox, findsOneWidget);
        expect(
          tester
              .widget<TextButton>(
                find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
              )
              .onPressed,
          isNull,
        );

        // Enter out-of-range hour (99) -> shows invalid time error and disables OK.
        await tester.enterText(
          find.byKey(const ValueKey<String>('app_time_picker_hour_field')),
          '99',
        );
        await tester.pumpAndSettle();
        expect(errorBox, findsOneWidget);
        expect(find.text('Enter a valid time'), findsOneWidget);
        expect(
          tester
              .widget<TextButton>(
                find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
              )
              .onPressed,
          isNull,
        );

        // Enter a valid past time (09:25 AM) -> error clears and OK works.
        await tester.enterText(
          find.byKey(const ValueKey<String>('app_time_picker_hour_field')),
          '09',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('app_time_picker_minute_field')),
          '25',
        );
        await tester.pumpAndSettle();

        expect(errorBox, findsNothing);
        await tester.tap(
          find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
        );
        await tester.pumpAndSettle();

        expect(pickedResult, equals(const TimeOfDay(hour: 9, minute: 25)));
      },
    );

    testWidgets(
      'dial tap to future hour shows error and restricts OK until past hour is tapped',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final DateTime fixedNow = DateTime(2027, 1, 2, 10, 47);
        TimeOfDay? pickedResult;

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) => MaterialApp(
              home: Builder(
                builder: (BuildContext context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        pickedResult = await showAppTimePicker(
                          context: context,
                          initialTime: const TimeOfDay(hour: 10, minute: 15),
                          selectedDate: DateTime(2027, 1, 2),
                          nowProvider: () => fixedNow,
                          use24HourFormat: false,
                          futureErrorMessage:
                              'Wake time cannot be in the future.',
                        );
                      },
                      child: const Text('Pick Dial Time'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pick Dial Time'));
        await tester.pumpAndSettle();

        final Finder dialFinder = find.byKey(
          const ValueKey<String>('app_time_picker_dial'),
        );
        final Offset dialCenter = tester.getCenter(dialFinder);

        // Tap 11 o'clock on the dial -> 11:15 AM (future relative to 10:47 AM).
        await tester.tapAt(Offset(dialCenter.dx - 42.5, dialCenter.dy - 73.6));
        await tester.pumpAndSettle();

        expect(find.text('Wake time cannot be in the future.'), findsOneWidget);
        expect(
          tester
              .widget<TextButton>(
                find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
              )
              .onPressed,
          isNull,
        );

        // Tap hour box ('11') to select hour again, then tap 9 o'clock -> 9:15 AM.
        await tester.tap(find.text('11'));
        await tester.pumpAndSettle();
        final Offset updatedDialCenter = tester.getCenter(dialFinder);
        await tester.tapAt(
          Offset(updatedDialCenter.dx - 85.0, updatedDialCenter.dy),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('app_time_picker_error_box')),
          findsNothing,
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
        );
        await tester.pumpAndSettle();

        expect(pickedResult, equals(const TimeOfDay(hour: 9, minute: 15)));
      },
    );

    testWidgets('allows late evening time when selected date is yesterday', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final DateTime fixedNow = DateTime(2027, 1, 2, 10, 47);
      TimeOfDay? pickedResult;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            home: Builder(
              builder: (BuildContext context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      pickedResult = await showAppTimePicker(
                        context: context,
                        initialTime: const TimeOfDay(hour: 22, minute: 30),
                        selectedDate: DateTime(2027, 1, 1),
                        nowProvider: () => fixedNow,
                        use24HourFormat: false,
                      );
                    },
                    child: const Text('Pick Yesterday'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pick Yesterday'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('app_time_picker_error_box')),
        findsNothing,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
      );
      await tester.pumpAndSettle();

      expect(pickedResult, equals(const TimeOfDay(hour: 22, minute: 30)));
    });
  });

  group('AddSleepPopupSheet future time restriction on both fields', () {
    testWidgets(
      'restricts OK and shows genuine error for future time in Fell asleep at and Woke up at',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final DateTime fixedNow = DateTime(2027, 1, 2, 10, 47);
        final _StubTodayCubit todayCubit = _StubTodayCubit();
        addTearDown(todayCubit.close);

        await tester.pumpWidget(
          BlocProvider<TodayCubit>.value(
            value: todayCubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                home: Builder(
                  builder: (BuildContext context) => Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () => showPhaseBAddSleepSheet(
                          context,
                          nowProvider: () => fixedNow,
                        ),
                        child: const Text('Open Add Sleep'),
                      ),
                    ),
                  ),
                ),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Add Sleep'));
        await tester.pumpAndSettle();

        // 1. Test "Fell asleep at" -> pick Today -> Select time opens.
        await tester.tap(find.text('Today, 10:17 AM'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        expect(find.text('Select time'), findsOneWidget);

        // Select PM -> 10:17 PM is future.
        await tester.tap(find.text('PM'));
        await tester.pumpAndSettle();

        expect(
          find.text('Fell asleep time cannot be in the future.'),
          findsOneWidget,
        );
        expect(
          tester
              .widget<TextButton>(
                find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
              )
              .onPressed,
          isNull,
        );

        // Clicking OK must stay on Select time.
        await tester.tap(
          find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Select time'), findsOneWidget);

        // Switch back to AM -> valid past time (9:17 AM via input mode).
        await tester.tap(find.text('AM'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('app_time_picker_mode_toggle')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('app_time_picker_hour_field')),
          '09',
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Today, 9:17 AM'), findsOneWidget);

        // 2. Test "Woke up at" -> pick Today -> Select time opens.
        await tester.tap(find.text('Today, 10:47 AM'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        expect(find.text('Select time'), findsOneWidget);

        // Select PM -> 10:47 PM is future.
        await tester.tap(find.text('PM'));
        await tester.pumpAndSettle();

        expect(find.text('Wake time cannot be in the future.'), findsOneWidget);
        expect(
          tester
              .widget<TextButton>(
                find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
              )
              .onPressed,
          isNull,
        );

        // Clicking OK must stay on Select time.
        await tester.tap(
          find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Select time'), findsOneWidget);

        // Switch back to AM and pick 10:30 AM -> valid and confirms.
        await tester.tap(find.text('AM'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('app_time_picker_mode_toggle')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('app_time_picker_minute_field')),
          '30',
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('app_time_picker_ok_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Today, 10:30 AM'), findsOneWidget);
      },
    );
  });
}
