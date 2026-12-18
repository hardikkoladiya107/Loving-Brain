import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';

part 'ask_expert_state.freezed.dart';

@freezed
abstract class AskExpertState with _$AskExpertState {
  const factory AskExpertState({
    @Default(0) int selectedTabIndex,
    @Default(ExpertTopic.all) ExpertTopic selectedTopic,
    @Default('') String searchQuery,
    @Default(<ExpertAnswerItem>[]) List<ExpertAnswerItem> allAnswers,
    @Default(<ExpertQuestionItem>[]) List<ExpertQuestionItem> myQuestions,
    @Default(<String>{}) Set<String> savedAnswerIds,
    @Default(<String>{}) Set<String> helpfulAnswerIds,
    @Default(2) int remainingMonthlyQuestions,
    @Default(ProgramsAndExpertContent.defaultConfig) MembershipConfig config,
    @Default(ApiResultStatus.initial()) ApiResultStatus loadStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus submitStatus,
  }) = _AskExpertState;
}
