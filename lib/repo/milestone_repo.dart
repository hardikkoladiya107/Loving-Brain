import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/milestone_model.dart';
import 'package:loving_brain/model/pending_local_update_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/child_repo.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

class MilestoneRepo {
  MilestoneRepo._();
  static final MilestoneRepo _instance = MilestoneRepo._();
  factory MilestoneRepo() => _instance;
  static MilestoneRepo get instance => _instance;

  CollectionReference<Map<String, dynamic>> get _milestonesCollection =>
      FirebaseFirestore.instance.collection('milestones');

  Future<ApiResultStatus<String>> saveMilestone({
    required String childId,
    required String actorUid,
    required String milestoneKey,
    required String title,
    required String whatThisMeans,
    required String storyText,
    required int chapter,
    required int ageInMonths,
  }) async {
    try {
      if (childId.isEmpty || actorUid.isEmpty || storyText.trim().isEmpty) {
        return ApiResultStatus.error(
          error: Exception(LocaleKeys.somethingWentWrong.tr()),
        );
      }
      final DateTime now = DateTime.now();
      final DocumentReference<Map<String, dynamic>> docRef =
          await _milestonesCollection.add(<String, dynamic>{
            'child_id': childId,
            'milestone_key': milestoneKey,
            'title': title,
            'what_this_means': whatThisMeans,
            'story_text': storyText,
            'chapter': chapter,
            'age_in_months': ageInMonths,
            'logged_by': actorUid,
            'timestamp': Timestamp.fromDate(now),
          });
      await ChildRepo.instance.childrenCollection
          .doc(childId)
          .collection('events')
          .add(<String, dynamic>{
            'type': 'milestone',
            'milestone_key': milestoneKey,
            'title': title,
            'chapter': chapter,
            'timestamp': Timestamp.fromDate(now),
            'updated_by': actorUid,
          });
      return ApiResultStatus.data(data: docRef.id);
    } on FirebaseException catch (_) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId:
              'milestone_${childId}_${milestoneKey}_${DateTime.now().millisecondsSinceEpoch}',
          updateType: 'milestone',
          childId: childId,
          payload: <String, dynamic>{
            'child_id': childId,
            'milestone_key': milestoneKey,
            'title': title,
            'what_this_means': whatThisMeans,
            'story_text': storyText,
            'chapter': chapter,
            'age_in_months': ageInMonths,
            'logged_by': actorUid,
            'timestamp': DateTime.now().toIso8601String(),
          },
        ),
      );
      return const ApiResultStatus.data(data: 'offline_queued');
    } catch (e) {
      return ApiResultStatus.error(
        error: Exception(LocaleKeys.somethingWentWrong.tr()),
      );
    }
  }

  Future<ApiResultStatus<List<MilestoneModel>>> fetchMilestonesForChild({
    required String childId,
  }) async {
    try {
      if (childId.isEmpty) {
        return ApiResultStatus.error(
          error: Exception(LocaleKeys.somethingWentWrong.tr()),
        );
      }
      final QuerySnapshot<Map<String, dynamic>> snap =
          await _milestonesCollection
              .where('child_id', isEqualTo: childId)
              .orderBy('timestamp', descending: true)
              .get();
      final List<MilestoneModel> milestones = snap.docs
          .map(MilestoneModel.fromFirestore)
          .toList();
      return ApiResultStatus.data(data: milestones);
    } on FirebaseException catch (e) {
      return ApiResultStatus.error(
        error: Exception(e.message ?? LocaleKeys.somethingWentWrong.tr()),
      );
    } catch (e) {
      return ApiResultStatus.error(
        error: Exception(LocaleKeys.somethingWentWrong.tr()),
      );
    }
  }

  /// Chapters 1–5 unlocked when at least one milestone exists in that chapter.
  static Set<int> unlockedChaptersFrom(List<MilestoneModel> milestones) {
    final Set<int> chapters = <int>{};
    for (final MilestoneModel milestone in milestones) {
      if (milestone.chapter >= 1 && milestone.chapter <= 5) {
        chapters.add(milestone.chapter);
      }
    }
    return chapters;
  }

  static bool isExportUnlocked(Set<int> unlockedChapters) {
    for (int chapter = 1; chapter <= 5; chapter++) {
      if (!unlockedChapters.contains(chapter)) {
        return false;
      }
    }
    return true;
  }

  static const String _obsPrefsPrefix = 'milestone_observations_';

  String _obsStorageKey(String childId) {
    final String uid = (preferences.getUserModel()?.uid ?? '').trim();
    final String scope = uid.isEmpty ? 'guest' : uid;
    return '$_obsPrefsPrefix${scope}_$childId';
  }

  Map<String, MilestoneObservationModel> loadLocalObservations(String childId) {
    if (childId.trim().isEmpty) {
      return <String, MilestoneObservationModel>{};
    }
    final String raw = preferences.getString(_obsStorageKey(childId)) ?? '';
    if (raw.isEmpty) {
      return <String, MilestoneObservationModel>{};
    }
    try {
      final Map<String, dynamic> decoded =
          jsonDecode(raw) as Map<String, dynamic>;
      final Map<String, MilestoneObservationModel> out =
          <String, MilestoneObservationModel>{};
      decoded.forEach((String k, dynamic v) {
        if (v is Map) {
          out[k] = MilestoneObservationModel.fromMap(
            Map<String, dynamic>.from(v),
            fallbackKey: k,
          );
        }
      });
      return out;
    } catch (_) {
      return <String, MilestoneObservationModel>{};
    }
  }

  Future<void> _saveLocalObservations(
    String childId,
    Map<String, MilestoneObservationModel> map,
  ) async {
    if (childId.trim().isEmpty) {
      return;
    }
    final Map<String, dynamic> encoded = <String, dynamic>{
      for (final MapEntry<String, MilestoneObservationModel> entry
          in map.entries)
        entry.key: entry.value.toMap(),
    };
    await preferences.putString(_obsStorageKey(childId), jsonEncode(encoded));
  }

  Future<Map<String, MilestoneObservationModel>> fetchObservations({
    required String childId,
  }) async {
    final Map<String, MilestoneObservationModel> local = loadLocalObservations(
      childId,
    );
    if (childId.trim().isEmpty || childId.trim() == 'local_child') {
      return local;
    }
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await ChildRepo
          .instance
          .childrenCollection
          .doc(childId)
          .collection('milestone_observations')
          .get();
      if (snap.docs.isEmpty) {
        if (local.isNotEmpty) {
          for (final MilestoneObservationModel item in local.values) {
            if (item.milestoneKey.isEmpty) continue;
            try {
              await ChildRepo.instance.childrenCollection
                  .doc(childId)
                  .collection('milestone_observations')
                  .doc(item.milestoneKey)
                  .set(item.toMap(), SetOptions(merge: true))
                  .timeout(const Duration(seconds: 4));
            } catch (_) {}
          }
        }
        return local;
      }
      final Map<String, MilestoneObservationModel> merged =
          Map<String, MilestoneObservationModel>.from(local);
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
        final MilestoneObservationModel remote =
            MilestoneObservationModel.fromMap(doc.data(), fallbackKey: doc.id);
        if (remote.milestoneKey.isEmpty) continue;
        final MilestoneObservationModel? existingLocal =
            merged[remote.milestoneKey];
        if (existingLocal != null &&
            existingLocal.updatedAt != null &&
            (remote.updatedAt == null ||
                existingLocal.updatedAt!.isAfter(remote.updatedAt!))) {
          try {
            await ChildRepo.instance.childrenCollection
                .doc(childId)
                .collection('milestone_observations')
                .doc(existingLocal.milestoneKey)
                .set(existingLocal.toMap(), SetOptions(merge: true))
                .timeout(const Duration(seconds: 4));
          } catch (_) {}
        } else {
          merged[remote.milestoneKey] = remote;
        }
      }
      await _saveLocalObservations(childId, merged);
      return merged;
    } catch (_) {
      return local;
    }
  }

  Future<ApiResultStatus<MilestoneObservationModel>> saveObservation({
    required String childId,
    required MilestoneObservationModel observation,
  }) async {
    final String cleanChildId = childId.trim();
    if (cleanChildId.isEmpty) {
      return ApiResultStatus<MilestoneObservationModel>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.pleaseSelectChildFirst,
            'Please select a child profile first.',
          ),
        ),
      );
    }
    final MilestoneObservationModel enriched = observation.copyWith(
      updatedAt: DateTime.now(),
      updatedByName: observation.updatedByName.trim().isNotEmpty
          ? observation.updatedByName
          : TodayLogRepo.instance.resolveCaregiverLabel(),
    );
    final Map<String, MilestoneObservationModel> local = loadLocalObservations(
      cleanChildId,
    );
    local[enriched.milestoneKey] = enriched;
    await _saveLocalObservations(cleanChildId, local);

    if (cleanChildId == 'local_child') {
      return ApiResultStatus<MilestoneObservationModel>.data(data: enriched);
    }
    try {
      await ChildRepo.instance.childrenCollection
          .doc(cleanChildId)
          .collection('milestone_observations')
          .doc(enriched.milestoneKey)
          .set(enriched.toMap(), SetOptions(merge: true))
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId:
              'milestone_obs_${cleanChildId}_${enriched.milestoneKey}',
          updateType: 'milestone_observation',
          childId: cleanChildId,
          payload: <String, dynamic>{
            'milestoneKey': enriched.milestoneKey,
            'status': enriched.status.name,
            'updatedByName': enriched.updatedByName,
            'updatedAt': (enriched.updatedAt ?? DateTime.now())
                .toIso8601String(),
          },
        ),
      );
    }
    return ApiResultStatus<MilestoneObservationModel>.data(data: enriched);
  }
}
