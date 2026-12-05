import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';

part 'care_timeline_state.freezed.dart';

@freezed
abstract class CareTimelineState with _$CareTimelineState {
  const factory CareTimelineState({
    @Default('') String childId,
    @Default('') String childName,
    CarePartnerSnapshot? snapshot,
    @Default(ApiResultStatus.initial()) ApiResultStatus loadStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus actionStatus,
  }) = _CareTimelineState;
}
