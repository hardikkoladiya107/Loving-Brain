import 'package:freezed_annotation/freezed_annotation.dart';

part 'sleep_details_state.freezed.dart';

@freezed
abstract class SleepDetailsState with _$SleepDetailsState {
  const factory SleepDetailsState({
    @Default(false) bool isLoading,
    @Default("—") String timeInSleep,
    @Default("—") String wakeUpTime,
    @Default("—") String wentToBed,
    @Default("—") String fellAsleepTime,
    @Default("—") String sleepQuality,
    @Default("—") String windowStart,
    @Default("—") String windowEnd,
    @Default("—") String bedtimeEstimate,
    @Default("Low") String confidenceLabel,
    @Default(0) int confidenceDots,
    @Default("your child") String childName,
    @Default("Log a sleep update to calculate personalised insights.")
    String whyWeExpectIt,
    @Default(
      "Illness, travel or a change of setting can make today less predictable.",
    )
    String whatCouldChange,
    @Default(false) bool hasRealLogs,
  }) = _SleepDetailsState;
}
