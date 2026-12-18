import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/feeding_log_model.dart';

part 'feeding_state.freezed.dart';

@freezed
abstract class FeedingState with _$FeedingState {
  const factory FeedingState({
    @Default(false) bool isLoading,
    @Default('') String childId,
    @Default('Child') String childName,
    @Default(null) int? childAgeMonths,
    @Default([]) List<FeedingLogModel> logs,
    @Default(null) DateTime? selectedHistoryDate,
    @Default(0) int weeklyBreastfeeds,
    @Default(0) int weeklyBottles,
    @Default(0) int weeklyMealsSnacks,
    @Default(ApiResultStatus.initial()) ApiResultStatus saveStatus,
  }) = _FeedingState;
}
