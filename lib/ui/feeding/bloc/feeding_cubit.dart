import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/age_utils.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

import 'feeding_state.dart';

class FeedingCubit extends Cubit<FeedingState> {
  FeedingCubit() : super(const FeedingState());

  void changeProps({
    bool? isLoading,
    String? childId,
    String? childName,
    int? childAgeMonths,
    bool clearChildAgeMonths = false,
    List<FeedingLogModel>? logs,
    DateTime? selectedHistoryDate,
    int? weeklyBreastfeeds,
    int? weeklyBottles,
    int? weeklyMealsSnacks,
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
        childAgeMonths: clearChildAgeMonths
            ? null
            : (childAgeMonths ?? state.childAgeMonths),
        logs: logs ?? state.logs,
        selectedHistoryDate: selectedHistoryDate ?? state.selectedHistoryDate,
        weeklyBreastfeeds: weeklyBreastfeeds ?? state.weeklyBreastfeeds,
        weeklyBottles: weeklyBottles ?? state.weeklyBottles,
        weeklyMealsSnacks: weeklyMealsSnacks ?? state.weeklyMealsSnacks,
        saveStatus: saveStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void reset() {
    if (isClosed) return;
    emit(const FeedingState());
  }

  bool get canViewFeeding =>
      TodayLogRepo.instance.canCurrentCaregiverViewFeeding();

  Future<void> init() async {
    final ChildModel? child = preferences.getChildModel();
    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';
    final String cName = (child?.childName?.trim().isNotEmpty ?? false)
        ? child!.childName!.trim()
        : AppLocale.trStatic(LocaleKeys.preOpdChildFallback, 'Child');
    final int? ageMonths = AgeUtils.ageInMonthsFromDob(
      child?.childDob ?? child?.expectedDueDate,
    );
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    final bool childChanged = state.childId != childId;
    changeProps(
      isLoading: true,
      childId: childId,
      childName: cName,
      childAgeMonths: ageMonths,
      clearChildAgeMonths: ageMonths == null,
      logs: childChanged ? const <FeedingLogModel>[] : null,
      selectedHistoryDate: state.selectedHistoryDate ?? today,
    );

    if (childId.isEmpty || !canViewFeeding) {
      applyLoadedLogs(const <FeedingLogModel>[]);
      return;
    }

    final ApiResultStatus<List<FeedingLogModel>> res = await TodayLogRepo
        .instance
        .getRecentFeedingLogs(childId, limit: 100);
    if (res is Data<List<FeedingLogModel>>) {
      applyLoadedLogs(res.data);
    } else {
      applyLoadedLogs(const <FeedingLogModel>[]);
    }
  }

  void applyLoadedLogs(List<FeedingLogModel> rawLogs) {
    final List<FeedingLogModel> sorted = List<FeedingLogModel>.from(rawLogs)
      ..sort(
        (FeedingLogModel a, FeedingLogModel b) =>
            b.timestamp.compareTo(a.timestamp),
      );

    final DateTime cutoff = DateTime.now().subtract(const Duration(days: 7));
    int breastCount = 0;
    int bottleCount = 0;
    int foodCount = 0;
    for (final FeedingLogModel item in sorted) {
      if (item.timestamp.isAfter(cutoff)) {
        switch (item.type) {
          case FeedingType.breastfeed:
            breastCount++;
          case FeedingType.bottle:
            bottleCount++;
          case FeedingType.food:
            foodCount++;
        }
      }
    }

    changeProps(
      isLoading: false,
      logs: sorted,
      weeklyBreastfeeds: breastCount,
      weeklyBottles: bottleCount,
      weeklyMealsSnacks: foodCount,
    );
  }

  FeedingLogModel? get latestFeed =>
      state.logs.isNotEmpty ? state.logs.first : null;

  FeedingLogModel? get lastBottleFeed {
    for (final FeedingLogModel log in state.logs) {
      if (log.type == FeedingType.bottle) {
        return log;
      }
    }
    return null;
  }

  String? get lastBreastSideLabel {
    for (final FeedingLogModel log in state.logs) {
      if (log.type == FeedingType.breastfeed && log.breastSide != null) {
        switch (log.breastSide!) {
          case BreastSide.left:
            return AppLocale.trStatic(LocaleKeys.leftLabel, 'Left');
          case BreastSide.right:
            return AppLocale.trStatic(LocaleKeys.rightLabel, 'Right');
          case BreastSide.both:
            return AppLocale.trStatic(LocaleKeys.bothLabel, 'Both');
        }
      }
    }
    return null;
  }

  List<FeedingLogModel> logsForSelectedDate() {
    final DateTime now = DateTime.now();
    final DateTime target =
        state.selectedHistoryDate ?? DateTime(now.year, now.month, now.day);
    return state.logs.where((FeedingLogModel log) {
      return log.timestamp.year == target.year &&
          log.timestamp.month == target.month &&
          log.timestamp.day == target.day;
    }).toList();
  }

  void shiftHistoryDay(int deltaDays) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime current = state.selectedHistoryDate ?? today;
    final DateTime candidate = current.add(Duration(days: deltaDays));
    if (candidate.isAfter(today)) {
      return;
    }
    changeProps(selectedHistoryDate: candidate);
  }

  Future<bool> saveFeedingLog(FeedingLogModel model) async {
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
    final FeedingLogModel normalized = model.copyWith(
      childId: cid,
      userId: model.userId ?? preferences.getUserModel()?.uid,
      caregiverName: model.caregiverName.trim().isNotEmpty
          ? model.caregiverName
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
      res = await TodayLogRepo.instance.updateFeedingLog(
        childId: cid,
        logId: normalized.id!,
        log: normalized,
      );
    } else {
      res = await TodayLogRepo.instance.addFeedingLog(
        childId: cid,
        log: normalized,
      );
    }

    if (res is Error<dynamic>) {
      changeProps(saveStatus: res);
      return false;
    }

    final List<FeedingLogModel> updatedList = List<FeedingLogModel>.from(
      state.logs,
    );
    if (normalized.id != null && normalized.id!.isNotEmpty) {
      final int idx = updatedList.indexWhere(
        (FeedingLogModel l) => l.id == normalized.id,
      );
      if (idx >= 0) {
        updatedList[idx] = normalized;
      } else {
        updatedList.add(normalized);
      }
    } else {
      String? createdId;
      if (res is Data<dynamic> && res.data != null) {
        final String rawId = res.data.toString();
        if (rawId == 'offline_queued') {
          final pending = await OfflineSyncRepo.instance.getPendingUpdates();
          for (int i = pending.length - 1; i >= 0; i--) {
            if (pending[i].type == 'feeding' && pending[i].childId == cid) {
              createdId = 'pending_${pending[i].id}';
              break;
            }
          }
        } else {
          createdId = rawId;
        }
      }
      updatedList.insert(0, normalized.copyWith(id: createdId));
    }

    applyLoadedLogs(updatedList);
    changeProps(saveStatus: ApiResultStatus<dynamic>.data(data: res));
    return true;
  }

  Future<bool> deleteFeedingLog(FeedingLogModel log) async {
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
          .deleteFeedingLog(childId: cid, logId: id);
      if (res is Error<bool>) {
        changeProps(saveStatus: res);
        return false;
      }
    }
    final List<FeedingLogModel> updated = state.logs
        .where((FeedingLogModel item) => item.id != id)
        .toList();
    applyLoadedLogs(updated);
    return true;
  }
}
