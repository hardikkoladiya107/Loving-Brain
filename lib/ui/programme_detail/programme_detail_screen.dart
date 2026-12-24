import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/content/programs_catalog.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/brainy_entry_context.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/base_button.dart';
import 'package:loving_brain/ui/widget/common_info_card.dart';

import 'bloc/programme_detail_cubit.dart';
import 'bloc/programme_detail_state.dart';

/// Screen 44: Program Detail (dynamically resolves Care Pass catalog programs or
/// 6-Week Sleep Journey).
class ProgrammeDetailScreen extends StatefulWidget {
  const ProgrammeDetailScreen({super.key, this.programId = ''});

  final String programId;

  @override
  State<ProgrammeDetailScreen> createState() => _ProgrammeDetailScreenState();
}

class _ProgrammeDetailScreenState extends State<ProgrammeDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      context.read<ProgrammeDetailCubit>().init();
      if (CarePartnerRepo.instance.cachedSnapshot == null) {
        await CarePartnerRepo.instance.loadSnapshot(syncCareSchedule: false);
        if (mounted) {
          setState(() {});
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProgrammeDetailCubit, ProgrammeDetailState>(
      listener: (BuildContext context, ProgrammeDetailState state) {},
      builder: (BuildContext context, ProgrammeDetailState state) {
        final ProgramCatalogItem? catalogItem =
            widget.programId.trim().isNotEmpty
            ? ProgramsCatalog.byId(widget.programId.trim())
            : null;
        final String headlineTitle =
            catalogItem?.title ??
            AppLocale.tr(
              context,
              LocaleKeys.sixWeekSleepJourneyTitle,
              '6-Week Sleep Journey',
            );
        final String subtitleText =
            catalogItem?.subtitle ??
            AppLocale.tr(
              context,
              LocaleKeys.structuredSupportOverWeeksSub,
              'Structured support with a real person, over a few weeks.',
            );
        final bool hasCarePassAccess =
            CarePartnerRepo.instance.cachedSnapshot?.carePass
                .hasFullProgramAccess() ==
            true;

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: Stack(
            children: [
              // Top Left Glow
              Positioned(
                left: -150.w,
                top: -150.h,
                child: Container(
                  width: 400.w,
                  height: 400.h,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFFD4C8).withValues(alpha: 0.8),
                        const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),
              ),
              // Bottom Right Glow
              Positioned(
                right: -150.w,
                bottom: 0,
                child: Container(
                  width: 400.w,
                  height: 400.h,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFFD4C8).withValues(alpha: 0.8),
                        const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.w,
                        vertical: 8.h,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: InkWell(
                          onTap: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(RoutePaths.base);
                            }
                          },
                          child: Container(
                            padding: EdgeInsets.all(8.r),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_back,
                              color: darkBlue,
                              size: 24.sp,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        children: [
                          16.spaceH,
                          headlineTitle.appText(
                            fontSize: 28,
                            color: greyColor9,
                            fraunces: true,
                            textAlign: TextAlign.start,
                          ),
                          8.spaceH,
                          subtitleText.appText(
                            fontSize: 16,
                            color: greyColor9,
                            textAlign: TextAlign.start,
                          ),
                          24.spaceH,
                          if (catalogItem != null) ...<Widget>[
                            CommonInfoCard(
                              chipTitle: AppLocale.tr(
                                context,
                                LocaleKeys.ageFocusHeading,
                                'Age focus',
                              ),
                              title: catalogItem.ageBand,
                              subtitle: AppLocale.tr(
                                context,
                                LocaleKeys.structuredModulesFreePreviewsSub,
                                '${catalogItem.modules.length} structured modules · ${catalogItem.freePreviewCount} free previews',
                                namedArgs: <String, String>{
                                  'total': '${catalogItem.modules.length}',
                                  'free': '${catalogItem.freePreviewCount}',
                                },
                              ),
                            ),
                            16.spaceH,
                            for (final ProgramModuleItem mod
                                in catalogItem.modules) ...<Widget>[
                              CommonInfoCard(
                                chipTitle: mod.durationLabel,
                                title: mod.title,
                                subtitle: mod.summary,
                              ),
                              12.spaceH,
                            ],
                          ] else ...<Widget>[
                            CommonInfoCard(
                              chipTitle: AppLocale.tr(
                                context,
                                LocaleKeys.whoItsForTitle,
                                "Who it's for",
                              ),
                              title: AppLocale.tr(
                                context,
                                LocaleKeys.parentsInconsistentSleepTwoWeeksDesc,
                                "Parents facing two or more weeks of inconsistent sleep",
                              ),
                              subtitle: AppLocale.tr(
                                context,
                                LocaleKeys.thingsOffFewNightsAppEnoughDesc,
                                "If things have only been off for a few nights, the app alone is usually enough.",
                              ),
                            ),
                            16.spaceH,
                            CommonInfoCard(
                              chipTitle: AppLocale.tr(
                                context,
                                LocaleKeys.expectedOutcomeTitle,
                                "Expected outcome",
                              ),
                              title: AppLocale.tr(
                                context,
                                LocaleKeys
                                    .designedPredictableBedtimeSixWeeksDesc,
                                "Designed to support a more predictable bedtime routine over six weeks",
                              ),
                              subtitle: AppLocale.tr(
                                context,
                                LocaleKeys.everyFamilyDifferentNoPromiseDesc,
                                "Every family is different, so we can't promise a specific result.",
                              ),
                            ),
                            16.spaceH,
                            CommonInfoCard(
                              chipTitle: AppLocale.tr(
                                context,
                                LocaleKeys.durationAndSessionsTitle,
                                "Duration & sessions",
                              ),
                              title: AppLocale.tr(
                                context,
                                LocaleKeys.sixWeeksGuidanceUpToThreeVideoDesc,
                                "6 weeks of guidance with up to 3 video sessions",
                              ),
                              subtitle: AppLocale.tr(
                                context,
                                LocaleKeys.weeklyCheckInsDirectMsgSub,
                                "Weekly check-ins and direct messaging included.",
                              ),
                            ),
                            16.spaceH,
                          ],
                          CommonInfoCard(
                            chipTitle: hasCarePassAccess
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.carePassAccessTitle,
                                    "Care Pass Access",
                                  )
                                : AppLocale.tr(
                                    context,
                                    LocaleKeys.programAccessTitle,
                                    "Program Access",
                                  ),
                            title: hasCarePassAccess
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.includedWithActiveCarePassDesc,
                                    "Included with your active Care Pass",
                                  )
                                : AppLocale.tr(
                                    context,
                                    LocaleKeys
                                        .includedWithClinicOrPersonalPassDesc,
                                    "Included with Clinic Care Pass or Personal Pass",
                                  ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys
                                  .exploreFoundationsGrowthAlongsideSleepDesc,
                              "Explore 0-3 Foundations and Growth programs alongside structured sleep support.",
                            ),
                          ),
                          140.spaceH,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildBottomActions(context, headlineTitle, catalogItem),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomActions(
    BuildContext context,
    String headlineTitle,
    ProgramCatalogItem? catalogItem,
  ) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.only(
            top: 12.h,
            bottom: 24.h,
            left: 20.w,
            right: 20.w,
          ),
          decoration: const BoxDecoration(color: Color(0xFFFEF2EA)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppButton(
                title: catalogItem != null
                    ? AppLocale.tr(
                        context,
                        LocaleKeys.openProgramGuidesBtn,
                        "Open program guides",
                      )
                    : AppLocale.tr(
                        context,
                        LocaleKeys.viewAvailableGuidesBtn,
                        "View available guides",
                      ),
                onTap: () {
                  if (catalogItem != null) {
                    context.push(
                      RoutePaths.enrolledJourney,
                      extra: catalogItem.programId,
                    );
                  } else {
                    context.push(
                      RoutePaths.chooseSupportArea,
                      extra: "Sleep guidance",
                    );
                  }
                },
              ),
              16.spaceH,
              BaseButton(
                child:
                    AppLocale.tr(
                      context,
                      LocaleKeys.askBrainyWhetherFitsBtn,
                      "Ask Brainy whether this fits",
                    ).appText(
                      fontSize: 14,
                      color: greyColor,
                      fontWeight: FontWeight.w500,
                      textAlign: TextAlign.center,
                    ),
                onTap: () {
                  context.push(
                    RoutePaths.brainyConversation,
                    extra: BrainyEntryContext.fromProgrammeDetail(
                      programmeName: headlineTitle,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
