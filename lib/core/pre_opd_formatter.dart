import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';

/// Deterministic, offline-safe, non-diagnostic Pre-OPD formatter.
/// Organizes parent observations for a ~10-second pediatrician read without
/// diagnosing, scoring disease risk, or replacing medical assessment.
class PreOpdSummaryOutput {
  const PreOpdSummaryOutput({required this.bullets, required this.summaryText});

  final List<String> bullets;
  final String summaryText;
}

class PreOpdSevenDayHighlights {
  const PreOpdSevenDayHighlights({
    required this.sleepLine,
    required this.feedingLine,
    required this.healthLine,
    required this.behaviourLine,
    required this.hasAnySavedUpdates,
  });

  final String sleepLine;
  final String feedingLine;
  final String healthLine;
  final String behaviourLine;
  final bool hasAnySavedUpdates;
}

class PreOpdFormatter {
  PreOpdFormatter._();

  static PreOpdSummaryOutput build({
    required String childName,
    required String sleepObservation,
    required String feedingRoutineObservation,
    required String topQuestion,
  }) {
    final String safeName = childName.trim().isNotEmpty
        ? childName.trim()
        : 'Child';
    final String cleanSleep = _sanitize(sleepObservation);
    final String cleanFeeding = _sanitize(feedingRoutineObservation);
    final String cleanQuestion = _sanitize(topQuestion);

    final List<String> bullets = <String>[
      'Sleep ($safeName): $cleanSleep',
      'Feeding & routine: $cleanFeeding',
      'Top question for doctor: $cleanQuestion',
    ];

    final String summaryText =
        'Pre-OPD Parent Notes for $safeName (non-diagnostic):\n'
        '• ${bullets[0]}\n'
        '• ${bullets[1]}\n'
        '• ${bullets[2]}';

    return PreOpdSummaryOutput(bullets: bullets, summaryText: summaryText);
  }

  /// Summarizes ONLY real saved updates from the last 7 days without
  /// inventing symptoms or trends.
  static PreOpdSevenDayHighlights summarizeLast7Days({
    required List<SleepLogModel> sleepLogs,
    required List<FeedingLogModel> feedingLogs,
    required List<HealthLogModel> healthLogs,
    required List<TantrumLogModel> behaviourLogs,
    DateTime? now,
  }) {
    final DateTime cutoff = (now ?? DateTime.now()).subtract(
      const Duration(days: 7),
    );
    final List<SleepLogModel> recentSleep = sleepLogs
        .where((SleepLogModel l) => l.bedTime.isAfter(cutoff))
        .toList();
    final List<FeedingLogModel> recentFeeding = feedingLogs
        .where((FeedingLogModel l) => l.timestamp.isAfter(cutoff))
        .toList();
    final List<HealthLogModel> recentHealth = healthLogs
        .where((HealthLogModel l) => l.timestamp.isAfter(cutoff))
        .toList();
    final List<TantrumLogModel> recentBehaviour = behaviourLogs
        .where((TantrumLogModel l) => l.timestamp.isAfter(cutoff))
        .toList();

    final int nightWakingCount = recentSleep
        .where((SleepLogModel s) => s.isNightWaking)
        .length;
    final String sleepLine;
    if (recentSleep.isEmpty) {
      sleepLine = 'No sleep updates logged in the last 7 days.';
    } else if (nightWakingCount > 0) {
      sleepLine =
          '${recentSleep.length} sleep logs recorded · Woke during $nightWakingCount night${nightWakingCount == 1 ? '' : 's'}.';
    } else {
      sleepLine =
          '${recentSleep.length} sleep updates logged in the last 7 days.';
    }

    final String feedingLine;
    if (recentFeeding.isEmpty) {
      feedingLine = 'No feeding updates logged in the last 7 days.';
    } else {
      final int littleCount = recentFeeding
          .where((FeedingLogModel f) => f.foodAmount == FoodAmount.little)
          .length;
      if (littleCount > 0) {
        feedingLine =
            '${recentFeeding.length} feeds logged · Ate little at $littleCount solid meal${littleCount == 1 ? '' : 's'}.';
      } else {
        feedingLine = '${recentFeeding.length} feeding updates logged.';
      }
    }

    final String healthLine;
    if (recentHealth.isEmpty) {
      healthLine = 'No health symptoms logged in the last 7 days.';
    } else {
      final Map<String, int> issueCounts = <String, int>{};
      for (final HealthLogModel log in recentHealth) {
        for (final String issue in log.issues) {
          issueCounts[issue] = (issueCounts[issue] ?? 0) + 1;
        }
      }
      final List<String> summaryParts = issueCounts.entries
          .map(
            (MapEntry<String, int> e) =>
                e.value == 1 ? e.key : '${e.key} (${e.value}x)',
          )
          .toList();
      healthLine = summaryParts.isEmpty
          ? '${recentHealth.length} health updates recorded.'
          : 'Recorded: ${summaryParts.join(', ')}.';
    }

    final String behaviourLine = recentBehaviour.isEmpty
        ? 'No difficult moments logged in the last 7 days.'
        : '${recentBehaviour.length} difficult moment${recentBehaviour.length == 1 ? '' : 's'} logged.';

    return PreOpdSevenDayHighlights(
      sleepLine: sleepLine,
      feedingLine: feedingLine,
      healthLine: healthLine,
      behaviourLine: behaviourLine,
      hasAnySavedUpdates:
          recentSleep.isNotEmpty ||
          recentFeeding.isNotEmpty ||
          recentHealth.isNotEmpty ||
          recentBehaviour.isNotEmpty,
    );
  }

  static String _sanitize(String raw) {
    final String trimmed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.isEmpty) {
      return 'No specific change noted.';
    }
    if (trimmed.length > 160) {
      return '${trimmed.substring(0, 157)}...';
    }
    return trimmed;
  }
}
