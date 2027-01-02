import 'dart:async';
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
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/mood_log_model.dart';
import 'package:loving_brain/model/pending_local_update_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/model/timeline_event_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/extra_methods.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/ai_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

/// Singleton Repository managing offline resilience, local queueing, and retry sync.
/// Conforms to AGENTS.md §7 and V2 Spec (04_DATABASE_SCHEMA_AND_OFFLINE_RULES.md).
class OfflineSyncRepo {
  OfflineSyncRepo._() {
    initAutoSyncListener();
  }
  static final OfflineSyncRepo _instance = OfflineSyncRepo._();
  factory OfflineSyncRepo() => _instance;
  static OfflineSyncRepo get instance => _instance;

  static const String _prefKeyPendingUpdates = 'pending_offline_sync_queue';
  final List<PendingLocalUpdateModel> _inMemoryQueue =
      <PendingLocalUpdateModel>[];
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Future<ApiResultStatus<int>>? _inFlightSync;

  void initAutoSyncListener() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) async {
      final bool hasConnection = results.any(
        (ConnectivityResult r) => r != ConnectivityResult.none,
      );
      if (hasConnection) {
        await syncPendingUpdates();
      }
    });
  }

  /// Loads pending updates stored locally in SharedPreferences
  Future<void> loadPersistedQueue() async {
    try {
      final String? raw = preferences.getString(_prefKeyPendingUpdates);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = json.decode(raw) as List<dynamic>;
        _inMemoryQueue.clear();
        for (final dynamic item in decoded) {
          if (item is Map<String, dynamic>) {
            _inMemoryQueue.add(PendingLocalUpdateModel.fromJson(item));
          }
        }
      }
    } catch (_) {
      // In case of parsing failure, avoid throwing
    }
  }

  /// Returns current list of pending updates
  Future<List<PendingLocalUpdateModel>> getPendingUpdates() async {
    if (_inMemoryQueue.isEmpty) {
      await loadPersistedQueue();
    }
    return List<PendingLocalUpdateModel>.unmodifiable(_inMemoryQueue);
  }

  /// Queues an update locally when network is unavailable or save fails (Screen 67)
  Future<ApiResultStatus<bool>> queuePendingUpdate(
    PendingLocalUpdateModel update,
  ) async {
    try {
      if (_inMemoryQueue.isEmpty) {
        await loadPersistedQueue();
      }
      final String? docId = update.payload['__docId']?.toString().trim();
      _inMemoryQueue.removeWhere((PendingLocalUpdateModel item) {
        if (item.id == update.id) {
          return true;
        }
        if (docId != null &&
            docId.isNotEmpty &&
            item.type.toLowerCase() == update.type.toLowerCase()) {
          final String? existingDocId = item.payload['__docId']
              ?.toString()
              .trim();
          return existingDocId == docId;
        }
        return false;
      });
      _inMemoryQueue.add(update);
      await _persistQueue();
      return const ApiResultStatus.data(data: true);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  /// Removes a synced or discarded update by ID
  Future<void> removePendingUpdate(String updateId) async {
    if (_inMemoryQueue.isEmpty) {
      await loadPersistedQueue();
    }
    _inMemoryQueue.removeWhere(
      (PendingLocalUpdateModel item) =>
          item.id == updateId || item.clientUpdateId == updateId,
    );
    await _persistQueue();
  }

  /// Removes queued feeding create/edit operations associated with [logId].
  Future<void> removeQueuedFeedingUpdatesForLog(String logId) async {
    final String trimmed = logId.trim();
    if (trimmed.isEmpty) {
      return;
    }
    if (_inMemoryQueue.isEmpty) {
      await loadPersistedQueue();
    }
    _inMemoryQueue.removeWhere((PendingLocalUpdateModel item) {
      final String typeLower = item.type.toLowerCase();
      if (typeLower != 'feeding' && typeLower != 'feeding_edit') {
        return false;
      }
      final String? docId = item.payload['__docId']?.toString().trim();
      final String? editId = item.payload['__logId']?.toString().trim();
      return docId == trimmed || editId == trimmed || item.id == trimmed;
    });
    await _persistQueue();
  }

  /// Updates the payload of an already queued pending update matching [clientUpdateId].
  Future<bool> updateQueuedPayload(
    String clientUpdateId,
    Map<String, dynamic> payload,
  ) async {
    if (_inMemoryQueue.isEmpty) {
      await loadPersistedQueue();
    }
    final int idx = _inMemoryQueue.indexWhere(
      (PendingLocalUpdateModel item) =>
          item.clientUpdateId == clientUpdateId || item.id == clientUpdateId,
    );
    if (idx < 0) {
      return false;
    }
    final String? existingDocId = _inMemoryQueue[idx].payload['__docId']
        ?.toString()
        .trim();
    final Map<String, dynamic> mergedPayload = Map<String, dynamic>.from(
      sanitizeForJson(payload) as Map,
    );
    if (existingDocId != null &&
        existingDocId.isNotEmpty &&
        !mergedPayload.containsKey('__docId')) {
      mergedPayload['__docId'] = existingDocId;
    }
    _inMemoryQueue[idx] = _inMemoryQueue[idx].copyWith(payload: mergedPayload);
    await _persistQueue();
    return true;
  }

  /// Removes any queued update matching either [id] or [clientUpdateId].
  Future<void> removeQueuedByClientId(String clientUpdateId) async {
    if (_inMemoryQueue.isEmpty) {
      await loadPersistedQueue();
    }
    _inMemoryQueue.removeWhere(
      (PendingLocalUpdateModel item) =>
          item.clientUpdateId == clientUpdateId || item.id == clientUpdateId,
    );
    await _persistQueue();
  }

  /// Clears the entire queue
  Future<void> clearQueue() async {
    _inMemoryQueue.clear();
    await _persistQueue();
  }

  Future<void> _persistQueue() async {
    try {
      final List<Map<String, dynamic>> rawList = _inMemoryQueue
          .map((PendingLocalUpdateModel item) => item.toJson())
          .toList();
      await preferences.putString(_prefKeyPendingUpdates, json.encode(rawList));
    } catch (_) {}
  }

  /// Syncs all queued updates when connection is restored (Screen 68).
  Future<ApiResultStatus<int>> syncPendingUpdates() {
    final Future<ApiResultStatus<int>>? active = _inFlightSync;
    if (active != null) {
      return active;
    }
    final Future<ApiResultStatus<int>> run = _syncPendingUpdatesInternal()
        .whenComplete(() {
          _inFlightSync = null;
        });
    _inFlightSync = run;
    return run;
  }

  Future<ApiResultStatus<int>> _syncPendingUpdatesInternal() async {
    if (_inMemoryQueue.isEmpty) {
      await loadPersistedQueue();
    }
    if (_inMemoryQueue.isEmpty) {
      return const ApiResultStatus.data(data: 0);
    }

    int syncedCount = 0;
    final List<PendingLocalUpdateModel> snapshot =
        List<PendingLocalUpdateModel>.from(_inMemoryQueue);
    final String fallbackChildId =
        TodayLogRepo.instance.resolveActiveChildId() ??
        preferences.getChildModel()?.reference?.id ??
        'default_child';

    const Set<String> userScopedTypes = <String>{
      'membership_progress',
      'program_progress',
      'expert_question',
    };

    for (final PendingLocalUpdateModel item in snapshot) {
      try {
        final String normalizedType = item.type.toLowerCase();
        final String childId =
            (item.childId != null && item.childId!.isNotEmpty)
            ? item.childId!
            : fallbackChildId;
        if (!userScopedTypes.contains(normalizedType) &&
            (childId.isEmpty || childId == 'default_child')) {
          continue;
        }

        bool success = false;
        try {
          final CollectionReference<Map<String, dynamic>> childrenCollection =
              FirebaseFirestore.instance.collection('children');

          String currentUid = item.payload['userId']?.toString() ?? '';
          if (currentUid.isEmpty) {
            try {
              currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
            } catch (_) {}
          }
          if (currentUid.isEmpty) {
            currentUid = preferences.getUserModel()?.uid ?? '';
          }

          switch (item.type.toLowerCase()) {
            case 'note':
              final Map<String, dynamic> firestorePayload =
                  Map<String, dynamic>.from(item.payload);
              final String localAudioPath =
                  (firestorePayload['audioLocalPath'] as String?)?.trim() ?? '';
              if (localAudioPath.isNotEmpty &&
                  (firestorePayload['audioNetworkPath'] as String? ?? '')
                      .trim()
                      .isEmpty) {
                final File audioFile = File(localAudioPath);
                if (audioFile.existsSync()) {
                  final ApiResultStatus uploadRes = await AiRepo.instance
                      .uploadAudioFileToFirebaseStorage(
                        file: audioFile,
                        referenceId: currentUid,
                      );
                  if (uploadRes is Data && uploadRes.data is String) {
                    final String url = (uploadRes.data as String).trim();
                    if (url.isNotEmpty) {
                      firestorePayload['audioNetworkPath'] = url;
                    }
                  }
                }
              }
              if (firestorePayload['timestamp'] is String) {
                firestorePayload['timestamp'] = Timestamp.fromDate(
                  DateTime.tryParse(
                        firestorePayload['timestamp'] as String,
                      )?.toUtc() ??
                      item.timestamp.toUtc(),
                );
              }
              firestorePayload['createdAt'] = FieldValue.serverTimestamp();

              final DocumentReference<Map<String, dynamic>> docRef =
                  await childrenCollection
                      .doc(childId)
                      .collection('quick_notes')
                      .add(firestorePayload)
                      .timeout(const Duration(seconds: 6));

              if (item.payload['isSharedFamilyNote'] == true) {
                final String noteText =
                    (item.payload['note'] as String?)?.trim() ?? '';
                final String author =
                    preferences.getUserModel()?.parentName?.trim() ??
                    preferences.getUserModel()?.displayName?.trim() ??
                    '';
                await childrenCollection
                    .doc(childId)
                    .collection('events')
                    .add(<String, dynamic>{
                      'type': 'quick_note',
                      'timestamp': Timestamp.fromDate(item.timestamp.toUtc()),
                      'title': AppLocale.trStatic(
                        LocaleKeys.quickNoteTitle,
                        'Quick note',
                      ),
                      'subtitle': noteText.isNotEmpty
                          ? noteText
                          : AppLocale.trStatic(
                              LocaleKeys.chipVoiceNote,
                              'Voice note',
                            ),
                      if (author.isNotEmpty) 'authorName': author,
                      if (firestorePayload['audioLocalPath'] != null)
                        'audioLocalPath': firestorePayload['audioLocalPath'],
                      if (firestorePayload['audioNetworkPath'] != null)
                        'audioNetworkPath':
                            firestorePayload['audioNetworkPath'],
                      if (item.payload['audioDurationSeconds'] != null)
                        'audioDurationSeconds':
                            item.payload['audioDurationSeconds'],
                      'isSharedFamilyNote': true,
                      'createdAt': FieldValue.serverTimestamp(),
                      'userId': currentUid,
                      'childId': childId,
                      'noteId': docRef.id,
                    })
                    .timeout(const Duration(seconds: 6));
              }
              success = true;
              break;

            case 'sleep':
              final Map<String, dynamic> firestorePayload =
                  Map<String, dynamic>.from(item.payload);
              DateTime wakeTime = item.timestamp;
              if (firestorePayload['wakeTime'] is String) {
                wakeTime =
                    DateTime.tryParse(firestorePayload['wakeTime'] as String) ??
                    item.timestamp;
                firestorePayload['wakeTime'] = Timestamp.fromDate(
                  wakeTime.toUtc(),
                );
              } else if (firestorePayload['wakeTime'] is Timestamp) {
                wakeTime = (firestorePayload['wakeTime'] as Timestamp)
                    .toDate()
                    .toLocal();
              }
              if (firestorePayload['bedTime'] is String) {
                firestorePayload['bedTime'] = Timestamp.fromDate(
                  DateTime.tryParse(
                        firestorePayload['bedTime'] as String,
                      )?.toUtc() ??
                      item.timestamp.toUtc(),
                );
              }
              if (firestorePayload['date'] is String) {
                final DateTime parsedDate =
                    DateTime.tryParse(firestorePayload['date'] as String) ??
                    wakeTime;
                firestorePayload['date'] = Timestamp.fromDate(
                  DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
                );
              } else if (firestorePayload['date'] is! Timestamp) {
                firestorePayload['date'] = Timestamp.fromDate(
                  DateTime(wakeTime.year, wakeTime.month, wakeTime.day),
                );
              }
              firestorePayload['createdAt'] = FieldValue.serverTimestamp();

              final DocumentReference<Map<String, dynamic>> docRef =
                  await childrenCollection
                      .doc(childId)
                      .collection('sleep_logs')
                      .add(firestorePayload)
                      .timeout(const Duration(seconds: 6));

              final int durationMins =
                  (item.payload['durationMinutes'] as num?)?.toInt() ?? 0;
              final int qualityIdx =
                  (item.payload['sleepQualityIndex'] as num?)?.toInt() ?? 2;
              final bool isNightWaking = item.payload['isNightWaking'] == true;

              await childrenCollection
                  .doc(childId)
                  .collection('events')
                  .add(<String, dynamic>{
                    'type': 'sleep_log',
                    'timestamp': Timestamp.fromDate(wakeTime.toUtc()),
                    'title': AppLocale.trStatic(
                      LocaleKeys.sleepUpdateSheetTitle,
                      'Sleep update',
                    ),
                    'subtitle': AppLocale.trStatic(
                      LocaleKeys.sleepLogSummaryLine,
                      '${TimelineEventModel.formatSleepDuration(durationMins)} • Quality: ${qualityIdx + 1}/5${isNightWaking ? " • Night waking" : ""}',
                      namedArgs: <String, String>{
                        'duration': TimelineEventModel.formatSleepDuration(
                          durationMins,
                        ),
                        'quality': '${qualityIdx + 1}',
                        'nightWaking': isNightWaking
                            ? AppLocale.trStatic(
                                LocaleKeys.nightWakingSuffix,
                                ' • Night waking',
                              )
                            : '',
                      },
                    ),
                    'createdAt': FieldValue.serverTimestamp(),
                    'userId': currentUid,
                    'childId': childId,
                    'sleepLogId': docRef.id,
                  })
                  .timeout(const Duration(seconds: 6));
              success = true;
              break;

            case 'tantrum':
            case 'behaviour':
              final Map<String, dynamic> firestorePayload =
                  Map<String, dynamic>.from(item.payload);
              if (firestorePayload['timestamp'] is String) {
                firestorePayload['timestamp'] = Timestamp.fromDate(
                  DateTime.tryParse(
                        firestorePayload['timestamp'] as String,
                      )?.toUtc() ??
                      item.timestamp.toUtc(),
                );
              }
              firestorePayload['createdAt'] = FieldValue.serverTimestamp();

              final DocumentReference<Map<String, dynamic>> docRef =
                  await childrenCollection
                      .doc(childId)
                      .collection('tantrum_logs')
                      .add(firestorePayload)
                      .timeout(const Duration(seconds: 6));

              final String whatHappened =
                  (item.payload['whatHappened'] as String?)?.trim() ??
                  AppLocale.trStatic(
                    LocaleKeys.behaviourCheckInEvent,
                    'Behaviour check-in',
                  );
              final List<dynamic> triggers =
                  (item.payload['triggers'] as List<dynamic>?) ?? <dynamic>[];
              final String triggersStr = triggers.isNotEmpty
                  ? ' (${triggers.map((dynamic t) => TantrumLogModel.localizeTrigger(t.toString())).join(", ")})'
                  : '';
              final String whatHelped =
                  (item.payload['whatHelped'] as String?)?.trim() ?? '';
              final String localizedHelped = whatHelped.isNotEmpty
                  ? TantrumLogModel.localizeWhatHelped(whatHelped)
                  : '';
              final String helpedStr = localizedHelped.isNotEmpty
                  ? AppLocale.trStatic(
                      LocaleKeys.offlineHelpedSuffix,
                      ' • Helped: $localizedHelped',
                      namedArgs: <String, String>{'helped': localizedHelped},
                    )
                  : '';

              final String localizedTriggersList = triggers
                  .map(
                    (dynamic t) =>
                        TantrumLogModel.localizeTrigger(t.toString()),
                  )
                  .join(', ');
              try {
                await childrenCollection
                    .doc(childId)
                    .collection('behaviours')
                    .add(<String, dynamic>{
                      'behaviour': whatHappened,
                      'note': AppLocale.trStatic(
                        LocaleKeys.triggersHelpedLine,
                        'Triggers: $localizedTriggersList | Helped: $localizedHelped',
                        namedArgs: <String, String>{
                          'triggers': localizedTriggersList,
                          'helped': localizedHelped,
                        },
                      ),
                      'time_stamp': Timestamp.fromDate(item.timestamp.toUtc()),
                      'intensity': item.payload['intensity'],
                      'triggers': item.payload['triggers'],
                      'whatHelped': item.payload['whatHelped'],
                      'userId': currentUid,
                      'childId': childId,
                      'tantrumLogId': docRef.id,
                      'createdAt': FieldValue.serverTimestamp(),
                    })
                    .timeout(const Duration(seconds: 6));
              } catch (_) {}

              await childrenCollection
                  .doc(childId)
                  .collection('events')
                  .add(<String, dynamic>{
                    'type': 'tantrum_log',
                    'timestamp': Timestamp.fromDate(item.timestamp.toUtc()),
                    'title': AppLocale.trStatic(
                      LocaleKeys.tantrumUpdateSheetTitle,
                      'Tantrum update',
                    ),
                    'subtitle': '$whatHappened$triggersStr$helpedStr',
                    'createdAt': FieldValue.serverTimestamp(),
                    'userId': currentUid,
                    'childId': childId,
                    'tantrumLogId': docRef.id,
                  })
                  .timeout(const Duration(seconds: 6));
              success = true;
              break;

            case 'health':
              final Map<String, dynamic> firestorePayload =
                  Map<String, dynamic>.from(item.payload);
              if (firestorePayload['timestamp'] is String) {
                firestorePayload['timestamp'] = Timestamp.fromDate(
                  DateTime.tryParse(
                        firestorePayload['timestamp'] as String,
                      )?.toUtc() ??
                      item.timestamp.toUtc(),
                );
              }
              firestorePayload['createdAt'] = FieldValue.serverTimestamp();

              final DocumentReference<Map<String, dynamic>> docRef =
                  await childrenCollection
                      .doc(childId)
                      .collection('health_logs')
                      .add(firestorePayload)
                      .timeout(const Duration(seconds: 6));

              final List<dynamic> issues =
                  (item.payload['issues'] as List<dynamic>?) ?? <dynamic>[];
              final String localizedIssues = issues
                  .map(
                    (dynamic e) => HealthLogModel.localizeIssue(e.toString()),
                  )
                  .join(', ');
              final String notes =
                  (item.payload['notes'] as String?)?.trim() ?? '';
              final String notesPart = notes.isNotEmpty ? ' • $notes' : '';

              await childrenCollection
                  .doc(childId)
                  .collection('events')
                  .add(<String, dynamic>{
                    'type': 'health_log',
                    'timestamp': Timestamp.fromDate(item.timestamp.toUtc()),
                    'title': AppLocale.trStatic(
                      LocaleKeys.healthUpdateSheetTitle,
                      'Health update',
                    ),
                    'subtitle': '$localizedIssues$notesPart',
                    'createdAt': FieldValue.serverTimestamp(),
                    'userId': currentUid,
                    'childId': childId,
                    'healthLogId': docRef.id,
                  })
                  .timeout(const Duration(seconds: 6));
              success = true;
              break;

            case 'feeding':
              final Map<String, dynamic> firestorePayload =
                  Map<String, dynamic>.from(item.payload);
              final String? queuedDocId = firestorePayload
                  .remove('__docId')
                  ?.toString()
                  .trim();
              if (firestorePayload['timestamp'] is String) {
                firestorePayload['timestamp'] = Timestamp.fromDate(
                  DateTime.tryParse(
                        firestorePayload['timestamp'] as String,
                      )?.toUtc() ??
                      item.timestamp.toUtc(),
                );
              }
              firestorePayload['createdAt'] = FieldValue.serverTimestamp();

              final CollectionReference<Map<String, dynamic>> feedingCol =
                  childrenCollection.doc(childId).collection('feeding_logs');
              final DocumentReference<Map<String, dynamic>> feedRef =
                  (queuedDocId != null && queuedDocId.isNotEmpty)
                  ? feedingCol.doc(queuedDocId)
                  : feedingCol.doc();
              await feedRef
                  .set(firestorePayload)
                  .timeout(const Duration(seconds: 6));

              final FeedingLogModel parsed = FeedingLogModel.fromMap(
                item.payload,
              );
              final String caregiver = parsed.caregiverName.trim().isNotEmpty
                  ? parsed.caregiverName.trim()
                  : TodayLogRepo.instance.resolveCaregiverLabel();
              final String detail = parsed.formatDetailSummary();

              try {
                await childrenCollection
                    .doc(childId)
                    .collection('events')
                    .doc('feeding_${feedRef.id}')
                    .set(<String, dynamic>{
                      'type': 'feeding_log',
                      'timestamp': Timestamp.fromDate(item.timestamp.toUtc()),
                      'title': parsed.displayTitle,
                      'subtitle': detail.isNotEmpty
                          ? AppLocale.trStatic(
                              LocaleKeys.detailAddedByCaregiver,
                              '$detail · Added by $caregiver',
                              namedArgs: <String, String>{
                                'detail': detail,
                                'name': caregiver,
                              },
                            )
                          : AppLocale.trStatic(
                              LocaleKeys.addedByCaregiver,
                              'Added by $caregiver',
                              namedArgs: <String, String>{'name': caregiver},
                            ),
                      if (caregiver.isNotEmpty) 'authorName': caregiver,
                      'createdAt': FieldValue.serverTimestamp(),
                      'userId': currentUid,
                      'childId': childId,
                      'feedingLogId': feedRef.id,
                    })
                    .timeout(const Duration(seconds: 6));
              } catch (_) {}
              success = true;
              break;

            case 'mood':
              final Map<String, dynamic> firestorePayload =
                  Map<String, dynamic>.from(item.payload);
              Timestamp? resolvedMoodTs;
              if (firestorePayload['timestamp'] is String) {
                resolvedMoodTs = Timestamp.fromDate(
                  DateTime.tryParse(
                        firestorePayload['timestamp'] as String,
                      )?.toUtc() ??
                      item.timestamp.toUtc(),
                );
                firestorePayload['timestamp'] = resolvedMoodTs;
              } else if (firestorePayload['timestamp'] is Timestamp) {
                resolvedMoodTs = firestorePayload['timestamp'] as Timestamp;
              }
              if (firestorePayload['logTime'] is String) {
                resolvedMoodTs = Timestamp.fromDate(
                  DateTime.tryParse(
                        firestorePayload['logTime'] as String,
                      )?.toUtc() ??
                      item.timestamp.toUtc(),
                );
                firestorePayload['logTime'] = resolvedMoodTs;
              }
              if (firestorePayload['log_time'] is String) {
                resolvedMoodTs = Timestamp.fromDate(
                  DateTime.tryParse(
                        firestorePayload['log_time'] as String,
                      )?.toUtc() ??
                      item.timestamp.toUtc(),
                );
                firestorePayload['log_time'] = resolvedMoodTs;
              } else if (firestorePayload['log_time'] is! Timestamp) {
                firestorePayload['log_time'] =
                    resolvedMoodTs ??
                    (firestorePayload['logTime'] is Timestamp
                        ? firestorePayload['logTime']
                        : Timestamp.fromDate(item.timestamp.toUtc()));
              }
              firestorePayload['createdAt'] = FieldValue.serverTimestamp();

              final DocumentReference<Map<String, dynamic>> docRef =
                  await childrenCollection
                      .doc(childId)
                      .collection('mood_logs')
                      .add(firestorePayload)
                      .timeout(const Duration(seconds: 6));

              if (currentUid.isNotEmpty) {
                try {
                  final DateTime moodDate = resolvedMoodTs != null
                      ? resolvedMoodTs.toDate().toLocal()
                      : item.timestamp.toLocal();
                  final String dateKey = DateFormat(
                    'yyyy-MM-dd',
                  ).format(moodDate);
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(currentUid)
                      .collection('mood')
                      .doc(dateKey)
                      .set(firestorePayload, SetOptions(merge: true))
                      .timeout(const Duration(seconds: 6));
                } catch (_) {}
              }

              final String rawChildMood =
                  (item.payload['childMood'] as String?) ?? 'Calm';
              final String localizedChildMood = MoodLogModel.localizeMood(
                rawChildMood,
              );

              await childrenCollection
                  .doc(childId)
                  .collection('events')
                  .add(<String, dynamic>{
                    'type': 'mood_log',
                    'timestamp': Timestamp.fromDate(item.timestamp.toUtc()),
                    'title': AppLocale.trStatic(
                      LocaleKeys.timelineMoodCheckIn,
                      'Mood check-in',
                    ),
                    'subtitle': AppLocale.trStatic(
                      LocaleKeys.childColonMood,
                      'Child: $localizedChildMood',
                      namedArgs: <String, String>{'mood': localizedChildMood},
                    ),
                    'createdAt': FieldValue.serverTimestamp(),
                    'userId': currentUid,
                    'childId': childId,
                    'moodLogId': docRef.id,
                  })
                  .timeout(const Duration(seconds: 6));
              success = true;
              break;

            case 'sleep_edit':
              final String? logId = item.payload['__logId']?.toString().trim();
              if (logId != null && logId.isNotEmpty) {
                final Map<String, dynamic> raw = Map<String, dynamic>.from(
                  item.payload,
                )..remove('__logId');
                final Map<String, dynamic> rehydrated = _rehydrateImportMap(
                  raw,
                  dateFields: const <String>[
                    'date',
                    'bedTime',
                    'wakeTime',
                    'createdAt',
                  ],
                );
                await childrenCollection
                    .doc(childId)
                    .collection('sleep_logs')
                    .doc(logId)
                    .update(rehydrated)
                    .timeout(const Duration(seconds: 6));
              }
              success = true;
              break;

            case 'tantrum_edit':
              final String? logId = item.payload['__logId']?.toString().trim();
              if (logId != null && logId.isNotEmpty) {
                final Map<String, dynamic> raw = Map<String, dynamic>.from(
                  item.payload,
                )..remove('__logId');
                final TantrumLogModel model = TantrumLogModel.fromMap(
                  raw,
                  id: logId,
                );
                await TodayLogRepo.instance.editTantrumLog(
                  childId: childId,
                  logId: logId,
                  log: model,
                );
              }
              success = true;
              break;

            case 'health_edit':
              final String? logId = item.payload['__logId']?.toString().trim();
              if (logId != null && logId.isNotEmpty) {
                final Map<String, dynamic> raw = Map<String, dynamic>.from(
                  item.payload,
                )..remove('__logId');
                final HealthLogModel model = HealthLogModel.fromMap(
                  raw,
                  id: logId,
                );
                await TodayLogRepo.instance.editHealthLog(
                  childId: childId,
                  logId: logId,
                  log: model,
                );
              }
              success = true;
              break;

            case 'feeding_edit':
              final String? logId = item.payload['__logId']?.toString().trim();
              if (logId != null && logId.isNotEmpty) {
                final Map<String, dynamic> raw = Map<String, dynamic>.from(
                  item.payload,
                )..remove('__logId');
                final FeedingLogModel model = FeedingLogModel.fromMap(
                  raw,
                  id: logId,
                );
                await TodayLogRepo.instance.updateFeedingLog(
                  childId: childId,
                  logId: logId,
                  log: model,
                );
              }
              success = true;
              break;

            case 'feeding_delete':
              final String? logId = item.payload['__logId']?.toString().trim();
              if (logId != null && logId.isNotEmpty) {
                await childrenCollection
                    .doc(childId)
                    .collection('feeding_logs')
                    .doc(logId)
                    .delete()
                    .timeout(const Duration(seconds: 6));
                try {
                  final QuerySnapshot<Map<String, dynamic>> evSnap =
                      await childrenCollection
                          .doc(childId)
                          .collection('events')
                          .where('feedingLogId', isEqualTo: logId)
                          .get()
                          .timeout(const Duration(seconds: 4));
                  for (final QueryDocumentSnapshot<Map<String, dynamic>> ev
                      in evSnap.docs) {
                    await ev.reference.delete();
                  }
                } catch (_) {}
              }
              success = true;
              break;

            case 'experiment_start':
              final DateTime expStart =
                  DateTime.tryParse(
                    item.payload['startDate']?.toString() ?? '',
                  ) ??
                  item.timestamp;
              final DateTime expReview =
                  DateTime.tryParse(
                    item.payload['reviewDate']?.toString() ?? '',
                  ) ??
                  expStart.add(const Duration(days: 7));
              await childrenCollection
                  .doc(childId)
                  .collection('experiments')
                  .add(<String, dynamic>{
                    'childId': childId,
                    'changeTitle': item.payload['changeTitle'] ?? '',
                    'observeTarget': item.payload['observeTarget'] ?? '',
                    'startDate': Timestamp.fromDate(expStart.toUtc()),
                    'targetDays': item.payload['targetDays'] ?? 7,
                    'reviewDate': Timestamp.fromDate(expReview.toUtc()),
                    'status': item.payload['status'] ?? 'active',
                    'resultNote': item.payload['resultNote'],
                    'createdAt': FieldValue.serverTimestamp(),
                  })
                  .timeout(const Duration(seconds: 6));
              success = true;
              break;

            case 'experiment_finish':
            case 'experiment_complete':
              final String expId =
                  item.payload['experimentId']?.toString().trim() ?? '';
              if (expId.isNotEmpty) {
                await childrenCollection
                    .doc(childId)
                    .collection('experiments')
                    .doc(expId)
                    .set(<String, dynamic>{
                      'status': item.updateType == 'experiment_complete'
                          ? 'completed'
                          : 'ended_early',
                      'resultNote': item.payload['resultNote'] ?? '',
                      'updatedAt': FieldValue.serverTimestamp(),
                    }, SetOptions(merge: true))
                    .timeout(const Duration(seconds: 6));
              }
              success = true;
              break;

            case 'milestone_observation':
              final String mKey =
                  item.payload['milestoneKey']?.toString().trim() ?? '';
              if (mKey.isNotEmpty) {
                final DateTime obsTime =
                    DateTime.tryParse(
                      item.payload['updatedAt']?.toString() ?? '',
                    ) ??
                    item.timestamp;
                await childrenCollection
                    .doc(childId)
                    .collection('milestone_observations')
                    .doc(mKey)
                    .set(<String, dynamic>{
                      'milestone_key': mKey,
                      'status': item.payload['status'] ?? 'not_answered',
                      'updated_by_name': item.payload['updatedByName'] ?? '',
                      'updated_at': Timestamp.fromDate(obsTime.toUtc()),
                    }, SetOptions(merge: true))
                    .timeout(const Duration(seconds: 6));
              }
              success = true;
              break;

            case 'milestone':
              final DateTime msTime =
                  DateTime.tryParse(
                    item.payload['timestamp']?.toString() ?? '',
                  ) ??
                  item.timestamp;
              final Map<String, dynamic> msData = Map<String, dynamic>.from(
                item.payload,
              )..['timestamp'] = Timestamp.fromDate(msTime.toUtc());
              await FirebaseFirestore.instance
                  .collection('milestones')
                  .add(msData)
                  .timeout(const Duration(seconds: 6));
              await childrenCollection
                  .doc(childId)
                  .collection('events')
                  .add(<String, dynamic>{
                    'type': 'milestone',
                    'milestone_key': item.payload['milestone_key'] ?? '',
                    'title': item.payload['title'] ?? '',
                    'chapter': item.payload['chapter'] ?? 1,
                    'timestamp': Timestamp.fromDate(msTime.toUtc()),
                    'updated_by': item.payload['logged_by'] ?? '',
                  })
                  .timeout(const Duration(seconds: 6));
              success = true;
              break;

            case 'membership_progress':
              final String targetUid =
                  (item.payload['uid']?.toString().trim() ?? '').isNotEmpty
                  ? item.payload['uid'].toString().trim()
                  : currentUid;
              if (targetUid.isNotEmpty) {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(targetUid)
                    .set(<String, dynamic>{
                      'rest_together_completed_days':
                          item.payload['rest_together_completed_days'] ??
                          <dynamic>[],
                      'short_program_completed_lessons':
                          item.payload['short_program_completed_lessons'] ??
                          <String, dynamic>{},
                    }, SetOptions(merge: true))
                    .timeout(const Duration(seconds: 6));
              }
              success = true;
              break;

            case 'program_progress':
              final String targetUid =
                  (item.payload['family_id']?.toString().trim() ?? '')
                      .isNotEmpty
                  ? item.payload['family_id'].toString().trim()
                  : currentUid;
              final String progId =
                  item.payload['program_id']?.toString().trim() ?? '';
              if (targetUid.isNotEmpty && progId.isNotEmpty) {
                await FirebaseFirestore.instance
                    .collection('program_progress')
                    .doc('${targetUid}_$progId')
                    .set(<String, dynamic>{
                      'family_id': targetUid,
                      'program_id': progId,
                      'module_id': item.payload['module_id']?.toString() ?? '',
                      'completed_module_ids':
                          item.payload['completed_module_ids'] ?? <dynamic>[],
                      'completion': item.payload['completion'] ?? 0.0,
                      'updated_at': FieldValue.serverTimestamp(),
                    }, SetOptions(merge: true))
                    .timeout(const Duration(seconds: 6));
              }
              success = true;
              break;

            case 'expert_question':
              final String qId =
                  item.payload['questionId']?.toString().trim() ??
                  item.id.replaceFirst('expert_q_', '');
              if (qId.isNotEmpty) {
                await syncQueuedExpertQuestion(
                  questionId: qId,
                  payload: item.payload,
                );
              }
              success = true;
              break;

            default:
              success = true;
              break;
          }
        } catch (e) {
          appDebugLog('Error syncing offline item ${item.id}: $e');
          success = false;
        }

        if (success) {
          syncedCount++;
          await removePendingUpdate(item.id);
        }
      } catch (_) {
        // Continue attempting others
      }
    }

    if (syncedCount > 0) {
      final String nowFormatted = DateFormat('h:mm a').format(DateTime.now());
      await preferences.putString('last_offline_sync_time', nowFormatted);
    }

    return ApiResultStatus.data(data: syncedCount);
  }

  /// Persists a queued Ask an Expert question idempotently so retries succeed
  /// even when `expert_questions/{questionId}` already exists on Firestore.
  Future<void> syncQueuedExpertQuestion({
    required String questionId,
    required Map<String, dynamic> payload,
    @visibleForTesting
    Future<void> Function(Map<String, dynamic> data)? setOverride,
    @visibleForTesting Future<bool> Function()? existsOverride,
  }) async {
    final Map<String, dynamic> qData = Map<String, dynamic>.from(payload);
    qData['createdAt'] ??= FieldValue.serverTimestamp();
    final DocumentReference<Map<String, dynamic>>? docRef = setOverride == null
        ? FirebaseFirestore.instance
              .collection('expert_questions')
              .doc(questionId)
        : null;
    try {
      if (setOverride != null) {
        await setOverride(qData);
      } else {
        await docRef!
            .set(qData, SetOptions(merge: true))
            .timeout(const Duration(seconds: 6));
      }
    } on FirebaseException catch (e) {
      if (e.code == 'already-exists' || e.code == 'permission-denied') {
        final bool exists = existsOverride != null
            ? await existsOverride()
            : (await docRef!.get().timeout(const Duration(seconds: 6))).exists;
        if (exists) {
          return;
        }
      }
      rethrow;
    }
  }

  /// Assembles comprehensive user data export per Screen 62 requirements.
  Future<ApiResultStatus<Map<String, dynamic>>> exportUserData({
    required String userId,
  }) async {
    try {
      final UserModel? user = preferences.getUserModel();
      final ChildModel? child = preferences.getChildModel();
      final String activeChildId =
          TodayLogRepo.instance.resolveActiveChildId() ??
          child?.reference?.id ??
          'default_child';

      final Map<String, dynamic> exportData = <String, dynamic>{
        'app': 'LovingBrain',
        'format_version': '2.0',
        'export_version': '2.0',
        'export_date': DateTime.now().toIso8601String(),
        'export_timestamp': DateTime.now().toIso8601String(),
        'app_version': '2.0.0',
        'user_id': userId,
        'user_profile': user?.toJson(forConvert: true) ?? <String, dynamic>{},
        'child_profile': child?.toJson(forConvert: true) ?? <String, dynamic>{},
        'pending_local_updates_count': _inMemoryQueue.length,
        'privacy_notice':
            'LovingBrain comprehensive personal data export. Includes child baseline, sleep logs, mood, health notes, and parental routines exclusively for the authorized account holder.',
      };

      CollectionReference<Map<String, dynamic>>? childrenCollection;
      try {
        childrenCollection = FirebaseFirestore.instance.collection('children');
      } catch (_) {
        childrenCollection = null;
      }

      // 1. Sleep logs
      try {
        if (childrenCollection != null) {
          final QuerySnapshot<Map<String, dynamic>> sleepDocs =
              await childrenCollection
                  .doc(activeChildId)
                  .collection('sleep_logs')
                  .get();
          exportData['sleep_logs'] = sleepDocs.docs
              .map((QueryDocumentSnapshot<Map<String, dynamic>> d) => d.data())
              .toList();
        } else {
          exportData['sleep_logs'] = <dynamic>[];
        }
      } catch (_) {
        exportData['sleep_logs'] = <dynamic>[];
      }

      // 2. Tantrum & behaviour logs
      try {
        if (childrenCollection != null) {
          final QuerySnapshot<Map<String, dynamic>> tantrumDocs =
              await childrenCollection
                  .doc(activeChildId)
                  .collection('tantrum_logs')
                  .get();
          exportData['tantrum_logs'] = tantrumDocs.docs
              .map((QueryDocumentSnapshot<Map<String, dynamic>> d) => d.data())
              .toList();
        } else {
          exportData['tantrum_logs'] = <dynamic>[];
        }
      } catch (_) {
        exportData['tantrum_logs'] = <dynamic>[];
      }

      // 3. Mood logs
      try {
        if (childrenCollection != null) {
          final QuerySnapshot<Map<String, dynamic>> moodDocs =
              await childrenCollection
                  .doc(activeChildId)
                  .collection('mood_logs')
                  .get();
          exportData['mood_logs'] = moodDocs.docs
              .map((QueryDocumentSnapshot<Map<String, dynamic>> d) => d.data())
              .toList();
        } else {
          exportData['mood_logs'] = <dynamic>[];
        }
      } catch (_) {
        exportData['mood_logs'] = <dynamic>[];
      }

      // 4. Health logs
      try {
        if (childrenCollection != null) {
          final QuerySnapshot<Map<String, dynamic>> healthDocs =
              await childrenCollection
                  .doc(activeChildId)
                  .collection('health_logs')
                  .get();
          exportData['health_logs'] = healthDocs.docs
              .map((QueryDocumentSnapshot<Map<String, dynamic>> d) => d.data())
              .toList();
        } else {
          exportData['health_logs'] = <dynamic>[];
        }
      } catch (_) {
        exportData['health_logs'] = <dynamic>[];
      }

      // 5. Quick notes
      try {
        if (childrenCollection != null) {
          final QuerySnapshot<Map<String, dynamic>> noteDocs =
              await childrenCollection
                  .doc(activeChildId)
                  .collection('quick_notes')
                  .get();
          exportData['quick_notes'] = noteDocs.docs
              .map((QueryDocumentSnapshot<Map<String, dynamic>> d) => d.data())
              .toList();
        } else {
          exportData['quick_notes'] = <dynamic>[];
        }
      } catch (_) {
        exportData['quick_notes'] = <dynamic>[];
      }

      // 6. Feeding logs
      try {
        if (childrenCollection != null) {
          final QuerySnapshot<Map<String, dynamic>> feedingDocs =
              await childrenCollection
                  .doc(activeChildId)
                  .collection('feeding_logs')
                  .get();
          exportData['feeding_logs'] = feedingDocs.docs
              .map((QueryDocumentSnapshot<Map<String, dynamic>> d) => d.data())
              .toList();
        } else {
          exportData['feeding_logs'] = <dynamic>[];
        }
      } catch (_) {
        exportData['feeding_logs'] = <dynamic>[];
      }

      return ApiResultStatus.data(
        data: Map<String, dynamic>.from(sanitizeForJson(exportData) as Map),
      );
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  /// Sanitizes Firestore and complex objects (Timestamp, DocumentReference) into JSON-encodable types.
  static dynamic sanitizeForJson(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) {
      return value.toDate().toIso8601String();
    } else if (value is DateTime) {
      return value.toIso8601String();
    } else if (value is DocumentReference) {
      return value.path;
    } else if (value is FieldValue) {
      return DateTime.now().toUtc().toIso8601String();
    } else if (value is Map) {
      final Map<String, dynamic> result = <String, dynamic>{};
      value.forEach((dynamic k, dynamic v) {
        result[k.toString()] = sanitizeForJson(v);
      });
      return result;
    } else if (value is List) {
      return value.map(sanitizeForJson).toList();
    }
    return value;
  }

  /// Imports and restores a LovingBrain backup JSON payload into the app.
  Future<ApiResultStatus<int>> importUserData({
    required Map<String, dynamic> payload,
  }) async {
    try {
      int importedCount = 0;
      final ChildModel? child = preferences.getChildModel();
      final String activeChildId =
          TodayLogRepo.instance.resolveActiveChildId() ??
          child?.reference?.id ??
          'default_child';

      CollectionReference<Map<String, dynamic>>? childrenCollection;
      try {
        childrenCollection = FirebaseFirestore.instance.collection('children');
      } catch (_) {
        childrenCollection = null;
      }

      // 1. Restore Child Profile if present (preserving reference & dates)
      final dynamic rawChild = payload['child_profile'];
      String resolvedActiveChildId = activeChildId;
      if (rawChild is Map<String, dynamic> && rawChild.isNotEmpty) {
        try {
          DocumentReference<Object?>? ref = child?.reference;
          final String refPath =
              rawChild['reference_path']?.toString().trim() ?? '';
          if (ref == null && refPath.isNotEmpty && childrenCollection != null) {
            try {
              ref = FirebaseFirestore.instance.doc(refPath);
            } catch (_) {}
          }
          final ChildModel importedChild = ChildModel.fromJson(rawChild, ref);
          await preferences.saveChildModel(importedChild);
          if ((importedChild.reference?.id ?? '').isNotEmpty) {
            resolvedActiveChildId = importedChild.reference!.id;
          }
          if (childrenCollection != null &&
              resolvedActiveChildId != 'default_child') {
            try {
              final Map<String, dynamic> safeProfile = importedChild.toJson();
              safeProfile.remove('parent_reference_ids');
              safeProfile.remove('primary_parent_uid');
              await childrenCollection
                  .doc(resolvedActiveChildId)
                  .update(safeProfile);
            } catch (_) {}
          }
          importedCount++;
        } catch (_) {}
      }

      // 2. Restore User Profile if present
      final dynamic rawUser = payload['user_profile'];
      if (rawUser is Map<String, dynamic> && rawUser.isNotEmpty) {
        try {
          final UserModel importedUser = UserModel.fromJson(
            rawUser,
            fromConvert: true,
          );
          await preferences.saveUserModel(importedUser);
          final String uid = (importedUser.uid ?? '').trim();
          if (childrenCollection != null && uid.isNotEmpty) {
            try {
              final Map<String, dynamic> safeUser = importedUser.toJson();
              safeUser.remove('linked_user_ids');
              safeUser.remove('care_pass_status');
              safeUser.remove('care_pass_type');
              safeUser.remove('care_pass_expires_at');
              safeUser.remove('clinic_partner_id');
              safeUser.remove('partner_user_id');
              safeUser.remove('is_active_logger');
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .update(safeUser);
            } catch (_) {}
          }
          importedCount++;
        } catch (_) {}
      }

      // Restore log collections, rehydrating ISO date strings to Timestamps.
      const List<Map<String, dynamic>> restoreSpecs = <Map<String, dynamic>>[
        <String, dynamic>{
          'payloadKey': 'sleep_logs',
          'collection': 'sleep_logs',
          'queueType': 'sleep',
          'dateFields': <String>['date', 'bedTime', 'wakeTime', 'createdAt'],
        },
        <String, dynamic>{
          'payloadKey': 'tantrum_logs',
          'collection': 'tantrum_logs',
          'queueType': 'tantrum',
          'dateFields': <String>['timestamp', 'createdAt'],
        },
        <String, dynamic>{
          'payloadKey': 'mood_logs',
          'collection': 'mood_logs',
          'queueType': 'mood',
          'dateFields': <String>[
            'log_time',
            'logTime',
            'timestamp',
            'createdAt',
          ],
        },
        <String, dynamic>{
          'payloadKey': 'health_logs',
          'collection': 'health_logs',
          'queueType': 'health',
          'dateFields': <String>['timestamp', 'createdAt'],
        },
        <String, dynamic>{
          'payloadKey': 'quick_notes',
          'collection': 'quick_notes',
          'queueType': 'note',
          'dateFields': <String>['timestamp', 'createdAt'],
        },
        <String, dynamic>{
          'payloadKey': 'feeding_logs',
          'collection': 'feeding_logs',
          'queueType': 'feeding',
          'dateFields': <String>['timestamp', 'createdAt'],
        },
      ];

      for (final Map<String, dynamic> spec in restoreSpecs) {
        final String payloadKey = spec['payloadKey'] as String;
        final String collectionName = spec['collection'] as String;
        final String queueType = spec['queueType'] as String;
        final List<String> dateFields = spec['dateFields'] as List<String>;
        final dynamic rows = payload[payloadKey];
        if (rows is! List) continue;
        for (final dynamic item in rows) {
          if (item is! Map) continue;
          final Map<String, dynamic> rawMap = Map<String, dynamic>.from(item);
          final Map<String, dynamic> firestoreDoc = _rehydrateImportMap(
            rawMap,
            dateFields: dateFields,
          );
          final String sig =
              '${queueType}_${jsonEncode(rawMap).hashCode.abs()}';
          try {
            if (childrenCollection != null) {
              await childrenCollection
                  .doc(resolvedActiveChildId)
                  .collection(collectionName)
                  .doc(sig)
                  .set(firestoreDoc, SetOptions(merge: true));
              await _writeImportedEventMirror(
                childRef: childrenCollection.doc(resolvedActiveChildId),
                queueType: queueType,
                sigId: sig,
                rawMap: rawMap,
                firestoreDoc: firestoreDoc,
              );
              importedCount++;
            } else {
              throw Exception('Firestore offline');
            }
          } catch (_) {
            await queuePendingUpdate(
              PendingLocalUpdateModel.create(
                clientUpdateId: 'import_$sig',
                updateType: queueType,
                childId: resolvedActiveChildId,
                payload: rawMap,
              ),
            );
            importedCount++;
          }
        }
      }

      return ApiResultStatus.data(data: importedCount);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  Future<void> _writeImportedEventMirror({
    required DocumentReference<Map<String, dynamic>> childRef,
    required String queueType,
    required String sigId,
    required Map<String, dynamic> rawMap,
    required Map<String, dynamic> firestoreDoc,
  }) async {
    try {
      final dynamic rawTs =
          firestoreDoc['wakeTime'] ??
          firestoreDoc['timestamp'] ??
          firestoreDoc['log_time'] ??
          firestoreDoc['logTime'];
      final Timestamp ts = rawTs is Timestamp ? rawTs : Timestamp.now();
      final Map<String, dynamic> eventData = <String, dynamic>{
        'timestamp': ts,
        'createdAt': FieldValue.serverTimestamp(),
        'childId': childRef.id,
        if (rawMap['userId'] != null) 'userId': rawMap['userId'],
      };
      switch (queueType) {
        case 'sleep':
          final SleepLogModel sleep = SleepLogModel.fromMap(rawMap, id: sigId);
          final int mins =
              sleep.durationMinutes ??
              sleep.wakeTime.difference(sleep.bedTime).inMinutes.abs();
          eventData['type'] = 'sleep_log';
          eventData['sleepLogId'] = sigId;
          eventData['title'] = AppLocale.trStatic(
            LocaleKeys.sleepUpdateSheetTitle,
            'Sleep update',
          );
          eventData['subtitle'] = TimelineEventModel.formatSleepDuration(mins);
          break;
        case 'tantrum':
          final TantrumLogModel t = TantrumLogModel.fromMap(rawMap, id: sigId);
          eventData['type'] = 'tantrum_log';
          eventData['tantrumLogId'] = sigId;
          eventData['title'] = AppLocale.trStatic(
            LocaleKeys.tantrumUpdateSheetTitle,
            'Tantrum update',
          );
          eventData['subtitle'] = t.whatHappened;
          break;
        case 'health':
          final HealthLogModel h = HealthLogModel.fromMap(rawMap, id: sigId);
          eventData['type'] = 'health_log';
          eventData['healthLogId'] = sigId;
          eventData['title'] = AppLocale.trStatic(
            LocaleKeys.healthUpdateSheetTitle,
            'Health update',
          );
          eventData['subtitle'] = h.issues.join(', ');
          break;
        case 'feeding':
          final FeedingLogModel f = FeedingLogModel.fromMap(rawMap, id: sigId);
          eventData['type'] = 'feeding_log';
          eventData['feedingLogId'] = sigId;
          eventData['title'] = f.displayTitle;
          eventData['subtitle'] = f.formatDetailSummary();
          break;
        case 'mood':
          eventData['type'] = 'mood_log';
          eventData['moodLogId'] = sigId;
          eventData['title'] = AppLocale.trStatic(
            LocaleKeys.timelineMoodCheckIn,
            'Mood check-in',
          );
          eventData['subtitle'] = (rawMap['childMood'] ?? 'Calm').toString();
          break;
        case 'note':
          if (rawMap['isSharedFamilyNote'] != true) return;
          eventData['type'] = 'quick_note';
          eventData['noteId'] = sigId;
          eventData['isSharedFamilyNote'] = true;
          eventData['title'] = AppLocale.trStatic(
            LocaleKeys.quickNoteTitle,
            'Quick note',
          );
          eventData['subtitle'] = (rawMap['note'] ?? '').toString();
          break;
        default:
          return;
      }
      await childRef
          .collection('events')
          .doc('evt_$sigId')
          .set(eventData, SetOptions(merge: true));
    } catch (_) {}
  }

  Map<String, dynamic> _rehydrateImportMap(
    Map<String, dynamic> raw, {
    required List<String> dateFields,
  }) {
    final Map<String, dynamic> out = Map<String, dynamic>.from(raw);
    for (final String field in dateFields) {
      final dynamic val = out[field];
      if (val is String && val.trim().isNotEmpty) {
        final DateTime? parsed = DateTime.tryParse(val.trim());
        if (parsed != null) {
          out[field] = Timestamp.fromDate(parsed.toUtc());
        }
      }
    }
    return out;
  }
}
