import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/repo/ask_expert_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_state.dart';

/// Cubit managing curated reviewed Q&A library, saved bookmarks,
/// helpful votes, and asynchronous private parent questions.
class AskExpertCubit extends Cubit<AskExpertState> {
  AskExpertCubit() : super(const AskExpertState());

  bool _submitInFlight = false;

  bool get canSubmitQuestions {
    if (!PilotFeatureFlags.instance.enablePaidSubscriptions) {
      return true;
    }
    return MembershipRepo.instance.hasPlusContentAccess() ||
        MembershipRepo.instance.loadState().restTogetherEnrolled;
  }

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const AskExpertState());
  }

  Future<void> init() async {
    final MembershipConfig cfg = PilotConfigRepo.instance.activeConfig;
    final List<ExpertQuestionItem> questions = AskExpertRepo.instance
        .loadQuestions();
    final Set<String> saved = AskExpertRepo.instance.loadSavedAnswerIds();
    final Set<String> helpful = AskExpertRepo.instance.loadHelpfulVoteIds();
    final int remaining = AskExpertRepo.instance.remainingMonthlyAllowance(
      config: cfg,
    );

    changeProps(
      allAnswers: ProgramsAndExpertContent.reviewedLibraryAnswers,
      myQuestions: questions,
      savedAnswerIds: saved,
      helpfulAnswerIds: helpful,
      remainingMonthlyQuestions: remaining,
      config: cfg,
      loadStatus: const ApiResultStatus.data(data: true),
    );

    await MembershipRepo.instance.syncEntitlementsFromRemote();
    final List<ExpertQuestionItem> synced = await AskExpertRepo.instance
        .syncQuestionsFromRemote();
    if (isClosed) {
      return;
    }
    final int syncedRemaining = AskExpertRepo.instance
        .remainingMonthlyAllowance(config: cfg);
    changeProps(
      myQuestions: synced,
      remainingMonthlyQuestions: syncedRemaining,
    );
  }

  void changeProps({
    int? selectedTabIndex,
    ExpertTopic? selectedTopic,
    String? searchQuery,
    List<ExpertAnswerItem>? allAnswers,
    List<ExpertQuestionItem>? myQuestions,
    Set<String>? savedAnswerIds,
    Set<String>? helpfulAnswerIds,
    int? remainingMonthlyQuestions,
    MembershipConfig? config,
    ApiResultStatus? loadStatus,
    ApiResultStatus? submitStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        selectedTabIndex: selectedTabIndex ?? state.selectedTabIndex,
        selectedTopic: selectedTopic ?? state.selectedTopic,
        searchQuery: searchQuery ?? state.searchQuery,
        allAnswers: allAnswers ?? state.allAnswers,
        myQuestions: myQuestions ?? state.myQuestions,
        savedAnswerIds: savedAnswerIds ?? state.savedAnswerIds,
        helpfulAnswerIds: helpfulAnswerIds ?? state.helpfulAnswerIds,
        remainingMonthlyQuestions:
            remainingMonthlyQuestions ?? state.remainingMonthlyQuestions,
        config: config ?? state.config,
        loadStatus: loadStatus ?? const ApiResultStatus.initial(),
        submitStatus: submitStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void setTab(int index) {
    changeProps(selectedTabIndex: index);
  }

  void setTopic(ExpertTopic topic) {
    changeProps(selectedTopic: topic);
  }

  void setSearchQuery(String query) {
    changeProps(searchQuery: query);
  }

  List<ExpertAnswerItem> filteredAnswers({bool savedOnly = false}) {
    final String query = state.searchQuery.trim().toLowerCase();
    return state.allAnswers.where((ExpertAnswerItem item) {
      if (savedOnly && !state.savedAnswerIds.contains(item.answerId)) {
        return false;
      }
      if (!savedOnly &&
          state.selectedTopic != ExpertTopic.all &&
          item.topic != state.selectedTopic) {
        return false;
      }
      if (query.isEmpty) {
        return true;
      }
      return item.question.toLowerCase().contains(query) ||
          item.previewExcerpt.toLowerCase().contains(query) ||
          item.topicLabel.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> toggleSaved(String answerId) async {
    final Set<String> updated = await AskExpertRepo.instance.toggleSavedAnswer(
      answerId,
    );
    changeProps(savedAnswerIds: updated);
  }

  Future<void> toggleHelpful(String answerId) async {
    final Set<String> updated = await AskExpertRepo.instance.toggleHelpfulVote(
      answerId,
    );
    changeProps(helpfulAnswerIds: updated);
  }

  Future<bool> submitQuestion({
    required String topicLabel,
    required String questionText,
    bool includeChildAge = false,
    bool includeRoutineContext = false,
    bool allowAnonymisedLibrary = false,
  }) async {
    if (_submitInFlight) {
      return false;
    }
    _submitInFlight = true;
    changeProps(submitStatus: const ApiResultStatus.loading());
    try {
      final ApiResultStatus<ExpertQuestionItem> result = await AskExpertRepo
          .instance
          .submitQuestion(
            topicLabel: topicLabel,
            questionText: questionText,
            includeChildAge: includeChildAge,
            includeRoutineContext: includeRoutineContext,
            allowAnonymisedLibrary: allowAnonymisedLibrary,
            config: state.config,
          );

      if (result is Data<ExpertQuestionItem>) {
        final List<ExpertQuestionItem> updatedQuestions = AskExpertRepo.instance
            .loadQuestions();
        final int remaining = AskExpertRepo.instance.remainingMonthlyAllowance(
          config: state.config,
        );
        changeProps(
          myQuestions: updatedQuestions,
          remainingMonthlyQuestions: remaining,
          selectedTabIndex: 1,
          submitStatus: ApiResultStatus.data(
            data: AppLocale.trStatic(
              LocaleKeys.questionAddedToReviewQueue,
              'Question added to review queue.',
            ),
          ),
        );
        return true;
      }

      if (result is Error<ExpertQuestionItem>) {
        changeProps(submitStatus: result);
      }
      return false;
    } finally {
      _submitInFlight = false;
    }
  }
}
