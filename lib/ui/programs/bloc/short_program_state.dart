import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';

part 'short_program_state.freezed.dart';

@freezed
abstract class ShortProgramState with _$ShortProgramState {
  const factory ShortProgramState({
    ShortProgramItem? program,
    @Default(<String>[]) List<String> completedLessonIds,
    @Default(false) bool hasFullAccess,
    @Default(false) bool startedLearningView,
    @Default(false) bool isNotFound,
    @Default(0) int activeTabIndex,
    @Default(ApiResultStatus.initial()) ApiResultStatus loadStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus lessonStatus,
  }) = _ShortProgramState;
}
