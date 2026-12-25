import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

enum ExpertTopic { all, sleep, feeding, behaviour, wellbeing, nutrition }

enum ExpertQuestionStatus { awaitingReview, answerReady, blockedUrgent }

enum SubscriptionTier { free, lovingBrainPlus }

enum CheckoutItemKind { plusSubscription, restTogetherProgram }

const String _defaultDoctorIntroVideoUrl =
    'https://firebasestorage.googleapis.com/v0/b/hugsand-heart-u86wap.firebasestorage.app/o/app_assets%2Flovingbrain_doctor_welcome.mp4?alt=media&token=9c089b4a-78a0-4860-8a9f-b1e15a7bbc9f';

class MembershipConfig {
  const MembershipConfig({
    this.plusMonthlyPriceInr = 499,
    this.restTogetherPriceInr = 5499,
    this.monthlyQuestionAllowance = 2,
    this.expectedReplyWindow = 'One working day',
    this.cohortStatusLabel = 'Schedule to be confirmed',
    this.brainyDailyLimitFree = 5,
    this.brainyDailyLimitCarePass = 10,
    this.brainyDailyLimitPlus = 40,
    this.doctorIntroEnabled = true,
    this.doctorIntroTitle = 'A welcome from our doctor',
    this.doctorIntroSubtitle = 'Get to know LovingBrain in 10 seconds.',
    this.doctorIntroDoctorName = '',
    this.doctorIntroDurationLabel = '0:10',
    this.doctorIntroThumbnailUrl = '',
    this.doctorIntroVideoUrl = _defaultDoctorIntroVideoUrl,
    this.supportedReplyLanguages = const <String>[
      'English',
      'Malayalam',
      'Hindi',
      'Tamil',
    ],
  });

  final int plusMonthlyPriceInr;
  final int restTogetherPriceInr;
  final int monthlyQuestionAllowance;
  final String expectedReplyWindow;
  final String cohortStatusLabel;
  final int brainyDailyLimitFree;
  final int brainyDailyLimitCarePass;
  final int brainyDailyLimitPlus;
  final bool doctorIntroEnabled;
  final String doctorIntroTitle;
  final String doctorIntroSubtitle;
  final String doctorIntroDoctorName;
  final String doctorIntroDurationLabel;
  final String doctorIntroThumbnailUrl;
  final String doctorIntroVideoUrl;
  final List<String> supportedReplyLanguages;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'plusMonthlyPriceInr': plusMonthlyPriceInr,
    'restTogetherPriceInr': restTogetherPriceInr,
    'monthlyQuestionAllowance': monthlyQuestionAllowance,
    'expectedReplyWindow': expectedReplyWindow,
    'cohortStatusLabel': cohortStatusLabel,
    'brainyDailyLimitFree': brainyDailyLimitFree,
    'brainyDailyLimitCarePass': brainyDailyLimitCarePass,
    'brainyDailyLimitPlus': brainyDailyLimitPlus,
    'doctorIntroEnabled': doctorIntroEnabled,
    'doctorIntroTitle': doctorIntroTitle,
    'doctorIntroSubtitle': doctorIntroSubtitle,
    'doctorIntroDoctorName': doctorIntroDoctorName,
    'doctorIntroDurationLabel': doctorIntroDurationLabel,
    'doctorIntroThumbnailUrl': doctorIntroThumbnailUrl,
    'doctorIntroVideoUrl': doctorIntroVideoUrl,
    'supportedReplyLanguages': supportedReplyLanguages,
  };

  factory MembershipConfig.fromMap(Map<String, dynamic> map) {
    final List<String>? langs =
        (map['supportedReplyLanguages'] as List<dynamic>?)
            ?.map((dynamic e) => e.toString().trim())
            .where((String s) => s.isNotEmpty)
            .toList();
    int boundedInt(dynamic raw, int fallback, int min, int max) {
      if (raw is! num || raw.isNaN || raw.isInfinite) {
        return fallback;
      }
      final int val = raw.toInt();
      if (val < min) return min;
      if (val > max) return max;
      return val;
    }

    String boundedText(dynamic raw, String fallback, int maxLen) {
      final String s = raw?.toString().trim() ?? '';
      if (s.isEmpty) return fallback;
      return s.length <= maxLen ? s : s.substring(0, maxLen);
    }

    String sanitizedHttpsUrl(dynamic raw) {
      final String s = raw?.toString().trim() ?? '';
      if (s.isEmpty) return '';
      final Uri? uri = Uri.tryParse(s);
      if (uri == null ||
          !uri.hasAuthority ||
          (uri.scheme != 'https' && uri.scheme != 'http')) {
        return '';
      }
      return s;
    }

    return MembershipConfig(
      plusMonthlyPriceInr: boundedInt(
        map['plusMonthlyPriceInr'],
        499,
        1,
        100000,
      ),
      restTogetherPriceInr: boundedInt(
        map['restTogetherPriceInr'],
        5499,
        1,
        500000,
      ),
      monthlyQuestionAllowance: boundedInt(
        map['monthlyQuestionAllowance'],
        2,
        0,
        50,
      ),
      expectedReplyWindow: boundedText(
        map['expectedReplyWindow'],
        'One working day',
        80,
      ),
      cohortStatusLabel: boundedText(
        map['cohortStatusLabel'],
        'Schedule to be confirmed',
        80,
      ),
      brainyDailyLimitFree: boundedInt(map['brainyDailyLimitFree'], 5, 1, 500),
      brainyDailyLimitCarePass: boundedInt(
        map['brainyDailyLimitCarePass'],
        10,
        1,
        500,
      ),
      brainyDailyLimitPlus: boundedInt(map['brainyDailyLimitPlus'], 40, 1, 500),
      doctorIntroEnabled: map['doctorIntroEnabled'] is bool
          ? map['doctorIntroEnabled'] as bool
          : true,
      doctorIntroTitle: boundedText(
        map['doctorIntroTitle'],
        'A welcome from our doctor',
        80,
      ),
      doctorIntroSubtitle: boundedText(
        map['doctorIntroSubtitle'],
        'Get to know LovingBrain in 10 seconds.',
        140,
      ),
      doctorIntroDoctorName: boundedText(map['doctorIntroDoctorName'], '', 80),
      doctorIntroDurationLabel: boundedText(
        map['doctorIntroDurationLabel'],
        '0:10',
        20,
      ),
      doctorIntroThumbnailUrl: sanitizedHttpsUrl(
        map['doctorIntroThumbnailUrl'],
      ),
      doctorIntroVideoUrl: map.containsKey('doctorIntroVideoUrl')
          ? sanitizedHttpsUrl(map['doctorIntroVideoUrl'])
          : _defaultDoctorIntroVideoUrl,
      supportedReplyLanguages: (langs != null && langs.isNotEmpty)
          ? langs
          : const <String>['English', 'Malayalam', 'Hindi', 'Tamil'],
    );
  }
}

class MembershipStateData {
  const MembershipStateData({
    this.tier = SubscriptionTier.free,
    this.nextRenewalAt,
    this.willCancelAtPeriodEnd = false,
    this.lastReceiptId = '',
    this.plusPaidAmountInr = 0,
    this.restTogetherEnrolled = false,
    this.restTogetherEnrolledAt,
    this.restTogetherCompletedDays = const <int>[],
    this.restTogetherReceiptId = '',
    this.restTogetherPaidAmountInr = 0,
  });

  final SubscriptionTier tier;
  final DateTime? nextRenewalAt;
  final bool willCancelAtPeriodEnd;
  final String lastReceiptId;
  final int plusPaidAmountInr;
  final bool restTogetherEnrolled;
  final DateTime? restTogetherEnrolledAt;
  final List<int> restTogetherCompletedDays;
  final String restTogetherReceiptId;
  final int restTogetherPaidAmountInr;

  bool get isPlusActive {
    if (tier != SubscriptionTier.lovingBrainPlus) {
      return false;
    }
    if (nextRenewalAt != null && DateTime.now().isAfter(nextRenewalAt!)) {
      return false;
    }
    return true;
  }

  MembershipStateData copyWith({
    SubscriptionTier? tier,
    DateTime? nextRenewalAt,
    bool clearNextRenewalAt = false,
    bool? willCancelAtPeriodEnd,
    String? lastReceiptId,
    int? plusPaidAmountInr,
    bool? restTogetherEnrolled,
    DateTime? restTogetherEnrolledAt,
    List<int>? restTogetherCompletedDays,
    String? restTogetherReceiptId,
    int? restTogetherPaidAmountInr,
  }) {
    return MembershipStateData(
      tier: tier ?? this.tier,
      nextRenewalAt: clearNextRenewalAt
          ? null
          : (nextRenewalAt ?? this.nextRenewalAt),
      willCancelAtPeriodEnd:
          willCancelAtPeriodEnd ?? this.willCancelAtPeriodEnd,
      lastReceiptId: lastReceiptId ?? this.lastReceiptId,
      plusPaidAmountInr: plusPaidAmountInr ?? this.plusPaidAmountInr,
      restTogetherEnrolled: restTogetherEnrolled ?? this.restTogetherEnrolled,
      restTogetherEnrolledAt:
          restTogetherEnrolledAt ?? this.restTogetherEnrolledAt,
      restTogetherCompletedDays:
          restTogetherCompletedDays ?? this.restTogetherCompletedDays,
      restTogetherReceiptId:
          restTogetherReceiptId ?? this.restTogetherReceiptId,
      restTogetherPaidAmountInr:
          restTogetherPaidAmountInr ?? this.restTogetherPaidAmountInr,
    );
  }
}

class ShortProgramLessonItem {
  const ShortProgramLessonItem({
    required this.lessonId,
    required this.title,
    required this.durationLabel,
    required this.summary,
    this.keyTakeaways = const <String>[],
    this.isPreview = false,
  });

  final String lessonId;
  final String title;
  final String durationLabel;
  final String summary;
  final List<String> keyTakeaways;
  final bool isPreview;
}

class ShortProgramItem {
  const ShortProgramItem({
    required this.programId,
    required this.title,
    required this.categoryLabel,
    required this.description,
    required this.lessonCountLabel,
    required this.accentColorHex,
    required this.cardTintHex,
    this.reviewerNote = 'Clinical review details · pending',
    this.lessons = const <ShortProgramLessonItem>[],
  });

  final String programId;
  final String title;
  final String categoryLabel;
  final String description;
  final String lessonCountLabel;
  final int accentColorHex;
  final int cardTintHex;
  final String reviewerNote;
  final List<ShortProgramLessonItem> lessons;
}

class ExpertAnswerItem {
  const ExpertAnswerItem({
    required this.answerId,
    required this.topic,
    required this.topicLabel,
    required this.question,
    required this.previewExcerpt,
    required this.reviewerLabel,
    required this.reviewerStatusNote,
    required this.understanding,
    required this.whatYouCanTry,
    required this.whenToSeekCare,
    this.meTooCount = 0,
    this.isIllustrative = true,
  });

  final String answerId;
  final ExpertTopic topic;
  final String topicLabel;
  final String question;
  final String previewExcerpt;
  final String reviewerLabel;
  final String reviewerStatusNote;
  final String understanding;
  final List<String> whatYouCanTry;
  final String whenToSeekCare;
  final int meTooCount;
  final bool isIllustrative;
}

class ExpertQuestionItem {
  const ExpertQuestionItem({
    required this.questionId,
    required this.topicLabel,
    required this.questionText,
    required this.submittedAt,
    required this.status,
    required this.expectedReplyWindow,
    this.includeChildAge = false,
    this.includeRoutineContext = false,
    this.allowAnonymisedLibrary = false,
    this.answerSummary = '',
  });

  final String questionId;
  final String topicLabel;
  final String questionText;
  final DateTime submittedAt;
  final ExpertQuestionStatus status;
  final String expectedReplyWindow;
  final bool includeChildAge;
  final bool includeRoutineContext;
  final bool allowAnonymisedLibrary;
  final String answerSummary;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'questionId': questionId,
    'topicLabel': topicLabel,
    'questionText': questionText,
    'submittedAt': submittedAt.toIso8601String(),
    'status': status.name,
    'expectedReplyWindow': expectedReplyWindow,
    'includeChildAge': includeChildAge,
    'includeRoutineContext': includeRoutineContext,
    'allowAnonymisedLibrary': allowAnonymisedLibrary,
    'answerSummary': answerSummary,
  };

  factory ExpertQuestionItem.fromMap(Map<String, dynamic> map) {
    final String rawStatus = map['status']?.toString() ?? 'awaitingReview';
    final ExpertQuestionStatus parsedStatus = ExpertQuestionStatus.values
        .firstWhere(
          (ExpertQuestionStatus e) => e.name == rawStatus,
          orElse: () => ExpertQuestionStatus.awaitingReview,
        );
    return ExpertQuestionItem(
      questionId: map['questionId']?.toString() ?? '',
      topicLabel:
          map['topicLabel']?.toString() ??
          AppLocale.trStatic(LocaleKeys.sleep, 'Sleep'),
      questionText: map['questionText']?.toString() ?? '',
      submittedAt:
          DateTime.tryParse(map['submittedAt']?.toString() ?? '') ??
          DateTime.now(),
      status: parsedStatus,
      expectedReplyWindow:
          map['expectedReplyWindow']?.toString() ??
          AppLocale.trStatic(
            LocaleKeys.withinOneWorkingDayStar,
            'within 1 working day*',
          ),
      includeChildAge: map['includeChildAge'] == true,
      includeRoutineContext: map['includeRoutineContext'] == true,
      allowAnonymisedLibrary: map['allowAnonymisedLibrary'] == true,
      answerSummary: map['answerSummary']?.toString() ?? '',
    );
  }
}

class AskExpertSafetyResult {
  const AskExpertSafetyResult({
    this.isUrgentRedFlag = false,
    this.hasContactDetails = false,
    this.matchedReason = '',
  });

  final bool isUrgentRedFlag;
  final bool hasContactDetails;
  final String matchedReason;

  bool get blocksQueue => isUrgentRedFlag || hasContactDetails;
}
