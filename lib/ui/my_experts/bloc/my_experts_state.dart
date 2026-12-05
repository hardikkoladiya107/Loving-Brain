import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/mentorship_models.dart';

part 'my_experts_state.freezed.dart';

@freezed
abstract class MyExpertsState with _$MyExpertsState {
  const factory MyExpertsState({
    @Default('All') String selectedCategory,
    @Default(<GuideProfileModel>[]) List<GuideProfileModel> specialists,
    @Default(<ExpertBookingModel>[]) List<ExpertBookingModel> bookings,
    @Default(ApiResultStatus.initial()) ApiResultStatus loadStatus,
    @Default(ApiResultStatus.initial()) ApiResultStatus bookingStatus,
  }) = _MyExpertsState;
}
