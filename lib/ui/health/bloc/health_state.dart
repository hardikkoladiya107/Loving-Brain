import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/health_log_model.dart';

part 'health_state.freezed.dart';

@freezed
abstract class HealthState with _$HealthState {
  const factory HealthState({
    @Default(false) bool isLoading,
    @Default('') String childId,
    @Default('Child') String childName,
    @Default(7) int selectedRangeDays,
    @Default(true) bool canViewHealth,
    @Default([]) List<HealthLogModel> logs,
    @Default(ApiResultStatus.initial()) ApiResultStatus saveStatus,
  }) = _HealthState;
}
