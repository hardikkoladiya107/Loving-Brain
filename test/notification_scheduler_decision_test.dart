import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/model/notification_preferences_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/v2_notification_scheduler.dart';
import 'package:loving_brain/ui/notifications/bloc/notifications_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init();
  });

  group('V2NotificationScheduler decision rules', () {
    test('same notification id reserves one daily-cap slot', () async {
      await preferences.saveNotificationPreferences(
        const NotificationPreferencesModel(
          sleepReminders: true,
          checkInReminders: true,
          mentorshipUpdates: true,
          weeklyReview: true,
          maxDailyCap: 3,
        ).toJson(),
      );

      final DateTime day = DateTime(2026, 10, 30, 18, 0);
      const int idA = 100001;
      const int idB = 100002;
      const int idC = 100003;
      const int idD = 100004;

      expect(
        V2NotificationScheduler.canSendNotification(
          type: 'sleep',
          targetTime: day,
          notificationId: idA,
        ),
        isTrue,
      );
      V2NotificationScheduler.reserveCapSlotIfNeeded(
        notificationId: idA,
        date: day,
      );
      // Replacing the same id does not consume another slot
      expect(
        V2NotificationScheduler.canSendNotification(
          type: 'sleep',
          targetTime: day,
          notificationId: idA,
        ),
        isTrue,
      );
      V2NotificationScheduler.reserveCapSlotIfNeeded(
        notificationId: idA,
        date: day,
      );
      expect(V2NotificationScheduler.getCountForDate(day), 1);

      V2NotificationScheduler.reserveCapSlotIfNeeded(
        notificationId: idB,
        date: day,
      );
      V2NotificationScheduler.reserveCapSlotIfNeeded(
        notificationId: idC,
        date: day,
      );
      expect(V2NotificationScheduler.getCountForDate(day), 3);

      expect(
        V2NotificationScheduler.canSendNotification(
          type: 'check_in',
          targetTime: day,
          notificationId: idD,
        ),
        isFalse,
      );
      // Already-reserved id still allowed after cap is full
      expect(
        V2NotificationScheduler.canSendNotification(
          type: 'sleep',
          targetTime: day,
          notificationId: idA,
        ),
        isTrue,
      );
    });

    test('empty-day counter increments once per calendar date', () {
      expect(V2NotificationScheduler.getConsecutiveEmptyDays(), 0);

      final DateTime day1 = DateTime(2026, 10, 30, 20, 30);
      V2NotificationScheduler.incrementConsecutiveEmptyDays(forDate: day1);
      V2NotificationScheduler.incrementConsecutiveEmptyDays(forDate: day1);
      V2NotificationScheduler.incrementConsecutiveEmptyDays(forDate: day1);
      expect(V2NotificationScheduler.getConsecutiveEmptyDays(), 1);

      final DateTime day2 = DateTime(2026, 10, 31, 20, 30);
      V2NotificationScheduler.incrementConsecutiveEmptyDays(forDate: day2);
      expect(V2NotificationScheduler.getConsecutiveEmptyDays(), 2);
    });

    test('quiet hours block waitlist but allow confirmed mentorship', () async {
      await preferences.saveNotificationPreferences(
        const NotificationPreferencesModel(
          mentorshipUpdates: true,
          quietHoursStart: '21:00',
          quietHoursEnd: '07:00',
          maxDailyCap: 3,
        ).toJson(),
      );

      // Distinct calendar day from other cap tests so reserved slots do not collide.
      final DateTime insideQuiet = DateTime(2026, 11, 1, 22, 30);

      expect(
        V2NotificationScheduler.canSendNotification(
          type: 'mentorship',
          targetTime: insideQuiet,
          bypassQuietHours: false,
        ),
        isFalse,
      );
      expect(
        V2NotificationScheduler.canSendNotification(
          type: 'mentorship',
          targetTime: insideQuiet,
          bypassQuietHours: true,
        ),
        isTrue,
      );
    });

    test(
      'user-defined sleep bypasses quiet hours; forecast sleep does not',
      () async {
        await preferences.saveNotificationPreferences(
          const NotificationPreferencesModel(
            sleepReminders: true,
            quietHoursStart: '21:00',
            quietHoursEnd: '07:00',
            maxDailyCap: 3,
          ).toJson(),
        );

        final DateTime insideQuiet = DateTime(2026, 11, 2, 21, 30);

        expect(
          V2NotificationScheduler.canSendNotification(
            type: 'sleep',
            targetTime: insideQuiet,
            bypassQuietHours: false,
          ),
          isFalse,
        );
        expect(
          V2NotificationScheduler.canSendNotification(
            type: 'sleep',
            targetTime: insideQuiet,
            bypassQuietHours: true,
          ),
          isTrue,
        );
      },
    );

    test('toggle off refuses scheduling for that type', () async {
      await preferences.saveNotificationPreferences(
        const NotificationPreferencesModel(
          sleepReminders: false,
          checkInReminders: false,
          mentorshipUpdates: false,
          weeklyReview: false,
          quietHoursStart: '21:00',
          quietHoursEnd: '07:00',
          maxDailyCap: 3,
        ).toJson(),
      );

      final DateTime afternoon = DateTime(2026, 11, 3, 15, 0);
      expect(
        V2NotificationScheduler.canSendNotification(
          type: 'sleep',
          targetTime: afternoon,
        ),
        isFalse,
      );
      expect(
        V2NotificationScheduler.canSendNotification(
          type: 'check_in',
          targetTime: afternoon,
        ),
        isFalse,
      );
      expect(
        V2NotificationScheduler.canSendNotification(
          type: 'weekly_review',
          targetTime: afternoon,
        ),
        isFalse,
      );
      expect(
        V2NotificationScheduler.canSendNotification(
          type: 'mentorship',
          targetTime: afternoon,
          bypassQuietHours: true,
        ),
        isFalse,
      );
    });
  });

  group('NotificationPreferencesModel time helpers', () {
    test('parseTimeOfDayString accepts 12h and 24h', () {
      expect(NotificationPreferencesModel.parseTimeOfDayString('21:00'), (
        21,
        0,
      ));
      expect(NotificationPreferencesModel.parseTimeOfDayString('9:00 PM'), (
        21,
        0,
      ));
      expect(NotificationPreferencesModel.parseTimeOfDayString('12:00 AM'), (
        0,
        0,
      ));
      expect(NotificationPreferencesModel.parseTimeOfDayString('12:30 PM'), (
        12,
        30,
      ));
      expect(
        NotificationPreferencesModel.parseTimeOfDayString('garbage'),
        isNull,
      );
    });

    test('formatHHmm pads hours and minutes', () {
      expect(NotificationPreferencesModel.formatHHmm(9, 5), '09:05');
      expect(NotificationPreferencesModel.formatHHmm(21, 0), '21:00');
    });

    test('quiet-hours edits drop a future check-in inside the new window', () {
      const NotificationPreferencesModel prefs = NotificationPreferencesModel(
        quietHoursStart: '20:00',
        quietHoursEnd: '07:00',
      );
      final DateTime checkIn = DateTime(2026, 11, 2, 20, 30);
      final DateTime morning = DateTime(2026, 11, 2, 10, 0);
      expect(
        prefs.dropsScheduledReminder(
          kind: 'gentle_check_in',
          scheduled: checkIn,
          now: morning,
        ),
        isTrue,
      );
      expect(
        prefs.dropsScheduledReminder(
          kind: 'mentorship_reminder',
          scheduled: checkIn,
          now: morning,
        ),
        isFalse,
      );
      expect(
        prefs.blocksIncomingNow(kind: 'energy_bridge', now: checkIn),
        isTrue,
      );
      expect(
        prefs.blocksIncomingNow(kind: 'energy_bridge', now: morning),
        isFalse,
      );
    });

    test('12h quiet hours match HH:mm overnight window', () {
      const NotificationPreferencesModel prefs = NotificationPreferencesModel(
        quietHoursStart: '9:00 PM',
        quietHoursEnd: '7:00 AM',
      );
      expect(
        prefs.isInsideQuietHours(const TimeOfDay(hour: 22, minute: 0)),
        isTrue,
      );
      expect(
        prefs.isInsideQuietHours(const TimeOfDay(hour: 6, minute: 59)),
        isTrue,
      );
      expect(
        prefs.isInsideQuietHours(const TimeOfDay(hour: 7, minute: 0)),
        isFalse,
      );
    });

    test(
      'V2NotificationScheduler allows delivery by default when isNotification is unset or true, and blocks when false',
      () async {
        await preferences.saveNotificationPreferences(
          const NotificationPreferencesModel(
            sleepReminders: true,
            checkInReminders: true,
            mentorshipUpdates: true,
            weeklyReview: true,
            maxDailyCap: 3,
          ).toJson(),
        );
        final DateTime daytime = DateTime(2026, 11, 10, 14, 0);

        await preferences.saveUserModel(UserModel(uid: 'user-default'));
        expect(
          V2NotificationScheduler.canSendNotification(
            type: 'gentle_check_in',
            targetTime: daytime,
          ),
          isTrue,
        );

        await preferences.saveUserModel(
          UserModel(uid: 'user-on', isNotification: true),
        );
        expect(
          V2NotificationScheduler.canSendNotification(
            type: 'gentle_check_in',
            targetTime: daytime,
          ),
          isTrue,
        );

        await preferences.saveUserModel(
          UserModel(uid: 'user-off', isNotification: false),
        );
        expect(
          V2NotificationScheduler.canSendNotification(
            type: 'gentle_check_in',
            targetTime: daytime,
            bypassQuietHours: true,
          ),
          isFalse,
        );
      },
    );

    test(
      'NotificationsCubit defaults push ON when unset and allows turning push OFF and back ON',
      () async {
        await preferences.saveUserModel(
          UserModel(uid: '', parentName: 'Tester'),
        );

        final NotificationsCubit cubit = NotificationsCubit();
        expect(cubit.state.pushNotificationsEnabled, isTrue);

        await cubit.togglePushNotifications(enabled: false);
        expect(cubit.state.pushNotificationsEnabled, isFalse);
        expect(preferences.getUserModel()?.isNotification, isFalse);

        await cubit.togglePushNotifications(enabled: true);
        expect(cubit.state.pushNotificationsEnabled, isTrue);
        expect(preferences.getUserModel()?.isNotification, isTrue);

        await cubit.close();
      },
    );
  });
}
