import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';

part 'pre_opd_brief_state.freezed.dart';

@freezed
abstract class PreOpdBriefState with _$PreOpdBriefState {
  const factory PreOpdBriefState({
    @Default('') String childId,
    @Default('your child') String childName,
    @Default('') String sleepObservation,
    @Default('') String feedingObservation,
    @Default('') String healthObservation,
    @Default('') String behaviourObservation,
    @Default('') String topQuestion,
    @Default('') String formError,
    PreOpdBriefModel? savedBrief,
    CarePartnerSnapshot? snapshot,
    @Default(ApiResultStatus.initial()) ApiResultStatus loadStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus saveStatus,
  }) = _PreOpdBriefState;
}
