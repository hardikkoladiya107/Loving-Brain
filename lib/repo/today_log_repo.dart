import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/caregiver_permissions_model.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/mood_log_model.dart';
import 'package:loving_brain/model/quick_note_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/model/timeline_event_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/model/pending_local_update_model.dart';
import 'package:loving_brain/other/family_membership_helpers.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/ai_repo.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';

/// Fell-asleep and wake times placed on real calendar dates.
class ResolvedSleepInterval {
  const ResolvedSleepInterval({required this.bedTime, required this.wakeTime});

  final DateTime bedTime;
  final DateTime wakeTime;
}

/// Singleton repository managing the 5 Quick Update event writes and history queries
/// for TodayScreen according to V2 architecture rules.
class TodayLogRepo {
  TodayLogRepo._();
  static final TodayLogRepo _instance = TodayLogRepo._();
  factory TodayLogRepo() => _instance;
  static TodayLogRepo get instance => _instance;

  Future<bool> _isOffline() async {
    try {
      final List<ConnectivityResult> connectivity = await Connectivity()
          .checkConnectivity();
      return connectivity.isEmpty ||
          connectivity.every(
            (ConnectivityResult c) => c == ConnectivityResult.none,
          );
    } catch (_) {
      return false;
    }
  }

  CollectionReference<Map<String, dynamic>> get _childrenCollection =>
      FirebaseFirestore.instance.collection('children');

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      FirebaseFirestore.instance.collection('users');

  /// True when today already has a sleep, health, or tantrum log, including
  /// one still waiting in the offline queue. A failed lookup returns true so
  /// a check-in is not scheduled on top of a log we could not read.
  Future<bool> hasUsefulLogToday(String childId) async {
    if (childId.isEmpty) {
      return false;
    }
    final DateTime now = DateTime.now();
    final DateTime start = DateTime(now.year, now.month, now.day);
    final DateTime end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    try {
      final List<QuerySnapshot<Map<String, dynamic>>>
      results = await Future.wait<QuerySnapshot<Map<String, dynamic>>>(
        <Future<QuerySnapshot<Map<String, dynamic>>>>[
          _childrenCollection
              .doc(childId)
              .collection('sleep_logs')
              .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
              .where('date', isLessThanOrEqualTo: Timestamp.fromDate(end))
              .limit(1)
              .get(),
          _childrenCollection
              .doc(childId)
              .collection('health_logs')
              .where(
                'timestamp',
                isGreaterThanOrEqualTo: Timestamp.fromDate(start),
              )
              .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end))
              .limit(1)
              .get(),
          _childrenCollection
              .doc(childId)
              .collection('tantrum_logs')
              .where(
                'timestamp',
                isGreaterThanOrEqualTo: Timestamp.fromDate(start),
              )
              .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end))
              .limit(1)
              .get(),
        ],
      );
      if (results.any(
        (QuerySnapshot<Map<String, dynamic>> snap) => snap.docs.isNotEmpty,
      )) {
        return true;
      }
    } catch (_) {
      return true;
    }
    try {
      final List<PendingLocalUpdateModel> pending = await OfflineSyncRepo
          .instance
          .getPendingUpdates();
      for (final PendingLocalUpdateModel item in pending) {
        if (item.childId != childId) {
          continue;
        }
        final String type = item.updateType;
        final bool useful =
            type == 'sleep' || type == 'health' || type == 'tantrum';
        if (!useful) {
          continue;
        }
        if (item.timestamp.year == now.year &&
            item.timestamp.month == now.month &&
            item.timestamp.day == now.day) {
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  /// Resolves the currently active child ID from SharedPreferences or Firebase user.
  String? resolveActiveChildId() {
    final ChildModel? child = preferences.getChildModel();
    final String? childId = child?.reference?.id;
    if (childId != null && childId.isNotEmpty) {
      return childId;
    }
    final UserModel? user = preferences.getUserModel();
    final String? defaultChildId = user?.defaultChild?.id;
    if (defaultChildId != null && defaultChildId.isNotEmpty) {
      return defaultChildId;
    }
    return null;
  }

  /// Parses a display time string (e.g., "01:30 PM" or "5:20 PM") into a full DateTime
  /// anchored to the given [referenceDate] (defaults to DateTime.now()).
  static DateTime parseTimeString(String timeStr, {DateTime? referenceDate}) {
    final DateTime base = referenceDate ?? DateTime.now();
    try {
      final String trimmed = timeStr.trim();
      final DateFormat format12 = DateFormat('hh:mm a');
      final DateFormat format12NoPad = DateFormat('h:mm a');
      final DateFormat format24 = DateFormat('HH:mm');

      DateTime parsed;
      try {
        parsed = format12.parse(trimmed);
      } catch (_) {
        try {
          parsed = format12NoPad.parse(trimmed);
        } catch (_) {
          parsed = format24.parse(trimmed);
        }
      }

      return DateTime(
        base.year,
        base.month,
        base.day,
        parsed.hour,
        parsed.minute,
      );
    } catch (_) {
      return base;
    }
  }

  /// Places a fell-asleep and wake clock time on real dates.
  ///
  /// Fell asleep is the latest time that is not still ahead of [now].
  /// Wake is the next time after that. A wake time later than [now] is kept,
  /// because a child who is asleep now wakes up later.
  static ResolvedSleepInterval resolveSleepInterval({
    required String bedTimeText,
    required String wakeTimeText,
    required DateTime now,
  }) {
    DateTime bedTime = parseTimeString(bedTimeText, referenceDate: now);
    if (bedTime.isAfter(now)) {
      bedTime = bedTime.subtract(const Duration(days: 1));
    }
    DateTime wakeTime = parseTimeString(wakeTimeText, referenceDate: bedTime);
    if (!wakeTime.isAfter(bedTime)) {
      wakeTime = wakeTime.add(const Duration(days: 1));
    }
    return ResolvedSleepInterval(bedTime: bedTime, wakeTime: wakeTime);
  }

  // =========================================================================
  // 1. SLEEP LOG
  // =========================================================================

  Future<ApiResultStatus<String>> addSleepLog({
    required String childId,
    required SleepLogModel log,
  }) async {
    try {
      if (childId.trim().isEmpty) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.pleaseSelectChildFirst,
              'Please select a child profile first.',
            ),
          ),
        );
      }

      if (await _isOffline()) {
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId: 'sleep_${DateTime.now().millisecondsSinceEpoch}',
            updateType: 'sleep',
            timestamp: DateTime.now().toIso8601String(),
            payload: log.toMap(),
            childId: childId,
          ),
        );
        return const ApiResultStatus.data(data: 'offline_queued');
      }

      final DocumentReference<Map<String, dynamic>> docRef =
          await _childrenCollection
              .doc(childId)
              .collection('sleep_logs')
              .add(log.toMap())
              .timeout(const Duration(seconds: 4));

      // Also record to child timeline events for unified journey view
      final int durationMins =
          log.durationMinutes ?? log.wakeTime.difference(log.bedTime).inMinutes;
      final String qualityText = log.sleepQualityIndex >= 0
          ? '${log.sleepQualityIndex + 1}/5'
          : AppLocale.trStatic(LocaleKeys.qualityNotRatedLower, 'not rated');
      final String nightWakingSuffix = log.isNightWaking
          ? AppLocale.trStatic(LocaleKeys.nightWakingSuffix, ' • Night waking')
          : '';
      final String sleepDurText = TimelineEventModel.formatSleepDuration(
        durationMins,
      );

      await _childrenCollection
          .doc(childId)
          .collection('events')
          .add({
            'type': 'sleep_log',
            'timestamp': Timestamp.fromDate(log.wakeTime.toUtc()),
            'title': AppLocale.trStatic(
              LocaleKeys.sleepUpdateSheetTitle,
              'Sleep update',
            ),
            'subtitle': AppLocale.trStatic(
              LocaleKeys.sleepLogSummaryLine,
              '$sleepDurText • Quality: $qualityText$nightWakingSuffix',
              namedArgs: <String, String>{
                'duration': sleepDurText,
                'quality': qualityText,
                'nightWaking': nightWakingSuffix,
              },
            ),
            'createdAt': FieldValue.serverTimestamp(),
            'userId': log.userId,
            'childId': childId,
            'sleepLogId': docRef.id,
          })
          .timeout(const Duration(seconds: 4));

      return ApiResultStatus.data(data: docRef.id);
    } catch (e) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId: 'sleep_${DateTime.now().millisecondsSinceEpoch}',
          updateType: 'sleep',
          timestamp: DateTime.now().toIso8601String(),
          payload: log.toMap(),
          childId: childId,
        ),
      );
      return const ApiResultStatus.data(data: 'offline_queued');
    }
  }

  Future<void> _syncMirroredEvent({
    required String childId,
    required String refField,
    required String logId,
    Map<String, dynamic>? updateData,
    bool delete = false,
  }) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _childrenCollection
          .doc(childId)
          .collection('events')
          .where(refField, isEqualTo: logId)
          .get()
          .timeout(const Duration(seconds: 4));
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
        if (delete) {
          await doc.reference.delete();
        } else if (updateData != null) {
          await doc.reference.update(updateData);
        }
      }
    } catch (_) {}
  }

  Future<ApiResultStatus<bool>> updateSleepLog({
    required String childId,
    required String logId,
    required SleepLogModel log,
  }) async {
    try {
      if (childId.trim().isEmpty || logId.trim().isEmpty) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.pleaseSelectChildFirst,
              'Please select a child profile first.',
            ),
          ),
        );
      }

      if (await _isOffline()) {
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId:
                'sleep_edit_${logId}_${DateTime.now().millisecondsSinceEpoch}',
            updateType: 'sleep_edit',
            timestamp: log.wakeTime.toIso8601String(),
            payload: <String, dynamic>{...log.toMap(), '__logId': logId},
            childId: childId,
          ),
        );
        return const ApiResultStatus<bool>.data(data: true);
      }

      await _childrenCollection
          .doc(childId)
          .collection('sleep_logs')
          .doc(logId)
          .update(log.toMap())
          .timeout(const Duration(seconds: 4));

      final int durationMins =
          log.durationMinutes ?? log.wakeTime.difference(log.bedTime).inMinutes;
      final String qualityText = log.sleepQualityIndex >= 0
          ? '${log.sleepQualityIndex + 1}/5'
          : AppLocale.trStatic(LocaleKeys.qualityNotRatedLower, 'not rated');
      final String nightWakingSuffix = log.isNightWaking
          ? AppLocale.trStatic(LocaleKeys.nightWakingSuffix, ' • Night waking')
          : '';
      final String sleepDurText = TimelineEventModel.formatSleepDuration(
        durationMins,
      );
      await _syncMirroredEvent(
        childId: childId,
        refField: 'sleepLogId',
        logId: logId,
        updateData: <String, dynamic>{
          'timestamp': Timestamp.fromDate(log.wakeTime.toUtc()),
          'subtitle': AppLocale.trStatic(
            LocaleKeys.sleepLogSummaryLine,
            '$sleepDurText • Quality: $qualityText$nightWakingSuffix',
            namedArgs: <String, String>{
              'duration': sleepDurText,
              'quality': qualityText,
              'nightWaking': nightWakingSuffix,
            },
          ),
        },
      );

      return const ApiResultStatus.data(data: true);
    } catch (e) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId:
              'sleep_edit_${logId}_${DateTime.now().millisecondsSinceEpoch}',
          updateType: 'sleep_edit',
          timestamp: log.wakeTime.toIso8601String(),
          payload: <String, dynamic>{...log.toMap(), '__logId': logId},
          childId: childId,
        ),
      );
      return const ApiResultStatus<bool>.data(data: true);
    }
  }

  Future<ApiResultStatus<bool>> deleteSleepLog({
    required String childId,
    required String logId,
  }) async {
    if (childId.trim().isEmpty || logId.trim().isEmpty) {
      return ApiResultStatus.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.pleaseSelectChildFirst,
            'Please select a child profile first.',
          ),
        ),
      );
    }
    try {
      await _childrenCollection
          .doc(childId)
          .collection('sleep_logs')
          .doc(logId)
          .delete()
          .timeout(const Duration(seconds: 4));
      await _syncMirroredEvent(
        childId: childId,
        refField: 'sleepLogId',
        logId: logId,
        delete: true,
      );
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  // =========================================================================
  // 2. TANTRUM / MELTDOWN LOG
  // =========================================================================

  Future<ApiResultStatus<String>> addTantrumLog({
    required String childId,
    required TantrumLogModel log,
  }) async {
    try {
      if (childId.trim().isEmpty) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.pleaseSelectChildFirst,
              'Please select a child profile first.',
            ),
          ),
        );
      }

      if (await _isOffline()) {
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId: 'tantrum_${DateTime.now().millisecondsSinceEpoch}',
            updateType: 'tantrum',
            timestamp: DateTime.now().toIso8601String(),
            payload: log.toMap(),
            childId: childId,
          ),
        );
        return const ApiResultStatus.data(data: 'offline_queued');
      }

      // Save to structured tantrum_logs collection
      final DocumentReference<Map<String, dynamic>> docRef =
          await _childrenCollection
              .doc(childId)
              .collection('tantrum_logs')
              .add(log.toMap())
              .timeout(const Duration(seconds: 4));

      final String localizedTriggersList = log.triggers
          .map(TantrumLogModel.localizeTrigger)
          .join(', ');
      final String localizedHelped = TantrumLogModel.localizeWhatHelped(
        log.whatHelped,
      );

      // Save compatible entry in behaviours collection for older screens
      try {
        await _childrenCollection
            .doc(childId)
            .collection('behaviours')
            .add({
              'behaviour': log.whatHappened,
              'note': AppLocale.trStatic(
                LocaleKeys.triggersHelpedLine,
                'Triggers: $localizedTriggersList | Helped: $localizedHelped',
                namedArgs: <String, String>{
                  'triggers': localizedTriggersList,
                  'helped': localizedHelped,
                },
              ),
              'time_stamp': Timestamp.fromDate(log.timestamp.toUtc()),
              'intensity': log.intensity,
              'triggers': log.triggers,
              'whatHelped': log.whatHelped,
              'userId': log.userId,
              'childId': childId,
              'tantrumLogId': docRef.id,
              'createdAt': FieldValue.serverTimestamp(),
            })
            .timeout(const Duration(seconds: 4));
      } catch (_) {}

      // Write to unified events timeline
      final String triggersStr = log.triggers.isNotEmpty
          ? ' ($localizedTriggersList)'
          : '';
      await _childrenCollection
          .doc(childId)
          .collection('events')
          .add({
            'type': 'tantrum_log',
            'timestamp': Timestamp.fromDate(log.timestamp.toUtc()),
            'title': AppLocale.trStatic(
              LocaleKeys.tantrumUpdateSheetTitle,
              'Tantrum update',
            ),
            'subtitle': AppLocale.trStatic(
              LocaleKeys.whatHappenedHelpedLine,
              '${log.whatHappened}$triggersStr • Helped: $localizedHelped',
              namedArgs: <String, String>{
                'happened': log.whatHappened,
                'triggers': triggersStr,
                'helped': localizedHelped,
              },
            ),
            'createdAt': FieldValue.serverTimestamp(),
            'userId': log.userId,
            'childId': childId,
            'tantrumLogId': docRef.id,
          })
          .timeout(const Duration(seconds: 4));

      return ApiResultStatus.data(data: docRef.id);
    } catch (e) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId: 'tantrum_${DateTime.now().millisecondsSinceEpoch}',
          updateType: 'tantrum',
          timestamp: DateTime.now().toIso8601String(),
          payload: log.toMap(),
          childId: childId,
        ),
      );
      return const ApiResultStatus.data(data: 'offline_queued');
    }
  }

  // =========================================================================
  // 3. MOOD CHECK-IN LOG
  // =========================================================================

  Future<ApiResultStatus<String>> addMoodLog({
    required String childId,
    required MoodLogModel log,
  }) async {
    try {
      if (childId.trim().isEmpty) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.pleaseSelectChildFirst,
              'Please select a child profile first.',
            ),
          ),
        );
      }

      if (await _isOffline()) {
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId: 'mood_${DateTime.now().millisecondsSinceEpoch}',
            updateType: 'mood',
            timestamp: DateTime.now().toIso8601String(),
            payload: log.toMap(),
            childId: childId,
          ),
        );
        return const ApiResultStatus.data(data: 'offline_queued');
      }

      // Save under child's mood_logs collection
      final DocumentReference<Map<String, dynamic>> docRef =
          await _childrenCollection
              .doc(childId)
              .collection('mood_logs')
              .add(log.toMap())
              .timeout(const Duration(seconds: 4));

      // Also sync to user's daily mood collection if userId is provided
      final String uid =
          log.userId ??
          preferences.getUserModel()?.uid ??
          FirebaseAuth.instance.currentUser?.uid ??
          '';
      if (uid.isNotEmpty) {
        try {
          final String dateKey = DateFormat('yyyy-MM-dd').format(log.logTime);
          await _usersCollection
              .doc(uid)
              .collection('mood')
              .doc(dateKey)
              .set(log.toMap(), SetOptions(merge: true))
              .timeout(const Duration(seconds: 4));
        } catch (_) {}
      }

      // Write to unified events timeline (parent mood stays strictly private)
      final String localizedMood = MoodLogModel.localizeMood(log.childMood);
      await _childrenCollection
          .doc(childId)
          .collection('events')
          .add({
            'type': 'mood_log',
            'timestamp': Timestamp.fromDate(log.logTime.toUtc()),
            'title': AppLocale.trStatic(
              LocaleKeys.timelineMoodCheckIn,
              'Mood check-in',
            ),
            'subtitle': AppLocale.trStatic(
              LocaleKeys.childMoodPrefix,
              'Child: $localizedMood',
              namedArgs: <String, String>{'mood': localizedMood},
            ),
            'createdAt': FieldValue.serverTimestamp(),
            'userId': uid,
            'childId': childId,
            'moodLogId': docRef.id,
          })
          .timeout(const Duration(seconds: 4));

      return ApiResultStatus.data(data: docRef.id);
    } catch (e) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId: 'mood_${DateTime.now().millisecondsSinceEpoch}',
          updateType: 'mood',
          timestamp: DateTime.now().toIso8601String(),
          payload: log.toMap(),
          childId: childId,
        ),
      );
      return const ApiResultStatus.data(data: 'offline_queued');
    }
  }

  // =========================================================================
  // 4. HEALTH UPDATE LOG
  // =========================================================================

  Future<ApiResultStatus<String>> addHealthLog({
    required String childId,
    required HealthLogModel log,
  }) async {
    try {
      if (childId.trim().isEmpty) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.pleaseSelectChildFirst,
              'Please select a child profile first.',
            ),
          ),
        );
      }

      if (await _isOffline()) {
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId: 'health_${DateTime.now().millisecondsSinceEpoch}',
            updateType: 'health',
            timestamp: DateTime.now().toIso8601String(),
            payload: log.toMap(),
            childId: childId,
          ),
        );
        return const ApiResultStatus.data(data: 'offline_queued');
      }

      final DocumentReference<Map<String, dynamic>> docRef =
          await _childrenCollection
              .doc(childId)
              .collection('health_logs')
              .add(log.toMap())
              .timeout(const Duration(seconds: 4));

      // Write to unified events timeline
      final String notesPart = log.notes.trim().isNotEmpty
          ? ' • ${log.notes.trim()}'
          : '';
      final String issuesText = log.issues
          .map(HealthLogModel.localizeIssue)
          .join(', ');
      await _childrenCollection
          .doc(childId)
          .collection('events')
          .add({
            'type': 'health_log',
            'timestamp': Timestamp.fromDate(log.timestamp.toUtc()),
            'title': AppLocale.trStatic(
              LocaleKeys.healthUpdateSheetTitle,
              'Health update',
            ),
            'subtitle': '$issuesText$notesPart',
            'createdAt': FieldValue.serverTimestamp(),
            'userId': log.userId,
            'childId': childId,
            'healthLogId': docRef.id,
          })
          .timeout(const Duration(seconds: 4));

      return ApiResultStatus.data(data: docRef.id);
    } catch (e) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId: 'health_${DateTime.now().millisecondsSinceEpoch}',
          updateType: 'health',
          timestamp: DateTime.now().toIso8601String(),
          payload: log.toMap(),
          childId: childId,
        ),
      );
      return const ApiResultStatus.data(data: 'offline_queued');
    }
  }

  /// Resolves a short caregiver label ("Mum", "Dad", or parent's first name).
  String resolveCaregiverLabel() {
    final UserModel? user = preferences.getUserModel();
    final String role = (user?.relationshipToChild ?? '').trim().toLowerCase();
    if (role == 'mother') {
      return AppLocale.trStatic(LocaleKeys.caregiverMum, 'Mum');
    }
    if (role == 'father') {
      return AppLocale.trStatic(LocaleKeys.caregiverDad, 'Dad');
    }
    final String name = (user?.parentName ?? user?.displayName ?? '').trim();
    if (name.isNotEmpty) {
      return name.split(RegExp(r'\s+')).first;
    }
    if (role.isNotEmpty) {
      return role[0].toUpperCase() + role.substring(1);
    }
    return AppLocale.trStatic(LocaleKeys.roleParent, 'Parent');
  }

  Future<ApiResultStatus<bool>> editTantrumLog({
    required String childId,
    required String logId,
    required TantrumLogModel log,
  }) async {
    try {
      if (childId.trim().isEmpty || logId.trim().isEmpty) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.missingBehaviourRef,
              'Missing behaviour entry reference.',
            ),
          ),
        );
      }
      if (await _isOffline()) {
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId:
                'tantrum_edit_${logId}_${DateTime.now().millisecondsSinceEpoch}',
            updateType: 'tantrum_edit',
            timestamp: log.timestamp.toIso8601String(),
            payload: <String, dynamic>{...log.toMap(), '__logId': logId},
            childId: childId,
          ),
        );
        return const ApiResultStatus<bool>.data(data: true);
      }
      await _childrenCollection
          .doc(childId)
          .collection('tantrum_logs')
          .doc(logId)
          .update(log.toMap())
          .timeout(const Duration(seconds: 4));

      final String localizedTriggersList = log.triggers
          .map(TantrumLogModel.localizeTrigger)
          .join(', ');
      final String localizedHelped = TantrumLogModel.localizeWhatHelped(
        log.whatHelped,
      );
      final String triggersStr = log.triggers.isNotEmpty
          ? ' ($localizedTriggersList)'
          : '';
      await _syncMirroredEvent(
        childId: childId,
        refField: 'tantrumLogId',
        logId: logId,
        updateData: <String, dynamic>{
          'timestamp': Timestamp.fromDate(log.timestamp.toUtc()),
          'subtitle': AppLocale.trStatic(
            LocaleKeys.whatHappenedHelpedLine,
            '${log.whatHappened}$triggersStr • Helped: $localizedHelped',
            namedArgs: <String, String>{
              'happened': log.whatHappened,
              'triggers': triggersStr,
              'helped': localizedHelped,
            },
          ),
        },
      );
      try {
        final QuerySnapshot<Map<String, dynamic>> behSnap =
            await _childrenCollection
                .doc(childId)
                .collection('behaviours')
                .where('tantrumLogId', isEqualTo: logId)
                .get()
                .timeout(const Duration(seconds: 4));
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in behSnap.docs) {
          await doc.reference.update(<String, dynamic>{
            'behaviour': log.whatHappened,
            'note': AppLocale.trStatic(
              LocaleKeys.triggersHelpedLine,
              'Triggers: $localizedTriggersList | Helped: $localizedHelped',
              namedArgs: <String, String>{
                'triggers': localizedTriggersList,
                'helped': localizedHelped,
              },
            ),
            'time_stamp': Timestamp.fromDate(log.timestamp.toUtc()),
            'intensity': log.intensity,
            'triggers': log.triggers,
            'whatHelped': log.whatHelped,
          });
        }
      } catch (_) {}
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId:
              'tantrum_edit_${logId}_${DateTime.now().millisecondsSinceEpoch}',
          updateType: 'tantrum_edit',
          timestamp: log.timestamp.toIso8601String(),
          payload: <String, dynamic>{...log.toMap(), '__logId': logId},
          childId: childId,
        ),
      );
      return const ApiResultStatus<bool>.data(data: true);
    }
  }

  Future<ApiResultStatus<bool>> deleteTantrumLog({
    required String childId,
    required String logId,
  }) async {
    if (childId.trim().isEmpty || logId.trim().isEmpty) {
      return ApiResultStatus.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.missingBehaviourRef,
            'Missing behaviour entry reference.',
          ),
        ),
      );
    }
    try {
      await _childrenCollection
          .doc(childId)
          .collection('tantrum_logs')
          .doc(logId)
          .delete()
          .timeout(const Duration(seconds: 4));
      await _syncMirroredEvent(
        childId: childId,
        refField: 'tantrumLogId',
        logId: logId,
        delete: true,
      );
      try {
        final QuerySnapshot<Map<String, dynamic>> behSnap =
            await _childrenCollection
                .doc(childId)
                .collection('behaviours')
                .where('tantrumLogId', isEqualTo: logId)
                .get()
                .timeout(const Duration(seconds: 4));
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in behSnap.docs) {
          await doc.reference.delete();
        }
      } catch (_) {}
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  Future<ApiResultStatus<bool>> editHealthLog({
    required String childId,
    required String logId,
    required HealthLogModel log,
  }) async {
    try {
      if (childId.trim().isEmpty || logId.trim().isEmpty) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.missingHealthRef,
              'Missing health entry reference.',
            ),
          ),
        );
      }
      if (await _isOffline()) {
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId:
                'health_edit_${logId}_${DateTime.now().millisecondsSinceEpoch}',
            updateType: 'health_edit',
            timestamp: log.timestamp.toIso8601String(),
            payload: <String, dynamic>{...log.toMap(), '__logId': logId},
            childId: childId,
          ),
        );
        return const ApiResultStatus<bool>.data(data: true);
      }
      await _childrenCollection
          .doc(childId)
          .collection('health_logs')
          .doc(logId)
          .update(log.toMap())
          .timeout(const Duration(seconds: 4));
      final String notesPart = log.notes.trim().isNotEmpty
          ? ' • ${log.notes.trim()}'
          : '';
      final String issuesText = log.issues
          .map(HealthLogModel.localizeIssue)
          .join(', ');
      await _syncMirroredEvent(
        childId: childId,
        refField: 'healthLogId',
        logId: logId,
        updateData: <String, dynamic>{
          'timestamp': Timestamp.fromDate(log.timestamp.toUtc()),
          'subtitle': '$issuesText$notesPart',
        },
      );
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId:
              'health_edit_${logId}_${DateTime.now().millisecondsSinceEpoch}',
          updateType: 'health_edit',
          timestamp: log.timestamp.toIso8601String(),
          payload: <String, dynamic>{...log.toMap(), '__logId': logId},
          childId: childId,
        ),
      );
      return const ApiResultStatus<bool>.data(data: true);
    }
  }

  Future<ApiResultStatus<bool>> deleteHealthLog({
    required String childId,
    required String logId,
  }) async {
    if (childId.trim().isEmpty || logId.trim().isEmpty) {
      return ApiResultStatus.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.missingHealthRef,
            'Missing health entry reference.',
          ),
        ),
      );
    }
    try {
      await _childrenCollection
          .doc(childId)
          .collection('health_logs')
          .doc(logId)
          .delete()
          .timeout(const Duration(seconds: 4));
      await _syncMirroredEvent(
        childId: childId,
        refField: 'healthLogId',
        logId: logId,
        delete: true,
      );
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  // =========================================================================
  // 4B. FEEDING LOG (Breastfeed / Bottle / Food)
  // =========================================================================

  Future<ApiResultStatus<String>> addFeedingLog({
    required String childId,
    required FeedingLogModel log,
  }) async {
    if (childId.trim().isEmpty) {
      return ApiResultStatus.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.pleaseSelectChildFirst,
            'Please select a child profile first.',
          ),
        ),
      );
    }
    final FeedingLogModel enriched = log.caregiverName.trim().isEmpty
        ? log.copyWith(caregiverName: resolveCaregiverLabel())
        : log;
    String? docId;
    try {
      docId = _childrenCollection
          .doc(childId)
          .collection('feeding_logs')
          .doc()
          .id;
    } catch (_) {}

    try {
      if (await _isOffline()) {
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId:
                'feeding_${docId ?? DateTime.now().millisecondsSinceEpoch}',
            updateType: 'feeding',
            timestamp: enriched.timestamp.toIso8601String(),
            payload: <String, dynamic>{
              ...enriched.toMap(),
              if (docId != null) '__docId': docId,
            },
            childId: childId,
          ),
        );
        return const ApiResultStatus.data(data: 'offline_queued');
      }

      final DocumentReference<Map<String, dynamic>> docRef =
          (docId != null && docId.isNotEmpty)
          ? _childrenCollection
                .doc(childId)
                .collection('feeding_logs')
                .doc(docId)
          : _childrenCollection.doc(childId).collection('feeding_logs').doc();
      docId = docRef.id;
      await docRef.set(enriched.toMap()).timeout(const Duration(seconds: 6));

      try {
        final String detail = enriched.formatDetailSummary();
        await _childrenCollection
            .doc(childId)
            .collection('events')
            .doc('feeding_$docId')
            .set(<String, dynamic>{
              'type': 'feeding_log',
              'timestamp': Timestamp.fromDate(enriched.timestamp.toUtc()),
              'title': enriched.displayTitle,
              'subtitle': detail.isNotEmpty
                  ? AppLocale.trStatic(
                      LocaleKeys.detailAddedByCaregiver,
                      '$detail · Added by ${enriched.caregiverName}',
                      namedArgs: <String, String>{
                        'detail': detail,
                        'name': enriched.caregiverName,
                      },
                    )
                  : AppLocale.trStatic(
                      LocaleKeys.addedByCaregiver,
                      'Added by ${enriched.caregiverName}',
                      namedArgs: <String, String>{
                        'name': enriched.caregiverName,
                      },
                    ),
              if (enriched.caregiverName.isNotEmpty)
                'authorName': enriched.caregiverName,
              'createdAt': FieldValue.serverTimestamp(),
              'userId': enriched.userId,
              'childId': childId,
              'feedingLogId': docId,
            })
            .timeout(const Duration(seconds: 4));
      } catch (_) {}

      return ApiResultStatus.data(data: docId);
    } catch (e) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId:
              'feeding_${docId ?? DateTime.now().millisecondsSinceEpoch}',
          updateType: 'feeding',
          timestamp: enriched.timestamp.toIso8601String(),
          payload: <String, dynamic>{
            ...enriched.toMap(),
            if (docId != null) '__docId': docId,
          },
          childId: childId,
        ),
      );
      return const ApiResultStatus.data(data: 'offline_queued');
    }
  }

  Future<ApiResultStatus<bool>> updateFeedingLog({
    required String childId,
    required String logId,
    required FeedingLogModel log,
  }) async {
    try {
      if (childId.trim().isEmpty || logId.trim().isEmpty) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.missingFeedingRef,
              'Missing feeding entry reference.',
            ),
          ),
        );
      }
      if (await _isOffline()) {
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId:
                'feeding_edit_${logId}_${DateTime.now().millisecondsSinceEpoch}',
            updateType: 'feeding_edit',
            timestamp: log.timestamp.toIso8601String(),
            payload: <String, dynamic>{...log.toMap(), '__logId': logId},
            childId: childId,
          ),
        );
        return const ApiResultStatus<bool>.data(data: true);
      }
      await _childrenCollection
          .doc(childId)
          .collection('feeding_logs')
          .doc(logId)
          .update(log.toMap())
          .timeout(const Duration(seconds: 4));
      final String detail = log.formatDetailSummary();
      await _syncMirroredEvent(
        childId: childId,
        refField: 'feedingLogId',
        logId: logId,
        updateData: <String, dynamic>{
          'timestamp': Timestamp.fromDate(log.timestamp.toUtc()),
          'title': log.displayTitle,
          'subtitle': detail.isNotEmpty
              ? AppLocale.trStatic(
                  LocaleKeys.detailAddedByCaregiver,
                  '$detail · Added by ${log.caregiverName}',
                  namedArgs: <String, String>{
                    'detail': detail,
                    'name': log.caregiverName,
                  },
                )
              : AppLocale.trStatic(
                  LocaleKeys.addedByCaregiver,
                  'Added by ${log.caregiverName}',
                  namedArgs: <String, String>{'name': log.caregiverName},
                ),
        },
      );
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId:
              'feeding_edit_${logId}_${DateTime.now().millisecondsSinceEpoch}',
          updateType: 'feeding_edit',
          timestamp: log.timestamp.toIso8601String(),
          payload: <String, dynamic>{...log.toMap(), '__logId': logId},
          childId: childId,
        ),
      );
      return const ApiResultStatus<bool>.data(data: true);
    }
  }

  Future<ApiResultStatus<bool>> deleteFeedingLog({
    required String childId,
    required String logId,
  }) async {
    if (childId.trim().isEmpty || logId.trim().isEmpty) {
      return ApiResultStatus.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.missingFeedingRef,
            'Missing feeding entry reference.',
          ),
        ),
      );
    }
    await OfflineSyncRepo.instance.removeQueuedFeedingUpdatesForLog(logId);
    if (await _isOffline()) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId: 'feeding_delete_$logId',
          updateType: 'feeding_delete',
          timestamp: DateTime.now().toIso8601String(),
          payload: <String, dynamic>{'__logId': logId},
          childId: childId,
        ),
      );
      return const ApiResultStatus<bool>.data(data: true);
    }
    try {
      await _childrenCollection
          .doc(childId)
          .collection('feeding_logs')
          .doc(logId)
          .delete()
          .timeout(const Duration(seconds: 6));
      await _syncMirroredEvent(
        childId: childId,
        refField: 'feedingLogId',
        logId: logId,
        delete: true,
      );
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      final String msg = e.toString().toLowerCase();
      if (msg.contains('permission-denied') || msg.contains('no-app')) {
        return ApiResultStatus.error(error: Exception(e.toString()));
      }
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId: 'feeding_delete_$logId',
          updateType: 'feeding_delete',
          timestamp: DateTime.now().toIso8601String(),
          payload: <String, dynamic>{'__logId': logId},
          childId: childId,
        ),
      );
      return const ApiResultStatus<bool>.data(data: true);
    }
  }

  Future<ApiResultStatus<List<FeedingLogModel>>> getRecentFeedingLogs(
    String childId, {
    int limit = 50,
  }) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _childrenCollection
          .doc(childId)
          .collection('feeding_logs')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      final List<FeedingLogModel> list = snap.docs
          .map(FeedingLogModel.fromDoc)
          .toList();
      return ApiResultStatus.data(data: list);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  // =========================================================================
  // 5. QUICK NOTE
  // =========================================================================

  Future<ApiResultStatus<String>> addQuickNote({
    required String childId,
    required QuickNoteModel log,
  }) async {
    try {
      if (childId.trim().isEmpty) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.pleaseSelectChildFirst,
              'Please select a child profile first.',
            ),
          ),
        );
      }

      if (await _isOffline()) {
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId: 'note_${DateTime.now().millisecondsSinceEpoch}',
            updateType: 'note',
            timestamp: DateTime.now().toIso8601String(),
            payload: log.toMap(),
            childId: childId,
          ),
        );
        return const ApiResultStatus.data(data: 'offline_queued');
      }

      QuickNoteModel enrichedLog = log;
      final String localAudio = (log.audioLocalPath ?? '').trim();
      if (localAudio.isNotEmpty &&
          (log.audioNetworkPath ?? '').trim().isEmpty) {
        final File audioFile = File(localAudio);
        if (audioFile.existsSync()) {
          final ApiResultStatus uploadRes = await AiRepo.instance
              .uploadAudioFileToFirebaseStorage(
                file: audioFile,
                referenceId: log.userId ?? preferences.getUserModel()?.uid,
              );
          if (uploadRes is Data && uploadRes.data is String) {
            final String url = (uploadRes.data as String).trim();
            if (url.isNotEmpty) {
              enrichedLog = log.copyWith(audioNetworkPath: url);
            }
          }
        }
      }

      final DocumentReference<Map<String, dynamic>> docRef =
          await _childrenCollection
              .doc(childId)
              .collection('quick_notes')
              .add(enrichedLog.toMap())
              .timeout(const Duration(seconds: 4));

      // Only fan out explicitly shared family notes to the shared timeline.
      if (enrichedLog.isSharedFamilyNote) {
        final String author =
            preferences.getUserModel()?.parentName?.trim() ??
            preferences.getUserModel()?.displayName?.trim() ??
            '';
        await _childrenCollection
            .doc(childId)
            .collection('events')
            .add({
              'type': 'quick_note',
              'timestamp': Timestamp.fromDate(enrichedLog.timestamp.toUtc()),
              'title': AppLocale.trStatic(
                LocaleKeys.quickNoteTitle,
                'Quick note',
              ),
              'subtitle': enrichedLog.note.trim().isNotEmpty
                  ? enrichedLog.note.trim()
                  : AppLocale.trStatic(LocaleKeys.chipVoiceNote, 'Voice note'),
              if (author.isNotEmpty) 'authorName': author,
              if (enrichedLog.audioLocalPath != null)
                'audioLocalPath': enrichedLog.audioLocalPath,
              if (enrichedLog.audioNetworkPath != null)
                'audioNetworkPath': enrichedLog.audioNetworkPath,
              if (enrichedLog.audioDurationSeconds != null)
                'audioDurationSeconds': enrichedLog.audioDurationSeconds,
              'isSharedFamilyNote': true,
              'createdAt': FieldValue.serverTimestamp(),
              'userId': enrichedLog.userId,
              'childId': childId,
              'noteId': docRef.id,
            })
            .timeout(const Duration(seconds: 4));
      }

      return ApiResultStatus.data(data: docRef.id);
    } catch (e) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId: 'note_${DateTime.now().millisecondsSinceEpoch}',
          updateType: 'note',
          timestamp: DateTime.now().toIso8601String(),
          payload: log.toMap(),
          childId: childId,
        ),
      );
      return const ApiResultStatus.data(data: 'offline_queued');
    }
  }

  // =========================================================================
  // RECENT LOG QUERIES (FOR JOURNEY & AUDITING)
  // =========================================================================

  Future<ApiResultStatus<List<SleepLogModel>>> getRecentSleepLogs(
    String childId, {
    int limit = 10,
  }) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _childrenCollection
          .doc(childId)
          .collection('sleep_logs')
          .orderBy('bedTime', descending: true)
          .limit(limit)
          .get();

      final List<SleepLogModel> list =
          snap.docs.map(SleepLogModel.fromDoc).toList()..sort(
            (SleepLogModel a, SleepLogModel b) =>
                b.bedTime.compareTo(a.bedTime),
          );
      return ApiResultStatus.data(data: list);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  Future<ApiResultStatus<List<TantrumLogModel>>> getRecentTantrumLogs(
    String childId, {
    int limit = 10,
  }) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _childrenCollection
          .doc(childId)
          .collection('tantrum_logs')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      final List<TantrumLogModel> list = snap.docs
          .map(TantrumLogModel.fromDoc)
          .toList();
      return ApiResultStatus.data(data: list);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  Future<ApiResultStatus<List<MoodLogModel>>> getRecentMoodLogs(
    String childId, {
    int limit = 10,
  }) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _childrenCollection
          .doc(childId)
          .collection('mood_logs')
          .orderBy('log_time', descending: true)
          .limit(limit)
          .get();

      final String currentUid = (preferences.getUserModel()?.uid ?? '').trim();
      final List<MoodLogModel> list = snap.docs.map((doc) {
        final MoodLogModel m = MoodLogModel.fromDoc(doc);
        final String authorUid = (m.userId ?? '').trim();
        if (authorUid.isNotEmpty &&
            currentUid.isNotEmpty &&
            authorUid != currentUid) {
          return MoodLogModel(
            id: m.id,
            childMood: m.childMood,
            parentMood: '',
            logTime: m.logTime,
            userId: m.userId,
            childId: m.childId,
            createdAt: m.createdAt,
          );
        }
        return m;
      }).toList();
      return ApiResultStatus.data(data: list);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  /// Resolves effective permissions for the signed-in caregiver on the active
  /// child. Returns `null` when the user is the primary parent/creator (full access),
  /// or explicit/default restrictions for secondary caregivers. Returns a locked
  /// dummy when no child/unlinked user is present for secondary checks.
  CaregiverPermissionsModel? resolveCurrentCaregiverPermissions() {
    final UserModel? user = preferences.getUserModel();
    if (user == null) {
      return const CaregiverPermissionsModel(
        caregiverEmail: '',
        canViewSleep: false,
        canViewFeeding: false,
        canViewBehaviour: false,
        canViewHealthNotes: false,
        canViewVaccination: false,
        canViewPlans: false,
        canViewChildEssentials: false,
        canViewFamilyNotes: false,
        canViewMentorSummaries: false,
      );
    }
    final ChildModel? child = preferences.getChildModel();
    final String currentUid = user.uid ?? '';
    if (child == null ||
        child.parentReferenceIds == null ||
        child.parentReferenceIds!.isEmpty) {
      return const CaregiverPermissionsModel(
        caregiverEmail: '',
        canViewSleep: false,
        canViewFeeding: false,
        canViewBehaviour: false,
        canViewHealthNotes: false,
        canViewVaccination: false,
        canViewPlans: false,
        canViewChildEssentials: false,
        canViewFamilyNotes: false,
        canViewMentorSummaries: false,
      );
    }

    final String ownerUid = FamilyMembershipHelpers.resolvePrimaryParentUid(
      primaryParentUid: child.primaryParentUid,
      parentReferenceIds: child.parentReferenceIds ?? const <String>[],
    );
    if (currentUid.isNotEmpty && currentUid == ownerUid) {
      return null; // Primary parent has full access.
    }
    if (!child.parentReferenceIds!.contains(currentUid)) {
      return const CaregiverPermissionsModel(
        caregiverEmail: '',
        canViewSleep: false,
        canViewFeeding: false,
        canViewBehaviour: false,
        canViewHealthNotes: false,
        canViewVaccination: false,
        canViewPlans: false,
        canViewChildEssentials: false,
        canViewFamilyNotes: false,
        canViewMentorSummaries: false,
      );
    }

    final String childId = child.reference?.id ?? '';
    final String email = user.email?.trim() ?? '';
    final String phone = user.phoneNumber?.trim() ?? '';
    Map<String, dynamic>? saved;
    if (childId.isNotEmpty) {
      if (currentUid.isNotEmpty) {
        saved ??= preferences.getCaregiverPermissions('${childId}_$currentUid');
      }
      if (saved == null && email.isNotEmpty) {
        saved = preferences.getCaregiverPermissions('${childId}_$email');
      }
      if (saved == null && phone.isNotEmpty) {
        saved = preferences.getCaregiverPermissions('${childId}_$phone');
      }
    }
    if (saved == null && email.isNotEmpty) {
      saved = preferences.getCaregiverPermissions(email);
    }
    if (saved == null && currentUid.isNotEmpty) {
      saved = preferences.getCaregiverPermissions(currentUid);
    }
    if (saved != null) {
      return CaregiverPermissionsModel.fromMap(saved);
    }
    return CaregiverPermissionsModel.defaultForRole(
      email: email.isNotEmpty ? email : phone,
      role: user.relationshipToChild ?? 'Partner',
      name: user.parentName,
    );
  }

  /// Syncs the active caregiver's own `caregiver_permissions/{uid}` document
  /// from Firestore and caches it under child-scoped keys.
  Future<CaregiverPermissionsModel?> syncCurrentCaregiverPermissions({
    required String childId,
  }) async {
    final String cid = childId.trim();
    if (cid.isEmpty) return null;
    final UserModel? user = preferences.getUserModel();
    final String uid = (user?.uid ?? '').trim();
    final String email = (user?.email ?? '').trim().toLowerCase();
    final String phone = (user?.phoneNumber ?? '').trim();
    if (uid.isEmpty && email.isEmpty) return null;

    try {
      final CollectionReference<Map<String, dynamic>> col = _childrenCollection
          .doc(cid)
          .collection('caregiver_permissions');
      DocumentSnapshot<Map<String, dynamic>>? snap;
      if (uid.isNotEmpty) {
        final DocumentSnapshot<Map<String, dynamic>> byUid = await col
            .doc(uid)
            .get()
            .timeout(const Duration(seconds: 4));
        if (byUid.exists) snap = byUid;
      }
      if (snap == null && email.isNotEmpty) {
        final DocumentSnapshot<Map<String, dynamic>> byEmail = await col
            .doc(email)
            .get()
            .timeout(const Duration(seconds: 4));
        if (byEmail.exists) snap = byEmail;
      }
      if (snap != null && snap.exists && snap.data() != null) {
        final CaregiverPermissionsModel model =
            CaregiverPermissionsModel.fromMap(snap.data()!);
        final Map<String, dynamic> serialized = model.toMap();
        await preferences.saveCaregiverPermissions(serialized);
        if (uid.isNotEmpty) {
          await preferences.putString(
            'caregiver_permissions_${cid}_$uid',
            json.encode(serialized),
          );
          await preferences.putString(
            'caregiver_permissions_$uid',
            json.encode(serialized),
          );
        }
        if (email.isNotEmpty) {
          await preferences.putString(
            'caregiver_permissions_${cid}_$email',
            json.encode(serialized),
          );
        }
        if (phone.isNotEmpty) {
          await preferences.putString(
            'caregiver_permissions_${cid}_$phone',
            json.encode(serialized),
          );
        }
        return model;
      }
    } catch (_) {}
    return resolveCurrentCaregiverPermissions();
  }

  /// Resolves caregiver permissions for current user context (Screen 58, Doc 01 §15).
  bool canCurrentCaregiverViewHealth() {
    final UserModel? user = preferences.getUserModel();
    if (user == null) return false;
    final ChildModel? child = preferences.getChildModel();
    final String currentUid = user.uid ?? '';

    if (child == null ||
        child.parentReferenceIds == null ||
        child.parentReferenceIds!.isEmpty) {
      return false;
    }

    final String ownerUid = FamilyMembershipHelpers.resolvePrimaryParentUid(
      primaryParentUid: child.primaryParentUid,
      parentReferenceIds: child.parentReferenceIds ?? const <String>[],
    );
    if (currentUid.isNotEmpty && currentUid == ownerUid) {
      return true;
    }
    if (!child.parentReferenceIds!.contains(currentUid)) {
      return false;
    }

    final CaregiverPermissionsModel? perms =
        resolveCurrentCaregiverPermissions();
    if (perms != null) {
      return perms.canViewHealthNotes;
    }

    // By default per V2 spec, Health notes are strictly private for secondary caregivers.
    return false;
  }

  bool canCurrentCaregiverViewSleep() {
    final UserModel? user = preferences.getUserModel();
    if (user == null) return true;
    final ChildModel? child = preferences.getChildModel();
    if (child == null ||
        child.parentReferenceIds == null ||
        child.parentReferenceIds!.isEmpty) {
      return true;
    }
    final CaregiverPermissionsModel? perms =
        resolveCurrentCaregiverPermissions();
    return perms?.canViewSleep ?? true;
  }

  bool canCurrentCaregiverViewBehaviour() {
    final UserModel? user = preferences.getUserModel();
    if (user == null) return true;
    final ChildModel? child = preferences.getChildModel();
    if (child == null ||
        child.parentReferenceIds == null ||
        child.parentReferenceIds!.isEmpty) {
      return true;
    }
    final CaregiverPermissionsModel? perms =
        resolveCurrentCaregiverPermissions();
    return perms?.canViewBehaviour ?? true;
  }

  bool canCurrentCaregiverViewVaccination() {
    final UserModel? user = preferences.getUserModel();
    if (user == null) return true;
    final ChildModel? child = preferences.getChildModel();
    if (child == null ||
        child.parentReferenceIds == null ||
        child.parentReferenceIds!.isEmpty) {
      return true;
    }
    final CaregiverPermissionsModel? perms =
        resolveCurrentCaregiverPermissions();
    return perms?.canViewVaccination ?? true;
  }

  bool canCurrentCaregiverViewChildEssentials() {
    final UserModel? user = preferences.getUserModel();
    if (user == null) return true;
    final ChildModel? child = preferences.getChildModel();
    if (child == null ||
        child.parentReferenceIds == null ||
        child.parentReferenceIds!.isEmpty) {
      return true;
    }
    final CaregiverPermissionsModel? perms =
        resolveCurrentCaregiverPermissions();
    return perms?.canViewChildEssentials ?? true;
  }

  bool canCurrentCaregiverViewFeeding() {
    final UserModel? user = preferences.getUserModel();
    if (user == null) return true; // Local single-parent or test fallback.
    final ChildModel? child = preferences.getChildModel();
    if (child == null ||
        child.parentReferenceIds == null ||
        child.parentReferenceIds!.isEmpty) {
      return true;
    }
    final CaregiverPermissionsModel? perms =
        resolveCurrentCaregiverPermissions();
    return perms?.canViewFeeding ?? true;
  }

  bool canCurrentCaregiverViewFamilyNotes() {
    final UserModel? user = preferences.getUserModel();
    if (user == null) return true;
    final ChildModel? child = preferences.getChildModel();
    if (child == null ||
        child.parentReferenceIds == null ||
        child.parentReferenceIds!.isEmpty) {
      return true;
    }
    final CaregiverPermissionsModel? perms =
        resolveCurrentCaregiverPermissions();
    return perms?.canViewFamilyNotes ?? true;
  }

  bool canCurrentCaregiverViewPlans() {
    final UserModel? user = preferences.getUserModel();
    if (user == null) return true;
    final ChildModel? child = preferences.getChildModel();
    if (child == null ||
        child.parentReferenceIds == null ||
        child.parentReferenceIds!.isEmpty) {
      return true;
    }
    final CaregiverPermissionsModel? perms =
        resolveCurrentCaregiverPermissions();
    return perms?.canViewPlans ?? true;
  }

  bool canCurrentCaregiverViewMentorSummaries() {
    final UserModel? user = preferences.getUserModel();
    if (user == null) return true;
    final ChildModel? child = preferences.getChildModel();
    if (child == null ||
        child.parentReferenceIds == null ||
        child.parentReferenceIds!.isEmpty) {
      return true;
    }
    final CaregiverPermissionsModel? perms =
        resolveCurrentCaregiverPermissions();
    return perms?.canViewMentorSummaries ?? true;
  }

  Future<ApiResultStatus<List<QuickNoteModel>>> getSharedFamilyNotes(
    String childId, {
    int limit = 20,
    @visibleForTesting
    Future<List<QuickNoteModel>> Function()? primaryFetchOverride,
    @visibleForTesting
    Future<List<QuickNoteModel>> Function()? fallbackFetchOverride,
  }) async {
    if (!canCurrentCaregiverViewFamilyNotes()) {
      return const ApiResultStatus<List<QuickNoteModel>>.data(
        data: <QuickNoteModel>[],
      );
    }
    try {
      final List<QuickNoteModel> rawList;
      if (primaryFetchOverride != null) {
        rawList = await primaryFetchOverride();
      } else {
        final QuerySnapshot<Map<String, dynamic>> snap =
            await _childrenCollection
                .doc(childId)
                .collection('quick_notes')
                .where('isSharedFamilyNote', isEqualTo: true)
                .orderBy('timestamp', descending: true)
                .limit(limit)
                .get();
        rawList = snap.docs.map(QuickNoteModel.fromDoc).toList();
      }
      final List<QuickNoteModel> sharedOnly = rawList
          .where((QuickNoteModel note) => note.isSharedFamilyNote)
          .toList();
      return ApiResultStatus<List<QuickNoteModel>>.data(data: sharedOnly);
    } on FirebaseException catch (e) {
      final String msg = (e.message ?? '').toLowerCase();
      if (e.code == 'failed-precondition' ||
          msg.contains('requires an index')) {
        try {
          final List<QuickNoteModel> fallbackList;
          if (fallbackFetchOverride != null) {
            fallbackList = await fallbackFetchOverride();
          } else {
            final QuerySnapshot<Map<String, dynamic>> fallbackSnap =
                await _childrenCollection
                    .doc(childId)
                    .collection('quick_notes')
                    .orderBy('timestamp', descending: true)
                    .limit(limit * 3)
                    .get();
            fallbackList = fallbackSnap.docs
                .map(QuickNoteModel.fromDoc)
                .toList();
          }
          final List<QuickNoteModel> sharedOnly = fallbackList
              .where((QuickNoteModel note) => note.isSharedFamilyNote)
              .take(limit)
              .toList();
          return ApiResultStatus<List<QuickNoteModel>>.data(data: sharedOnly);
        } catch (fallbackErr) {
          return ApiResultStatus.error(
            error: Exception(fallbackErr.toString()),
          );
        }
      }
      return ApiResultStatus.error(error: Exception(e.toString()));
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  Future<ApiResultStatus<String>> addSharedFamilyNote({
    required String childId,
    required String noteText,
  }) async {
    final String clean = noteText.trim();
    if (clean.isEmpty) {
      return ApiResultStatus<String>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.writeShortFamilyNoteError,
            'Please write a short note for your family.',
          ),
        ),
      );
    }
    final QuickNoteModel model = QuickNoteModel(
      note: clean,
      timestamp: DateTime.now(),
      userId: preferences.getUserModel()?.uid,
      childId: childId,
      createdAt: DateTime.now(),
      authorName: resolveCaregiverLabel(),
      isSharedFamilyNote: true,
    );
    return addQuickNote(childId: childId, log: model);
  }

  Future<ApiResultStatus<List<HealthLogModel>>> getRecentHealthLogs(
    String childId, {
    int limit = 10,
  }) async {
    try {
      if (!canCurrentCaregiverViewHealth()) {
        return const ApiResultStatus.data(data: <HealthLogModel>[]);
      }

      final QuerySnapshot<Map<String, dynamic>> snap = await _childrenCollection
          .doc(childId)
          .collection('health_logs')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      final List<HealthLogModel> list = snap.docs
          .map(HealthLogModel.fromDoc)
          .toList();
      return ApiResultStatus.data(data: list);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  Future<ApiResultStatus<List<QuickNoteModel>>> getRecentQuickNotes(
    String childId, {
    int limit = 10,
  }) async {
    try {
      final bool isSecondaryCaregiver =
          resolveCurrentCaregiverPermissions() != null;
      if (isSecondaryCaregiver) {
        return await getSharedFamilyNotes(childId, limit: limit);
      }
      final QuerySnapshot<Map<String, dynamic>> snap = await _childrenCollection
          .doc(childId)
          .collection('quick_notes')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      final List<QuickNoteModel> list = snap.docs
          .map(QuickNoteModel.fromDoc)
          .toList();
      return ApiResultStatus.data(data: list);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  Future<ApiResultStatus<List<TimelineEventModel>>> getTimelineEvents(
    String childId, {
    int limit = 50,
  }) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _childrenCollection
          .doc(childId)
          .collection('events')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      final List<TimelineEventModel> rawEvents = snap.docs
          .where((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
            final Map<String, dynamic> d = doc.data();
            if (d['type'] == 'quick_note' && d['isSharedFamilyNote'] == false) {
              return false;
            }
            return true;
          })
          .map(TimelineEventModel.fromFirestore)
          .toList();

      final List<TimelineEventModel> list =
          FamilyMembershipHelpers.filterPermittedTimelineEvents<
            TimelineEventModel
          >(
            events: rawEvents,
            canViewSleep: canCurrentCaregiverViewSleep(),
            canViewFeeding: canCurrentCaregiverViewFeeding(),
            canViewBehaviour: canCurrentCaregiverViewBehaviour(),
            canViewHealth: canCurrentCaregiverViewHealth(),
            canViewFamilyNotes: canCurrentCaregiverViewFamilyNotes(),
            typeOf: (TimelineEventModel event) => event.type,
          );

      return ApiResultStatus.data(data: list);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  Future<ApiResultStatus<String>> addTimelineEvent({
    required String childId,
    required String type,
    required String title,
    required String subtitle,
    DateTime? timestamp,
  }) async {
    try {
      final DateTime now = timestamp ?? DateTime.now();
      final DocumentReference<Map<String, dynamic>> docRef =
          await _childrenCollection
              .doc(childId)
              .collection('events')
              .add(<String, dynamic>{
                'type': type,
                'title': title,
                'subtitle': subtitle,
                'timestamp': Timestamp.fromDate(now.toUtc()),
                'createdAt': FieldValue.serverTimestamp(),
              });
      return ApiResultStatus.data(data: docRef.id);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }
}
