import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/pending_local_update_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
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
    await _pushFeedbackIdsToRemote(savedIds: current);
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
    await _pushFeedbackIdsToRemote(helpfulIds: current);
    return current;
  }

  Future<void> _pushFeedbackIdsToRemote({
    Set<String>? savedIds,
    Set<String>? helpfulIds,
  }) async {
    final String uid = (preferences.getUserModel()?.uid ?? '').trim();
    if (uid.isEmpty || Firebase.apps.isEmpty) {
      return;
    }
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set(<String, dynamic>{
            'saved_expert_answer_ids': (savedIds ?? loadSavedAnswerIds())
                .toList(),
            'helpful_expert_answer_ids': (helpfulIds ?? loadHelpfulVoteIds())
                .toList(),
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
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

  Future<List<ExpertQuestionItem>> syncQuestionsFromRemote({
    @visibleForTesting
    Future<List<Map<String, dynamic>>> Function(String uid)?
    remoteQuestionsOverride,
    @visibleForTesting String? uidOverride,
  }) async {
    final List<ExpertQuestionItem> local = loadQuestions();
    final String uid = (uidOverride ?? preferences.getUserModel()?.uid ?? '')
        .trim();
    if (uid.isEmpty ||
        (remoteQuestionsOverride == null && Firebase.apps.isEmpty)) {
      return local;
    }
    try {
      if (remoteQuestionsOverride == null) {
        final DocumentSnapshot<Map<String, dynamic>> userDoc =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .get()
                .timeout(const Duration(seconds: 4));
        if (userDoc.exists && userDoc.data() != null) {
          final Map<String, dynamic> userData = userDoc.data()!;
          final Set<String> localSaved = loadSavedAnswerIds();
          final Set<String> remoteSaved =
              (userData['saved_expert_answer_ids'] as List<dynamic>?)
                  ?.map((dynamic e) => e.toString().trim())
                  .where((String s) => s.isNotEmpty)
                  .toSet() ??
              <String>{};
          final Set<String> mergedSaved = <String>{
            ...localSaved,
            ...remoteSaved,
          };
          if (mergedSaved.length != localSaved.length) {
            await preferences.putStringList(
              _scopedKey(_savedAnswerIdsKey),
              mergedSaved.toList(),
            );
          }

          final Set<String> localHelpful = loadHelpfulVoteIds();
          final Set<String> remoteHelpful =
              (userData['helpful_expert_answer_ids'] as List<dynamic>?)
                  ?.map((dynamic e) => e.toString().trim())
                  .where((String s) => s.isNotEmpty)
                  .toSet() ??
              <String>{};
          final Set<String> mergedHelpful = <String>{
            ...localHelpful,
            ...remoteHelpful,
          };
          if (mergedHelpful.length != localHelpful.length) {
            await preferences.putStringList(
              _scopedKey(_helpfulVoteIdsKey),
              mergedHelpful.toList(),
            );
          }

          if (mergedSaved.length > remoteSaved.length ||
              mergedHelpful.length > remoteHelpful.length) {
            await _pushFeedbackIdsToRemote(
              savedIds: mergedSaved,
              helpfulIds: mergedHelpful,
            );
          }
        }
      }

      final List<Map<String, dynamic>> remoteRows;
      if (remoteQuestionsOverride != null) {
        remoteRows = await remoteQuestionsOverride(uid);
      } else {
        final QuerySnapshot<Map<String, dynamic>> snap = await FirebaseFirestore
            .instance
            .collection('expert_questions')
            .where('uid', isEqualTo: uid)
            .get()
            .timeout(const Duration(seconds: 5));
        remoteRows = snap.docs.map((
          QueryDocumentSnapshot<Map<String, dynamic>> doc,
        ) {
          final Map<String, dynamic> data = Map<String, dynamic>.from(
            doc.data(),
          );
          data['questionId'] = data['questionId'] ?? doc.id;
          return data;
        }).toList();
      }
      if (remoteRows.isEmpty) {
        return local;
      }
      final Map<String, ExpertQuestionItem> byId = <String, ExpertQuestionItem>{
        for (final ExpertQuestionItem item in local) item.questionId: item,
      };
      for (final Map<String, dynamic> data in remoteRows) {
        final ExpertQuestionItem remoteItem = ExpertQuestionItem.fromMap(data);
        final ExpertQuestionItem? existing = byId[remoteItem.questionId];
        if (existing == null ||
            remoteItem.status != existing.status ||
            remoteItem.answerSummary.trim() != existing.answerSummary.trim() ||
            remoteItem.topicLabel != existing.topicLabel) {
          byId[remoteItem.questionId] = remoteItem;
        }
      }
      final List<ExpertQuestionItem> merged = byId.values.toList()
        ..sort(
          (ExpertQuestionItem a, ExpertQuestionItem b) =>
              b.submittedAt.compareTo(a.submittedAt),
        );
      await _saveQuestions(merged);
      return merged;
    } catch (_) {
      return local;
    }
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
    if (PilotFeatureFlags.instance.enablePaidSubscriptions &&
        !MembershipRepo.instance.hasPlusContentAccess() &&
        !MembershipRepo.instance.loadState().restTogetherEnrolled) {
      return ApiResultStatus<ExpertQuestionItem>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.expertQueueRequiresPlusOrProgram,
            'Ask an Expert private queue requires LovingBrain Plus or an active Rest Together enrollment.',
          ),
        ),
      );
    }
    final String cleanText = questionText.trim();
    final int meaningfulChars = RegExp(
      r'[a-zA-Z0-9\u0900-\u0D7F]',
    ).allMatches(cleanText).length;
    if (cleanText.length < 8 || meaningfulChars < 8) {
      return ApiResultStatus<ExpertQuestionItem>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.shareMoreDetailQuestion,
            'Please share a little more detail about your question.',
          ),
        ),
      );
    }
    if (cleanText.length > 600) {
      return ApiResultStatus<ExpertQuestionItem>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.keepQuestionWithin600,
            'Please keep your question within 600 characters.',
          ),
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
          AppLocale.trStatic(
            LocaleKeys.urgentSymptomNotQueue,
            'This question describes an urgent symptom and cannot enter the mentor queue. Please seek immediate medical care.',
          ),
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
          AppLocale.trStatic(
            LocaleKeys.removeContactInfoQuestion,
            'Please remove phone numbers, emails, or links before sending your question.',
          ),
        ),
      );
    }

    if (remainingMonthlyAllowance(config: cfg) <= 0) {
      return ApiResultStatus<ExpertQuestionItem>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.monthlyQuestionAllowanceReached,
            'Your monthly question allowance has been reached. Explore reviewed answers anytime.',
          ),
        ),
      );
    }

    final String replyWindow = cfg.expectedReplyWindow.trim().isNotEmpty
        ? cfg.expectedReplyWindow.trim()
        : AppLocale.trStatic(
            LocaleKeys.withinOneWorkingDayStar,
            'within 1 working day*',
          );
    final String id = 'q_${DateTime.now().millisecondsSinceEpoch}';
    final ExpertQuestionItem item = ExpertQuestionItem(
      questionId: id,
      topicLabel: topicLabel,
      questionText: cleanText,
      submittedAt: DateTime.now(),
      status: ExpertQuestionStatus.awaitingReview,
      expectedReplyWindow: replyWindow,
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
      final Map<String, dynamic> remotePayload = <String, dynamic>{
        ...item.toMap(),
        'uid': uid,
        'privateByDefault': true,
        'humanTeamQueueOnly': true,
      };
      try {
        await FirebaseFirestore.instance
            .collection('expert_questions')
            .doc(id)
            .set(remotePayload)
            .timeout(const Duration(seconds: 4));
      } catch (_) {
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId: 'expert_q_$id',
            updateType: 'expert_question',
            payload: remotePayload,
          ),
        );
      }
    }

    return ApiResultStatus<ExpertQuestionItem>.data(data: item);
  }
}
