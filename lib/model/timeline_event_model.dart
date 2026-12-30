import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/mood_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';

/// Normalized timeline row from `children/{id}/events` and state updates.
class TimelineEventModel {
  TimelineEventModel({
    required this.id,
    required this.type,
    required this.timestamp,
    required this.title,
    required this.subtitle,
    this.iconKey,
    this.audioLocalPath,
    this.audioDurationSeconds,
    this.authorName,
  });

  final String id;
  final String type;
  final DateTime timestamp;
  final String title;
  final String subtitle;
  final String? iconKey;
  final String? audioLocalPath;
  final int? audioDurationSeconds;
  final String? authorName;

  static TimelineEventModel fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return fromMap(doc.data() ?? <String, dynamic>{}, id: doc.id);
  }

  static TimelineEventModel fromMap(
    Map<String, dynamic> data, {
    String id = '',
  }) {
    final String type = (data['type'] as String?) ?? 'unknown';
    final DateTime timestamp = _readTimestamp(data['timestamp']);
    final String networkAudio =
        (data['audioNetworkPath'] as String?)?.trim() ?? '';
    final String localAudio = (data['audioLocalPath'] as String?)?.trim() ?? '';
    return TimelineEventModel(
      id: id,
      type: type,
      timestamp: timestamp,
      title: _titleFor(type, data),
      subtitle: _subtitleFor(type, data),
      iconKey: type,
      audioLocalPath: networkAudio.isNotEmpty
          ? networkAudio
          : (localAudio.isNotEmpty ? localAudio : null),
      audioDurationSeconds: data['audioDurationSeconds'] is int
          ? data['audioDurationSeconds'] as int
          : (data['audioDurationSeconds'] as num?)?.toInt(),
      authorName:
          (data['authorName'] as String?) ?? (data['userName'] as String?),
    );
  }

  static DateTime _readTimestamp(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return DateTime.now();
  }

  static String formatSleepDuration(int minutes) {
    if (minutes < 60) {
      return AppLocale.trStatic(
        LocaleKeys.timelineMinutesSleep,
        '$minutes min sleep',
        namedArgs: <String, String>{'minutes': '$minutes'},
      );
    }
    final int h = minutes ~/ 60;
    final int m = minutes % 60;
    if (m == 0) {
      return AppLocale.trStatic(
        LocaleKeys.timelineHoursSleep,
        '${h}h sleep',
        namedArgs: <String, String>{'hours': '$h'},
      );
    }
    return AppLocale.trStatic(
      LocaleKeys.timelineHoursMinutesSleep,
      '${h}h ${m}m sleep',
      namedArgs: <String, String>{'hours': '$h', 'minutes': '$m'},
    );
  }

  static String _localizeHelpProblem(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'crying':
        return AppLocale.trStatic(LocaleKeys.problemCryingTitle, 'Crying');
      case 'wont_sleep':
        return AppLocale.trStatic(
          LocaleKeys.problemWontSleepTitle,
          "Won't sleep",
        );
      case 'feeding_issue':
        return AppLocale.trStatic(
          LocaleKeys.problemFeedingIssueTitle,
          'Feeding issue',
        );
      case 'too_fussy':
        return AppLocale.trStatic(LocaleKeys.problemTooFussyTitle, 'Too fussy');
      default:
        return raw.trim();
    }
  }

  static String _cleanSubtitle(String sub) {
    String result = sub.replaceAllMapped(RegExp(r'(\d+)\s*min sleep'), (
      Match m,
    ) {
      final int mins = int.tryParse(m.group(1) ?? '') ?? 0;
      return formatSleepDuration(mins);
    });
    final RegExp sleepPattern = RegExp(
      r'^(.+?)\s*•\s*Quality:\s*([^•]+?)(\s*•\s*Night waking)?$',
    );
    final Match? sleepMatch = sleepPattern.firstMatch(result.trim());
    if (sleepMatch != null) {
      final String durationPart = (sleepMatch.group(1) ?? '').trim();
      final String rawQuality = (sleepMatch.group(2) ?? '').trim();
      final String qualityPart = rawQuality.toLowerCase() == 'not rated'
          ? AppLocale.trStatic(LocaleKeys.qualityNotRatedLower, 'not rated')
          : rawQuality;
      final String wakingPart = sleepMatch.group(3) != null
          ? AppLocale.trStatic(LocaleKeys.nightWakingSuffix, ' • Night waking')
          : '';
      return AppLocale.trStatic(
        LocaleKeys.sleepLogSummaryLine,
        '$durationPart • Quality: $qualityPart$wakingPart',
        namedArgs: <String, String>{
          'duration': durationPart,
          'quality': qualityPart,
          'nightWaking': wakingPart,
        },
      );
    }
    final RegExp childMoodPattern = RegExp(r'^Child:\s*(.+)$');
    final Match? moodMatch = childMoodPattern.firstMatch(result.trim());
    if (moodMatch != null) {
      final String localizedMood = MoodLogModel.localizeMood(
        moodMatch.group(1) ?? '',
      );
      return AppLocale.trStatic(
        LocaleKeys.childMoodPrefix,
        'Child: $localizedMood',
        namedArgs: <String, String>{'mood': localizedMood},
      );
    }
    result = result.replaceAllMapped(RegExp(r' • Helped:\s*(.+)$'), (Match m) {
      final String rawHelped = (m.group(1) ?? '').trim();
      final String localizedHelped = TantrumLogModel.localizeWhatHelped(
        rawHelped,
      );
      return AppLocale.trStatic(
        LocaleKeys.offlineHelpedSuffix,
        ' • Helped: $localizedHelped',
        namedArgs: <String, String>{'helped': localizedHelped},
      );
    });
    return result;
  }

  static String _cleanHealthSubtitle(String sub) {
    final List<String> parts = sub.split(' • ');
    final List<String> rawIssues = parts.first
        .split(',')
        .map((String e) => e.trim())
        .where((String e) => e.isNotEmpty)
        .toList();
    if (rawIssues.isEmpty) {
      return sub;
    }
    final String localizedIssues = rawIssues
        .map(HealthLogModel.localizeIssue)
        .join(', ');
    if (parts.length <= 1) {
      return localizedIssues;
    }
    return '$localizedIssues • ${parts.sublist(1).join(' • ')}';
  }

  static String _cleanTitle(String? raw, String fallback) {
    if (raw == null || raw.trim().isEmpty) return fallback;
    final String trimmed = raw.trim();
    final String lower = trimmed.toLowerCase();
    if (lower == 'sleep update') {
      return AppLocale.trStatic(
        LocaleKeys.sleepUpdateSheetTitle,
        'Sleep update',
      );
    }
    if (lower == 'tantrum update') {
      return AppLocale.trStatic(
        LocaleKeys.tantrumUpdateSheetTitle,
        'Tantrum update',
      );
    }
    if (lower == 'mood check-in') {
      return AppLocale.trStatic(
        LocaleKeys.timelineMoodCheckIn,
        'Mood check-in',
      );
    }
    if (lower == 'health update') {
      return AppLocale.trStatic(
        LocaleKeys.healthUpdateSheetTitle,
        'Health update',
      );
    }
    if (lower == 'quick note') {
      return AppLocale.trStatic(LocaleKeys.quickNoteTitle, 'Quick note');
    }
    if (lower.contains('saved')) {
      if (lower.contains('sleep')) {
        return AppLocale.trStatic(
          LocaleKeys.sleepUpdateSheetTitle,
          'Sleep update',
        );
      }
      if (lower.contains('tantrum')) {
        return AppLocale.trStatic(
          LocaleKeys.tantrumUpdateSheetTitle,
          'Tantrum update',
        );
      }
      if (lower.contains('mood')) {
        return AppLocale.trStatic(
          LocaleKeys.timelineMoodCheckIn,
          'Mood check-in',
        );
      }
      if (lower.contains('health')) {
        return AppLocale.trStatic(
          LocaleKeys.healthUpdateSheetTitle,
          'Health update',
        );
      }
      if (lower.contains('note')) {
        return AppLocale.trStatic(LocaleKeys.quickNoteTitle, 'Quick note');
      }
      return fallback;
    }
    return trimmed;
  }

  static String _titleFor(String type, Map<String, dynamic> data) {
    switch (type) {
      case 'smart_moment':
        return AppLocale.trStatic(LocaleKeys.smartMoment, 'Smart Moment');
      case 'help_flow':
        return AppLocale.trStatic(
          LocaleKeys.timelineCalmGuidance,
          'Calm guidance',
        );
      case 'feed':
        return AppLocale.trStatic(
          LocaleKeys.timelineNutritionFeeding,
          'Nutrition & feeding',
        );
      case 'sleep_start':
        return AppLocale.trStatic(
          LocaleKeys.timelineBedtimeStarted,
          'Bedtime started',
        );
      case 'sleep_end':
        return AppLocale.trStatic(
          LocaleKeys.timelineMorningWakeUp,
          'Morning wake-up',
        );
      case 'state_update':
        return AppLocale.trStatic(
          LocaleKeys.timelineStateCheckIn,
          'State check-in',
        );
      case 'milestone':
        return _cleanTitle(
          data['title'] as String?,
          AppLocale.trStatic(LocaleKeys.timelineMilestone, 'Milestone'),
        );
      case 'sleep_log':
        return _cleanTitle(
          data['title'] as String?,
          AppLocale.trStatic(LocaleKeys.sleepUpdateSheetTitle, 'Sleep update'),
        );
      case 'tantrum_log':
        return _cleanTitle(
          data['title'] as String?,
          AppLocale.trStatic(
            LocaleKeys.tantrumUpdateSheetTitle,
            'Tantrum update',
          ),
        );
      case 'mood_log':
        return _cleanTitle(
          data['title'] as String?,
          AppLocale.trStatic(LocaleKeys.timelineMoodCheckIn, 'Mood check-in'),
        );
      case 'health_log':
        return _cleanTitle(
          data['title'] as String?,
          AppLocale.trStatic(
            LocaleKeys.healthUpdateSheetTitle,
            'Health update',
          ),
        );
      case 'quick_note':
        return _cleanTitle(
          data['title'] as String?,
          AppLocale.trStatic(LocaleKeys.quickNoteTitle, 'Quick note'),
        );
      default:
        return _cleanTitle(
          data['title'] as String?,
          AppLocale.trStatic(LocaleKeys.timelineActivity, 'Activity'),
        );
    }
  }

  static String _subtitleFor(String type, Map<String, dynamic> data) {
    switch (type) {
      case 'smart_moment':
        final String state = (data['state_at_time'] as String?) ?? '';
        return state.isEmpty
            ? AppLocale.trStatic(
                LocaleKeys.timelineConnectionCompleted,
                'Connection activity completed',
              )
            : MoodLogModel.localizeMood(state);
      case 'help_flow':
        final String rawProblem = (data['problem_type'] as String?) ?? '';
        return rawProblem.isNotEmpty
            ? _localizeHelpProblem(rawProblem)
            : AppLocale.trStatic(
                LocaleKeys.timelineGuidanceUsed,
                'Guidance used',
              );
      case 'feed':
        return AppLocale.trStatic(
          LocaleKeys.timelineFeedRecorded,
          'Feed recorded',
        );
      case 'sleep_start':
        return AppLocale.trStatic(
          LocaleKeys.timelineWindDownStarted,
          'Wind-down started',
        );
      case 'sleep_end':
        final int? minutes = data['duration_minutes'] as int?;
        if (minutes != null) {
          return formatSleepDuration(minutes);
        }
        return AppLocale.trStatic(
          LocaleKeys.timelineSleepEnded,
          'Sleep session ended',
        );
      case 'state_update':
        final String rawState = (data['state_id'] as String?) ?? '';
        return rawState.isNotEmpty ? MoodLogModel.localizeMood(rawState) : '';
      case 'milestone':
        final int? chapter = data['chapter'] as int?;
        if (chapter != null) {
          return AppLocale.trStatic(
            LocaleKeys.timelineChapterLabel,
            'Chapter $chapter',
            namedArgs: <String, String>{'chapter': '$chapter'},
          );
        }
        return AppLocale.trStatic(
          LocaleKeys.timelineMemorySaved,
          'Memory saved',
        );
      case 'health_log':
        final String sub = (data['subtitle'] as String?) ?? '';
        return _cleanHealthSubtitle(sub);
      case 'sleep_log':
      case 'tantrum_log':
      case 'mood_log':
      case 'quick_note':
        final String sub = (data['subtitle'] as String?) ?? '';
        return _cleanSubtitle(sub);
      default:
        final String sub = (data['subtitle'] as String?) ?? '';
        return _cleanSubtitle(sub);
    }
  }
}
