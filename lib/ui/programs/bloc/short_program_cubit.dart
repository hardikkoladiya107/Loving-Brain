import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/ui/programs/bloc/short_program_state.dart';

/// Cubit managing Short Program overview, Plus/Care Pass entitlement checks,
/// and per-lesson reading completion state.
class ShortProgramCubit extends Cubit<ShortProgramState> {
  ShortProgramCubit() : super(const ShortProgramState());

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const ShortProgramState());
  }

  void init(String programId) {
    final String normalizedId = programId.trim();
    final ShortProgramItem? resolved = normalizedId.isEmpty
        ? null
        : ProgramsAndExpertContent.shortProgramById(normalizedId);
    if (resolved == null) {
      if (isClosed) {
        return;
      }
      emit(
        ShortProgramState(
          program: null,
          isNotFound: true,
          loadStatus: ApiResultStatus.error(
            error: Exception(
              AppLocale.trStatic(
                LocaleKeys.programNotFoundTitle,
                'Program not available',
              ),
            ),
          ),
        ),
      );
      return;
    }
    final List<String> completed = MembershipRepo.instance.loadCompletedLessons(
      resolved.programId,
    );
    final bool hasAccess =
        !PilotFeatureFlags.instance.enablePaidSubscriptions ||
        MembershipRepo.instance.hasPlusContentAccess();
    changeProps(
      program: resolved,
      completedLessonIds: completed,
      hasFullAccess: hasAccess,
      startedLearningView: completed.isNotEmpty,
      isNotFound: false,
      activeTabIndex: 0,
      loadStatus: const ApiResultStatus.data(data: true),
    );
    unawaited(_syncRemoteProgress(resolved.programId));
  }

  Future<void> _syncRemoteProgress(String programId) async {
    await MembershipRepo.instance.syncEntitlementsFromRemote();
    final bool changed = await MembershipRepo.instance.syncProgressFromRemote();
    if (isClosed || state.program?.programId != programId) {
      return;
    }
    final bool hasAccess =
        !PilotFeatureFlags.instance.enablePaidSubscriptions ||
        MembershipRepo.instance.hasPlusContentAccess();
    final List<String> refreshed = MembershipRepo.instance.loadCompletedLessons(
      programId,
    );
    if (!changed && hasAccess == state.hasFullAccess) {
      return;
    }
    changeProps(
      completedLessonIds: refreshed,
      hasFullAccess: hasAccess,
      startedLearningView: state.startedLearningView || refreshed.isNotEmpty,
    );
  }

  void changeProps({
    ShortProgramItem? program,
    List<String>? completedLessonIds,
    bool? hasFullAccess,
    bool? startedLearningView,
    bool? isNotFound,
    int? activeTabIndex,
    ApiResultStatus? loadStatus,
    ApiResultStatus? lessonStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        program: program ?? state.program,
        completedLessonIds: completedLessonIds ?? state.completedLessonIds,
        hasFullAccess: hasFullAccess ?? state.hasFullAccess,
        startedLearningView: startedLearningView ?? state.startedLearningView,
        isNotFound: isNotFound ?? state.isNotFound,
        activeTabIndex: activeTabIndex ?? state.activeTabIndex,
        loadStatus: loadStatus ?? const ApiResultStatus.initial(),
        lessonStatus: lessonStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void enterLearningView(bool value) {
    changeProps(startedLearningView: value);
  }

  void setTab(int index) {
    changeProps(activeTabIndex: index);
  }

  Future<void> completeLesson(String lessonId) async {
    final ShortProgramItem? program = state.program;
    if (program == null) {
      return;
    }
    ShortProgramLessonItem? targetLesson;
    for (final ShortProgramLessonItem item in program.lessons) {
      if (item.lessonId == lessonId) {
        targetLesson = item;
        break;
      }
    }
    final bool unlocked =
        !PilotFeatureFlags.instance.enablePaidSubscriptions ||
        (targetLesson?.isPreview ?? false) ||
        MembershipRepo.instance.hasPlusContentAccess();
    if (!unlocked) {
      changeProps(
        lessonStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.unlockFullLessonsWithPlus,
              'Unlock full lessons with LovingBrain Plus.',
            ),
          ),
        ),
      );
      return;
    }
    final List<String> updated = await MembershipRepo.instance
        .markShortLessonCompleted(
          programId: program.programId,
          lessonId: lessonId,
        );
    changeProps(
      completedLessonIds: updated,
      startedLearningView: true,
      lessonStatus: ApiResultStatus.data(
        data: AppLocale.trStatic(
          LocaleKeys.lessonCompletedToast,
          'Lesson completed.',
        ),
      ),
    );
  }
}
