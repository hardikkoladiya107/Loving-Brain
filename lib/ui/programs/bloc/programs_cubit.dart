import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/content/programs_catalog.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';

import 'programs_state.dart';

class ProgramsCubit extends Cubit<ProgramsState> {
  ProgramsCubit() : super(const ProgramsState());

  Future<void> init({String initialProgramId = ''}) async {
    final String selected = initialProgramId.isNotEmpty
        ? initialProgramId
        : ProgramsCatalog.foundationsProgramId;
    final String? childId = preferences.getChildModel()?.reference?.id;
    final CarePartnerSnapshot? cached =
        state.snapshot ??
        CarePartnerRepo.instance.cachedSnapshotFor(childId: childId);
    changeProps(
      selectedProgramId: selected,
      snapshot: cached,
      loadStatus: const ApiResultStatus.loading(),
    );

    final ApiResultStatus<CarePartnerSnapshot> res = await CarePartnerRepo
        .instance
        .loadSnapshot(childId: childId, syncCareSchedule: false);
    if (res is Data<CarePartnerSnapshot>) {
      final ProgramProgressModel? existingProgress =
          res.data.programProgress[selected];
      if (existingProgress != null &&
          existingProgress.completedModuleIds.isNotEmpty) {
        await CarePartnerAnalytics.instance.logEvent(
          CarePartnerAnalytics.programResumed,
          parameters: <String, Object>{'program_id': selected},
        );
      } else {
        await CarePartnerAnalytics.instance.logEvent(
          CarePartnerAnalytics.programStarted,
          parameters: <String, Object>{'program_id': selected},
        );
      }
      changeProps(snapshot: res.data, loadStatus: res);
    } else if (res is Error<CarePartnerSnapshot>) {
      changeProps(loadStatus: res);
    }
  }

  void reset() {
    if (isClosed) return;
    emit(const ProgramsState());
  }

  void changeProps({
    CarePartnerSnapshot? snapshot,
    String? selectedProgramId,
    String? selectedModuleId,
    ApiResultStatus? loadStatus,
    ApiResultStatus? progressStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        snapshot: snapshot ?? state.snapshot,
        selectedProgramId: selectedProgramId ?? state.selectedProgramId,
        selectedModuleId: selectedModuleId ?? state.selectedModuleId,
        loadStatus: loadStatus ?? const ApiResultStatus.initial(),
        progressStatus: progressStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void selectProgram(String programId) {
    changeProps(selectedProgramId: programId);
    final ProgramProgressModel? prog =
        state.snapshot?.programProgress[programId];
    CarePartnerAnalytics.instance.logEvent(
      (prog != null && prog.completedModuleIds.isNotEmpty)
          ? CarePartnerAnalytics.programResumed
          : CarePartnerAnalytics.programStarted,
      parameters: <String, Object>{'program_id': programId},
    );
  }

  bool isProgramUnlocked(String programId) {
    final CarePartnerSnapshot? snap = state.snapshot;
    if (snap == null) {
      return false;
    }
    final ProgramEntitlementModel? ent = snap.entitlements[programId];
    if (ent != null) {
      if (!ent.fullAccess) {
        return false;
      }
      if (ent.source == 'clinic_pass' &&
          (!snap.isLinkedToClinic ||
              snap.carePass.status == CarePassStatus.unlinked)) {
        return false;
      }
      return ent.unlockedUntil == null ||
          ent.unlockedUntil!.isAfter(DateTime.now());
    }
    if (snap.entitlements.isEmpty && snap.carePass.hasFullProgramAccess()) {
      return true;
    }
    return false;
  }

  Future<void> markModuleCompleted({
    required ProgramCatalogItem program,
    required ProgramModuleItem module,
  }) async {
    changeProps(progressStatus: const ApiResultStatus.loading());
    final ApiResultStatus<ProgramProgressModel> res = await CarePartnerRepo
        .instance
        .saveModuleCompletion(
          programId: program.programId,
          moduleId: module.moduleId,
          totalModules: program.modules.length,
        );
    if (res is Data<ProgramProgressModel>) {
      changeProps(
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        progressStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.lessonProgressSaved,
            'Lesson progress saved.',
          ),
        ),
      );
    } else if (res is Error<ProgramProgressModel>) {
      changeProps(progressStatus: res);
    }
  }
}
