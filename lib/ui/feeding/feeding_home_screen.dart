import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/content/feeding_guidance_content.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/feeding/sheets/add_feeding_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';

import 'bloc/feeding_cubit.dart';
import 'bloc/feeding_state.dart';

/// Feeding Home Screen matching Mockup 6 Screen 1.
class FeedingHomeScreen extends StatefulWidget {
  const FeedingHomeScreen({super.key});

  @override
  State<FeedingHomeScreen> createState() => _FeedingHomeScreenState();
}

class _FeedingHomeScreenState extends State<FeedingHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FeedingCubit>().init();
    });
  }

  String _relativeTimeLabel(DateTime timestamp) {
    final Duration diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 2) {
      return AppLocale.tr(context, LocaleKeys.justNowLabel, 'Just now');
    }
    if (diff.inMinutes < 60) {
      return AppLocale.tr(
        context,
        LocaleKeys.minutesAgoShort,
        '${diff.inMinutes}m ago',
        namedArgs: <String, String>{'minutes': '${diff.inMinutes}'},
      );
    }
    final int hours = diff.inHours;
    final int mins = diff.inMinutes % 60;
    if (hours < 24) {
      return mins > 0
          ? AppLocale.tr(
              context,
              LocaleKeys.hoursMinutesAgoShort,
              '${hours}h ${mins}m ago',
              namedArgs: <String, String>{
                'hours': '$hours',
                'minutes': '$mins',
              },
            )
          : AppLocale.tr(
              context,
              LocaleKeys.hoursAgoShort,
              '${hours}h ago',
              namedArgs: <String, String>{'hours': '$hours'},
            );
    }
    return AppLocale.formatDate(timestamp, 'd MMM', context: context);
  }

  Future<void> _openFoodIdeasSheet(BuildContext context, FeedingState state) {
    final List<FeedingIdeaItem> ideas =
        FeedingGuidanceContent.ideasForAgeMonths(state.childAgeMonths);
    return showModalBottomSheet<void>(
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
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.foodIdeasForChild,
                              'Food ideas for ${state.childName}',
                              namedArgs: <String, String>{
                                'childName': state.childName,
                              },
                            ).appText(
                              fontSize: 22,
                              fraunces: true,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                            ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  8.spaceH,
                  ...ideas.map(
                    (FeedingIdeaItem idea) => Container(
                      width: double.infinity,
                      margin: EdgeInsets.only(bottom: 10.h),
                      padding: EdgeInsets.all(14.w),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFAEB),
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(color: const Color(0xFFF3E2AE)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          idea.title.appText(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                          4.spaceH,
                          idea.textureNote.appText(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF9E6200),
                            textAlign: TextAlign.start,
                          ),
                          6.spaceH,
                          idea.tip.appText(
                            fontSize: 13,
                            color: greyColor6,
                            height: 1.35,
                            textAlign: TextAlign.start,
                          ),
                        ],
                      ),
                    ),
                  ),
                  8.spaceH,
                  FeedingGuidanceContent.guidanceDisclaimer.appText(
                    fontSize: 12,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openHelpTopicSheet(
    BuildContext context,
    FeedingHelpTopic topic,
  ) {
    return showModalBottomSheet<void>(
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
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: topic.title.appText(
                          fontSize: 22,
                          fraunces: true,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  8.spaceH,
                  topic.summary.appText(
                    fontSize: 14,
                    color: greyColor6,
                    height: 1.4,
                    textAlign: TextAlign.start,
                  ),
                  14.spaceH,
                  ...topic.steps.map(
                    (String step) => Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            Icons.check_circle_rounded,
                            color: greenColor,
                            size: 18.sp,
                          ),
                          10.spaceW,
                          Expanded(
                            child: step.appText(
                              fontSize: 13.5,
                              color: darkBlue,
                              height: 1.35,
                              textAlign: TextAlign.start,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  10.spaceH,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF2EC),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: topic.whenToCheckDoctor.appText(
                      fontSize: 12.5,
                      color: const Color(0xFFB54224),
                      height: 1.35,
                      textAlign: TextAlign.start,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FeedingCubit, FeedingState>(
      listener: (BuildContext context, FeedingState state) {},
      builder: (BuildContext context, FeedingState state) {
        final FeedingCubit cubit = context.read<FeedingCubit>();
        final FeedingLogModel? latest = cubit.latestFeed;
        final FeedingLogModel? lastBottle = cubit.lastBottleFeed;

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 32.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  PhaseBHubHeader(
                    title: AppLocale.tr(
                      context,
                      LocaleKeys.feedingTitle,
                      'Feeding',
                    ),
                    childName: state.childName,
                    onChildChanged: cubit.init,
                  ),
                  18.spaceH,
                  _buildHeroCard(context, state),
                  16.spaceH,
                  _buildLastFeedingCard(context, latest, lastBottle),
                  24.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.needHelpFeedingTitle,
                    'Need help with feeding?',
                  ).appText(
                    fontSize: 20,
                    fraunces: true,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                  ),
                  12.spaceH,
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22.r),
                      border: Border.all(color: const Color(0xFFF0E9E2)),
                    ),
                    child: Column(
                      children: <Widget>[
                        for (
                          int i = 0;
                          i < FeedingGuidanceContent.helpTopics.length;
                          i++
                        ) ...<Widget>[
                          _HelpTopicRow(
                            icon: i == 0
                                ? Icons.help_outline_rounded
                                : i == 1
                                ? Icons.favorite_border_rounded
                                : Icons.restaurant_menu_rounded,
                            topic: FeedingGuidanceContent.helpTopics[i],
                            onTap: () => _openHelpTopicSheet(
                              context,
                              FeedingGuidanceContent.helpTopics[i],
                            ),
                          ),
                          if (i < FeedingGuidanceContent.helpTopics.length - 1)
                            const Divider(height: 1, color: Color(0xFFF2ECE6)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroCard(BuildContext context, FeedingState state) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF2BC),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: const Color(0xFFF3DE96)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppLocale.tr(
                  context,
                  LocaleKeys.feedingHeroTitle,
                  'What can I feed my baby today?',
                ).appText(
                  fontSize: 20,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                  height: 1.2,
                ),
                8.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.simpleFoodIdeasForAge,
                  'Simple food ideas for ${state.childName}’s age.',
                  namedArgs: <String, String>{'childName': state.childName},
                ).appText(
                  fontSize: 13,
                  color: const Color(0xFF6B5924),
                  textAlign: TextAlign.start,
                  height: 1.35,
                ),
                14.spaceH,
                AppButton(
                  padding: EdgeInsets.zero,
                  height: 40.h,
                  backgroundColor: const Color(0xFF4F467A),
                  borderColor: const Color(0xFF4F467A),
                  widget: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14.w),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child:
                          '${AppLocale.tr(context, LocaleKeys.exploreFoodIdeasBtn, 'Explore food ideas')}  ›'
                              .appText(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                    ),
                  ),
                  onTap: () => _openFoodIdeasSheet(context, state),
                ),
              ],
            ),
          ),
          10.spaceW,
          Container(
            width: 88.w,
            height: 108.h,
            decoration: BoxDecoration(
              image: DecorationImage(
                fit: BoxFit.contain,
                image: AssetImage(Assets.v2.images.imgSprout.path),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLastFeedingCard(
    BuildContext context,
    FeedingLogModel? latest,
    FeedingLogModel? lastBottle,
  ) {
    final bool canViewFeeding = context.read<FeedingCubit>().canViewFeeding;
    final String summaryLine;
    if (!canViewFeeding) {
      summaryLine = AppLocale.tr(
        context,
        LocaleKeys.feedingNotesRestrictedPrivacy,
        'Feeding records are restricted by parent privacy settings.',
      );
    } else if (latest != null) {
      final String timeStr = AppLocale.formatDate(
        latest.timestamp,
        'h:mm a',
        context: context,
      );
      summaryLine = '$timeStr · ${latest.displayTitle}';
    } else {
      summaryLine = AppLocale.tr(
        context,
        LocaleKeys.noFeedsRecordedYet,
        'No feeds recorded yet',
      );
    }

    final String detailText = !canViewFeeding
        ? ''
        : latest != null
        ? <String>[
            if (latest.formatDetailSummary().isNotEmpty)
              latest.formatDetailSummary(),
            if (latest.caregiverName.isNotEmpty)
              AppLocale.tr(
                context,
                LocaleKeys.addedByCaregiver,
                'Added by ${latest.caregiverName}',
                namedArgs: <String, String>{'name': latest.caregiverName},
              ),
          ].join(' · ')
        : AppLocale.tr(
            context,
            LocaleKeys.addFeedUpdatesHint,
            'Add breastfeed, bottle, or solid food updates anytime.',
          );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 42.w,
                height: 42.w,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4DC),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Icon(
                  latest?.type == FeedingType.breastfeed
                      ? Icons.favorite_border_rounded
                      : latest?.type == FeedingType.food
                      ? Icons.restaurant_rounded
                      : Icons.local_drink_outlined,
                  color: const Color(0xFFB87000),
                  size: 20.sp,
                ),
              ),
              12.spaceW,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    (latest != null
                            ? '${AppLocale.tr(context, LocaleKeys.lastFeedingLabel, 'Last feeding')} · ${_relativeTimeLabel(latest.timestamp)}'
                            : AppLocale.tr(
                                context,
                                LocaleKeys.lastFeedingLabel,
                                'Last feeding',
                              ))
                        .appText(
                          fontSize: 12.5,
                          color: greyColor6,
                          textAlign: TextAlign.start,
                        ),
                    3.spaceH,
                    summaryLine.appText(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => context.push(RoutePaths.feedingHistory),
                child: AppLocale.tr(context, LocaleKeys.history, 'History')
                    .appText(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: secondaryColor,
                    ),
              ),
            ],
          ),
          10.spaceH,
          if (detailText.isNotEmpty) ...<Widget>[
            detailText.appText(
              fontSize: 13,
              color: greyColor6,
              textAlign: TextAlign.start,
            ),
            14.spaceH,
          ],
          if (canViewFeeding)
            Row(
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: AppButton(
                    padding: EdgeInsets.zero,
                    height: 46.h,
                    backgroundColor: const Color(0xFF4F467A),
                    borderColor: const Color(0xFF4F467A),
                    title: AppLocale.tr(
                      context,
                      LocaleKeys.addFeedingBtn,
                      '+ Add feeding',
                    ),
                    onTap: () => showAddFeedingSheet(context),
                  ),
                ),
                if (lastBottle != null) ...<Widget>[
                  10.spaceW,
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      padding: EdgeInsets.zero,
                      height: 46.h,
                      backgroundColor: const Color(0xFFF3F1FC),
                      borderColor: const Color(0xFFE0DAF8),
                      textColor: secondaryColor,
                      widget: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.repeat_rounded,
                              size: 16.sp,
                              color: secondaryColor,
                            ),
                            6.spaceW,
                            AppLocale.tr(
                              context,
                              LocaleKeys.repeatBtn,
                              'Repeat',
                            ).appText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: secondaryColor,
                            ),
                          ],
                        ),
                      ),
                      onTap: () => showAddFeedingSheet(
                        context,
                        repeatFromBottle: lastBottle,
                        initialType: FeedingType.bottle,
                      ),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _HelpTopicRow extends StatelessWidget {
  const _HelpTopicRow({
    required this.icon,
    required this.topic,
    required this.onTap,
  });

  final IconData icon;
  final FeedingHelpTopic topic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        child: Row(
          children: <Widget>[
            Container(
              width: 34.w,
              height: 34.w,
              decoration: const BoxDecoration(
                color: Color(0xFFF3F1FC),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18.sp, color: secondaryColor),
            ),
            12.spaceW,
            Expanded(
              child: topic.title.appText(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20.sp, color: greyColor6),
          ],
        ),
      ),
    );
  }
}
