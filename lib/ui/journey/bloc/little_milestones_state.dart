import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/content/milestone_content.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/milestone_model.dart';

part 'little_milestones_state.freezed.dart';

@freezed
abstract class LittleMilestonesState with _$LittleMilestonesState {
  const factory LittleMilestonesState({
    @Default(false) bool isLoading,
    @Default('') String childId,
    @Default('your child') String childName,
    @Default(null) int? ageMonths,
    @Default('') String ageSubtitle,
    @Default('All') String selectedDomain,
    @Default([]) List<MilestoneDefinition> prompts,
    @Default({}) Map<String, MilestoneObservationModel> observations,
    @Default([]) List<MilestoneModel> savedMemories,
    @Default(ApiResultStatus.initial()) ApiResultStatus saveStatus,
  }) = _LittleMilestonesState;
}
