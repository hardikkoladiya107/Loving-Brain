import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/content/milestone_content.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/milestone_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/ui/journey/sheets/milestone_observation_sheet.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';

import 'bloc/little_milestones_cubit.dart';
import 'bloc/little_milestones_state.dart';

/// Full Little Milestones screen matching Mockup 11.
/// Displays age-based prompts grounded in child DOB without inferring progress.
class LittleMilestonesScreen extends StatefulWidget {
  const LittleMilestonesScreen({super.key});

  @override
  State<LittleMilestonesScreen> createState() => _LittleMilestonesScreenState();
}

class _LittleMilestonesScreenState extends State<LittleMilestonesScreen> {
  static const List<String> _domains = <String>[
    'All',
    'Movement',
    'Communication',
    'Social & bonding',
    'Daily skills',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LittleMilestonesCubit>().init();
    });
  }

  String _localizedDomain(BuildContext context, String domain) {
    switch (domain) {
      case 'All':
        return AppLocale.tr(context, LocaleKeys.allFilterLabel, 'All');
      case 'Movement':
        return AppLocale.tr(context, LocaleKeys.msDomainMovement, 'Movement');
      case 'Communication':
        return AppLocale.tr(
          context,
          LocaleKeys.msDomainCommunication,
          'Communication',
        );
      case 'Social & bonding':
        return AppLocale.tr(
          context,
          LocaleKeys.msDomainSocialBonding,
          'Social & bonding',
        );
      case 'Daily skills':
        return AppLocale.tr(
          context,
          LocaleKeys.msDomainDailySkills,
          'Daily skills',
        );
      default:
        return domain;
    }
  }

  String _statusLabel(BuildContext context, MilestoneObservationStatus status) {
    switch (status) {
      case MilestoneObservationStatus.noticed:
        return AppLocale.tr(context, LocaleKeys.noticedBadge, 'Noticed');
      case MilestoneObservationStatus.notYet:
        return AppLocale.tr(context, LocaleKeys.notYetOption, 'Not yet');
      case MilestoneObservationStatus.notSure:
        return AppLocale.tr(
          context,
          LocaleKeys.imNotSureOption,
          'I’m not sure',
        );
      case MilestoneObservationStatus.notAnswered:
        return AppLocale.tr(
          context,
          LocaleKeys.notAnsweredBadge,
          'Not answered',
        );
    }
  }

  Color _statusBg(MilestoneObservationStatus status) {
    switch (status) {
      case MilestoneObservationStatus.noticed:
        return const Color(0xFFECE8FA);
      case MilestoneObservationStatus.notYet:
        return const Color(0xFFFFF4DC);
      case MilestoneObservationStatus.notSure:
      case MilestoneObservationStatus.notAnswered:
        return const Color(0xFFF3EFEA);
    }
  }

  Color _statusTextColor(MilestoneObservationStatus status) {
    switch (status) {
      case MilestoneObservationStatus.noticed:
        return secondaryColor;
      case MilestoneObservationStatus.notYet:
        return const Color(0xFF9E6200);
      case MilestoneObservationStatus.notSure:
      case MilestoneObservationStatus.notAnswered:
        return greyColor6;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LittleMilestonesCubit, LittleMilestonesState>(
      listener: (BuildContext context, LittleMilestonesState state) {
        state.saveStatus.whenOrNull(
          data: (_) {
            showSnackBar(
              message: AppLocale.tr(
                context,
                LocaleKeys.observationSavedToast,
                'Observation saved.',
              ),
              type: SnackBarType.SUCCESS,
            );
          },
          error: (Exception error) {
            showSnackBar(
              message: error.toString().replaceAll('Exception: ', ''),
              type: SnackBarType.ERROR,
            );
          },
        );
      },
      builder: (BuildContext context, LittleMilestonesState state) {
        final LittleMilestonesCubit cubit = context
            .read<LittleMilestonesCubit>();
        final List<MilestoneDefinition> items = cubit.filteredPrompts();
        final int noticedCount = state.observations.values
            .where(
              (MilestoneObservationModel o) =>
                  o.status == MilestoneObservationStatus.noticed,
            )
            .length;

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
                      LocaleKeys.littleMilestonesTitle,
                      'Little Milestones',
                    ),
                    subtitle: AppLocale.tr(
                      context,
                      LocaleKeys.littleMilestonesSubtitle,
                      'Discover little moments as your child grows.',
                    ),
                    childName: state.childName,
                    onChildChanged: cubit.init,
                  ),
                  16.spaceH,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF2BC),
                      borderRadius: BorderRadius.circular(22.r),
                      border: Border.all(color: const Color(0xFFF3DE96)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child:
                                  (state.ageSubtitle.isNotEmpty
                                          ? state.ageSubtitle
                                          : AppLocale.tr(
                                              context,
                                              LocaleKeys
                                                  .everyChildUnfoldsGentlyTitle,
                                              'Every child unfolds gently',
                                            ))
                                      .appText(
                                        fontSize: 20,
                                        fraunces: true,
                                        color: darkBlue,
                                        textAlign: TextAlign.start,
                                      ),
                            ),
                            8.spaceW,
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                              child:
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.noticedCountBadge,
                                    '$noticedCount noticed',
                                    namedArgs: <String, String>{
                                      'count': '$noticedCount',
                                    },
                                  ).appText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: secondaryColor,
                                  ),
                            ),
                          ],
                        ),
                        6.spaceH,
                        AppLocale.tr(
                          context,
                          LocaleKeys.milestonesStayNotAnsweredNote,
                          'Milestones stay "Not answered" until you confirm what you’ve observed. We never assume a milestone from age alone.',
                        ).appText(
                          fontSize: 12.5,
                          color: const Color(0xFF6B5924),
                          height: 1.4,
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ),
                  ),
                  16.spaceH,
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _domains.map((String domain) {
                        final bool selected = state.selectedDomain == domain;
                        return Padding(
                          padding: EdgeInsets.only(right: 8.w),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20.r),
                            onTap: () => cubit.selectDomain(domain),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14.w,
                                vertical: 8.h,
                              ),
                              decoration: BoxDecoration(
                                color: selected ? secondaryColor : Colors.white,
                                borderRadius: BorderRadius.circular(20.r),
                                border: Border.all(
                                  color: selected
                                      ? secondaryColor
                                      : const Color(0xFFE6DFD8),
                                ),
                              ),
                              child: _localizedDomain(context, domain).appText(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: selected ? Colors.white : darkBlue,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  16.spaceH,
                  if (items.isEmpty)
                    Container(
                      width: double.infinity,
                      margin: EdgeInsets.only(bottom: 12.h),
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20.r),
                        border: Border.all(color: const Color(0xFFF0E9E2)),
                      ),
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.noPromptsInDomainForAgeEmpty,
                            'No prompts in "${state.selectedDomain}" for this age yet. Try All to view all current milestones.',
                            namedArgs: <String, String>{
                              'domain': _localizedDomain(
                                context,
                                state.selectedDomain,
                              ),
                            },
                          ).appText(
                            fontSize: 13.5,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                    ),
                  ...items.map((MilestoneDefinition item) {
                    final MilestoneObservationModel? obs =
                        state.observations[item.key];
                    final MilestoneObservationStatus obsStatus =
                        obs?.status ?? MilestoneObservationStatus.notAnswered;
                    final bool isNoticed =
                        obsStatus == MilestoneObservationStatus.noticed;
                    final String observerName = obs?.updatedByName.trim() ?? '';
                    return Container(
                      margin: EdgeInsets.only(bottom: 12.h),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20.r),
                        border: Border.all(color: const Color(0xFFF0E9E2)),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20.r),
                        onTap: () async {
                          final MilestoneObservationStatus? picked =
                              await showMilestoneObservationSheet(
                                context,
                                prompt: item,
                                childName: state.childName,
                                ageMonths: state.ageMonths,
                                initialStatus: obsStatus,
                              );
                          if (picked != null && mounted) {
                            await cubit.recordObservation(
                              milestoneKey: item.key,
                              status: picked,
                            );
                          }
                        },
                        child: Padding(
                          padding: EdgeInsets.all(16.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Container(
                                    width: 24.w,
                                    height: 24.w,
                                    decoration: BoxDecoration(
                                      color: isNoticed
                                          ? secondaryColor
                                          : const Color(0xFFF3EFEA),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      isNoticed
                                          ? Icons.check_rounded
                                          : Icons.circle_outlined,
                                      size: 14.sp,
                                      color: isNoticed
                                          ? Colors.white
                                          : greyColor4,
                                    ),
                                  ),
                                  10.spaceW,
                                  Expanded(
                                    child: item.title.appText(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: darkBlue,
                                      textAlign: TextAlign.start,
                                    ),
                                  ),
                                  8.spaceW,
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10.w,
                                      vertical: 4.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _statusBg(obsStatus),
                                      borderRadius: BorderRadius.circular(12.r),
                                    ),
                                    child: _statusLabel(context, obsStatus)
                                        .appText(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: _statusTextColor(obsStatus),
                                        ),
                                  ),
                                ],
                              ),
                              8.spaceH,
                              AppLocale.tr(
                                context,
                                LocaleKeys.domainAgeRangeMonthsSub,
                                '${item.domain} · ${item.ageRangeMonths} months',
                                namedArgs: <String, String>{
                                  'domain': item.domain,
                                  'range': item.ageRangeMonths,
                                },
                              ).appText(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: secondaryColor,
                                textAlign: TextAlign.start,
                              ),
                              4.spaceH,
                              item.whatThisMeans.appText(
                                fontSize: 13,
                                color: greyColor6,
                                height: 1.4,
                                textAlign: TextAlign.start,
                              ),
                              if (obsStatus !=
                                      MilestoneObservationStatus.notAnswered &&
                                  observerName.isNotEmpty) ...<Widget>[
                                6.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.observedByNameLabel,
                                  'Observed by $observerName',
                                  namedArgs: <String, String>{
                                    'name': observerName,
                                  },
                                ).appText(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: greyColor6,
                                  textAlign: TextAlign.start,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  10.spaceH,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(14.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F1FC),
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.everyChildGrowsOwnPaceDisclaimer,
                          'Every child grows at their own pace. If you ever have questions about speech, movement, or everyday skills, talk with your pediatrician.',
                        ).appText(
                          fontSize: 12.5,
                          color: greyColor6,
                          height: 1.4,
                          textAlign: TextAlign.start,
                        ),
                  ),
                  if (state.savedMemories.isNotEmpty) ...<Widget>[
                    16.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.savedMilestoneMemoriesTitle,
                      'Saved memories',
                    ).appText(
                      fontSize: 18,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    10.spaceH,
                    ...state.savedMemories.take(5).map((MilestoneModel memory) {
                      return Container(
                        width: double.infinity,
                        margin: EdgeInsets.only(bottom: 10.h),
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(color: const Color(0xFFF0E9E2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            memory.title.appText(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                            ),
                            if (memory.storyText.trim().isNotEmpty) ...<Widget>[
                              4.spaceH,
                              memory.storyText.trim().appText(
                                fontSize: 13,
                                color: greyColor6,
                                height: 1.4,
                                textAlign: TextAlign.start,
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
