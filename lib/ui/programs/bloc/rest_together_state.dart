import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';

part 'rest_together_state.freezed.dart';

@freezed
abstract class RestTogetherState with _$RestTogetherState {
  const factory RestTogetherState({
    @Default(MembershipStateData()) MembershipStateData membership,
    @Default(ProgramsAndExpertContent.defaultConfig) MembershipConfig config,
    @Default(1) int expandedWeek,
    @Default(false) bool showEnrolledView,
    @Default(0) int enrolledTabIndex,
    @Default(ApiResultStatus.initial()) ApiResultStatus loadStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus actionStatus,
  }) = _RestTogetherState;
}
