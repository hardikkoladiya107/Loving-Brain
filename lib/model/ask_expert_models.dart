enum ExpertTopic { all, sleep, feeding, behaviour, wellbeing, nutrition }

enum ExpertQuestionStatus { awaitingReview, answerReady, blockedUrgent }

enum SubscriptionTier { free, lovingBrainPlus }

enum CheckoutItemKind { plusSubscription, restTogetherProgram }

class MembershipConfig {
  const MembershipConfig({
    this.plusMonthlyPriceInr = 499,
    this.restTogetherPriceInr = 5499,
    this.monthlyQuestionAllowance = 2,
    this.expectedReplyWindow = 'One working day',
    this.cohortStatusLabel = 'Schedule to be confirmed',
  });

  final int plusMonthlyPriceInr;
  final int restTogetherPriceInr;
  final int monthlyQuestionAllowance;
  final String expectedReplyWindow;
  final String cohortStatusLabel;
}

class MembershipStateData {
  const MembershipStateData({
    this.tier = SubscriptionTier.free,
    this.nextRenewalAt,
    this.willCancelAtPeriodEnd = false,
    this.lastReceiptId = '',
    this.restTogetherEnrolled = false,
    this.restTogetherEnrolledAt,
    this.restTogetherCompletedDays = const <int>[],
    this.restTogetherReceiptId = '',
  });

  final SubscriptionTier tier;
  final DateTime? nextRenewalAt;
  final bool willCancelAtPeriodEnd;
  final String lastReceiptId;
  final bool restTogetherEnrolled;
  final DateTime? restTogetherEnrolledAt;
  final List<int> restTogetherCompletedDays;
  final String restTogetherReceiptId;

  bool get isPlusActive => tier == SubscriptionTier.lovingBrainPlus;

  MembershipStateData copyWith({
    SubscriptionTier? tier,
    DateTime? nextRenewalAt,
    bool clearNextRenewalAt = false,
    bool? willCancelAtPeriodEnd,
    String? lastReceiptId,
    bool? restTogetherEnrolled,
    DateTime? restTogetherEnrolledAt,
    List<int>? restTogetherCompletedDays,
    String? restTogetherReceiptId,
  }) {
    return MembershipStateData(
      tier: tier ?? this.tier,
      nextRenewalAt: clearNextRenewalAt
          ? null
          : (nextRenewalAt ?? this.nextRenewalAt),
      willCancelAtPeriodEnd:
          willCancelAtPeriodEnd ?? this.willCancelAtPeriodEnd,
      lastReceiptId: lastReceiptId ?? this.lastReceiptId,
      restTogetherEnrolled: restTogetherEnrolled ?? this.restTogetherEnrolled,
      restTogetherEnrolledAt:
          restTogetherEnrolledAt ?? this.restTogetherEnrolledAt,
      restTogetherCompletedDays:
          restTogetherCompletedDays ?? this.restTogetherCompletedDays,
      restTogetherReceiptId:
          restTogetherReceiptId ?? this.restTogetherReceiptId,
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
      topicLabel: map['topicLabel']?.toString() ?? 'Sleep',
      questionText: map['questionText']?.toString() ?? '',
      submittedAt:
          DateTime.tryParse(map['submittedAt']?.toString() ?? '') ??
          DateTime.now(),
      status: parsedStatus,
      expectedReplyWindow:
          map['expectedReplyWindow']?.toString() ?? 'within 1 working day*',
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
