import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_cubit.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_state.dart';
import 'package:loving_brain/ui/ask_expert/sheets/ask_question_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Phase C Ask an Expert Hub matching Mockups 16 & 17:
/// - `Explore answers` (search + topic filter chips + bookmarking)
/// - `My questions` (private queue status pills + expected reply window)
/// - `Saved` bookmarks
/// - Strictly asynchronous human review Q&A (no live chat, no AI generation).
class AskExpertScreen extends StatefulWidget {
  const AskExpertScreen({super.key});

  @override
  State<AskExpertScreen> createState() => _AskExpertScreenState();
}

class _AskExpertScreenState extends State<AskExpertScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AskExpertCubit>().init();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AskExpertCubit, AskExpertState>(
      listener: (BuildContext context, AskExpertState state) {
        state.submitStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic data) {
            EasyLoading.dismiss();
            if (data is String && data.isNotEmpty) {
              showSnackBar(message: data, type: SnackBarType.SUCCESS);
            }
          },
          error: (Exception error) {
            EasyLoading.dismiss();
            showSnackBar(
              message: error.toString().replaceAll('Exception: ', ''),
              type: SnackBarType.ERROR,
            );
          },
        );
      },
      builder: (BuildContext context, AskExpertState state) {
        final AskExpertCubit cubit = context.read<AskExpertCubit>();
        if (state.searchQuery.isEmpty && _searchController.text.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted &&
                context.read<AskExpertCubit>().state.searchQuery.isEmpty &&
                _searchController.text.isNotEmpty) {
              _searchController.clear();
            }
          });
        }

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 14.h),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFF0E9E2))),
              ),
              child: cubit.canSubmitQuestions
                  ? AppButton(
                      height: 48.h,
                      padding: EdgeInsets.zero,
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.askAQuestionBtn,
                        'Ask a question',
                      ),
                      onTap: () => showAskQuestionSheet(context),
                    )
                  : AppButton(
                      height: 48.h,
                      padding: EdgeInsets.zero,
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.unlockWithLovingBrainPlusPrice,
                        'Unlock with LovingBrain Plus · ₹${state.config.plusMonthlyPriceInr}/mo',
                        namedArgs: <String, String>{
                          'price': '${state.config.plusMonthlyPriceInr}',
                        },
                      ),
                      onTap: () async {
                        await context.push(RoutePaths.membership);
                        if (context.mounted) {
                          cubit.init();
                        }
                      },
                    ),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 28.h),
              children: <Widget>[
                _buildTopBar(context),
                14.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.askAnExpertTitle,
                  'Ask an Expert',
                ).appText(
                  fontSize: 30,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                  height: 1.12,
                ),
                4.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.reviewedParentGuidanceBanner,
                  'Reviewed parent guidance · expected reply: ${AppLocale.localizeReplyWindow(context, state.config.expectedReplyWindow).toLowerCase()}* · not live chat',
                  namedArgs: <String, String>{
                    'window': AppLocale.localizeReplyWindow(
                      context,
                      state.config.expectedReplyWindow,
                    ).toLowerCase(),
                  },
                ).appText(
                  fontSize: 13,
                  color: greyColor6,
                  height: 1.35,
                  textAlign: TextAlign.start,
                ),
                12.spaceH,
                _buildAllowanceBanner(context, state),
                14.spaceH,
                _buildSegmentedTabs(state, cubit),
                14.spaceH,
                if (state.selectedTabIndex == 0)
                  _buildExploreTab(context, state, cubit)
                else if (state.selectedTabIndex == 1)
                  _buildMyQuestionsTab(state)
                else
                  _buildSavedTab(context, state, cubit),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Row(
      children: <Widget>[
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24.r),
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                GoRouter.maybeOf(context)?.go(RoutePaths.base);
              }
            },
            child: Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF0E9E2)),
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                color: darkBlue,
                size: 20.sp,
              ),
            ),
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: () => context.push(RoutePaths.safetyConcern),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEFE9),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(color: primaryColor.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.health_and_safety_outlined,
                  color: primaryColor,
                  size: 15.sp,
                ),
                5.spaceW,
                AppLocale.tr(
                  context,
                  LocaleKeys.urgentHelpBtn,
                  'Urgent help',
                ).appText(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _localizeLanguage(BuildContext context, String lang) {
    switch (lang.trim().toLowerCase()) {
      case 'english':
        return AppLocale.tr(context, LocaleKeys.languageEnglish, 'English');
      case 'hindi':
        return AppLocale.tr(context, LocaleKeys.languageHindi, 'Hindi');
      case 'malayalam':
        return AppLocale.tr(context, LocaleKeys.languageMalayalam, 'Malayalam');
      case 'tamil':
        return AppLocale.tr(context, LocaleKeys.languageTamil, 'Tamil');
      default:
        return lang;
    }
  }

  Widget _buildAllowanceBanner(BuildContext context, AskExpertState state) {
    final String languages = state.config.supportedReplyLanguages
        .map((String lang) => _localizeLanguage(context, lang))
        .join(', ');
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F2FF),
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.lock_outline_rounded, color: secondaryColor, size: 19.sp),
          10.spaceW,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppLocale.tr(
                  context,
                  LocaleKeys.remainingMonthlyQuestionsPrivate,
                  '${state.remainingMonthlyQuestions} of ${state.config.monthlyQuestionAllowance} monthly questions remaining · private by default',
                  namedArgs: <String, String>{
                    'remaining': '${state.remainingMonthlyQuestions}',
                    'total': '${state.config.monthlyQuestionAllowance}',
                  },
                ).appText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                4.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.mentorRepliesSupportedIn,
                  'Mentor replies supported in: $languages',
                  namedArgs: <String, String>{'languages': languages},
                ).appText(
                  fontSize: 11.5,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedTabs(AskExpertState state, AskExpertCubit cubit) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _buildTabChip(
            label: AppLocale.tr(
              context,
              LocaleKeys.exploreAnswersTab,
              'Explore answers',
            ),
            selected: state.selectedTabIndex == 0,
            onTap: () => cubit.setTab(0),
          ),
        ),
        6.spaceW,
        Expanded(
          child: _buildTabChip(
            label: AppLocale.tr(
              context,
              LocaleKeys.myQuestionsCountTab,
              'My questions (${state.myQuestions.length})',
              namedArgs: <String, String>{
                'count': '${state.myQuestions.length}',
              },
            ),
            selected: state.selectedTabIndex == 1,
            onTap: () => cubit.setTab(1),
          ),
        ),
        6.spaceW,
        Expanded(
          child: _buildTabChip(
            label: AppLocale.tr(
              context,
              LocaleKeys.savedCountTab,
              'Saved (${state.savedAnswerIds.length})',
              namedArgs: <String, String>{
                'count': '${state.savedAnswerIds.length}',
              },
            ),
            selected: state.selectedTabIndex == 2,
            onTap: () => cubit.setTab(2),
          ),
        ),
      ],
    );
  }

  Widget _buildTabChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: selected ? darkBlue : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: selected ? darkBlue : const Color(0xFFEBE4DC),
          ),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: label.appText(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : greyColor,
            maxLines: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildExploreTab(
    BuildContext context,
    AskExpertState state,
    AskExpertCubit cubit,
  ) {
    final List<ExpertAnswerItem> answers = cubit.filteredAnswers();
    final List<({ExpertTopic topic, String label})> topics =
        <({ExpertTopic topic, String label})>[
          (
            topic: ExpertTopic.all,
            label: AppLocale.tr(context, LocaleKeys.allFilterLabel, 'All'),
          ),
          (
            topic: ExpertTopic.sleep,
            label: AppLocale.tr(context, LocaleKeys.sleepTitle, 'Sleep'),
          ),
          (
            topic: ExpertTopic.feeding,
            label: AppLocale.tr(context, LocaleKeys.feedingTitle, 'Feeding'),
          ),
          (
            topic: ExpertTopic.behaviour,
            label: AppLocale.tr(
              context,
              LocaleKeys.behaviourTitle,
              'Behaviour',
            ),
          ),
          (
            topic: ExpertTopic.wellbeing,
            label: AppLocale.tr(
              context,
              LocaleKeys.wellbeingTopicLabel,
              'Wellbeing',
            ),
          ),
        ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          controller: _searchController,
          onChanged: cubit.setSearchQuery,
          decoration: InputDecoration(
            hintText: AppLocale.tr(
              context,
              LocaleKeys.searchCommonParentingQuestionsHint,
              'Search common parenting questions...',
            ),
            prefixIcon: Icon(Icons.search_rounded, size: 20.sp),
            suffixIcon: state.searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close_rounded, size: 18.sp),
                    onPressed: () {
                      _searchController.clear();
                      cubit.setSearchQuery('');
                    },
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14.w,
              vertical: 12.h,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18.r),
              borderSide: const BorderSide(color: Color(0xFFEAE3DC)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18.r),
              borderSide: const BorderSide(color: Color(0xFFEAE3DC)),
            ),
          ),
        ),
        12.spaceH,
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              for (final ({ExpertTopic topic, String label}) entry in topics)
                Padding(
                  padding: EdgeInsets.only(right: 8.w),
                  child: ChoiceChip(
                    label: entry.label.appText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: state.selectedTopic == entry.topic
                          ? Colors.white
                          : darkBlue,
                    ),
                    selected: state.selectedTopic == entry.topic,
                    selectedColor: darkBlue,
                    backgroundColor: Colors.white,
                    onSelected: (_) => cubit.setTopic(entry.topic),
                  ),
                ),
            ],
          ),
        ),
        14.spaceH,
        if (answers.isEmpty)
          _buildEmptyStateCard(
            AppLocale.tr(
              context,
              LocaleKeys.noMatchingAnswersTitle,
              'No matching answers',
            ),
            AppLocale.tr(
              context,
              LocaleKeys.noMatchingAnswersDesc,
              'Try clearing your search or ask our human mentor team directly below.',
            ),
          )
        else
          for (final ExpertAnswerItem item in answers)
            _buildAnswerCard(context, item, state, cubit),
      ],
    );
  }

  Widget _buildMyQuestionsTab(AskExpertState state) {
    if (state.myQuestions.isEmpty) {
      return _buildEmptyStateCard(
        AppLocale.tr(
          context,
          LocaleKeys.noQuestionsSubmittedYet,
          'No questions submitted yet',
        ),
        AppLocale.tr(
          context,
          LocaleKeys.noQuestionsSubmittedDesc,
          'Ask a non-urgent question using the button below. Expected reply: 1 working day*.',
        ),
      );
    }

    return Column(
      children: <Widget>[
        for (final ExpertQuestionItem q in state.myQuestions)
          Container(
            width: double.infinity,
            margin: EdgeInsets.only(bottom: 12.h),
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(color: const Color(0xFFF0E9E2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 8.w,
                  runSpacing: 4.h,
                  children: <Widget>[
                    _buildStatusPill(q.status),
                    _buildPrivacyBadge(q.allowAnonymisedLibrary),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF6F1),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: _localizedTopicLabel(context, q.topicLabel)
                          .appText(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: greyColor6,
                          ),
                    ),
                  ],
                ),
                10.spaceH,
                q.questionText.appText(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                if (q.answerSummary.trim().isNotEmpty) ...<Widget>[
                  10.spaceH,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: lightGreenColor,
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        AppLocale.tr(
                          context,
                          LocaleKeys.mentorResponseLabel,
                          'Mentor response',
                        ).appText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: greenColor,
                          textAlign: TextAlign.start,
                        ),
                        4.spaceH,
                        q.answerSummary.appText(
                          fontSize: 13,
                          color: darkBlue,
                          height: 1.4,
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ),
                  ),
                ],
                8.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.expectedReplyValue,
                  'Expected reply: ${AppLocale.localizeReplyWindow(context, q.expectedReplyWindow)}',
                  namedArgs: <String, String>{
                    'window': AppLocale.localizeReplyWindow(
                      context,
                      q.expectedReplyWindow,
                    ),
                  },
                ).appText(
                  fontSize: 12,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _localizedTopicLabel(BuildContext context, String raw) {
    switch (raw.trim()) {
      case 'Sleep & routines':
        return AppLocale.tr(context, LocaleKeys.qaTopicSleepRoutines, raw);
      case 'Behaviour & feelings':
      case 'Behaviour & tantrums':
        return AppLocale.tr(context, LocaleKeys.qaTopicBehaviourFeelings, raw);
      case 'Feeding & nutrition':
        return AppLocale.tr(context, LocaleKeys.qaTopicFeedingNutrition, raw);
      case 'Parent wellbeing':
        return AppLocale.tr(context, LocaleKeys.catParentWellbeing, raw);
      default:
        return raw;
    }
  }

  Widget _buildSavedTab(
    BuildContext context,
    AskExpertState state,
    AskExpertCubit cubit,
  ) {
    final List<ExpertAnswerItem> saved = cubit.filteredAnswers(savedOnly: true);
    if (saved.isEmpty) {
      return _buildEmptyStateCard(
        AppLocale.tr(
          context,
          LocaleKeys.noSavedAnswersYet,
          'No saved answers yet',
        ),
        AppLocale.tr(
          context,
          LocaleKeys.noSavedAnswersDesc,
          'Bookmark reviewed guidance in Explore answers to keep it handy anytime.',
        ),
      );
    }

    return Column(
      children: <Widget>[
        for (final ExpertAnswerItem item in saved)
          _buildAnswerCard(context, item, state, cubit),
      ],
    );
  }

  Widget _buildAnswerCard(
    BuildContext context,
    ExpertAnswerItem item,
    AskExpertState state,
    AskExpertCubit cubit,
  ) {
    final bool isSaved = state.savedAnswerIds.contains(item.answerId);

    return GestureDetector(
      onTap: () => context.push(RoutePaths.askExpertDetail, extra: item),
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(color: const Color(0xFFF0E9E2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: item.topicLabel.appText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: secondaryColor,
                    textAlign: TextAlign.start,
                  ),
                ),
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: isSaved ? primaryColor : greyColor4,
                    size: 20.sp,
                  ),
                  onPressed: () => cubit.toggleSaved(item.answerId),
                ),
              ],
            ),
            6.spaceH,
            item.question.appText(
              fontSize: 17,
              fraunces: true,
              color: darkBlue,
              textAlign: TextAlign.start,
              height: 1.22,
            ),
            6.spaceH,
            item.previewExcerpt.appText(
              fontSize: 13,
              color: greyColor6,
              height: 1.4,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.start,
            ),
            10.spaceH,
            Row(
              children: <Widget>[
                Expanded(
                  child: item.reviewerStatusNote.appText(
                    fontSize: 11,
                    color: greyColor13,
                    textAlign: TextAlign.start,
                  ),
                ),
                AppLocale.tr(context, LocaleKeys.readAction, 'Read').appText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill(ExpertQuestionStatus status) {
    final String label;
    final Color bg;
    final Color fg;
    switch (status) {
      case ExpertQuestionStatus.answerReady:
        label = AppLocale.tr(
          context,
          LocaleKeys.answerReadyStatus,
          'Answer ready',
        );
        bg = lightGreenColor;
        fg = greenColor;
      case ExpertQuestionStatus.blockedUrgent:
        label = AppLocale.tr(
          context,
          LocaleKeys.urgentRedirectStatus,
          'Urgent redirect',
        );
        bg = const Color(0xFFFFEFE9);
        fg = primaryColor;
      case ExpertQuestionStatus.awaitingReview:
        label = AppLocale.tr(
          context,
          LocaleKeys.awaitingReviewStatus,
          'Awaiting review',
        );
        bg = const Color(0xFFF3F2FF);
        fg = secondaryColor;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: label.appText(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: fg,
      ),
    );
  }

  Widget _buildPrivacyBadge(bool allowAnonymisedLibrary) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF6F1),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child:
          (allowAnonymisedLibrary
                  ? AppLocale.tr(
                      context,
                      LocaleKeys.anonymisedOptInLabel,
                      'Anonymised opt-in',
                    )
                  : AppLocale.tr(
                      context,
                      LocaleKeys.privateStatusLabel,
                      'Private',
                    ))
              .appText(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: greyColor,
              ),
    );
  }

  Widget _buildEmptyStateCard(String title, String body) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          title.appText(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          body.appText(
            fontSize: 13,
            color: greyColor6,
            height: 1.4,
            textAlign: TextAlign.start,
          ),
        ],
      ),
    );
  }
}
