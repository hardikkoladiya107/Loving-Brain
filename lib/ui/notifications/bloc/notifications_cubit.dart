import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/notification_preferences_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/notification_util.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/v2_notification_scheduler.dart';
import 'package:loving_brain/repo/user_repo.dart';

import 'notifications_state.dart';

/// Cubit managing notification preferences and quiet hours (Screen 61).
/// Conforms to AGENTS.md §4.2 and v2-doc/03_NOTIFICATION_ENGAGEMENT_RULES.md.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit() : super(const NotificationsState());

  Future<void>? _persistQueue;
  NotificationsState? _stateBeforePersist;

  void reset() {
    if (isClosed) return;
    emit(const NotificationsState());
  }

  void init() {
    _initAsync();
  }

  Future<void> _initAsync() async {
    await _hydrateFromFirestoreIfNeeded();
    _loadLocalPreferences();
    await refreshPermissionStatus();
  }

  void _loadLocalPreferences() {
    final UserModel? user = preferences.getUserModel();
    final bool pushEnabled = user?.isNotification ?? true;
    final Map<String, dynamic>? rawPrefs = preferences
        .getNotificationPreferences();
    if (rawPrefs != null) {
      final NotificationPreferencesModel model =
          NotificationPreferencesModel.fromJson(rawPrefs);
      changeProps(
        pushNotificationsEnabled: pushEnabled,
        sleepEnabled: model.sleepReminders,
        checkInEnabled: model.checkInReminders,
        mentorshipEnabled: model.mentorshipUpdates,
        weeklyReviewEnabled: model.weeklyReview,
        carePartnerEnabled: model.carePartnerReminders,
        sleepReminderTime: model.sleepReminderTime,
        checkInReminderTime: model.checkInReminderTime,
        sleepReminderTimeCustomized: model.sleepReminderTimeCustomized,
        quietHoursStart: model.quietHoursStart,
        quietHoursEnd: model.quietHoursEnd,
        maxDailyCap: model.maxDailyCap,
      );
    } else {
      const NotificationPreferencesModel defaultModel =
          NotificationPreferencesModel();
      changeProps(
        pushNotificationsEnabled: pushEnabled,
        sleepEnabled: defaultModel.sleepReminders,
        checkInEnabled: defaultModel.checkInReminders,
        mentorshipEnabled: defaultModel.mentorshipUpdates,
        weeklyReviewEnabled: defaultModel.weeklyReview,
        carePartnerEnabled: defaultModel.carePartnerReminders,
        sleepReminderTime: defaultModel.sleepReminderTime,
        checkInReminderTime: defaultModel.checkInReminderTime,
        sleepReminderTimeCustomized: defaultModel.sleepReminderTimeCustomized,
        quietHoursStart: defaultModel.quietHoursStart,
        quietHoursEnd: defaultModel.quietHoursEnd,
        maxDailyCap: defaultModel.maxDailyCap,
      );
    }
  }

  /// Copies Firestore preferences into local storage only when the local key
  /// is missing. Never overwrites a value already saved on this device.
  Future<void> _hydrateFromFirestoreIfNeeded() async {
    try {
      final UserModel? user = preferences.getUserModel();
      final String? uid = user?.uid;
      if (user != null &&
          user.isNotification == null &&
          uid != null &&
          uid.isNotEmpty) {
        await preferences.saveUserModel(user.copyWith(isNotification: true));
        await UserRepo.instance.updateUserToFireStore(
          uId: uid,
          request: <String, dynamic>{'is_notification': true},
        );
      }
      if (preferences.getNotificationPreferences() != null) {
        return;
      }
      if (uid == null || uid.isEmpty) {
        return;
      }
      final Map<String, dynamic>? remote = await UserRepo.instance
          .getNotificationPreferencesMap(uid: uid);
      if (remote == null || remote.isEmpty) {
        return;
      }
      await preferences.saveNotificationPreferences(remote);
    } catch (_) {}
  }

  Future<void> refreshPermissionStatus() async {
    final bool isGranted = await NotificationUtil.isPermissionGranted();
    final bool exactAllowed = await NotificationUtil.isExactAlarmAllowed();
    changeProps(
      isPermissionDenied: !isGranted,
      isExactAlarmDenied: !exactAllowed,
    );
  }

  void changeProps({
    bool? pushNotificationsEnabled,
    bool? sleepEnabled,
    bool? checkInEnabled,
    bool? mentorshipEnabled,
    bool? weeklyReviewEnabled,
    bool? carePartnerEnabled,
    String? sleepReminderTime,
    String? checkInReminderTime,
    bool? sleepReminderTimeCustomized,
    String? quietHoursStart,
    String? quietHoursEnd,
    int? maxDailyCap,
    bool? isPermissionDenied,
    bool? isExactAlarmDenied,
    ApiResultStatus? saveStatus,
  }) {
    if (isClosed) return;
    emit(
      state.copyWith(
        pushNotificationsEnabled:
            pushNotificationsEnabled ?? state.pushNotificationsEnabled,
        sleepEnabled: sleepEnabled ?? state.sleepEnabled,
        checkInEnabled: checkInEnabled ?? state.checkInEnabled,
        mentorshipEnabled: mentorshipEnabled ?? state.mentorshipEnabled,
        weeklyReviewEnabled: weeklyReviewEnabled ?? state.weeklyReviewEnabled,
        carePartnerEnabled: carePartnerEnabled ?? state.carePartnerEnabled,
        sleepReminderTime: sleepReminderTime ?? state.sleepReminderTime,
        checkInReminderTime: checkInReminderTime ?? state.checkInReminderTime,
        sleepReminderTimeCustomized:
            sleepReminderTimeCustomized ?? state.sleepReminderTimeCustomized,
        quietHoursStart: quietHoursStart ?? state.quietHoursStart,
        quietHoursEnd: quietHoursEnd ?? state.quietHoursEnd,
        maxDailyCap: maxDailyCap ?? state.maxDailyCap,
        isPermissionDenied: isPermissionDenied ?? state.isPermissionDenied,
        isExactAlarmDenied: isExactAlarmDenied ?? state.isExactAlarmDenied,
        saveStatus: saveStatus ?? ApiResultStatus.initial(),
      ),
    );
  }

  Future<void> togglePushNotifications({bool? enabled}) async {
    final bool updated = enabled ?? !state.pushNotificationsEnabled;
    changeProps(pushNotificationsEnabled: updated);

    final UserModel? currentUser = preferences.getUserModel();
    final String? uid = currentUser?.uid;
    if (currentUser != null) {
      await preferences.saveUserModel(
        currentUser.copyWith(isNotification: updated),
      );
    }

    ApiResultStatus<dynamic>? remoteResult;
    try {
      if (uid != null && uid.isNotEmpty) {
        remoteResult = await UserRepo.instance.updateUserToFireStore(
          uId: uid,
          request: <String, dynamic>{'is_notification': updated},
        );
      }
    } catch (e) {
      remoteResult = ApiResultStatus.error(
        error: e is Exception ? e : Exception(e.toString()),
      );
    }

    final List<String> childIds = _resolveChildIds();
    if (!updated) {
      for (final String childId in childIds) {
        await V2NotificationScheduler.cancelSleepWindow(childId);
        await V2NotificationScheduler.cancelGentleCheckIn(childId);
      }
      await V2NotificationScheduler.cancelWeeklyReview();
      await V2NotificationScheduler.cancelAllTrackedMentorshipNotifications();
    } else {
      final NotificationPreferencesModel prefs =
          V2NotificationScheduler.loadPreferences();
      await V2NotificationScheduler.applyPreferenceSideEffects(
        previous: const NotificationPreferencesModel(
          sleepReminders: false,
          checkInReminders: false,
          mentorshipUpdates: false,
          weeklyReview: false,
          carePartnerReminders: false,
        ),
        next: prefs,
        childIds: childIds,
        childName:
            preferences.getChildModel()?.childName ??
            AppLocale.trStatic(LocaleKeys.yourChild, 'your child'),
      );
    }

    if (remoteResult is Error<dynamic>) {
      changeProps(saveStatus: remoteResult);
      return;
    }
    changeProps(saveStatus: const ApiResultStatus.data(data: null));
  }

  Future<void> toggleSleep({bool? enabled}) async {
    final bool updated = enabled ?? !state.sleepEnabled;
    _stateBeforePersist ??= state;
    changeProps(sleepEnabled: updated);
    await _persist();
  }

  Future<void> toggleCheckIn({bool? enabled}) async {
    final bool updated = enabled ?? !state.checkInEnabled;
    _stateBeforePersist ??= state;
    changeProps(checkInEnabled: updated);
    await _persist();
  }

  Future<void> toggleMentorship({bool? enabled}) async {
    final bool updated = enabled ?? !state.mentorshipEnabled;
    _stateBeforePersist ??= state;
    changeProps(mentorshipEnabled: updated);
    await _persist();
  }

  Future<void> toggleWeeklyReview({bool? enabled}) async {
    final bool updated = enabled ?? !state.weeklyReviewEnabled;
    _stateBeforePersist ??= state;
    changeProps(weeklyReviewEnabled: updated);
    await _persist();
  }

  Future<void> toggleCarePartner({bool? enabled}) async {
    final bool updated = enabled ?? !state.carePartnerEnabled;
    _stateBeforePersist ??= state;
    changeProps(carePartnerEnabled: updated);
    await _persist();
  }

  Future<void> updateSleepReminderTime(String time) async {
    _stateBeforePersist ??= state;
    changeProps(sleepReminderTime: time, sleepReminderTimeCustomized: true);
    await _persist();
  }

  Future<void> updateCheckInReminderTime(String time) async {
    _stateBeforePersist ??= state;
    changeProps(checkInReminderTime: time);
    await _persist();
  }

  Future<void> updateQuietHours({String? start, String? end}) async {
    _stateBeforePersist ??= state;
    changeProps(
      quietHoursStart: start ?? state.quietHoursStart,
      quietHoursEnd: end ?? state.quietHoursEnd,
    );
    await _persist();
  }

  /// Serializes persist calls so a slower toggle cannot overwrite a newer one.
  Future<void> _persist() {
    final Future<void>? inFlight = _persistQueue;
    final Future<void> next = () async {
      if (inFlight != null) {
        await inFlight;
      }
      await _persistNow();
    }();
    _persistQueue = next;
    return next;
  }

  Future<void> _persistNow() async {
    // When a later toggle already advanced state, falling back to [state]
    // makes previous == next so side effects are a no-op.
    final NotificationsState snapshotBefore = _stateBeforePersist ?? state;
    _stateBeforePersist = null;

    final NotificationPreferencesModel previous = NotificationPreferencesModel(
      sleepReminders: snapshotBefore.sleepEnabled,
      checkInReminders: snapshotBefore.checkInEnabled,
      mentorshipUpdates: snapshotBefore.mentorshipEnabled,
      weeklyReview: snapshotBefore.weeklyReviewEnabled,
      carePartnerReminders: snapshotBefore.carePartnerEnabled,
      sleepReminderTime: snapshotBefore.sleepReminderTime,
      checkInReminderTime: snapshotBefore.checkInReminderTime,
      sleepReminderTimeCustomized: snapshotBefore.sleepReminderTimeCustomized,
      quietHoursStart: snapshotBefore.quietHoursStart,
      quietHoursEnd: snapshotBefore.quietHoursEnd,
      maxDailyCap: snapshotBefore.maxDailyCap,
    );

    final NotificationPreferencesModel model = NotificationPreferencesModel(
      sleepReminders: state.sleepEnabled,
      checkInReminders: state.checkInEnabled,
      mentorshipUpdates: state.mentorshipEnabled,
      weeklyReview: state.weeklyReviewEnabled,
      carePartnerReminders: state.carePartnerEnabled,
      sleepReminderTime: state.sleepReminderTime,
      checkInReminderTime: state.checkInReminderTime,
      sleepReminderTimeCustomized: state.sleepReminderTimeCustomized,
      quietHoursStart: state.quietHoursStart,
      quietHoursEnd: state.quietHoursEnd,
      maxDailyCap: state.maxDailyCap,
    );

    final bool? localSaved = await preferences.saveNotificationPreferences(
      model.toJson(),
    );
    if (localSaved != true) {
      changeProps(
        sleepEnabled: previous.sleepReminders,
        checkInEnabled: previous.checkInReminders,
        mentorshipEnabled: previous.mentorshipUpdates,
        weeklyReviewEnabled: previous.weeklyReview,
        carePartnerEnabled: previous.carePartnerReminders,
        sleepReminderTime: previous.sleepReminderTime,
        checkInReminderTime: previous.checkInReminderTime,
        sleepReminderTimeCustomized: previous.sleepReminderTimeCustomized,
        quietHoursStart: previous.quietHoursStart,
        quietHoursEnd: previous.quietHoursEnd,
        maxDailyCap: previous.maxDailyCap,
        saveStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.couldNotSaveNotifPrefsError,
              'Could not save notification preferences',
            ),
          ),
        ),
      );
      return;
    }

    ApiResultStatus<dynamic>? remoteResult;
    try {
      final String? uid = preferences.getUserModel()?.uid;
      if (uid != null && uid.isNotEmpty) {
        remoteResult = await UserRepo.instance.updateUserToFireStore(
          uId: uid,
          request: <String, dynamic>{
            'notification_preferences': model.toJson(),
          },
        );
      }
    } catch (e) {
      remoteResult = ApiResultStatus.error(
        error: e is Exception ? e : Exception(e.toString()),
      );
    }

    await V2NotificationScheduler.applyPreferenceSideEffects(
      previous: previous,
      next: model,
      childIds: _resolveChildIds(),
      childName:
          preferences.getChildModel()?.childName ??
          AppLocale.trStatic(LocaleKeys.yourChild, 'your child'),
    );

    if (remoteResult is Error<dynamic>) {
      changeProps(saveStatus: remoteResult);
      return;
    }

    changeProps(saveStatus: const ApiResultStatus.data(data: null));
  }

  List<String> _resolveChildIds() {
    final List<String> ids = <String>[];
    final UserModel? user = preferences.getUserModel();
    final DocumentReference? defaultChild = user?.defaultChild;
    if (defaultChild != null && defaultChild.id.isNotEmpty) {
      ids.add(defaultChild.id);
    }
    final List<DocumentReference>? children = user?.children;
    if (children != null) {
      for (final DocumentReference ref in children) {
        if (ref.id.isNotEmpty && !ids.contains(ref.id)) {
          ids.add(ref.id);
        }
      }
    }
    final String? prefChildId = preferences.getChildModel()?.reference?.id;
    if (prefChildId != null &&
        prefChildId.isNotEmpty &&
        !ids.contains(prefChildId)) {
      ids.add(prefChildId);
    }
    return ids;
  }
}
