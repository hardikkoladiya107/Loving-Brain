import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/emergency_detector.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

import 'health_state.dart';

class HealthCubit extends Cubit<HealthState> {
  HealthCubit() : super(const HealthState());

  void changeProps({
    bool? isLoading,
    String? childId,
    String? childName,
    int? selectedRangeDays,
    bool? canViewHealth,
    List<HealthLogModel>? logs,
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
        canViewHealth: canViewHealth ?? state.canViewHealth,
        logs: logs ?? state.logs,
        saveStatus: saveStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void reset() {
    if (isClosed) return;
    emit(const HealthState());
  }

  Future<void> init() async {
    final ChildModel? child = preferences.getChildModel();
    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';
    final String cName = (child?.childName?.trim().isNotEmpty ?? false)
        ? child!.childName!.trim()
        : AppLocale.trStatic(LocaleKeys.preOpdChildFallback, 'Child');
    final bool canView = childId.isEmpty
        ? true
        : TodayLogRepo.instance.canCurrentCaregiverViewHealth();

    changeProps(
      isLoading: true,
      childId: childId,
      childName: cName,
      canViewHealth: canView,
    );

    if (childId.isEmpty || !canView) {
      changeProps(isLoading: false, logs: const <HealthLogModel>[]);
      return;
    }

    final ApiResultStatus<List<HealthLogModel>> res = await TodayLogRepo
        .instance
        .getRecentHealthLogs(childId, limit: 60);
    if (res is Data<List<HealthLogModel>>) {
      final List<HealthLogModel> sorted = List<HealthLogModel>.from(res.data)
        ..sort(
          (HealthLogModel a, HealthLogModel b) =>
              b.timestamp.compareTo(a.timestamp),
        );
      changeProps(isLoading: false, logs: sorted);
    } else {
      changeProps(isLoading: false);
    }
  }

  void setRangeDays(int days) {
    changeProps(selectedRangeDays: days);
  }

  List<HealthLogModel> filteredLogs() {
    if (state.selectedRangeDays <= 0) {
      return state.logs;
    }
    final DateTime cutoff = DateTime.now().subtract(
      Duration(days: state.selectedRangeDays),
    );
    return state.logs
        .where((HealthLogModel log) => log.timestamp.isAfter(cutoff))
        .toList();
  }

  static bool isUrgentRedFlag({
    required List<String> issues,
    double? temperatureCelsius,
    required String notes,
  }) {
    if (issues.any(
      (String e) =>
          e.toLowerCase().contains('breath') ||
          e.toLowerCase().contains('unresponsive') ||
          e.toLowerCase().contains('seizure'),
    )) {
      return true;
    }
    if (temperatureCelsius != null && temperatureCelsius >= 40.0) {
      return true;
    }
    if (notes.trim().isNotEmpty && EmergencyDetector.isEmergency(notes)) {
      return true;
    }
    return false;
  }

  Future<bool> saveHealthLog(HealthLogModel log) async {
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
    final HealthLogModel normalized = log.copyWith(
      childId: cid,
      userId: log.userId ?? preferences.getUserModel()?.uid,
      caregiverName: log.caregiverName.trim().isNotEmpty
          ? log.caregiverName
          : TodayLogRepo.instance.resolveCaregiverLabel(),
    );

    final ApiResultStatus<dynamic> res;
    if (normalized.id != null && normalized.id!.isNotEmpty) {
      res = await TodayLogRepo.instance.editHealthLog(
        childId: cid,
        logId: normalized.id!,
        log: normalized,
      );
    } else {
      res = await TodayLogRepo.instance.addHealthLog(
        childId: cid,
        log: normalized,
      );
    }

    if (res is Error<dynamic>) {
      changeProps(saveStatus: res);
      return false;
    }

    final List<HealthLogModel> updated = List<HealthLogModel>.from(state.logs);
    if (normalized.id != null && normalized.id!.isNotEmpty) {
      final int idx = updated.indexWhere(
        (HealthLogModel item) => item.id == normalized.id,
      );
      if (idx >= 0) {
        updated[idx] = normalized;
      } else {
        updated.add(normalized);
      }
    } else {
      final String? id =
          res is Data<dynamic> &&
              res.data != null &&
              res.data.toString() != 'offline_queued'
          ? res.data.toString()
          : null;
      updated.insert(0, normalized.copyWith(id: id));
    }
    updated.sort(
      (HealthLogModel a, HealthLogModel b) =>
          b.timestamp.compareTo(a.timestamp),
    );
    changeProps(
      logs: updated,
      saveStatus: ApiResultStatus<dynamic>.data(data: res),
    );
    return true;
  }
}
