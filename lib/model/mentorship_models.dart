import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

/// Request status enumeration per V2 specification.
enum MentorshipRequestStatus { pending, confirmed, completed, cancelled }

/// Model representing a parent's request for a human mentor session (Screens 47, 48, 51).
class MentorshipRequestModel {
  final String id;
  final String userId;
  final String childId;
  final String childName;
  final String childAge;
  final String mainConcern;
  final String preferredDays;
  final String preferredLanguage;
  final String? guideId;
  final String? guideName;
  final bool shareRecentSummary;
  final MentorshipRequestStatus status;
  final DateTime createdAt;
  final DateTime? confirmedTime;

  const MentorshipRequestModel({
    required this.id,
    required this.userId,
    required this.childId,
    required this.childName,
    required this.childAge,
    required this.mainConcern,
    required this.preferredDays,
    required this.preferredLanguage,
    this.guideId,
    this.guideName,
    this.shareRecentSummary = false,
    this.status = MentorshipRequestStatus.pending,
    required this.createdAt,
    this.confirmedTime,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'userId': userId,
      'childId': childId,
      'childName': childName,
      'childAge': childAge,
      'mainConcern': mainConcern,
      'preferredDays': preferredDays,
      'preferredLanguage': preferredLanguage,
      'guideId': guideId,
      'guideName': guideName,
      'shareRecentSummary': shareRecentSummary,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'confirmedTime': confirmedTime != null
          ? Timestamp.fromDate(confirmedTime!)
          : null,
    };
  }

  factory MentorshipRequestModel.fromMap(
    Map<String, dynamic> map, {
    String? id,
  }) {
    DateTime parsedDate = DateTime.now();
    final dynamic rawCreated = map['createdAt'];
    if (rawCreated is Timestamp) {
      parsedDate = rawCreated.toDate();
    } else if (rawCreated is String) {
      parsedDate = DateTime.tryParse(rawCreated) ?? DateTime.now();
    }

    DateTime? parsedConfirmedTime;
    final dynamic rawConfirmed = map['confirmedTime'];
    if (rawConfirmed is Timestamp) {
      parsedConfirmedTime = rawConfirmed.toDate();
    } else if (rawConfirmed is String) {
      parsedConfirmedTime = DateTime.tryParse(rawConfirmed);
    }

    MentorshipRequestStatus parsedStatus = MentorshipRequestStatus.pending;
    final String? statusStr = map['status']?.toString();
    if (statusStr != null) {
      for (final MentorshipRequestStatus s in MentorshipRequestStatus.values) {
        if (s.name == statusStr) {
          parsedStatus = s;
          break;
        }
      }
    }

    return MentorshipRequestModel(
      id: id ?? map['id']?.toString() ?? '',
      userId: map['userId']?.toString() ?? '',
      childId: map['childId']?.toString() ?? '',
      childName:
          map['childName']?.toString() ??
          AppLocale.trStatic(LocaleKeys.yourChild, 'your child'),
      childAge: map['childAge']?.toString() ?? '',
      mainConcern:
          map['mainConcern']?.toString() ??
          AppLocale.trStatic(
            LocaleKeys.generalParentingLabel,
            'General parenting',
          ),
      preferredDays:
          map['preferredDays']?.toString() ??
          AppLocale.trStatic(LocaleKeys.weekdaysLabel, 'Weekdays'),
      preferredLanguage: map['preferredLanguage']?.toString() ?? 'English',
      guideId: map['guideId']?.toString(),
      guideName: map['guideName']?.toString(),
      shareRecentSummary: map['shareRecentSummary'] == true,
      status: parsedStatus,
      createdAt: parsedDate,
      confirmedTime: parsedConfirmedTime,
    );
  }

  MentorshipRequestModel copyWith({
    String? id,
    String? userId,
    String? childId,
    String? childName,
    String? childAge,
    String? mainConcern,
    String? preferredDays,
    String? preferredLanguage,
    String? guideId,
    String? guideName,
    bool? shareRecentSummary,
    MentorshipRequestStatus? status,
    DateTime? createdAt,
    DateTime? confirmedTime,
  }) {
    return MentorshipRequestModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      childId: childId ?? this.childId,
      childName: childName ?? this.childName,
      childAge: childAge ?? this.childAge,
      mainConcern: mainConcern ?? this.mainConcern,
      preferredDays: preferredDays ?? this.preferredDays,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      guideId: guideId ?? this.guideId,
      guideName: guideName ?? this.guideName,
      shareRecentSummary: shareRecentSummary ?? this.shareRecentSummary,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      confirmedTime: confirmedTime ?? this.confirmedTime,
    );
  }
}

/// Model for human mentors/guides (Screen 46).
class GuideProfileModel {
  final String id;
  final String name;
  final String title;
  final int experienceYears;
  final List<String> languages;
  final List<String> supportAreas;
  final int sessionDurationMinutes;
  final double priceAmount;
  final String currency;
  final double rating;
  final bool isVerified;
  final bool isActive;
  final bool isAvailable;
  final int sortOrder;
  final String bio;
  final String? calendarUrl;
  final List<String> availableSlots;

  const GuideProfileModel({
    required this.id,
    required this.name,
    required this.title,
    required this.experienceYears,
    required this.languages,
    required this.supportAreas,
    this.sessionDurationMinutes = 45,
    this.priceAmount = 999,
    this.currency = 'INR',
    this.rating = 4.9,
    this.isVerified = true,
    this.isActive = true,
    this.isAvailable = true,
    this.sortOrder = 0,
    required this.bio,
    this.calendarUrl,
    this.availableSlots = const <String>[],
  });

  /// Returns true only when [rawUrl] is a live http(s) scheduling URL rather than a placeholder host.
  static bool isValidExternalBookingUrl(String? rawUrl) {
    final String trimmed = (rawUrl ?? '').trim();
    if (trimmed.isEmpty) {
      return false;
    }
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return false;
    }
    final String host = uri.host.toLowerCase();
    if (host == 'cal.lovingbrain.com' || host.endsWith('.example.com')) {
      return false;
    }
    return true;
  }

  bool get hasValidCalendarUrl => isValidExternalBookingUrl(calendarUrl);

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'title': title,
      'experienceYears': experienceYears,
      'languages': languages,
      'supportAreas': supportAreas,
      'sessionDurationMinutes': sessionDurationMinutes,
      'priceAmount': priceAmount,
      'currency': currency,
      'rating': rating,
      'isVerified': isVerified,
      'isActive': isActive,
      'isAvailable': isAvailable,
      'sortOrder': sortOrder,
      'bio': bio,
      'calendarUrl': calendarUrl,
      'availableSlots': availableSlots,
    };
  }

  factory GuideProfileModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final int experienceYears = _readInt(map['experienceYears'], 5);
    final int sessionDurationMinutes = _readInt(
      map['sessionDurationMinutes'],
      45,
    );
    final double priceAmount = _readDouble(map['priceAmount'], 999);
    final String currency = map['currency']?.toString() ?? 'INR';
    final double rating = _readDouble(map['rating'], 4.9);
    final int sortOrder = _readInt(map['sortOrder'], 0);

    return GuideProfileModel(
      id: id ?? map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      title:
          map['title']?.toString() ??
          AppLocale.trStatic(LocaleKeys.parentingGuideRole, 'Parenting Guide'),
      experienceYears: experienceYears,
      languages:
          (map['languages'] as List<dynamic>?)
              ?.map((dynamic e) => e.toString())
              .toList() ??
          <String>['English'],
      supportAreas:
          (map['supportAreas'] as List<dynamic>?)
              ?.map((dynamic e) => e.toString())
              .toList() ??
          <String>['Sleep'],
      sessionDurationMinutes: sessionDurationMinutes,
      priceAmount: priceAmount,
      currency: currency,
      rating: rating,
      isVerified: map['isVerified'] != false,
      isActive: map['isActive'] != false,
      isAvailable: map['isAvailable'] != false,
      sortOrder: sortOrder,
      bio: map['bio']?.toString() ?? '',
      calendarUrl: map['calendarUrl']?.toString(),
      availableSlots:
          ((map['availableSlots'] ?? map['available_slots']) as List<dynamic>?)
              ?.map((dynamic e) => e.toString().trim())
              .where((String s) => s.isNotEmpty)
              .toList() ??
          const <String>[],
    );
  }

  static int _readInt(dynamic value, int fallback) {
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value) ?? fallback;
    }
    return fallback;
  }

  static double _readDouble(dynamic value, double fallback) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value) ?? fallback;
    }
    return fallback;
  }
}

/// Model for an active structured program enrollment (Screens 44, 49).
class EnrolledProgramModel {
  final String programId;
  final String title;
  final int currentWeek;
  final int totalWeeks;
  final String thisWeekFocus;
  final String focusDescription;
  final String nextSessionDate;
  final String mentorNote;
  final String recordedModuleTitle;
  final bool isModuleCompleted;

  const EnrolledProgramModel({
    String? id,
    String? programId,
    required this.title,
    required this.currentWeek,
    this.totalWeeks = 6,
    String? thisWeekFocus,
    String? currentFocus,
    String? focusDescription,
    String? nextSessionDate,
    String? mentorNote,
    String? guideName,
    String? recentQuote,
    String? quoteAuthorAndTime,
    String? recordedModuleTitle,
    String? recordedModuleDuration,
    this.isModuleCompleted = false,
  }) : programId = programId ?? id ?? 'sleep_reset_6w',
       thisWeekFocus =
           thisWeekFocus ?? currentFocus ?? 'Anchor bedtime 15m earlier',
       focusDescription =
           focusDescription ??
           'Start quiet bedtime cues at 7:15 PM and hold consistent for 4 nights.',
       nextSessionDate = nextSessionDate ?? 'Thursday, 10:00 AM',
       mentorNote =
           mentorNote ??
           recentQuote ??
           'Priya S.: "Great first week keep the nap timing steady."',
       recordedModuleTitle =
           recordedModuleTitle ?? 'Module 2: Managing Evening Cortisol Surges';

  String get id => programId;
  String get localizedTitle {
    if (title.trim() == '6-Week Sleep Reset Journey') {
      return AppLocale.trStatic(LocaleKeys.sleepReset6wTitleDefault, title);
    }
    return title;
  }

  String get currentFocus {
    final String clean = thisWeekFocus.trim();
    if (clean == 'Anchor bedtime 15m earlier' ||
        clean == 'Anchor bedtime 15 minutes earlier') {
      return AppLocale.trStatic(
        LocaleKeys.enrolledAnchorBedtimeDefault,
        thisWeekFocus,
      );
    }
    return thisWeekFocus;
  }

  String get localizedFocusDescription {
    final String clean = focusDescription.trim();
    if (clean ==
        'Start quiet bedtime cues at 7:15 PM and hold consistent for 4 nights.') {
      return AppLocale.trStatic(
        LocaleKeys.enrolledFocusDescDefault,
        focusDescription,
      );
    }
    if (clean ==
        'One small bedtime focus for this program week. Session and module progress advance by program rules.') {
      return AppLocale.trStatic(
        LocaleKeys.enrolledProgramFocusWeekDesc,
        focusDescription,
      );
    }
    return focusDescription;
  }

  String get localizedRecordedModuleTitle {
    final String clean = recordedModuleTitle.trim();
    if (clean == 'Module 2: Managing Evening Cortisol Surges') {
      return AppLocale.trStatic(
        LocaleKeys.enrolledModule2Default,
        recordedModuleTitle,
      );
    }
    if (clean == 'Module 1: Settling the evening rhythm') {
      return AppLocale.trStatic(
        LocaleKeys.enrolledModule1Default,
        recordedModuleTitle,
      );
    }
    return recordedModuleTitle;
  }

  String get guideName => mentorNote.contains(':')
      ? mentorNote.split(':').first.replaceAll('"', '').trim()
      : 'Priya S.';

  String get recentQuote {
    final String clean = mentorNote.trim();
    if (clean == 'Priya S.: "Great first week keep the nap timing steady."') {
      return AppLocale.trStatic(
        LocaleKeys.enrolledMentorNoteDefault,
        mentorNote,
      );
    }
    if (clean.endsWith(
      '"Looking forward to walking through this week with you."',
    )) {
      return AppLocale.trStatic(
        LocaleKeys.mentorLookingForwardQuote,
        mentorNote,
        namedArgs: <String, String>{'guideName': guideName},
      );
    }
    return mentorNote;
  }

  String get quoteAuthorAndTime => AppLocale.trStatic(
    LocaleKeys.enrolledQuoteAgoDefault,
    '$guideName · 2 days ago',
    namedArgs: <String, String>{'guideName': guideName},
  );
  String get recordedModuleDuration => AppLocale.localizeDurationMinutes(12);

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'programId': programId,
      'title': title,
      'currentWeek': currentWeek,
      'totalWeeks': totalWeeks,
      'thisWeekFocus': thisWeekFocus,
      'focusDescription': focusDescription,
      'nextSessionDate': nextSessionDate,
      'mentorNote': mentorNote,
      'recordedModuleTitle': recordedModuleTitle,
      'isModuleCompleted': isModuleCompleted,
    };
  }

  factory EnrolledProgramModel.fromMap(Map<String, dynamic> map) {
    int readInt(List<String> keys, int fallback) {
      for (final String key in keys) {
        final Object? value = map[key];
        if (value is num) {
          return value.toInt();
        }
      }
      return fallback;
    }

    String readString(List<String> keys, String fallback) {
      for (final String key in keys) {
        final Object? value = map[key];
        if (value != null && value.toString().trim().isNotEmpty) {
          return value.toString();
        }
      }
      return fallback;
    }

    return EnrolledProgramModel(
      programId: readString(const <String>[
        'programId',
        'program_id',
      ], 'sleep_reset_6w'),
      title: readString(
        const <String>['title'],
        AppLocale.trStatic(
          LocaleKeys.sleepReset6wTitleDefault,
          '6-Week Sleep Reset Journey',
        ),
      ),
      currentWeek: readInt(const <String>['currentWeek', 'current_week'], 1),
      totalWeeks: readInt(const <String>['totalWeeks', 'total_weeks'], 6),
      thisWeekFocus: readString(
        const <String>['thisWeekFocus', 'this_week_focus', 'currentFocus'],
        AppLocale.trStatic(
          LocaleKeys.startWindDown15MinEarlier,
          'Anchor bedtime 15 minutes earlier',
        ),
      ),
      focusDescription: readString(
        const <String>['focusDescription', 'focus_description'],
        AppLocale.trStatic(
          LocaleKeys.enrolledFocusDescDefault,
          'Start quiet bedtime cues at 7:15 PM and hold consistent for 4 nights.',
        ),
      ),
      nextSessionDate: readString(const <String>[
        'nextSessionDate',
        'next_session_date',
      ], ''),
      mentorNote: readString(const <String>['mentorNote', 'mentor_note'], ''),
      recordedModuleTitle: readString(
        const <String>['recordedModuleTitle', 'recorded_module_title'],
        AppLocale.trStatic(
          LocaleKeys.enrolledModule2Default,
          'Module 2: Managing Evening Cortisol Surges',
        ),
      ),
      isModuleCompleted:
          map['isModuleCompleted'] == true ||
          map['is_module_completed'] == true,
    );
  }

  EnrolledProgramModel copyWith({
    String? programId,
    String? title,
    int? currentWeek,
    int? totalWeeks,
    String? thisWeekFocus,
    String? focusDescription,
    String? nextSessionDate,
    String? mentorNote,
    String? recordedModuleTitle,
    bool? isModuleCompleted,
  }) {
    return EnrolledProgramModel(
      programId: programId ?? this.programId,
      title: title ?? this.title,
      currentWeek: currentWeek ?? this.currentWeek,
      totalWeeks: totalWeeks ?? this.totalWeeks,
      thisWeekFocus: thisWeekFocus ?? this.thisWeekFocus,
      focusDescription: focusDescription ?? this.focusDescription,
      nextSessionDate: nextSessionDate ?? this.nextSessionDate,
      mentorNote: mentorNote ?? this.mentorNote,
      recordedModuleTitle: recordedModuleTitle ?? this.recordedModuleTitle,
      isModuleCompleted: isModuleCompleted ?? this.isModuleCompleted,
    );
  }
}

/// Action step in post-session plan (Screen 50).
class PlanTaskItem {
  final String id;
  final String title;
  final String subtitle;
  final bool isCompleted;

  const PlanTaskItem({
    required this.id,
    required this.title,
    required this.subtitle,
    this.isCompleted = false,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'isCompleted': isCompleted,
    };
  }

  factory PlanTaskItem.fromMap(Map<String, dynamic> map) {
    return PlanTaskItem(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      subtitle: map['subtitle']?.toString() ?? '',
      isCompleted: map['isCompleted'] == true,
    );
  }

  PlanTaskItem copyWith({
    String? id,
    String? title,
    String? subtitle,
    bool? isCompleted,
  }) {
    return PlanTaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// Post-session plan agreed with mentor (Screen 50).
class PostSessionPlanModel {
  final String id;
  final String mentorName;
  final DateTime? sessionDate;
  final String summary;
  final List<PlanTaskItem> tasks;
  final List<String> activeGoals;

  final String? _negativeGuidanceTitle;
  final String? _negativeGuidanceSubtitle;

  const PostSessionPlanModel({
    required this.id,
    String? mentorName,
    String? guideName,
    this.sessionDate,
    this.summary = '',
    required this.tasks,
    this.activeGoals = const <String>[],
    String? negativeGuidanceTitle,
    String? negativeGuidanceSubtitle,
  }) : mentorName = mentorName ?? guideName ?? '',
       _negativeGuidanceTitle = negativeGuidanceTitle,
       _negativeGuidanceSubtitle = negativeGuidanceSubtitle;

  String get guideName => mentorName.trim().isNotEmpty
      ? mentorName
      : AppLocale.trStatic(LocaleKeys.yourGuideDefault, 'Your Guide');

  String get negativeGuidanceTitle =>
      (_negativeGuidanceTitle != null &&
          _negativeGuidanceTitle.trim().isNotEmpty)
      ? _negativeGuidanceTitle.trim()
      : '';

  String get negativeGuidanceSubtitle =>
      (_negativeGuidanceSubtitle != null &&
          _negativeGuidanceSubtitle.trim().isNotEmpty)
      ? _negativeGuidanceSubtitle.trim()
      : '';

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'mentorName': mentorName,
      'sessionDate': sessionDate != null
          ? Timestamp.fromDate(sessionDate!)
          : null,
      'summary': summary,
      'tasks': tasks.map((PlanTaskItem t) => t.toMap()).toList(),
      'activeGoals': activeGoals,
      if (_negativeGuidanceTitle != null &&
          _negativeGuidanceTitle.trim().isNotEmpty)
        'negativeGuidanceTitle': _negativeGuidanceTitle.trim(),
      if (_negativeGuidanceSubtitle != null &&
          _negativeGuidanceSubtitle.trim().isNotEmpty)
        'negativeGuidanceSubtitle': _negativeGuidanceSubtitle.trim(),
    };
  }

  factory PostSessionPlanModel.fromMap(Map<String, dynamic> map) {
    DateTime? parsedDate;
    final dynamic rawDate = map['sessionDate'];
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate);
    }

    final List<dynamic>? rawTasks = map['tasks'] as List<dynamic>?;
    final List<PlanTaskItem> taskList = rawTasks != null
        ? rawTasks
              .whereType<Map<String, dynamic>>()
              .map((Map<String, dynamic> m) => PlanTaskItem.fromMap(m))
              .toList()
        : <PlanTaskItem>[];

    final List<dynamic>? rawGoals = map['activeGoals'] as List<dynamic>?;
    final List<String> goalList = rawGoals != null
        ? rawGoals.map((dynamic g) => g.toString()).toList()
        : <String>[];

    final String resolvedMentor = map['mentorName']?.toString().trim() ?? '';
    return PostSessionPlanModel(
      id: map['id']?.toString() ?? 'plan_default',
      mentorName: resolvedMentor.isNotEmpty
          ? resolvedMentor
          : AppLocale.trStatic(LocaleKeys.yourGuideDefault, 'Your Guide'),
      sessionDate: parsedDate,
      summary: map['summary']?.toString() ?? '',
      tasks: taskList,
      activeGoals: goalList,
      negativeGuidanceTitle: map['negativeGuidanceTitle']?.toString(),
      negativeGuidanceSubtitle: map['negativeGuidanceSubtitle']?.toString(),
    );
  }
}
