import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

import 'behaviour_state.dart';

class BehaviourCubit extends Cubit<BehaviourState> {
  BehaviourCubit() : super(const BehaviourState());

  void changeProps({
    bool? isLoading,
    String? childId,
    String? childName,
    int? selectedRangeDays,
    List<TantrumLogModel>? logs,
    bool? hasSufficientPatterns,
    String? timePatternTitle,
    String? timePatternBody,
    String? whatHelpedSummary,
    ApiResultStatus? saveStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        isLoading: isLoading ?? state.isLoading,
        childId: childId ?? state.childId,
        childName: childName ?? state.childName,
        selectedRangeDays: selectedRangeDays ?? state.selectedRangeDays,
        logs: logs ?? state.logs,
        hasSufficientPatterns:
            hasSufficientPatterns ?? state.hasSufficientPatterns,
        timePatternTitle: timePatternTitle ?? state.timePatternTitle,
        timePatternBody: timePatternBody ?? state.timePatternBody,
        whatHelpedSummary: whatHelpedSummary ?? state.whatHelpedSummary,
        saveStatus: saveStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void reset() {
    if (isClosed) return;
    emit(const BehaviourState());
  }

  bool get canViewBehaviour =>
      TodayLogRepo.instance.canCurrentCaregiverViewBehaviour();

  Future<void> init() async {
    final ChildModel? child = preferences.getChildModel();
    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';
    final String cName = (child?.childName?.trim().isNotEmpty ?? false)
        ? child!.childName!.trim()
        : AppLocale.trStatic(LocaleKeys.preOpdChildFallback, 'Child');

    final bool childChanged = state.childId != childId;
    changeProps(
      isLoading: true,
      childId: childId,
      childName: cName,
      logs: childChanged ? const <TantrumLogModel>[] : null,
    );

    if (childId.isEmpty || !canViewBehaviour) {
      applyLoadedLogs(const <TantrumLogModel>[]);
      return;
    }

    final ApiResultStatus<List<TantrumLogModel>> res = await TodayLogRepo
        .instance
        .getRecentTantrumLogs(childId, limit: 60);
    if (res is Data<List<TantrumLogModel>>) {
      applyLoadedLogs(res.data);
    } else {
      applyLoadedLogs(const <TantrumLogModel>[]);
    }
  }

  /// Derives plain-language patterns ONLY when sufficient recorded moments exist
  /// (at least 5 entries, never guessing triggers or predictions from too few entries).
  void applyLoadedLogs(List<TantrumLogModel> rawLogs) {
    final List<TantrumLogModel> sorted = List<TantrumLogModel>.from(rawLogs)
      ..sort(
        (TantrumLogModel a, TantrumLogModel b) =>
            b.timestamp.compareTo(a.timestamp),
      );

    if (sorted.length < 5) {
      changeProps(
        isLoading: false,
        logs: sorted,
        hasSufficientPatterns: false,
        timePatternTitle: '',
        timePatternBody: '',
        whatHelpedSummary: '',
      );
      return;
    }

    final List<TantrumLogModel> sample = sorted.take(12).toList();
    int morning = 0;
    int afternoon = 0;
    int evening = 0;
    int night = 0;
    for (final TantrumLogModel log in sample) {
      final int hour = log.timestamp.hour;
      if (hour >= 6 && hour < 12) {
        morning++;
      } else if (hour >= 12 && hour < 16) {
        afternoon++;
      } else if (hour >= 16 && hour < 21) {
        evening++;
      } else {
        night++;
      }
    }

    final List<({String title, String windowLabel, int count})> buckets =
        <({String title, String windowLabel, int count})>[
          (
            title: AppLocale.trStatic(
              LocaleKeys.morningsHarderTitle,
              'Mornings have been harder',
            ),
            windowLabel: AppLocale.trStatic(
              LocaleKeys.window6AmTo12Pm,
              '6 AM and 12 PM',
            ),
            count: morning,
          ),
          (
            title: AppLocale.trStatic(
              LocaleKeys.afternoonsHarderTitle,
              'Afternoons have been harder',
            ),
            windowLabel: AppLocale.trStatic(
              LocaleKeys.window12PmTo4Pm,
              '12 PM and 4 PM',
            ),
            count: afternoon,
          ),
          (
            title: AppLocale.trStatic(
              LocaleKeys.eveningsHarderTitle,
              'Evenings have been harder',
            ),
            windowLabel: AppLocale.trStatic(
              LocaleKeys.window4PmTo9Pm,
              '4 PM and 9 PM',
            ),
            count: evening,
          ),
          (
            title: AppLocale.trStatic(
              LocaleKeys.nightsHarderTitle,
              'Nights have been harder',
            ),
            windowLabel: AppLocale.trStatic(
              LocaleKeys.window9PmTo6Am,
              '9 PM and 6 AM',
            ),
            count: night,
          ),
        ];
    buckets.sort((a, b) => b.count.compareTo(a.count));
    final ({String title, String windowLabel, int count}) topBucket =
        buckets.first;

    final Map<String, int> helpedCounts = <String, int>{};
    for (final TantrumLogModel log in sample) {
      final String helped = log.whatHelped.trim();
      if (helped.isNotEmpty &&
          helped.toLowerCase() != 'nothing yet' &&
          helped.toLowerCase() != 'not sure') {
        helpedCounts[helped] = (helpedCounts[helped] ?? 0) + 1;
      }
    }
    String topHelped = '';
    if (helpedCounts.isNotEmpty) {
      final List<MapEntry<String, int>> sortedHelp =
          helpedCounts.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
      if (sortedHelp.first.value >= 2) {
        final String localizedStrategy = TantrumLogModel.localizeWhatHelped(
          sortedHelp.first.key,
        );
        topHelped = AppLocale.trStatic(
          LocaleKeys.recordedTimesSummary,
          '$localizedStrategy · recorded ${sortedHelp.first.value} times',
          namedArgs: <String, String>{
            'strategy': localizedStrategy,
            'count': '${sortedHelp.first.value}',
          },
        );
      }
    }

    final bool hasClearCluster = topBucket.count >= 3;
    changeProps(
      isLoading: false,
      logs: sorted,
      hasSufficientPatterns: hasClearCluster,
      timePatternTitle: hasClearCluster ? topBucket.title : '',
      timePatternBody: hasClearCluster
          ? AppLocale.trStatic(
              LocaleKeys.recordedMomentsWindowSummary,
              '${topBucket.count} of your last ${sample.length} recorded moments were between ${topBucket.windowLabel}.',
              namedArgs: <String, String>{
                'count': '${topBucket.count}',
                'total': '${sample.length}',
                'window': topBucket.windowLabel,
              },
            )
          : '',
      whatHelpedSummary: topHelped,
    );
  }

  void setRangeDays(int days) => changeProps(selectedRangeDays: days);

  List<TantrumLogModel> filteredLogs() {
    if (state.selectedRangeDays <= 0) {
      return state.logs;
    }
    final DateTime cutoff = DateTime.now().subtract(
      Duration(days: state.selectedRangeDays),
    );
    return state.logs
        .where((TantrumLogModel log) => log.timestamp.isAfter(cutoff))
        .toList();
  }

  Future<bool> saveBehaviourLog(TantrumLogModel log) async {
    final String cid = state.childId.isNotEmpty
        ? state.childId
        : (TodayLogRepo.instance.resolveActiveChildId() ?? '');
    if (cid.isEmpty) {
      changeProps(
        saveStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.pleaseSelectChildFirst,
              'Please select a child profile first.',
            ),
          ),
        ),
      );
      return false;
    }

    changeProps(saveStatus: const ApiResultStatus.loading());
    final TantrumLogModel normalized = log.copyWith(
      childId: cid,
      userId: log.userId ?? preferences.getUserModel()?.uid,
      caregiverName: log.caregiverName.trim().isNotEmpty
          ? log.caregiverName
          : TodayLogRepo.instance.resolveCaregiverLabel(),
    );

    final bool isPendingLocal =
        normalized.id != null && normalized.id!.startsWith('pending_');
    final ApiResultStatus<dynamic> res;
    if (isPendingLocal) {
      await OfflineSyncRepo.instance.updateQueuedPayload(
        normalized.id!.substring('pending_'.length),
        normalized.toMap(),
      );
      res = const ApiResultStatus<String>.data(data: 'offline_queued');
    } else if (normalized.id != null && normalized.id!.isNotEmpty) {
      res = await TodayLogRepo.instance.editTantrumLog(
        childId: cid,
        logId: normalized.id!,
        log: normalized,
      );
    } else {
      res = await TodayLogRepo.instance.addTantrumLog(
        childId: cid,
        log: normalized,
      );
    }

    if (res is Error<dynamic>) {
      changeProps(saveStatus: res);
      return false;
    }

    final List<TantrumLogModel> updated = List<TantrumLogModel>.from(
      state.logs,
    );
    if (normalized.id != null && normalized.id!.isNotEmpty) {
      final int idx = updated.indexWhere(
        (TantrumLogModel item) => item.id == normalized.id,
      );
      if (idx >= 0) {
        updated[idx] = normalized;
      } else {
        updated.add(normalized);
      }
    } else {
      String? id;
      if (res is Data<dynamic> && res.data != null) {
        final String rawId = res.data.toString();
        if (rawId == 'offline_queued') {
          final pending = await OfflineSyncRepo.instance.getPendingUpdates();
          for (int i = pending.length - 1; i >= 0; i--) {
            if ((pending[i].type == 'tantrum' ||
                    pending[i].type == 'behaviour') &&
                pending[i].childId == cid) {
              id = 'pending_${pending[i].id}';
              break;
            }
          }
        } else {
          id = rawId;
        }
      }
      updated.insert(0, normalized.copyWith(id: id));
    }

    applyLoadedLogs(updated);
    changeProps(saveStatus: ApiResultStatus<dynamic>.data(data: res));
    return true;
  }

  Future<bool> deleteBehaviourLog(TantrumLogModel log) async {
    final String cid = state.childId.isNotEmpty
        ? state.childId
        : (TodayLogRepo.instance.resolveActiveChildId() ?? '');
    final String id = (log.id ?? '').trim();
    if (cid.isEmpty || id.isEmpty) {
      return false;
    }
    if (id.startsWith('pending_')) {
      await OfflineSyncRepo.instance.removePendingUpdate(
        id.substring('pending_'.length),
      );
    } else {
      final ApiResultStatus<bool> res = await TodayLogRepo.instance
          .deleteTantrumLog(childId: cid, logId: id);
      if (res is Error<bool>) {
        changeProps(saveStatus: res);
        return false;
      }
    }
    final List<TantrumLogModel> updated = state.logs
        .where((TantrumLogModel item) => item.id != id)
        .toList();
    applyLoadedLogs(updated);
    return true;
  }
}
