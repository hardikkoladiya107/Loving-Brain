import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/active_experiment_model.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/pending_local_update_model.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

/// ExperimentRepo manages 1-week family experiments started from the Weekly Review.
class ExperimentRepo {
  ExperimentRepo._();
  static final ExperimentRepo _instance = ExperimentRepo._();
  factory ExperimentRepo() => _instance;
  static ExperimentRepo get instance => _instance;

  CollectionReference<Map<String, dynamic>>? get _childrenCollection {
    try {
      return FirebaseFirestore.instance.collection('children');
    } catch (_) {
      return null;
    }
  }

  // In-memory fallback cache for testing and offline persistence
  final Map<String, ActiveExperimentModel> _cachedActiveExperiments =
      <String, ActiveExperimentModel>{};

  static int _createdAtMillis(Map<String, dynamic> data) {
    final dynamic raw =
        data['createdAt'] ??
        data['created_at'] ??
        data['startDate'] ??
        data['start_date'];
    if (raw is Timestamp) {
      return raw.millisecondsSinceEpoch;
    }
    if (raw is DateTime) {
      return raw.millisecondsSinceEpoch;
    }
    if (raw is int) {
      return raw;
    }
    if (raw is String) {
      return DateTime.tryParse(raw)?.millisecondsSinceEpoch ?? 0;
    }
    return 0;
  }

  /// Retrieves the currently active experiment for [childId], if any.
  Future<ApiResultStatus<ActiveExperimentModel?>> getActiveExperiment({
    required String childId,
  }) async {
    try {
      if (childId.trim().isEmpty) {
        return const ApiResultStatus.data(data: null);
      }

      // Check Firestore if available
      try {
        final CollectionReference<Map<String, dynamic>>? col =
            _childrenCollection;
        if (col != null) {
          final QuerySnapshot<Map<String, dynamic>> snap = await col
              .doc(childId)
              .collection('experiments')
              .where('status', isEqualTo: 'active')
              .limit(10)
              .get();

          if (snap.docs.isNotEmpty) {
            final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
                List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
                  snap.docs,
                );
            docs.sort((
              QueryDocumentSnapshot<Map<String, dynamic>> a,
              QueryDocumentSnapshot<Map<String, dynamic>> b,
            ) {
              return _createdAtMillis(
                b.data(),
              ).compareTo(_createdAtMillis(a.data()));
            });
            final ActiveExperimentModel model = ActiveExperimentModel.fromDoc(
              docs.first,
            );
            _cachedActiveExperiments[childId] = model;
            return ApiResultStatus.data(data: model);
          }
        }
      } catch (_) {
        // Fall back to in-memory cache if offline or in mock environment
      }

      final ActiveExperimentModel? cached = _cachedActiveExperiments[childId];
      if (cached != null && cached.status == 'active') {
        return ApiResultStatus.data(data: cached);
      }

      return const ApiResultStatus.data(data: null);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  /// Retrieves the most recently completed experiment for [childId], if any.
  Future<ApiResultStatus<ActiveExperimentModel?>> getLatestCompletedExperiment({
    required String childId,
  }) async {
    try {
      if (childId.trim().isEmpty) {
        return const ApiResultStatus.data(data: null);
      }

      try {
        final CollectionReference<Map<String, dynamic>>? col =
            _childrenCollection;
        if (col != null) {
          final QuerySnapshot<Map<String, dynamic>> snap = await col
              .doc(childId)
              .collection('experiments')
              .where('status', isEqualTo: 'completed')
              .limit(10)
              .get();
          if (snap.docs.isNotEmpty) {
            final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
                List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
                  snap.docs,
                );
            docs.sort((
              QueryDocumentSnapshot<Map<String, dynamic>> a,
              QueryDocumentSnapshot<Map<String, dynamic>> b,
            ) {
              return _createdAtMillis(
                b.data(),
              ).compareTo(_createdAtMillis(a.data()));
            });
            final ActiveExperimentModel model = ActiveExperimentModel.fromDoc(
              docs.first,
            );
            _cachedCompletedExperiments[childId] = model;
            return ApiResultStatus.data(data: model);
          }
        }
      } catch (_) {}

      return ApiResultStatus.data(data: _cachedCompletedExperiments[childId]);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  final Map<String, ActiveExperimentModel> _cachedCompletedExperiments =
      <String, ActiveExperimentModel>{};

  /// Starts a new 1-week experiment for [childId].
  Future<ApiResultStatus<String>> startExperiment({
    required String childId,
    required ActiveExperimentModel experiment,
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

      String docId = experiment.id.isNotEmpty
          ? experiment.id
          : DateTime.now().millisecondsSinceEpoch.toString();

      try {
        final CollectionReference<Map<String, dynamic>>? col =
            _childrenCollection;
        if (col != null) {
          final DocumentReference<Map<String, dynamic>> docRef = await col
              .doc(childId)
              .collection('experiments')
              .add(experiment.toMap());
          docId = docRef.id;
        }
      } catch (_) {
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId: 'exp_start_$docId',
            updateType: 'experiment_start',
            childId: childId,
            payload: <String, dynamic>{
              'childId': childId,
              'changeTitle': experiment.changeTitle,
              'observeTarget': experiment.observeTarget,
              'startDate': experiment.startDate.toIso8601String(),
              'targetDays': experiment.targetDays,
              'reviewDate': experiment.reviewDate.toIso8601String(),
              'status': experiment.status,
              'resultNote': experiment.resultNote,
            },
          ),
        );
      }

      final ActiveExperimentModel saved = experiment.copyWith(id: docId);
      _cachedActiveExperiments[childId] = saved;

      // Log event to unified family timeline
      try {
        await TodayLogRepo.instance.addTimelineEvent(
          childId: childId,
          type: 'experiment',
          title: AppLocale.trStatic(
            LocaleKeys.startedTryingPrefix,
            'Started trying: ${experiment.changeTitle}',
            namedArgs: <String, String>{'title': experiment.changeTitle},
          ),
          subtitle: AppLocale.trStatic(
            LocaleKeys.observingPrefix,
            'Observing: ${experiment.observeTarget}',
            namedArgs: <String, String>{'target': experiment.observeTarget},
          ),
        );
      } catch (_) {}

      return ApiResultStatus.data(data: docId);
    } on FirebaseException catch (e) {
      return ApiResultStatus.error(
        error: Exception(
          e.message ??
              AppLocale.trStatic(
                LocaleKeys.somethingWentWrong,
                'Something went wrong',
              ),
        ),
      );
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  /// Ends an active experiment early.
  Future<ApiResultStatus<bool>> finishExperimentEarly({
    required String childId,
    required String experimentId,
    String? reason,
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

      bool wrote = false;
      final CollectionReference<Map<String, dynamic>>? col =
          _childrenCollection;
      if (col != null && experimentId.isNotEmpty) {
        try {
          await col
              .doc(childId)
              .collection('experiments')
              .doc(experimentId)
              .update(<String, dynamic>{
                'status': 'ended_early',
                'resultNote':
                    reason ??
                    AppLocale.trStatic(
                      LocaleKeys.endedBefore7DayReview,
                      'Ended before 7-day review',
                    ),
                'updatedAt': FieldValue.serverTimestamp(),
              });
          wrote = true;
        } catch (_) {
          await OfflineSyncRepo.instance.queuePendingUpdate(
            PendingLocalUpdateModel.create(
              clientUpdateId: 'exp_finish_$experimentId',
              updateType: 'experiment_finish',
              childId: childId,
              payload: <String, dynamic>{
                'experimentId': experimentId,
                'resultNote':
                    reason ??
                    AppLocale.trStatic(
                      LocaleKeys.endedBefore7DayReview,
                      'Ended before 7-day review',
                    ),
              },
            ),
          );
          wrote = _cachedActiveExperiments[childId] != null;
          if (!wrote) {
            rethrow;
          }
        }
      }

      final ActiveExperimentModel? cached = _cachedActiveExperiments[childId];
      if (cached != null) {
        _cachedActiveExperiments[childId] = cached.copyWith(
          status: 'ended_early',
          resultNote:
              reason ??
              AppLocale.trStatic(
                LocaleKeys.endedBefore7DayReview,
                'Ended before 7-day review',
              ),
        );
        wrote = true;
      }

      if (!wrote) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.couldNotCompleteExperiment,
              'Could not complete this experiment right now.',
            ),
          ),
        );
      }

      try {
        await TodayLogRepo.instance.addTimelineEvent(
          childId: childId,
          type: 'experiment',
          title: AppLocale.trStatic(
            LocaleKeys.finishedExperimentEarly,
            'Finished experiment early',
          ),
          subtitle:
              reason ??
              AppLocale.trStatic(
                LocaleKeys.reviewedEarlyWithFamily,
                'Reviewed early with family',
              ),
        );
      } catch (_) {}

      return const ApiResultStatus.data(data: true);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  /// Marks an active experiment as complete at the review date.
  Future<ApiResultStatus<bool>> completeExperiment({
    required String childId,
    required String experimentId,
    String? resultNote,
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

      bool wrote = false;
      final CollectionReference<Map<String, dynamic>>? col =
          _childrenCollection;
      if (col != null && experimentId.isNotEmpty) {
        try {
          await col
              .doc(childId)
              .collection('experiments')
              .doc(experimentId)
              .update(<String, dynamic>{
                'status': 'completed',
                'resultNote':
                    resultNote ??
                    AppLocale.trStatic(
                      LocaleKeys.completedFull7DayReview,
                      'Completed full 7-day review',
                    ),
                'updatedAt': FieldValue.serverTimestamp(),
              });
          wrote = true;
        } catch (_) {
          await OfflineSyncRepo.instance.queuePendingUpdate(
            PendingLocalUpdateModel.create(
              clientUpdateId: 'exp_complete_$experimentId',
              updateType: 'experiment_complete',
              childId: childId,
              payload: <String, dynamic>{
                'experimentId': experimentId,
                'resultNote':
                    resultNote ??
                    AppLocale.trStatic(
                      LocaleKeys.completedFull7DayReview,
                      'Completed full 7-day review',
                    ),
              },
            ),
          );
          wrote = _cachedActiveExperiments[childId] != null;
          if (!wrote) {
            rethrow;
          }
        }
      }

      final ActiveExperimentModel? cached = _cachedActiveExperiments[childId];
      if (cached != null) {
        final ActiveExperimentModel completedModel = cached.copyWith(
          status: 'completed',
          resultNote:
              resultNote ??
              AppLocale.trStatic(
                LocaleKeys.completedFull7DayReview,
                'Completed full 7-day review',
              ),
        );
        _cachedActiveExperiments.remove(childId);
        _cachedCompletedExperiments[childId] = completedModel;
        wrote = true;
      }

      if (!wrote) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.couldNotCompleteExperiment,
              'Could not complete this experiment right now.',
            ),
          ),
        );
      }

      try {
        await TodayLogRepo.instance.addTimelineEvent(
          childId: childId,
          type: 'experiment',
          title: AppLocale.trStatic(
            LocaleKeys.completedWeeklyExperiment,
            'Completed weekly experiment',
          ),
          subtitle:
              resultNote ??
              AppLocale.trStatic(LocaleKeys.heldFor7Days, 'Held for 7 days'),
        );
      } catch (_) {}

      return const ApiResultStatus.data(data: true);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  /// Test helper to clear cache
  void clearCache() {
    _cachedActiveExperiments.clear();
    _cachedCompletedExperiments.clear();
  }
}
