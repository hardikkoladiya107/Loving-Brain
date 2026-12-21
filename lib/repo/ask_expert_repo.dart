import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';

/// Singleton managing asynchronous Ask an Expert questions, saved answers,
/// and allowance enforcement without live chat or AI-generated answers.
class AskExpertRepo {
  AskExpertRepo._();
  static final AskExpertRepo _instance = AskExpertRepo._();
  factory AskExpertRepo() => _instance;
  static AskExpertRepo get instance => _instance;

  static const String _questionsKey = 'ask_expert_my_questions_v1';
  static const String _savedAnswerIdsKey = 'ask_expert_saved_answer_ids_v1';
  static const String _helpfulVoteIdsKey = 'ask_expert_helpful_ids_v1';

  String _uidScope() {
    final String uid = (preferences.getUserModel()?.uid ?? '').trim();
    return uid.isEmpty ? 'guest' : uid;
  }

  String _scopedKey(String base) => '${base}_${_uidScope()}';

  List<ExpertQuestionItem> loadQuestions() {
    final String raw = preferences.getString(_scopedKey(_questionsKey)) ?? '';
    if (raw.isEmpty) {
      return const <ExpertQuestionItem>[];
    }
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (Map<dynamic, dynamic> e) =>
                ExpertQuestionItem.fromMap(Map<String, dynamic>.from(e)),
          )
          .toList()
        ..sort(
          (ExpertQuestionItem a, ExpertQuestionItem b) =>
              b.submittedAt.compareTo(a.submittedAt),
        );
    } catch (_) {
      return const <ExpertQuestionItem>[];
    }
  }

  Future<void> _saveQuestions(List<ExpertQuestionItem> items) async {
    await preferences.putString(
      _scopedKey(_questionsKey),
      jsonEncode(items.map((ExpertQuestionItem q) => q.toMap()).toList()),
    );
  }

  Set<String> loadSavedAnswerIds() {
    final List<String> list =
        preferences.getStringList(_scopedKey(_savedAnswerIdsKey)) ??
        const <String>[];
    return list.toSet();
  }

  Future<Set<String>> toggleSavedAnswer(String answerId) async {
    final Set<String> current = loadSavedAnswerIds();
    if (current.contains(answerId)) {
      current.remove(answerId);
    } else {
      current.add(answerId);
    }
    await preferences.putStringList(
      _scopedKey(_savedAnswerIdsKey),
      current.toList(),
    );
    return current;
  }

  Set<String> loadHelpfulVoteIds() {
    final List<String> list =
        preferences.getStringList(_scopedKey(_helpfulVoteIdsKey)) ??
        const <String>[];
    return list.toSet();
  }

  Future<Set<String>> toggleHelpfulVote(String answerId) async {
    final Set<String> current = loadHelpfulVoteIds();
    if (current.contains(answerId)) {
      current.remove(answerId);
    } else {
      current.add(answerId);
    }
    await preferences.putStringList(
      _scopedKey(_helpfulVoteIdsKey),
      current.toList(),
    );
    return current;
  }

  int remainingMonthlyAllowance({MembershipConfig? config}) {
    final MembershipConfig cfg =
        config ?? PilotConfigRepo.instance.activeConfig;
    final DateTime now = DateTime.now();
    final List<ExpertQuestionItem> all = loadQuestions();
    final int usedThisMonth = all.where((ExpertQuestionItem q) {
      return q.submittedAt.year == now.year && q.submittedAt.month == now.month;
    }).length;
    final int remaining = cfg.monthlyQuestionAllowance - usedThisMonth;
    return remaining < 0 ? 0 : remaining;
  }

  /// Submits a private human-mentor question after passing client-side red-flag
  /// and sensitive contact filters. Never sends to AI or live chat.
  Future<ApiResultStatus<ExpertQuestionItem>> submitQuestion({
    required String topicLabel,
    required String questionText,
    bool includeChildAge = false,
    bool includeRoutineContext = false,
    bool allowAnonymisedLibrary = false,
    MembershipConfig? config,
  }) async {
    final MembershipConfig cfg =
        config ?? PilotConfigRepo.instance.activeConfig;
    final String cleanText = questionText.trim();
    if (cleanText.length < 8) {
      return ApiResultStatus<ExpertQuestionItem>.error(
        error: Exception(
          'Please share a little more detail about your question.',
        ),
      );
    }

    final AskExpertSafetyResult safety = AskExpertSafetyFilter.evaluate(
      cleanText,
    );
    if (safety.isUrgentRedFlag) {
      CarePartnerAnalytics.instance.logSafetyOrPrivacyIncident(
        category: 'ask_expert_red_flag_blocked',
        surface: 'ask_expert',
      );
      return ApiResultStatus<ExpertQuestionItem>.error(
        error: Exception(
          'This question describes an urgent symptom and cannot enter the mentor queue. Please seek immediate medical care.',
        ),
      );
    }
    if (safety.hasContactDetails) {
      CarePartnerAnalytics.instance.logSafetyOrPrivacyIncident(
        category: 'ask_expert_contact_stripped',
        surface: 'ask_expert',
      );
      return ApiResultStatus<ExpertQuestionItem>.error(
        error: Exception(
          'Please remove phone numbers, emails, or links before sending your question.',
        ),
      );
    }

    if (remainingMonthlyAllowance(config: cfg) <= 0) {
      return ApiResultStatus<ExpertQuestionItem>.error(
        error: Exception(
          'Your monthly question allowance has been reached. Explore reviewed answers anytime.',
        ),
      );
    }

    final String id = 'q_${DateTime.now().millisecondsSinceEpoch}';
    final ExpertQuestionItem item = ExpertQuestionItem(
      questionId: id,
      topicLabel: topicLabel,
      questionText: cleanText,
      submittedAt: DateTime.now(),
      status: ExpertQuestionStatus.awaitingReview,
      expectedReplyWindow: 'within 1 working day*',
      includeChildAge: includeChildAge,
      includeRoutineContext: includeRoutineContext,
      allowAnonymisedLibrary: allowAnonymisedLibrary,
    );

    final List<ExpertQuestionItem> updated = <ExpertQuestionItem>[
      item,
      ...loadQuestions(),
    ];
    await _saveQuestions(updated);

    final String uid = preferences.getUserModel()?.uid ?? '';
    if (uid.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection('expert_questions')
            .doc(id)
            .set(<String, dynamic>{
              ...item.toMap(),
              'uid': uid,
              'privateByDefault': true,
              'humanTeamQueueOnly': true,
            })
            .timeout(const Duration(seconds: 4));
      } catch (_) {
        // Already persisted locally so submission succeeds cleanly offline.
      }
    }

    return ApiResultStatus<ExpertQuestionItem>.data(data: item);
  }
}
