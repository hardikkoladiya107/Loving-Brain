import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/notification_preferences_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/app_session_manager.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/v2_notification_scheduler.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

import '../../main.dart';

class NotificationUtil {
  NotificationUtil._();

  static const String channelId = 'com.app.lovingbrain';
  static const String channelName = 'Loving Brain Notifications';
  static const String channelDesc =
      'Loving Brain mobile app notifications for bedtime, routines, sleep, and family updates';

  static String get localizedChannelName =>
      AppLocale.trStatic(LocaleKeys.notifChannelName, channelName);

  static String get localizedChannelDesc =>
      AppLocale.trStatic(LocaleKeys.notifChannelDesc, channelDesc);

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static FlutterLocalNotificationsPlugin instance() => _localNotifications;

  static String? _pendingNotificationRoute;
  static Object? _pendingNotificationExtra;

  /// Returns and clears any pending route queued by cold-start notification clicks.
  static String? consumePendingNotificationRoute() {
    final String? route = _pendingNotificationRoute;
    _pendingNotificationRoute = null;
    _pendingNotificationExtra = null;
    return route;
  }

  /// Returns and clears both route and extra arguments queued by cold-start notifications.
  static ({String route, Object? extra})? consumePendingNotificationLaunch() {
    final String? route = _pendingNotificationRoute;
    final Object? extra = _pendingNotificationExtra;
    _pendingNotificationRoute = null;
    _pendingNotificationExtra = null;
    if (route == null) {
      return null;
    }
    return (route: route, extra: extra);
  }

  /// Normalizes FCM data fields so invite IDs stay attached across foreground/background/cold starts.
  static String extractNotificationPayload(RemoteMessage message) {
    final String base =
        message.data['type']?.toString().trim() ??
        message.data['route']?.toString().trim() ??
        '';
    final String invId = message.data['invitationId']?.toString().trim() ?? '';
    if (invId.isNotEmpty &&
        (base == 'co_parent_invitation' ||
            base == 'invitation' ||
            base == 'invite')) {
      return '$base:$invId';
    }
    final String status =
        message.data['status']?.toString().trim().toLowerCase() ?? '';
    if (base == 'mentorship_booking' && status == 'cancelled') {
      return 'mentorship_booking:cancelled';
    }
    return base;
  }

  /// Resolves the app route for a given notification payload or type string.
  static String resolveRouteForPayload(String? payload) {
    final String? cleanSource = payload == null
        ? null
        : unstampPayload(payload);
    if (cleanSource == null || cleanSource.trim().isEmpty) {
      return RoutePaths.base;
    }
    final String clean = cleanSource.trim();

    // V2 Sleep notifications -> Tonight's Plan (Doc 03 §2)
    if (clean == 'sleep_window' ||
        clean == 'sleep_estimate_changed' ||
        clean == 'tonights_plan' ||
        clean == 'sleep_plan') {
      return RoutePaths.tonightsPlan;
    }

    // V2 Behaviour risk notification -> Calm Plan (Doc 03 §2)
    if (clean == 'calm_heads_up' || clean == 'calm_plan') {
      return RoutePaths.calmPlan;
    }

    // V2 Weekly review notification -> Journey / Weekly Review (Doc 03 §2)
    if (clean == 'weekly_review' || clean == 'weekly_family_review') {
      return RoutePaths.weeklyReview;
    }

    // Clinic Care Partner ARR Layer notification routes
    if (clean == 'care_partner' ||
        clean == 'vaccination_due' ||
        clean == 'upcoming_clinic_visit' ||
        clean == 'post_visit_check' ||
        clean == 'optional_vaccine_reminder' ||
        clean == 'pass_expiring') {
      return RoutePaths.careTimeline;
    }
    if (clean == 'prepare_for_visit' || clean == 'pre_opd') {
      return RoutePaths.preOpdBrief;
    }

    // V2 Mentorship session booking & reminders (Doc 03 §2)
    if (clean == 'mentor_booking') {
      return RoutePaths.myExperts;
    }
    if (clean == 'mentorship_booking:cancelled') {
      return RoutePaths.parentSuccessGuide;
    }
    if (clean == 'mentorship_booking' ||
        clean == 'mentorship_reminder' ||
        clean == 'session_confirmation') {
      return RoutePaths.sessionConfirmation;
    }

    // V2 Waitlist or general mentorship availability -> Mentorship Landing (Screen 43)
    if (clean == 'waitlist_availability' || clean == 'mentorship') {
      return RoutePaths.mentorshipLanding;
    }

    // Quick check-in prompt -> Quick Update (Screen 22 / AddBehaviourSheet)
    if (clean == 'gentle_check_in' || clean == 'quick_update') {
      return RoutePaths.quickUpdate;
    }

    if (clean == 'energy_bridge' || clean.startsWith('energy_bridge:')) {
      return RoutePaths.base;
    }
    if (clean == 'invitation' ||
        clean == 'co_parent_invitation' ||
        clean == 'invite' ||
        clean.startsWith('co_parent_invitation:') ||
        clean.startsWith('invite:')) {
      final int colonIdx = clean.indexOf(':');
      final String inviteId = colonIdx != -1
          ? clean.substring(colonIdx + 1).trim()
          : '';
      if (inviteId.isNotEmpty) {
        return RoutePaths.inviteRespond;
      }
      return RoutePaths.familyMenu;
    }
    if (clean == 'essentials') {
      return RoutePaths.essentials;
    }
    if (clean == 'help' || clean == 'guidance') {
      return RoutePaths.helpProblemSelection;
    }
    if (clean == 'family_snapshot') {
      return RoutePaths.familySnapshot;
    }
    return RoutePaths.base;
  }

  /// Centralized notification click handler for foreground, background, and cold start.
  static void handleNotificationClick(String? payload) {
    if (payload == null) return;
    V2NotificationScheduler.recordOpened(payload);
    final String targetRoute = resolveRouteForPayload(payload);

    final String cleanSource = unstampPayload(payload);
    final int colonIdx = cleanSource.indexOf(':');
    final String inviteId = colonIdx != -1
        ? cleanSource.substring(colonIdx + 1).trim()
        : '';
    final Object? routeExtra =
        (targetRoute == RoutePaths.inviteRespond && inviteId.isNotEmpty)
        ? <String, dynamic>{'invitationId': inviteId}
        : null;

    final BuildContext? context = navigatorKey.currentContext;
    if (context != null && context.mounted) {
      try {
        final String currentPath = GoRouter.of(context).state.uri.path;
        if (currentPath == RoutePaths.splash) {
          _pendingNotificationRoute = targetRoute;
          _pendingNotificationExtra = routeExtra;
          return;
        }
      } catch (_) {}

      final UserModel? userModel = preferences.getUserModel();
      final bool isLogin = AppSessionManager.isLiveSessionAuthenticated(
        userModel,
      );

      if (isLogin) {
        if (userModel?.isOnboardingCompleted != true) {
          context.go(RoutePaths.onboarding);
          return;
        }
        if (routeExtra != null) {
          context.push(targetRoute, extra: routeExtra);
          return;
        }
        context.push(targetRoute);
      } else {
        context.go(RoutePaths.welcome);
      }
    } else {
      _pendingNotificationRoute = targetRoute;
      _pendingNotificationExtra = routeExtra;
    }
  }

  static Future<void> initializePlatformNotifications() async {
    if (!kIsWeb && Platform.isIOS) {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: false,
            badge: false,
            sound: false,
          );
    }
    tz.initializeTimeZones();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@drawable/ic_notification_icon');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestSoundPermission: false,
          requestBadgePermission: false,
          requestAlertPermission: false,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    // Create high-importance notification channel on Android (API 26+)
    if (!kIsWeb && Platform.isAndroid) {
      final AndroidNotificationChannel androidNotificationChannel =
          AndroidNotificationChannel(
            channelId,
            localizedChannelName,
            description: localizedChannelDesc,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          );

      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _localNotifications
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();

      await androidImplementation?.createNotificationChannel(
        androidNotificationChannel,
      );
    }

    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse? payload) {
        handleNotificationClick(payload?.payload);
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    // Check if cold start was launched from a local notification
    final NotificationAppLaunchDetails? launchDetails =
        await _localNotifications.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      final NotificationResponse? response =
          launchDetails?.notificationResponse;
      if (response != null && response.payload != null) {
        handleNotificationClick(response.payload);
      }
    }

    // Foreground pushes are shown here, after the quiet-hours check.
    // iOS system presentation is off so a quiet-hours push is not shown twice.
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      final String title =
          message.notification?.title ??
          message.data['title']?.toString() ??
          'Loving Brain';
      final String body =
          message.notification?.body ?? message.data['body']?.toString() ?? '';
      final String payload = extractNotificationPayload(message);

      if (preferences.getUserModel()?.isNotification == false) {
        return;
      }
      final NotificationPreferencesModel prefs =
          V2NotificationScheduler.loadPreferences();
      if (prefs.blocksIncomingNow(kind: payload, now: DateTime.now())) {
        return;
      }

      if (title.isNotEmpty || body.isNotEmpty) {
        await showLocalNotification(
          id: message.hashCode,
          title: title,
          body: body,
          payload: payload,
        );
      }
    }, onError: (_) {});

    // FCM opened app from background listener
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      final String payload = extractNotificationPayload(message);
      handleNotificationClick(payload);
    }, onError: (_) {});

    // FCM cold start launch
    final RemoteMessage? initialMessage = await FirebaseMessaging.instance
        .getInitialMessage();
    if (initialMessage != null) {
      final String payload = extractNotificationPayload(initialMessage);
      handleNotificationClick(payload);
    }
    await tightenPendingSchedules();
  }

  static Future<bool> isPermissionGranted() async {
    try {
      if (Firebase.apps.isNotEmpty) {
        final NotificationSettings settings = await FirebaseMessaging.instance
            .getNotificationSettings();
        if (settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional) {
          return true;
        }
      }
      if (!kIsWeb && Platform.isAndroid) {
        final bool? enabled = await _localNotifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.areNotificationsEnabled();
        if (enabled == true) {
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestNotificationPermission() async {
    try {
      bool isAuthorized = false;
      if (Firebase.apps.isNotEmpty) {
        final NotificationSettings settings = await FirebaseMessaging.instance
            .requestPermission(alert: true, badge: true, sound: true);
        isAuthorized =
            settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
      }

      if (!kIsWeb && Platform.isAndroid) {
        final bool? androidGranted = await _localNotifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
        if (androidGranted != null) {
          isAuthorized = isAuthorized || androidGranted;
        }
      }

      await preferences.putBool(
        SharedPreference.notificationPermissionRequested,
        true,
      );
      return isAuthorized;
    } catch (_) {}
    return false;
  }

  static Future<void> initializeBGNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@drawable/ic_notification_icon');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings();

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await _localNotifications.initialize(settings: initializationSettings);
  }

  static Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    try {
      final NotificationDetails platformChannelSpecifics =
          await _notificationDetails(
            channelId: channelId,
            channelName: localizedChannelName,
            channelDesc: localizedChannelDesc,
          );
      await _localNotifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: platformChannelSpecifics,
        payload: payload,
      );
    } catch (_) {}
  }

  static bool _askedForExactAlarm = false;

  static Future<bool> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required String payload,
    required DateTime scheduledDate,
    bool allowInexact = false,
  }) async {
    try {
      final NotificationDetails platformChannelSpecifics =
          await _notificationDetails(
            channelId: channelId,
            channelName: localizedChannelName,
            channelDesc: localizedChannelDesc,
          );
      final String stampedPayload = stampPayload(payload, scheduledDate);
      final tz.TZDateTime zoned = tz.TZDateTime.from(scheduledDate, tz.local);
      final bool exact = await _scheduleZoned(
        id: id,
        title: title,
        body: body,
        scheduledDate: zoned,
        details: platformChannelSpecifics,
        payload: stampedPayload,
        mode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      if (exact) {
        return true;
      }
      if (!_askedForExactAlarm && !kIsWeb && Platform.isAndroid) {
        _askedForExactAlarm = true;
        final AndroidFlutterLocalNotificationsPlugin? android =
            _localNotifications
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >();
        final bool? canSchedule = await android
            ?.canScheduleExactNotifications();
        if (canSchedule != true) {
          await android?.requestExactAlarmsPermission();
        }
        final bool retried = await _scheduleZoned(
          id: id,
          title: title,
          body: body,
          scheduledDate: zoned,
          details: platformChannelSpecifics,
          payload: stampedPayload,
          mode: AndroidScheduleMode.exactAllowWhileIdle,
        );
        if (retried) {
          return true;
        }
      }
      if (!allowInexact) {
        return false;
      }
      final bool inexact = await _scheduleZoned(
        id: id,
        title: title,
        body: body,
        scheduledDate: zoned,
        details: platformChannelSpecifics,
        payload: stampedPayload,
        mode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      return inexact;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _scheduleZoned({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    required String payload,
    required AndroidScheduleMode mode,
  }) async {
    try {
      await _localNotifications.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: mode,
        payload: payload,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  static String stampPayload(String payload, DateTime scheduledDate) {
    final String clean = unstampPayload(payload);
    return '$clean|at=${scheduledDate.toIso8601String()}';
  }

  static String unstampPayload(String? payload) {
    if (payload == null) {
      return '';
    }
    final int index = payload.indexOf('|at=');
    if (index < 0) {
      return payload;
    }
    return payload.substring(0, index);
  }

  static DateTime? scheduledInstantFromPayload(String? payload) {
    if (payload == null) {
      return null;
    }
    final int index = payload.indexOf('|at=');
    if (index < 0) {
      return null;
    }
    return DateTime.tryParse(payload.substring(index + 4));
  }

  /// Removes pending alarms that would appear during quiet hours.
  /// This covers a quiet-hours edit and an alarm that is already late.
  static Future<void> cancelQuietHoursViolations() async {
    try {
      final NotificationPreferencesModel prefs =
          V2NotificationScheduler.loadPreferences();
      final DateTime now = DateTime.now();
      final List<PendingNotificationRequest> pending = await _localNotifications
          .pendingNotificationRequests();
      for (final PendingNotificationRequest request in pending) {
        final String kind = unstampPayload(request.payload);
        final bool drop = prefs.dropsScheduledReminder(
          kind: kind,
          scheduled: scheduledInstantFromPayload(request.payload),
          now: now,
        );
        if (drop) {
          await cancelNotification(request.id);
        }
      }
    } catch (_) {}
  }

  /// Re-schedules future alarms as exact so a killed app cannot show them late.
  static Future<void> tightenPendingSchedules() async {
    try {
      final NotificationPreferencesModel prefs =
          V2NotificationScheduler.loadPreferences();
      final DateTime now = DateTime.now();
      final List<PendingNotificationRequest> pending = await _localNotifications
          .pendingNotificationRequests();
      for (final PendingNotificationRequest request in pending) {
        final DateTime? scheduled = scheduledInstantFromPayload(
          request.payload,
        );
        if (scheduled == null || !scheduled.isAfter(now)) {
          continue;
        }
        final String kind = unstampPayload(request.payload);
        if (prefs.dropsScheduledReminder(
          kind: kind,
          scheduled: scheduled,
          now: now,
        )) {
          await cancelNotification(request.id);
          continue;
        }
        final String title = request.title ?? '';
        final String body = request.body ?? '';
        if (title.isEmpty && body.isEmpty) {
          continue;
        }
        await cancelNotification(request.id);
        await scheduleNotification(
          id: request.id,
          title: title,
          body: body,
          payload: kind,
          scheduledDate: scheduled,
          allowInexact: prefs.quietHoursException(kind),
        );
      }
    } catch (_) {}
  }

  /// Opens the OS page where the parent can enable notifications for this app.
  static Future<bool> isExactAlarmAllowed() async {
    try {
      if (kIsWeb || !Platform.isAndroid) {
        return true;
      }
      final AndroidFlutterLocalNotificationsPlugin? android =
          _localNotifications
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
      final bool? allowed = await android?.canScheduleExactNotifications();
      return allowed ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> openExactAlarmSettings() async {
    try {
      if (kIsWeb || !Platform.isAndroid) {
        return;
      }
      final AndroidFlutterLocalNotificationsPlugin? android =
          _localNotifications
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
      final bool? granted = await android?.requestExactAlarmsPermission();
      if (granted == true) {
        await tightenPendingSchedules();
      }
    } catch (_) {}
  }

  static Future<void> openSystemNotificationSettings() async {
    try {
      if (kIsWeb) {
        return;
      }
      if (Platform.isIOS) {
        await launchUrl(Uri.parse('app-settings:'));
        return;
      }
      if (Platform.isAndroid) {
        final Uri notificationSettings = Uri.parse(
          'intent:#Intent;action=android.settings.APP_NOTIFICATION_SETTINGS;'
          'S.android.provider.extra.APP_PACKAGE=com.app.loving_brain;end',
        );
        if (await canLaunchUrl(notificationSettings)) {
          await launchUrl(
            notificationSettings,
            mode: LaunchMode.externalApplication,
          );
          return;
        }
        final Uri appDetails = Uri.parse(
          'intent:#Intent;action=android.settings.APPLICATION_DETAILS_SETTINGS;'
          'data=package:com.app.loving_brain;end',
        );
        if (await canLaunchUrl(appDetails)) {
          await launchUrl(appDetails, mode: LaunchMode.externalApplication);
        }
      }
    } catch (_) {}
  }

  /// True when the OS has already been asked for notification permission.
  static Future<bool> wasNotificationPermissionRequested() async {
    return preferences.getBool(
          SharedPreference.notificationPermissionRequested,
        ) ??
        false;
  }

  static Future<void> cancelNotification(int id) async {
    try {
      await _localNotifications.cancel(id: id);
    } catch (_) {}
  }

  /// Cancels any pending local notifications associated with Care Partner or vaccination reminders.
  static Future<void> cancelCarePartnerNotifications() async {
    const Set<String> careKinds = <String>{
      'care_partner',
      'vaccination',
      'vaccination_due',
      'upcoming_clinic_visit',
      'pass_expiring',
      'prepare_for_visit',
      'post_visit_followup',
      'optional_vaccine_reminder',
    };
    try {
      final List<PendingNotificationRequest> pending = await _localNotifications
          .pendingNotificationRequests();
      for (final PendingNotificationRequest request in pending) {
        final String kind = unstampPayload(request.payload).toLowerCase();
        if (careKinds.contains(kind)) {
          await cancelNotification(request.id);
        }
      }
    } catch (_) {}
  }

  static Future<NotificationDetails> _notificationDetails({
    required String channelId,
    required String channelName,
    required String channelDesc,
    bool sound = true,
    bool vibration = true,
    bool showProgress = false,
    bool onlyAlertOnce = false,
    int progress = 0,
    int maxProgress = 0,
  }) async {
    final AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDesc,
          icon: '@drawable/ic_notification_icon',
          color: const Color(0xFFFA8676),
          importance: Importance.max,
          priority: Priority.max,
          playSound: sound,
          showProgress: showProgress,
          progress: progress,
          maxProgress: maxProgress,
          onlyAlertOnce: onlyAlertOnce,
          enableVibration: vibration,
        );

    final NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        presentBanner: true,
        presentList: true,
      ),
    );
    return platformChannelSpecifics;
  }
}
