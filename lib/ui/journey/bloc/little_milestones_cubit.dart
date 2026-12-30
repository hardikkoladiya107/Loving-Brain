import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/content/milestone_content.dart';
import 'package:loving_brain/core/age_utils.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/milestone_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/milestone_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

import 'little_milestones_state.dart';

class LittleMilestonesCubit extends Cubit<LittleMilestonesState> {
  LittleMilestonesCubit() : super(const LittleMilestonesState());

  void changeProps({
    bool? isLoading,
    String? childId,
    String? childName,
    int? ageMonths,
    bool clearAgeMonths = false,
    String? ageSubtitle,
    String? selectedDomain,
    List<MilestoneDefinition>? prompts,
    Map<String, MilestoneObservationModel>? observations,
    List<MilestoneModel>? savedMemories,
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
        ageMonths: clearAgeMonths ? null : (ageMonths ?? state.ageMonths),
        ageSubtitle: ageSubtitle ?? state.ageSubtitle,
        selectedDomain: selectedDomain ?? state.selectedDomain,
        prompts: prompts ?? state.prompts,
        observations: observations ?? state.observations,
        savedMemories: savedMemories ?? state.savedMemories,
        saveStatus: saveStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void reset() {
    if (isClosed) return;
    emit(const LittleMilestonesState());
  }

  Future<void> init() async {
    final ChildModel? child = preferences.getChildModel();
    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        (child != null ? 'local_child' : '');
    final String childName = (child?.childName?.trim().isNotEmpty ?? false)
        ? child!.childName!.trim()
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');
    final String parentName =
        (preferences.getUserModel()?.parentName?.trim().isNotEmpty ?? false)
        ? preferences.getUserModel()!.parentName!.trim()
        : AppLocale.trStatic(LocaleKeys.roleParent, 'Parent');
    final int? ageMonths = AgeUtils.ageInMonthsFromDob(
      child?.childDob ?? child?.expectedDueDate,
    );
    final String ageSubtitle = ageMonths != null
        ? (ageMonths == 1
              ? AppLocale.trStatic(LocaleKeys.ageOneMonthOld, '1 month old')
              : AppLocale.trStatic(
                  LocaleKeys.ageMonthsOld,
                  '$ageMonths months old',
                  namedArgs: <String, String>{'months': '$ageMonths'},
                ))
        : AgeUtils.childAgeSubtitle(child);

    changeProps(
      isLoading: true,
      childId: childId,
      childName: childName,
      ageMonths: ageMonths,
      clearAgeMonths: ageMonths == null,
      ageSubtitle: ageSubtitle,
    );

    final List<MilestoneDefinition> prompts =
        await MilestoneContent.promptsForAgeMonths(
          childName: childName,
          parentName: parentName,
          ageInMonths: ageMonths,
        );
    final Map<String, MilestoneObservationModel> obs = childId.isNotEmpty
        ? await MilestoneRepo.instance.fetchObservations(childId: childId)
        : <String, MilestoneObservationModel>{};

    List<MilestoneModel> memories = <MilestoneModel>[];
    if (childId.isNotEmpty && childId != 'local_child') {
      final ApiResultStatus<List<MilestoneModel>> memRes = await MilestoneRepo
          .instance
          .fetchMilestonesForChild(childId: childId);
      if (memRes is Data<List<MilestoneModel>>) {
        memories = memRes.data;
      }
    }

    changeProps(
      isLoading: false,
      prompts: prompts,
      observations: obs,
      savedMemories: memories,
    );
  }

  void selectDomain(String domain) {
    changeProps(selectedDomain: domain);
  }

  MilestoneObservationStatus statusFor(String milestoneKey) {
    return state.observations[milestoneKey]?.status ??
        MilestoneObservationStatus.notAnswered;
  }

  List<MilestoneDefinition> filteredPrompts() {
    if (state.selectedDomain == 'All') {
      return state.prompts;
    }
    return state.prompts
        .where(
          (MilestoneDefinition m) =>
              m.domainKey.toLowerCase() == state.selectedDomain.toLowerCase(),
        )
        .toList();
  }

  Future<void> recordObservation({
    required String milestoneKey,
    required MilestoneObservationStatus status,
  }) async {
    final ChildModel? activeChild = preferences.getChildModel();
    final String cid = state.childId.isNotEmpty
        ? state.childId
        : (TodayLogRepo.instance.resolveActiveChildId() ??
              (activeChild != null ? 'local_child' : ''));
    if (cid.isEmpty) {
      changeProps(
        saveStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.pleaseAddOrSelectChildFirst,
              'Please add or select a child profile first.',
            ),
          ),
        ),
      );
      return;
    }
    changeProps(saveStatus: const ApiResultStatus.loading());
    final MilestoneObservationModel model = MilestoneObservationModel(
      milestoneKey: milestoneKey,
      status: status,
      updatedAt: DateTime.now(),
    );
    final ApiResultStatus<MilestoneObservationModel> res = await MilestoneRepo
        .instance
        .saveObservation(childId: cid, observation: model);
    if (res is Data<MilestoneObservationModel>) {
      final Map<String, MilestoneObservationModel> next =
          Map<String, MilestoneObservationModel>.from(state.observations);
      next[milestoneKey] = res.data;
      changeProps(observations: next, saveStatus: res);
    } else if (res is Error<MilestoneObservationModel>) {
      changeProps(saveStatus: res);
    }
  }
}
