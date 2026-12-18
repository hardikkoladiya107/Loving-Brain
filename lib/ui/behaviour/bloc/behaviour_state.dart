import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';

part 'behaviour_state.freezed.dart';

@freezed
abstract class BehaviourState with _$BehaviourState {
  const factory BehaviourState({
    @Default(false) bool isLoading,
    @Default('') String childId,
    @Default('Child') String childName,
    @Default(7) int selectedRangeDays,
    @Default([]) List<TantrumLogModel> logs,
    @Default(false) bool hasSufficientPatterns,
    @Default('') String timePatternTitle,
    @Default('') String timePatternBody,
    @Default('') String whatHelpedSummary,
    @Default(ApiResultStatus.initial()) ApiResultStatus saveStatus,
  }) = _BehaviourState;
}
