import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/base_screen/bloc/base_cubit.dart';
import 'package:loving_brain/ui/programs/bloc/short_program_cubit.dart';
import 'package:loving_brain/ui/programs/bloc/short_program_state.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Phase C Short Program Detail & Player screen matching Mockup 15:
/// - Overview (`Clinical review details · pending`, Plus/Care Pass inclusion,
///   expandable plan, `Preview a lesson`, `Start program`).
/// - Learning player (`Continue lesson`, progress bar, `Lessons | Resources |
///   Action plan` tabs, and readable lesson sheet with completion persistence).
class ShortProgramDetailScreen extends StatefulWidget {
  const ShortProgramDetailScreen({super.key, this.programId = ''});

  final String programId;

  @override
  State<ShortProgramDetailScreen> createState() =>
      _ShortProgramDetailScreenState();
}

class _ShortProgramDetailScreenState extends State<ShortProgramDetailScreen> {
  bool _planExpanded = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ShortProgramCubit>().init(widget.programId);
    });
  }

  void _navigateBackToHub(
    BuildContext context, {
    bool selectProgramsTab = false,
  }) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    if (selectProgramsTab && PilotFeatureFlags.instance.enableProgramsTab) {
      try {
        context.read<BaseCubit>().changeProps(bottomNavigationIndex: 2);
      } catch (_) {
        // Standalone widget tests may mount without a root BaseCubit.
      }
    }
    GoRouter.maybeOf(context)?.go(RoutePaths.base);
  }

  void _openLessonSheet(
    BuildContext context,
    ShortProgramDetailModeData modeData,
    ShortProgramLessonItem lesson,
  ) {
    final bool isDone = modeData.completedIds.contains(lesson.lessonId);
    final bool canRead = lesson.isPreview || modeData.hasFullAccess;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 44.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: greyColor5,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ),
                ),
                16.spaceH,
                lesson.durationLabel.appText(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                  textAlign: TextAlign.start,
                ),
                4.spaceH,
                lesson.title.appText(
                  fontSize: 22,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                12.spaceH,
                if (canRead) ...<Widget>[
                  lesson.summary.appText(
                    fontSize: 14,
                    color: greyColor,
                    height: 1.45,
                    textAlign: TextAlign.start,
                  ),
                  if (lesson.keyTakeaways.isNotEmpty) ...<Widget>[
                    14.spaceH,
                    AppLocale.tr(
                      sheetContext,
                      LocaleKeys.keyTakeawaysHeading,
                      'Key takeaways',
                    ).appText(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    8.spaceH,
                    for (final String point in lesson.keyTakeaways) ...<Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            Icons.circle,
                            size: 6.sp,
                            color: secondaryColor,
                          ).appPadding(top: 6.h),
                          8.spaceW,
                          Expanded(
                            child: point.appText(
                              fontSize: 13,
                              color: greyColor6,
                              height: 1.4,
                              textAlign: TextAlign.start,
                            ),
                          ),
                        ],
                      ),
                      6.spaceH,
                    ],
                  ],
                  16.spaceH,
                  AppButton(
                    height: 48.h,
                    padding: EdgeInsets.zero,
                    title: isDone
                        ? AppLocale.tr(
                            sheetContext,
                            LocaleKeys.completedLabel,
                            'Completed',
                          )
                        : AppLocale.tr(
                            sheetContext,
                            LocaleKeys.markLessonComplete,
                            'Mark lesson complete',
                          ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      if (!isDone) {
                        context.read<ShortProgramCubit>().completeLesson(
                          lesson.lessonId,
                        );
                      }
                    },
                  ),
                ] else ...<Widget>[
                  AppLocale.tr(
                    sheetContext,
                    LocaleKeys.lessonIncludedWithPlusNotice,
                    'This full lesson is included with LovingBrain Plus. Clinic Care Pass covers clinic care and vaccination; short programs are an optional Plus upgrade.',
                  ).appText(
                    fontSize: 14,
                    color: greyColor6,
                    height: 1.4,
                    textAlign: TextAlign.start,
                  ),
                  if (PilotFeatureFlags
                      .instance
                      .enablePaidSubscriptions) ...<Widget>[
                    16.spaceH,
                    AppButton(
                      height: 48.h,
                      padding: EdgeInsets.zero,
                      title: AppLocale.tr(
                        sheetContext,
                        LocaleKeys.exploreMembershipAction,
                        'Explore membership',
                      ),
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await context.push(RoutePaths.membership);
                        if (context.mounted) {
                          context.read<ShortProgramCubit>().init(
                            widget.programId,
                          );
                        }
                      },
                    ),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ShortProgramCubit, ShortProgramState>(
      listener: (BuildContext context, ShortProgramState state) {
        state.lessonStatus.whenOrNull(
          data: (dynamic data) {
            if (data is String && data.isNotEmpty) {
              showSnackBar(message: data, type: SnackBarType.SUCCESS);
            }
          },
        );
      },
      builder: (BuildContext context, ShortProgramState state) {
        if (state.isNotFound) {
          return _buildNotFoundView(context);
        }
        final ShortProgramItem? program = state.program;
        if (program == null) {
          return const Scaffold(
            backgroundColor: Color(0xFFFEF8F4),
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final ShortProgramCubit cubit = context.read<ShortProgramCubit>();
        final ShortProgramDetailModeData modeData = ShortProgramDetailModeData(
          completedIds: state.completedLessonIds,
          hasFullAccess: state.hasFullAccess,
        );

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 28.h),
              children: <Widget>[
                _buildTopRow(context, state, program, cubit),
                16.spaceH,
                if (state.startedLearningView)
                  _buildLearningWorkspace(
                    context,
                    state,
                    program,
                    modeData,
                    cubit,
                  )
                else
                  _buildOverview(context, state, program, modeData, cubit),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNotFoundView(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFEF8F4),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 28.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(24.r),
                  onTap: () => _navigateBackToHub(context),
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
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(24.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24.r),
                  border: Border.all(color: const Color(0xFFF0E9E2)),
                ),
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.menu_book_outlined,
                      size: 36.sp,
                      color: secondaryColor,
                    ),
                    14.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.programNotFoundTitle,
                      'Program not available',
                    ).appText(
                      fontSize: 20,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.center,
                    ),
                    8.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.programNotFoundSubtitle,
                      "We couldn't find that program. Browse all available programs from Journey.",
                    ).appText(
                      fontSize: 13.5,
                      color: greyColor6,
                      height: 1.45,
                      textAlign: TextAlign.center,
                    ),
                    20.spaceH,
                    AppButton(
                      height: 48.h,
                      padding: EdgeInsets.zero,
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.goBackAction,
                        'Go back',
                      ),
                      onTap: () =>
                          _navigateBackToHub(context, selectProgramsTab: true),
                    ),
                  ],
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopRow(
    BuildContext context,
    ShortProgramState state,
    ShortProgramItem program,
    ShortProgramCubit cubit,
  ) {
    return Row(
      children: <Widget>[
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24.r),
            onTap: () => _navigateBackToHub(context),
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
              _buildTogglePill(
                label: AppLocale.tr(
                  context,
                  LocaleKeys.overviewTab,
                  'Overview',
                ),
                active: !state.startedLearningView,
                onTap: () => cubit.enterLearningView(false),
              ),
              _buildTogglePill(
                label: AppLocale.tr(
                  context,
                  LocaleKeys.myLearningTitle,
                  'My learning',
                ),
                active: state.startedLearningView,
                onTap: () => cubit.enterLearningView(true),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTogglePill({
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

  Widget _buildOverview(
    BuildContext context,
    ShortProgramState state,
    ShortProgramItem program,
    ShortProgramDetailModeData modeData,
    ShortProgramCubit cubit,
  ) {
    final Color tint = Color(program.cardTintHex);
    final Color accent = Color(program.accentColorHex);
    final ShortProgramLessonItem previewLesson = program.lessons.firstWhere(
      (ShortProgramLessonItem item) => item.isPreview,
      orElse: () => program.lessons.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(18.w),
          decoration: BoxDecoration(
            color: tint,
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: accent.withValues(alpha: 0.22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              program.categoryLabel.appText(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: accent,
                textAlign: TextAlign.start,
              ),
              6.spaceH,
              program.title.appText(
                fontSize: 28,
                fraunces: true,
                color: darkBlue,
                textAlign: TextAlign.start,
                height: 1.12,
              ),
              8.spaceH,
              program.description.appText(
                fontSize: 13.5,
                color: greyColor,
                height: 1.4,
                textAlign: TextAlign.start,
              ),
              10.spaceH,
              program.lessonCountLabel.appText(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              10.spaceH,
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child:
                    AppLocale.localizeReviewerNote(
                      context,
                      program.reviewerNote,
                    ).appText(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: greyColor6,
                    ),
              ),
            ],
          ),
        ),
        14.spaceH,
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: const Color(0xFFF0E9E2)),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                state.hasFullAccess
                    ? Icons.verified_rounded
                    : Icons.auto_awesome_outlined,
                color: state.hasFullAccess ? greenColor : secondaryColor,
                size: 20.sp,
              ),
              10.spaceW,
              Expanded(
                child:
                    (MembershipRepo.instance.hasPlusContentAccess()
                            ? AppLocale.tr(
                                context,
                                LocaleKeys.includedWithYourPlusMembership,
                                'Included with your LovingBrain Plus membership.',
                              )
                            : !PilotFeatureFlags
                                  .instance
                                  .enablePaidSubscriptions
                            ? AppLocale.tr(
                                context,
                                LocaleKeys.unlockedDuringPreviewNotice,
                                'Unlocked during preview · All guides are open right now.',
                              )
                            : AppLocale.tr(
                                context,
                                LocaleKeys.previewFirstGuidePlusRest,
                                'Preview the first guide free · Full guides are included with LovingBrain Plus.',
                              ))
                        .appText(
                          fontSize: 12.5,
                          color: greyColor,
                          height: 1.35,
                          textAlign: TextAlign.start,
                        ),
              ),
            ],
          ),
        ),
        16.spaceH,
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: const Color(0xFFF0E9E2)),
          ),
          child: Column(
            children: <Widget>[
              InkWell(
                borderRadius: BorderRadius.circular(20.r),
                onTap: () => setState(() => _planExpanded = !_planExpanded),
                child: Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.coursePlanGuidesCount,
                              'Course plan (${program.lessons.length} guides)',
                              namedArgs: <String, String>{
                                'count': program.lessons.length.toString(),
                              },
                            ).appText(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                            ),
                      ),
                      Icon(
                        _planExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: darkBlue,
                      ),
                    ],
                  ),
                ),
              ),
              if (_planExpanded)
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                  child: Column(
                    children: <Widget>[
                      for (final ShortProgramLessonItem lesson
                          in program.lessons) ...<Widget>[
                        Material(
                          color: Colors.transparent,
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              lesson.isPreview || state.hasFullAccess
                                  ? Icons.play_circle_outline_rounded
                                  : Icons.lock_outline_rounded,
                              color: lesson.isPreview || state.hasFullAccess
                                  ? primaryColor
                                  : greyColor4,
                            ),
                            title: lesson.title.appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                            ),
                            subtitle: lesson.durationLabel.appText(
                              fontSize: 11.5,
                              color: greyColor6,
                              textAlign: TextAlign.start,
                            ),
                            onTap: () =>
                                _openLessonSheet(context, modeData, lesson),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        18.spaceH,
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: Size(double.infinity, 48.h),
            backgroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFFE7DFD7)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24.r),
            ),
          ),
          onPressed: () => _openLessonSheet(context, modeData, previewLesson),
          child:
              AppLocale.tr(
                context,
                LocaleKeys.previewALessonButton,
                'Preview a lesson',
              ).appText(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: darkBlue,
              ),
        ),
        10.spaceH,
        AppButton(
          height: 50.h,
          padding: EdgeInsets.zero,
          title: AppLocale.tr(
            context,
            LocaleKeys.startProgramAction,
            'Start program',
          ),
          onTap: () => cubit.enterLearningView(true),
        ),
      ],
    );
  }

  Widget _buildLearningWorkspace(
    BuildContext context,
    ShortProgramState state,
    ShortProgramItem program,
    ShortProgramDetailModeData modeData,
    ShortProgramCubit cubit,
  ) {
    final int doneCount = state.completedLessonIds.length;
    final int total = program.lessons.length;
    final double ratio = total > 0 ? (doneCount / total).clamp(0.0, 1.0) : 0.0;
    final ShortProgramLessonItem nextLesson = program.lessons.firstWhere(
      (ShortProgramLessonItem item) =>
          !state.completedLessonIds.contains(item.lessonId),
      orElse: () => program.lessons.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(18.w),
          decoration: BoxDecoration(
            color: Color(program.cardTintHex),
            borderRadius: BorderRadius.circular(24.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              program.title.appText(
                fontSize: 25,
                fraunces: true,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              4.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.lessonsCompletedFraction,
                '$doneCount of $total lessons completed',
                namedArgs: <String, String>{
                  'done': doneCount.toString(),
                  'total': total.toString(),
                },
              ).appText(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(program.accentColorHex),
                textAlign: TextAlign.start,
              ),
              10.spaceH,
              ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8.h,
                  backgroundColor: Colors.white,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Color(program.accentColorHex),
                  ),
                ),
              ),
              14.spaceH,
              AppButton(
                height: 46.h,
                padding: EdgeInsets.zero,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.continueLessonAction,
                  'Continue lesson',
                ),
                onTap: () => _openLessonSheet(context, modeData, nextLesson),
              ),
            ],
          ),
        ),
        16.spaceH,
        Row(
          children: <Widget>[
            Expanded(
              child: _buildWorkspaceTab(
                label: AppLocale.tr(context, LocaleKeys.lessonsTab, 'Lessons'),
                selected: state.activeTabIndex == 0,
                onTap: () => cubit.setTab(0),
              ),
            ),
            8.spaceW,
            Expanded(
              child: _buildWorkspaceTab(
                label: AppLocale.tr(
                  context,
                  LocaleKeys.resourcesTab,
                  'Resources',
                ),
                selected: state.activeTabIndex == 1,
                onTap: () => cubit.setTab(1),
              ),
            ),
            8.spaceW,
            Expanded(
              child: _buildWorkspaceTab(
                label: AppLocale.tr(
                  context,
                  LocaleKeys.actionPlanTab,
                  'Action plan',
                ),
                selected: state.activeTabIndex == 2,
                onTap: () => cubit.setTab(2),
              ),
            ),
          ],
        ),
        14.spaceH,
        if (state.activeTabIndex == 0)
          _buildLessonsList(
            context,
            program,
            modeData,
            state.completedLessonIds,
          )
        else if (state.activeTabIndex == 1)
          _buildResourcesTab(context, program)
        else
          _buildActionPlanTab(context, program),
      ],
    );
  }

  Widget _buildWorkspaceTab({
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

  Widget _buildLessonsList(
    BuildContext context,
    ShortProgramItem program,
    ShortProgramDetailModeData modeData,
    List<String> completedIds,
  ) {
    return Column(
      children: <Widget>[
        for (final ShortProgramLessonItem lesson
            in program.lessons) ...<Widget>[
          GestureDetector(
            onTap: () => _openLessonSheet(context, modeData, lesson),
            child: Container(
              width: double.infinity,
              margin: EdgeInsets.only(bottom: 10.h),
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(color: const Color(0xFFF0E9E2)),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    completedIds.contains(lesson.lessonId)
                        ? Icons.check_circle_rounded
                        : (lesson.isPreview || modeData.hasFullAccess)
                        ? Icons.play_circle_filled_rounded
                        : Icons.lock_outline_rounded,
                    color: completedIds.contains(lesson.lessonId)
                        ? greenColor
                        : (lesson.isPreview || modeData.hasFullAccess)
                        ? primaryColor
                        : greyColor4,
                    size: 22.sp,
                  ),
                  12.spaceW,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        lesson.title.appText(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                        3.spaceH,
                        lesson.durationLabel.appText(
                          fontSize: 12,
                          color: greyColor6,
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ),
                  ),
                  if (lesson.isPreview && !modeData.hasFullAccess) ...<Widget>[
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F2FF),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: AppLocale.tr(context, LocaleKeys.freeBadge, 'Free')
                          .appText(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: secondaryColor,
                          ),
                    ),
                  ] else if (!lesson.isPreview &&
                      !modeData.hasFullAccess) ...<Widget>[
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF4E5),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: AppLocale.tr(context, LocaleKeys.plusBadge, 'Plus')
                          .appText(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: primaryColor,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildResourcesTab(BuildContext context, ShortProgramItem program) {
    final ShortProgramState state = context.read<ShortProgramCubit>().state;
    final List<ShortProgramLessonItem> accessibleLessons = program.lessons
        .where(
          (ShortProgramLessonItem lesson) =>
              lesson.isPreview || state.hasFullAccess,
        )
        .toList();
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppLocale.tr(
            context,
            LocaleKeys.everydayReferenceChecklistTitle,
            'Everyday reference checklist',
          ).appText(
            fontSize: 16,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          program.description.appText(
            fontSize: 13,
            color: darkBlue,
            fontWeight: FontWeight.w600,
            height: 1.4,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.referenceChecklistDesc,
            'Use these short notes to prepare calm questions before routine pediatrician or family check-ins.',
          ).appText(
            fontSize: 13,
            color: greyColor6,
            height: 1.4,
            textAlign: TextAlign.start,
          ),
          if (accessibleLessons.isNotEmpty) ...<Widget>[
            10.spaceH,
            for (final ShortProgramLessonItem lesson in accessibleLessons)
              Padding(
                padding: EdgeInsets.only(bottom: 6.h),
                child: '• ${lesson.title} (${lesson.durationLabel})'.appText(
                  fontSize: 12.5,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
              ),
          ],
          10.spaceH,
          AppLocale.localizeReviewerNote(context, program.reviewerNote).appText(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: secondaryColor,
            textAlign: TextAlign.start,
          ),
        ],
      ),
    );
  }

  Widget _buildActionPlanTab(BuildContext context, ShortProgramItem program) {
    final ShortProgramState state = context.read<ShortProgramCubit>().state;
    final List<String> takeaways = <String>[
      for (final ShortProgramLessonItem lesson in program.lessons)
        if (lesson.isPreview || state.hasFullAccess) ...lesson.keyTakeaways,
    ];
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppLocale.tr(
            context,
            LocaleKeys.gentleActionPlanTitle,
            'Gentle action plan',
          ).appText(
            fontSize: 16,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          10.spaceH,
          for (final String bullet in takeaways) ...<Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.check_rounded,
                  size: 16.sp,
                  color: greenColor,
                ).appPadding(top: 2.h),
                8.spaceW,
                Expanded(
                  child: bullet.appText(
                    fontSize: 13,
                    color: greyColor,
                    height: 1.4,
                    textAlign: TextAlign.start,
                  ),
                ),
              ],
            ),
            8.spaceH,
          ],
        ],
      ),
    );
  }
}

class ShortProgramDetailModeData {
  const ShortProgramDetailModeData({
    required this.completedIds,
    required this.hasFullAccess,
  });

  final List<String> completedIds;
  final bool hasFullAccess;
}
