import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

class MoodLogModel {
  final String? id;
  final DocumentReference? ref;
  final String childMood;
  final int childMoodIndex;
  final String parentMood;
  final DateTime logTime;
  final String? userId;
  final String? childId;
  final DateTime? createdAt;

  MoodLogModel({
    this.id,
    this.ref,
    required this.childMood,
    this.childMoodIndex = -1,
    required this.parentMood,
    required this.logTime,
    this.userId,
    this.childId,
    this.createdAt,
  });

  factory MoodLogModel.fromMap(
    Map<String, dynamic> map, {
    String? id,
    DocumentReference? ref,
  }) {
    final dynamic rawTime = map['log_time'] ?? map['logTime'];
    DateTime parsedTime = DateTime.now();
    if (rawTime is Timestamp) {
      parsedTime = rawTime.toDate().toLocal();
    } else if (rawTime is DateTime) {
      parsedTime = rawTime;
    } else if (rawTime is String) {
      parsedTime = DateTime.tryParse(rawTime) ?? DateTime.now();
    }

    final dynamic rawCreatedAt = map['createdAt'];
    DateTime? parsedCreatedAt;
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate().toLocal();
    } else if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    } else if (rawCreatedAt is String) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt)?.toLocal();
    }

    final dynamic rawIndex = map['child_mood_index'] ?? map['childMoodIndex'];
    final int parsedIndex = rawIndex is num
        ? rawIndex.toInt()
        : (int.tryParse(rawIndex?.toString() ?? '') ?? -1);

    return MoodLogModel(
      id: id,
      ref: ref,
      childMood: (map['child_mood'] ?? map['childMood'] ?? '').toString(),
      childMoodIndex: parsedIndex,
      parentMood: (map['parent_mood'] ?? map['parentMood'] ?? '').toString(),
      logTime: parsedTime,
      userId: map['userId']?.toString(),
      childId: map['childId']?.toString(),
      createdAt: parsedCreatedAt,
    );
  }

  factory MoodLogModel.fromDoc(DocumentSnapshot doc) {
    final Map<String, dynamic> data =
        (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
    return MoodLogModel.fromMap(data, id: doc.id, ref: doc.reference);
  }

  /// Translates canonical child and parent mood labels into the active locale.
  static String localizeMood(String raw) {
    final String clean = raw.trim();
    switch (clean.toLowerCase()) {
      case 'very happy':
        return AppLocale.trStatic(LocaleKeys.moodVeryHappy, 'Very happy');
      case 'content':
        return AppLocale.trStatic(LocaleKeys.moodContent, 'Content');
      case 'neutral':
        return AppLocale.trStatic(LocaleKeys.moodNeutral, 'Neutral');
      case 'unsettled':
        return AppLocale.trStatic(LocaleKeys.moodUnsettled, 'Unsettled');
      case 'upset':
        return AppLocale.trStatic(LocaleKeys.moodUpset, 'Upset');
      case 'calm':
        return AppLocale.trStatic(LocaleKeys.calm, 'Calm');
      case 'tired':
        return AppLocale.trStatic(LocaleKeys.parentStateTired, 'Tired');
      case 'overwhelmed':
        return AppLocale.trStatic(
          LocaleKeys.parentStateOverwhelmed,
          'Overwhelmed',
        );
      case 'okay':
        return AppLocale.trStatic(LocaleKeys.parentStateOkay, 'Okay');
      case 'high energy':
      case 'high_energy':
        return AppLocale.trStatic(
          LocaleKeys.childStateHighEnergy,
          'High Energy',
        );
      case 'fussy':
        return AppLocale.trStatic(LocaleKeys.childStateFussy, 'Fussy');
      case 'frustrated':
        return AppLocale.trStatic(
          LocaleKeys.parentStateFrustrated,
          'Frustrated',
        );
      default:
        return clean;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'child_mood': childMood,
      'childMood': childMood,
      'child_mood_index': childMoodIndex,
      'childMoodIndex': childMoodIndex,
      'parent_mood': parentMood,
      'parentMood': parentMood,
      'log_time': Timestamp.fromDate(logTime.toUtc()),
      'logTime': Timestamp.fromDate(logTime.toUtc()),
      'userId': userId,
      'childId': childId,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}

class WeekRange {
  final DateTime start; // Sunday
  final DateTime end; // Saturday

  WeekRange(this.start, this.end);

  String get label => "${_fmt(start)} - ${_fmt(end)}"; // For dropdown display

  String _fmt(DateTime d) {
    return "${d.day}/${d.month}/${d.year}";
  }

  String get getFormattedRange {
    return "${AppLocale.formatDate(start, 'MMM d')} - ${AppLocale.formatDate(end, 'MMM d')}";
  }
}
