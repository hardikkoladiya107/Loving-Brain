import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';

part 'care_pass_entry_state.freezed.dart';

@freezed
abstract class CarePassEntryState with _$CarePassEntryState {
  const factory CarePassEntryState({
    @Default(false) bool fromOnboarding,
    @Default('') String codeInput,
    @Default('') String codeError,
    @Default(false) bool isActivatedBannerVisible,
    CarePartnerSnapshot? snapshot,
    ClinicPartnerModel? activatedClinic,
    ClinicPartnerModel? previewClinic,
    DateTime? previewExpiresAt,
    @Default('') String selectedChildId,
    @Default('') String selectedChildName,
    @Default(<ChildModel>[]) List<ChildModel> children,
    @Default(ApiResultStatus.initial()) ApiResultStatus loadStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus previewStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus submitStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus personalPassStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus unlinkStatus,
  }) = _CarePassEntryState;
}
