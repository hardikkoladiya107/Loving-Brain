import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_cubit.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_state.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Phase C Expert Answer Detail screen matching Mockup 16 (right):
/// `Understanding the concern`, `What you can try`,
/// `When to seek professional care`, helpful vote toggle, and bookmark toggle.
class ExpertAnswerDetailScreen extends StatefulWidget {
  const ExpertAnswerDetailScreen({super.key, this.answer});

  final ExpertAnswerItem? answer;

  @override
  State<ExpertAnswerDetailScreen> createState() =>
      _ExpertAnswerDetailScreenState();
}

class _ExpertAnswerDetailScreenState extends State<ExpertAnswerDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final AskExpertCubit cubit = context.read<AskExpertCubit>();
      if (cubit.state.allAnswers.isEmpty) {
        cubit.init();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ExpertAnswerItem? item = widget.answer;
    if (item == null) {
      return _buildNotFoundView(context);
    }

    return BlocConsumer<AskExpertCubit, AskExpertState>(
      listener: (BuildContext context, AskExpertState state) {},
      builder: (BuildContext context, AskExpertState state) {
        final AskExpertCubit cubit = context.read<AskExpertCubit>();
        final bool isSaved = state.savedAnswerIds.contains(item.answerId);
        final bool isHelpful = state.helpfulAnswerIds.contains(item.answerId);
        final int count = item.meTooCount + (isHelpful ? 1 : 0);

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 28.h),
              children: <Widget>[
                Row(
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
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22.r),
                        onTap: () => cubit.toggleSaved(item.answerId),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22.r),
                            border: Border.all(color: const Color(0xFFF0E9E2)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                isSaved
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                size: 17.sp,
                                color: isSaved ? primaryColor : darkBlue,
                              ),
                              5.spaceW,
                              (isSaved
                                      ? AppLocale.tr(
                                          context,
                                          LocaleKeys.savedShortLabel,
                                          'Saved',
                                        )
                                      : AppLocale.tr(
                                          context,
                                          LocaleKeys.save,
                                          'Save',
                                        ))
                                  .appText(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: darkBlue,
                                  ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                16.spaceH,
                item.topicLabel.appText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: secondaryColor,
                  textAlign: TextAlign.start,
                ),
                6.spaceH,
                item.question.appText(
                  fontSize: 26,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                  height: 1.18,
                ),
                8.spaceH,
                '${item.reviewerLabel} · ${item.reviewerStatusNote}'.appText(
                  fontSize: 12,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                ),
                18.spaceH,
                _buildDetailCard(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.understandingTheConcern,
                    'Understanding the concern',
                  ),
                  child: item.understanding.appText(
                    fontSize: 14,
                    color: greyColor,
                    height: 1.45,
                    textAlign: TextAlign.start,
                  ),
                ),
                12.spaceH,
                _buildDetailCard(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.whatYouCanTryTitle,
                    'What you can try',
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (final String step in item.whatYouCanTry) ...<Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.check_circle_outline_rounded,
                              color: greenColor,
                              size: 17.sp,
                            ).appPadding(top: 2.h),
                            8.spaceW,
                            Expanded(
                              child: step.appText(
                                fontSize: 14,
                                color: greyColor,
                                height: 1.42,
                                textAlign: TextAlign.start,
                              ),
                            ),
                          ],
                        ),
                        8.spaceH,
                      ],
                    ],
                  ),
                ),
                12.spaceH,
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEFE9),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AppLocale.tr(
                        context,
                        LocaleKeys.whenToSeekProfessionalCare,
                        'When to seek professional care',
                      ).appText(
                        fontSize: 16,
                        fraunces: true,
                        color: darkBlue,
                        textAlign: TextAlign.start,
                      ),
                      6.spaceH,
                      item.whenToSeekCare.appText(
                        fontSize: 13.5,
                        color: greyColor,
                        height: 1.4,
                        textAlign: TextAlign.start,
                      ),
                      10.spaceH,
                      GestureDetector(
                        onTap: () => context.push(RoutePaths.safetyConcern),
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.viewUrgentCareGuidanceArrow,
                              'View urgent care guidance ->',
                            ).appText(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: primaryColor,
                              textAlign: TextAlign.start,
                            ),
                      ),
                    ],
                  ),
                ),
                18.spaceH,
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
                      Expanded(
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.wasThisHelpfulCount,
                              'Was this helpful? · $count helpful',
                              namedArgs: <String, String>{'count': '$count'},
                            ).appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                            ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: isHelpful
                              ? const Color(0xFFF3F2FF)
                              : Colors.white,
                          side: BorderSide(
                            color: isHelpful
                                ? secondaryColor
                                : const Color(0xFFE7DFD7),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18.r),
                          ),
                        ),
                        onPressed: () => cubit.toggleHelpful(item.answerId),
                        icon: Icon(
                          isHelpful
                              ? Icons.thumb_up_rounded
                              : Icons.thumb_up_outlined,
                          size: 16.sp,
                          color: isHelpful ? secondaryColor : darkBlue,
                        ),
                        label:
                            (isHelpful
                                    ? AppLocale.tr(
                                        context,
                                        LocaleKeys.helpfulBtn,
                                        'Helpful',
                                      )
                                    : AppLocale.tr(
                                        context,
                                        LocaleKeys.yes,
                                        'Yes',
                                      ))
                                .appText(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: isHelpful ? secondaryColor : darkBlue,
                                ),
                      ),
                    ],
                  ),
                ),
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
                      Icons.forum_outlined,
                      size: 36.sp,
                      color: secondaryColor,
                    ),
                    14.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.answerNotFoundTitle,
                      'Answer not found',
                    ).appText(
                      fontSize: 20,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.center,
                    ),
                    8.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.answerNotFoundSubtitle,
                      "This expert answer isn't available anymore. Return to Ask an Expert to browse reviewed answers.",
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
                      onTap: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          GoRouter.maybeOf(context)?.go(RoutePaths.askExpert);
                        }
                      },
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

  Widget _buildDetailCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          title.appText(
            fontSize: 17,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          8.spaceH,
          child,
        ],
      ),
    );
  }
}
