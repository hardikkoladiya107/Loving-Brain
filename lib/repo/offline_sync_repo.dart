import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/mood_log_model.dart';
import 'package:loving_brain/model/pending_local_update_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/model/timeline_event_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/extra_methods.dart';
import 'package:loving_brain/other/preferances.dart';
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
      _inMemoryQueue.removeWhere(
        (PendingLocalUpdateModel item) => item.id == update.id,
      );
      _inMemoryQueue.add(update);
      await _persistQueue();
      return const ApiResultStatus.data(data: true);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  /// Removes a synced or discarded update by ID
  Future<void> removePendingUpdate(String updateId) async {
    _inMemoryQueue.removeWhere(
      (PendingLocalUpdateModel item) => item.id == updateId,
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

    for (final PendingLocalUpdateModel item in snapshot) {
      try {
        final String childId =
            (item.childId != null && item.childId!.isNotEmpty)
            ? item.childId!
            : fallbackChildId;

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
                      if (item.payload['audioLocalPath'] != null)
                        'audioLocalPath': item.payload['audioLocalPath'],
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
              if (firestorePayload['timestamp'] is String) {
                firestorePayload['timestamp'] = Timestamp.fromDate(
                  DateTime.tryParse(
                        firestorePayload['timestamp'] as String,
                      )?.toUtc() ??
                      item.timestamp.toUtc(),
                );
              }
              firestorePayload['createdAt'] = FieldValue.serverTimestamp();

              final DocumentReference<Map<String, dynamic>> feedRef =
                  await childrenCollection
                      .doc(childId)
                      .collection('feeding_logs')
                      .add(firestorePayload)
                      .timeout(const Duration(seconds: 6));

              final FeedingLogModel parsed = FeedingLogModel.fromMap(
                item.payload,
              );
              final String caregiver = parsed.caregiverName.trim().isNotEmpty
                  ? parsed.caregiverName.trim()
                  : TodayLogRepo.instance.resolveCaregiverLabel();
              final String detail = parsed.formatDetailSummary();
              await childrenCollection
                  .doc(childId)
                  .collection('events')
                  .add(<String, dynamic>{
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
        'user_profile': user?.toJson() ?? <String, dynamic>{},
        'child_profile': child?.toJson() ?? <String, dynamic>{},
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

      // 1. Restore Child Profile if present
      final dynamic rawChild = payload['child_profile'];
      if (rawChild is Map<String, dynamic> && rawChild.isNotEmpty) {
        try {
          final ChildModel importedChild = ChildModel.fromJson(rawChild);
          await preferences.saveChildModel(importedChild);
          importedCount++;
        } catch (_) {}
      }

      // 2. Restore User Profile if present
      final dynamic rawUser = payload['user_profile'];
      if (rawUser is Map<String, dynamic> && rawUser.isNotEmpty) {
        try {
          final UserModel importedUser = UserModel.fromJson(rawUser);
          await preferences.saveUserModel(importedUser);
          importedCount++;
        } catch (_) {}
      }

      CollectionReference<Map<String, dynamic>>? childrenCollection;
      try {
        childrenCollection = FirebaseFirestore.instance.collection('children');
      } catch (_) {
        childrenCollection = null;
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
          try {
            if (childrenCollection != null) {
              await childrenCollection
                  .doc(activeChildId)
                  .collection(collectionName)
                  .add(firestoreDoc);
              importedCount++;
            } else {
              throw Exception('Firestore offline');
            }
          } catch (_) {
            await queuePendingUpdate(
              PendingLocalUpdateModel(
                id: 'import_${queueType}_${DateTime.now().microsecondsSinceEpoch}_$importedCount',
                type: queueType,
                timestamp: DateTime.now(),
                childId: activeChildId,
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
