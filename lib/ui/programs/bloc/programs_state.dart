import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';

part 'programs_state.freezed.dart';

@freezed
abstract class ProgramsState with _$ProgramsState {
  const factory ProgramsState({
    CarePartnerSnapshot? snapshot,
    @Default('') String selectedProgramId,
    @Default('') String selectedModuleId,
    @Default(ApiResultStatus.initial()) ApiResultStatus loadStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus progressStatus,
  }) = _ProgramsState;
}
