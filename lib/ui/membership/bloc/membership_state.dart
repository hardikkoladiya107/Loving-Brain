import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';

part 'membership_state.freezed.dart';

@freezed
abstract class MembershipState with _$MembershipState {
  const factory MembershipState({
    @Default(MembershipStateData()) MembershipStateData membership,
    @Default(ProgramsAndExpertContent.defaultConfig) MembershipConfig config,
    CarePartnerSnapshot? carePartnerSnapshot,
    @Default(ApiResultStatus.initial()) ApiResultStatus loadStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus checkoutStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus manageStatus,
  }) = _MembershipState;
}
