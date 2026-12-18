import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/model/quick_note_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';

part 'family_home_state.freezed.dart';

@freezed
abstract class FamilyHomeState with _$FamilyHomeState {
  const factory FamilyHomeState({
    @Default(false) bool isLoading,
    @Default('') String childId,
    @Default('your child') String childName,
    @Default('') String connectedLeadLabel,
    @Default(0) int connectedCount,
    @Default(0) int pendingCount,
    @Default(true) bool canViewSleep,
    @Default(true) bool canViewFeeding,
    @Default(true) bool canViewPlans,
    @Default(true) bool canViewChildEssentials,
    @Default(true) bool canViewFamilyNotes,
    SleepLogModel? latestSleep,
    FeedingLogModel? latestFeeding,
    @Default('') String nextVisitLabel,
    @Default('') String nextVisitSourceLabel,
    @Default([]) List<QuickNoteModel> sharedNotes,
    @Default(ApiResultStatus.initial()) ApiResultStatus noteSaveStatus,
  }) = _FamilyHomeState;
}
