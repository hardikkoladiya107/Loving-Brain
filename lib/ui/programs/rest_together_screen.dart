import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/programs/bloc/rest_together_cubit.dart';
import 'package:loving_brain/ui/programs/bloc/rest_together_state.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Phase C Rest Together screen matching Mockup 14:
/// - Overview state (`What's included`, Week 1-3 accordions, `Schedule to be confirmed`,
///   FAQs, and `Join program` -> one-time Checkout).
/// - Enrolled `My program` state (`Day X of 21`, interactive checklist,
///   `My plan | Sessions | Mentor Q&A` tabs).
class RestTogetherScreen extends StatefulWidget {
  const RestTogetherScreen({super.key});

  @override
  State<RestTogetherScreen> createState() => _RestTogetherScreenState();
}

class _RestTogetherScreenState extends State<RestTogetherScreen> {
  final Set<int> _collapsedFaqIndices = <int>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RestTogetherCubit>().init();
    });
  }

  Future<void> _openCheckout(BuildContext context) async {
    await context.push(
      RoutePaths.subscriptionCheckout,
      extra: CheckoutItemKind.restTogetherProgram,
    );
    if (context.mounted) {
      context.read<RestTogetherCubit>().init();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        PilotFeatureFlags.instance.changes,
        MembershipRepo.instance.changes,
      ]),
      builder: (BuildContext context, Widget? _) {
        return BlocConsumer<RestTogetherCubit, RestTogetherState>(
          listener: (BuildContext context, RestTogetherState state) {},
          builder: (BuildContext context, RestTogetherState state) {
            final RestTogetherCubit cubit = context.read<RestTogetherCubit>();
            final bool isEnrolled = state.membership.restTogetherEnrolled;
            final bool showingEnrolled = isEnrolled && state.showEnrolledView;

            return Scaffold(
              backgroundColor: const Color(0xFFFEF8F4),
              bottomNavigationBar: showingEnrolled
                  ? null
                  : _buildBottomBar(context, state, cubit, isEnrolled),
              body: SafeArea(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 28.h),
                  children: <Widget>[
                    _buildHeaderRow(
                      context,
                      isEnrolled,
                      showingEnrolled,
                      cubit,
                    ),
                    16.spaceH,
                    if (showingEnrolled)
                      _buildEnrolledProgramView(context, state, cubit)
                    else
                      _buildOverviewView(context, state, cubit),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHeaderRow(
    BuildContext context,
    bool isEnrolled,
    bool showingEnrolled,
    RestTogetherCubit cubit,
  ) {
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
        if (isEnrolled)
          Container(
            padding: EdgeInsets.all(4.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22.r),
              border: Border.all(color: const Color(0xFFEBE4DC)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _buildModeToggleChip(
                  label: AppLocale.tr(
                    context,
                    LocaleKeys.myProgramTab,
                    'My program',
                  ),
                  active: showingEnrolled,
                  onTap: () => cubit.setEnrolledView(true),
                ),
                _buildModeToggleChip(
                  label: AppLocale.tr(
                    context,
                    LocaleKeys.overviewTab,
                    'Overview',
                  ),
                  active: !showingEnrolled,
                  onTap: () => cubit.setEnrolledView(false),
                ),
              ],
            ),
          )
        else
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEFE6),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child:
                AppLocale.tr(
                  context,
                  LocaleKeys.twentyOneDayGuidedProgramPill,
                  '21-day guided program',
                ).appText(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                ),
          ),
      ],
    );
  }

  Widget _buildModeToggleChip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: active ? darkBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(18.r),
        ),
        child: label.appText(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: active ? Colors.white : greyColor6,
        ),
      ),
    );
  }

  Widget _buildOverviewView(
    BuildContext context,
    RestTogetherState state,
    RestTogetherCubit cubit,
  ) {
    final MembershipConfig config = state.config;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(18.w),
          decoration: BoxDecoration(
            color: const Color(0xFFFFEFE6),
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: primaryColor.withValues(alpha: 0.22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 60.w,
                    height: 60.w,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18.r),
                      image: DecorationImage(
                        fit: BoxFit.cover,
                        image: AssetImage(
                          Assets.v2.images.imgRestTogetherFamily.path,
                        ),
                      ),
                    ),
                  ),
                  14.spaceW,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        AppLocale.tr(
                          context,
                          LocaleKeys.restTogetherTitle,
                          'Rest Together',
                        ).appText(
                          fontSize: 28,
                          fraunces: true,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                          height: 1.12,
                        ),
                        4.spaceH,
                        AppLocale.tr(
                          context,
                          LocaleKeys.restTogetherHeroSubtitle,
                          '21-day guided sleep program with mentor support',
                        ).appText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: greyColor,
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              14.spaceH,
              Wrap(
                spacing: 8.w,
                runSpacing: 6.h,
                children: <Widget>[
                  _buildBadgePill(
                    AppLocale.tr(
                      context,
                      LocaleKeys.inrPriceOneTime,
                      '₹${config.restTogetherPriceInr} · One-time',
                      namedArgs: <String, String>{
                        'price': config.restTogetherPriceInr.toString(),
                      },
                    ),
                    Colors.white,
                    darkBlue,
                  ),
                  _buildBadgePill(
                    AppLocale.tr(
                      context,
                      LocaleKeys.noSubscriptionRequired,
                      'No subscription required',
                    ),
                    const Color(0xFFF3F2FF),
                    secondaryColor,
                  ),
                ],
              ),
              12.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.mentorSignOffNotice,
                'Mentor profiles · details pending clinical sign-off. Guidance focuses on calm routines and steady parenting rhythm.',
              ).appText(
                fontSize: 12,
                color: greyColor6,
                height: 1.4,
                textAlign: TextAlign.start,
              ),
            ],
          ),
        ),
        20.spaceH,
        AppLocale.tr(
          context,
          LocaleKeys.whatsIncludedHeading,
          "What's included",
        ).appText(
          fontSize: 20,
          fraunces: true,
          color: darkBlue,
          textAlign: TextAlign.start,
        ),
        10.spaceH,
        _buildIncludedGrid(context, config),
        20.spaceH,
        AppLocale.tr(
          context,
          LocaleKeys.weeklyStructureHeading,
          'Weekly structure',
        ).appText(
          fontSize: 20,
          fraunces: true,
          color: darkBlue,
          textAlign: TextAlign.start,
        ),
        10.spaceH,
        for (final ({int week, String title, String focus, List<String> tasks})
            item
            in ProgramsAndExpertContent.restTogetherWeeks) ...<Widget>[
          _buildWeekAccordion(
            context,
            item,
            state.expandedWeek == item.week,
            cubit,
          ),
          10.spaceH,
        ],
        10.spaceH,
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F2FF),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.calendar_today_outlined,
                color: secondaryColor,
                size: 20.sp,
              ),
              12.spaceW,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppLocale.tr(
                      context,
                      LocaleKeys.nextGroupCohortHeading,
                      'Next group cohort',
                    ).appText(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    3.spaceH,
                    AppLocale.localizeCohortStatus(
                      context,
                      config.cohortStatusLabel,
                    ).appText(
                      fontSize: 12.5,
                      color: secondaryColor,
                      fontWeight: FontWeight.w600,
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (PilotFeatureFlags.instance.showSubscriptionUi ||
            PilotFeatureFlags.instance.enablePaidSubscriptions) ...<Widget>[
          12.spaceH,
          Center(
            child: TextButton(
              onPressed: () => context.push(RoutePaths.membership),
              child:
                  AppLocale.tr(
                    context,
                    LocaleKeys.exploreMembershipAction,
                    'Explore membership',
                  ).appText(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: secondaryColor,
                  ),
            ),
          ),
        ],
        20.spaceH,
        AppLocale.tr(
          context,
          LocaleKeys.faqHeading,
          'Frequently asked questions',
        ).appText(
          fontSize: 20,
          fraunces: true,
          color: darkBlue,
          textAlign: TextAlign.start,
        ),
        10.spaceH,
        for (
          int i = 0;
          i < ProgramsAndExpertContent.restTogetherFaqs.length;
          i++
        ) ...<Widget>[
          Builder(
            builder: (BuildContext faqCtx) {
              final ({String question, String answer}) faq =
                  ProgramsAndExpertContent.restTogetherFaqs[i];
              final bool isExpanded = !_collapsedFaqIndices.contains(i);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isExpanded) {
                      _collapsedFaqIndices.add(i);
                    } else {
                      _collapsedFaqIndices.remove(i);
                    }
                  });
                },
                child: Container(
                  width: double.infinity,
                  margin: EdgeInsets.only(bottom: 10.h),
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F3FA),
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          Expanded(
                            child: faq.question.appText(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                            ),
                          ),
                          10.spaceW,
                          Icon(
                            isExpanded
                                ? Icons.remove_rounded
                                : Icons.add_rounded,
                            size: 20.sp,
                            color: darkBlue,
                          ),
                        ],
                      ),
                      if (isExpanded) ...<Widget>[
                        8.spaceH,
                        faq.answer.appText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: greyColor,
                          height: 1.45,
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildIncludedGrid(BuildContext context, MembershipConfig config) {
    return Column(
      children: <Widget>[
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _buildIncludedTile(
                  Icons.wb_sunny_outlined,
                  AppLocale.tr(
                    context,
                    LocaleKeys.dailyFiveMinSteps,
                    'Daily 5-min steps',
                  ),
                  AppLocale.tr(
                    context,
                    LocaleKeys.shortEveningReflections,
                    'Short evening reflections',
                  ),
                ),
              ),
              10.spaceW,
              Expanded(
                child: _buildIncludedTile(
                  Icons.view_week_outlined,
                  AppLocale.tr(
                    context,
                    LocaleKeys.threeWeekRoadmap,
                    '3-week roadmap',
                  ),
                  AppLocale.tr(
                    context,
                    LocaleKeys.calmPacedAdjustments,
                    'Calm paced adjustments',
                  ),
                ),
              ),
            ],
          ),
        ),
        10.spaceH,
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _buildIncludedTile(
                  Icons.groups_outlined,
                  AppLocale.tr(
                    context,
                    LocaleKeys.groupSessionsTitle,
                    'Group sessions',
                  ),
                  AppLocale.localizeCohortStatus(
                    context,
                    config.cohortStatusLabel,
                  ),
                ),
              ),
              10.spaceW,
              Expanded(
                child: _buildIncludedTile(
                  Icons.forum_outlined,
                  AppLocale.tr(context, LocaleKeys.mentorQaTitle, 'Mentor Q&A'),
                  AppLocale.tr(
                    context,
                    LocaleKeys.replyWindowPrefix,
                    'Reply ${AppLocale.localizeReplyWindow(context, config.expectedReplyWindow).toLowerCase()}*',
                    namedArgs: <String, String>{
                      'window': AppLocale.localizeReplyWindow(
                        context,
                        config.expectedReplyWindow,
                      ).toLowerCase(),
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIncludedTile(IconData icon, String title, String subtitle) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: primaryColor, size: 20.sp),
          8.spaceH,
          title.appText(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          3.spaceH,
          subtitle.appText(
            fontSize: 11.5,
            color: greyColor6,
            textAlign: TextAlign.start,
          ),
        ],
      ),
    );
  }

  Widget _buildWeekAccordion(
    BuildContext context,
    ({int week, String title, String focus, List<String> tasks}) item,
    bool expanded,
    RestTogetherCubit cubit,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(20.r),
            onTap: () => cubit.toggleWeek(item.week),
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 34.w,
                    height: 34.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEFE6),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    alignment: Alignment.center,
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.weekNumberShort,
                          'W${item.week}',
                          namedArgs: <String, String>{
                            'week': item.week.toString(),
                          },
                        ).appText(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: primaryColor,
                        ),
                  ),
                  12.spaceW,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        AppLocale.tr(
                          context,
                          LocaleKeys.weekNumberWithTitle,
                          'Week ${item.week}: ${item.title}',
                          namedArgs: <String, String>{
                            'week': item.week.toString(),
                            'title': item.title,
                          },
                        ).appText(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                        2.spaceH,
                        item.focus.appText(
                          fontSize: 12,
                          color: greyColor6,
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: darkBlue,
                    size: 20.sp,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Divider(height: 1),
                  10.spaceH,
                  for (final String task in item.tasks) ...<Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 16.sp,
                          color: primaryColor,
                        ),
                        8.spaceW,
                        Expanded(
                          child: task.appText(
                            fontSize: 12.5,
                            color: greyColor,
                            textAlign: TextAlign.start,
                          ),
                        ),
                      ],
                    ),
                    6.spaceH,
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEnrolledProgramView(
    BuildContext context,
    RestTogetherState state,
    RestTogetherCubit cubit,
  ) {
    final List<int> done = state.membership.restTogetherCompletedDays;
    final int totalSteps = ProgramsAndExpertContent.restTogetherWeeks.fold<int>(
      0,
      (
        int sum,
        ({int week, String title, String focus, List<String> tasks}) w,
      ) => sum + w.tasks.length,
    );
    final DateTime? enrolledAt = state.membership.restTogetherEnrolledAt;
    final int currentDay = enrolledAt != null
        ? (DateTime.now().difference(enrolledAt).inDays + 1).clamp(1, 21)
        : 1;
    final double ratio = totalSteps > 0
        ? (done.length / totalSteps).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(18.w),
          decoration: BoxDecoration(
            color: const Color(0xFFFFEFE6),
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: primaryColor.withValues(alpha: 0.22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppLocale.tr(
                context,
                LocaleKeys.restTogetherTitle,
                'Rest Together',
              ).appText(
                fontSize: 26,
                fraunces: true,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              4.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.dayProgressStepsCompleted,
                'Day $currentDay of 21 · ${done.length} of $totalSteps steps completed',
                namedArgs: <String, String>{
                  'day': currentDay.toString(),
                  'done': done.length.toString(),
                  'total': totalSteps.toString(),
                },
              ).appText(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: primaryColor,
                textAlign: TextAlign.start,
              ),
              12.spaceH,
              ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8.h,
                  backgroundColor: Colors.white,
                  valueColor: const AlwaysStoppedAnimation<Color>(primaryColor),
                ),
              ),
            ],
          ),
        ),
        16.spaceH,
        Row(
          children: <Widget>[
            Expanded(
              child: _buildTabButton(
                label: AppLocale.tr(context, LocaleKeys.myPlanTab, 'My plan'),
                selected: state.enrolledTabIndex == 0,
                onTap: () => cubit.setEnrolledTab(0),
              ),
            ),
            8.spaceW,
            Expanded(
              child: _buildTabButton(
                label: AppLocale.tr(
                  context,
                  LocaleKeys.sessionsTab,
                  'Sessions',
                ),
                selected: state.enrolledTabIndex == 1,
                onTap: () => cubit.setEnrolledTab(1),
              ),
            ),
            8.spaceW,
            Expanded(
              child: _buildTabButton(
                label: AppLocale.tr(
                  context,
                  LocaleKeys.mentorQaTitle,
                  'Mentor Q&A',
                ),
                selected: state.enrolledTabIndex == 2,
                onTap: () => cubit.setEnrolledTab(2),
              ),
            ),
          ],
        ),
        16.spaceH,
        if (state.enrolledTabIndex == 0)
          _buildChecklistTab(context, done, cubit)
        else if (state.enrolledTabIndex == 1)
          _buildSessionsTab(context, state.config)
        else
          _buildMentorQaTab(context, state.config),
      ],
    );
  }

  Widget _buildTabButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          color: selected ? darkBlue : Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: selected ? darkBlue : const Color(0xFFEBE4DC),
          ),
        ),
        alignment: Alignment.center,
        child: label.appText(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : greyColor,
        ),
      ),
    );
  }

  Widget _buildChecklistTab(
    BuildContext context,
    List<int> done,
    RestTogetherCubit cubit,
  ) {
    int stepCounter = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final ({int week, String title, String focus, List<String> tasks})
            weekItem
            in ProgramsAndExpertContent.restTogetherWeeks) ...<Widget>[
          AppLocale.tr(
            context,
            LocaleKeys.weekNumberWithTitle,
            'Week ${weekItem.week}: ${weekItem.title}',
            namedArgs: <String, String>{
              'week': weekItem.week.toString(),
              'title': weekItem.title,
            },
          ).appText(
            fontSize: 16,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          8.spaceH,
          for (final String task in weekItem.tasks) ...<Widget>[
            Builder(
              builder: (BuildContext ctx) {
                stepCounter += 1;
                final int stepNum = stepCounter;
                final bool isChecked = done.contains(stepNum);
                return GestureDetector(
                  onTap: () => cubit.togglePlanStep(stepNum),
                  child: Container(
                    width: double.infinity,
                    margin: EdgeInsets.only(bottom: 8.h),
                    padding: EdgeInsets.all(14.w),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: isChecked
                            ? greenColor.withValues(alpha: 0.4)
                            : const Color(0xFFF0E9E2),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          isChecked
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: isChecked ? greenColor : greyColor4,
                          size: 20.sp,
                        ),
                        10.spaceW,
                        Expanded(
                          child: task.appText(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
          10.spaceH,
        ],
      ],
    );
  }

  Widget _buildSessionsTab(BuildContext context, MembershipConfig config) {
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
          AppLocale.tr(
            context,
            LocaleKeys.groupLiveSessionsHeading,
            'Group live sessions',
          ).appText(
            fontSize: 18,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          8.spaceH,
          AppLocale.localizeCohortStatus(
            context,
            config.cohortStatusLabel,
          ).appText(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: secondaryColor,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.groupSessionsPlaceholderDesc,
            'Upcoming group session times are shared right here before the cohort begins. No dates are fixed yet.',
          ).appText(
            fontSize: 13,
            color: greyColor6,
            height: 1.4,
            textAlign: TextAlign.start,
          ),
        ],
      ),
    );
  }

  Widget _buildMentorQaTab(BuildContext context, MembershipConfig config) {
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
          AppLocale.tr(
            context,
            LocaleKeys.asyncMentorQaHeading,
            'Asynchronous mentor Q&A',
          ).appText(
            fontSize: 18,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          8.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.asyncMentorQaReplyNote,
            'Expected reply: ${AppLocale.localizeReplyWindow(context, config.expectedReplyWindow).toLowerCase()}* · not live chat or 1:1 clinical care.',
            namedArgs: <String, String>{
              'window': AppLocale.localizeReplyWindow(
                context,
                config.expectedReplyWindow,
              ).toLowerCase(),
            },
          ).appText(
            fontSize: 13,
            color: greyColor6,
            height: 1.4,
            textAlign: TextAlign.start,
          ),
          if (PilotFeatureFlags.instance.enableAskAnExpert) ...<Widget>[
            14.spaceH,
            AppButton(
              height: 46.h,
              padding: EdgeInsets.zero,
              title: AppLocale.tr(
                context,
                LocaleKeys.askAQuestionBtn,
                'Ask a question',
              ),
              onTap: () => context.push(RoutePaths.askExpert),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBadgePill(String label, Color bg, Color fg) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: label.appText(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: fg,
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    RestTogetherState state,
    RestTogetherCubit cubit,
    bool isEnrolled,
  ) {
    final DateTime? enrolledAt = state.membership.restTogetherEnrolledAt;
    final int currentDay = enrolledAt != null
        ? (DateTime.now().difference(enrolledAt).inDays + 1).clamp(1, 21)
        : 1;
    final bool canPurchase = PilotFeatureFlags.instance.enablePaidSubscriptions;
    final bool showSubscriptionUi =
        canPurchase || PilotFeatureFlags.instance.showSubscriptionUi;
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 14.h),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFF0E9E2))),
        ),
        child: isEnrolled
            ? AppButton(
                height: 48.h,
                padding: EdgeInsets.zero,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.goToDayOf21Action,
                  'Go to Day $currentDay of 21',
                  namedArgs: <String, String>{'day': currentDay.toString()},
                ),
                onTap: () => cubit.setEnrolledView(true),
              )
            : canPurchase
            ? AppButton(
                height: 48.h,
                padding: EdgeInsets.zero,
                title:
                    '${AppLocale.tr(context, LocaleKeys.joinProgramAction, 'Join program')} · ₹${state.config.restTogetherPriceInr}',
                onTap: () => _openCheckout(context),
              )
            : showSubscriptionUi
            ? AppButton(
                height: 48.h,
                padding: EdgeInsets.zero,
                title:
                    '${AppLocale.tr(context, LocaleKeys.joinProgramAction, 'Join program')} · ₹${state.config.restTogetherPriceInr}',
                onTap: () {
                  showSnackBar(
                    message: AppLocale.tr(
                      context,
                      LocaleKeys.restTogetherEnrollmentComingSoon,
                      'Coming soon · Rest Together enrollment will open shortly.',
                    ),
                    type: SnackBarType.None,
                  );
                },
              )
            : Opacity(
                opacity: 0.65,
                child: AppButton(
                  height: 48.h,
                  padding: EdgeInsets.zero,
                  title: AppLocale.localizeCohortStatus(
                    context,
                    state.config.cohortStatusLabel,
                  ),
                  onTap: () {
                    showSnackBar(
                      message: AppLocale.tr(
                        context,
                        LocaleKeys.restTogetherEnrollmentComingSoon,
                        'Coming soon · Rest Together enrollment will open shortly.',
                      ),
                      type: SnackBarType.None,
                    );
                  },
                ),
              ),
      ),
    );
  }
}
