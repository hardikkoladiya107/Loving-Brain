import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/api_result_status.dart';

part 'child_profile_v2_state.freezed.dart';

@freezed
abstract class ChildProfileV2State with _$ChildProfileV2State {
  const factory ChildProfileV2State({
    ChildModel? childModel,
    @Default('') String name,
    @Default('') String age,
    @Default('') String conditions,
    @Default('') String dob,
    DateTime? childDob,
    @Default(false) bool isExpectedDueDate,
    @Default('') String concerns,
    @Default('') String location,
    @Default(false) bool isEdited,
    @Default(false) bool isCreateMode,
    @Default(ApiResultStatus.initial()) ApiResultStatus saveStatus,
  }) = _ChildProfileV2State;
}
