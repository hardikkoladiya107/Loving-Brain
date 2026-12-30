import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/mentorship_models.dart';

part 'enrolled_journey_home_state.freezed.dart';

@freezed
abstract class EnrolledJourneyHomeState with _$EnrolledJourneyHomeState {
  const factory EnrolledJourneyHomeState({
    @Default(false) bool isLoading,
    @Default('') String programId,
    ProgramCatalogItem? catalogProgram,
    ProgramProgressModel? catalogProgress,
    @Default(true) bool canViewPlans,
    @Default(false) bool hasFullAccess,
    @Default(false) bool isPlayingAudio,
    EnrolledProgramModel? program,
    @Default(false) bool isEnrolled,
    @Default(ApiResultStatus.initial()) ApiResultStatus fetchStatus,
  }) = _EnrolledJourneyHomeState;
}
