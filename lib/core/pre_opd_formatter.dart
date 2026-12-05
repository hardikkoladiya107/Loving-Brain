/// Deterministic, offline-safe, non-diagnostic 3-bullet Pre-OPD formatter.
/// Organizes parent observations for a ~10-second pediatrician read without
/// diagnosing, scoring disease risk, or replacing medical assessment.
class PreOpdSummaryOutput {
  const PreOpdSummaryOutput({
    required this.bullets,
    required this.summaryText,
  });

  final List<String> bullets;
  final String summaryText;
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

    return PreOpdSummaryOutput(
      bullets: bullets,
      summaryText: summaryText,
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
