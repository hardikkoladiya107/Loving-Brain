import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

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
    return TimelineEventModel(
      id: id,
      type: type,
      timestamp: timestamp,
      title: _titleFor(type, data),
      subtitle: _subtitleFor(type, data),
      iconKey: type,
      audioLocalPath: (data['audioLocalPath'] as String?)?.isNotEmpty == true
          ? (data['audioLocalPath'] as String)
          : null,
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

  static String _cleanSubtitle(String sub) {
    return sub.replaceAllMapped(RegExp(r'(\d+)\s*min sleep'), (Match m) {
      final int mins = int.tryParse(m.group(1) ?? '') ?? 0;
      return formatSleepDuration(mins);
    });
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
            : state;
      case 'help_flow':
        return (data['problem_type'] as String?) ??
            AppLocale.trStatic(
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
        return (data['state_id'] as String?) ?? '';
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
      case 'sleep_log':
      case 'tantrum_log':
      case 'mood_log':
      case 'health_log':
      case 'quick_note':
        final String sub = (data['subtitle'] as String?) ?? '';
        return _cleanSubtitle(sub);
      default:
        final String sub = (data['subtitle'] as String?) ?? '';
        return _cleanSubtitle(sub);
    }
  }
}
