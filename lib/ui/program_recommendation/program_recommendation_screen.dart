import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/content/programs_catalog.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

class ProgramRecommendationScreen extends StatefulWidget {
  const ProgramRecommendationScreen({super.key});

  @override
  State<ProgramRecommendationScreen> createState() =>
      _ProgramRecommendationScreenState();
}

class _ProgramRecommendationScreenState
    extends State<ProgramRecommendationScreen> {
  String selectedCategory = 'All';

  List<ProgramCatalogItem> get _catalogPrograms => ProgramsCatalog.allPrograms;

  String _categoryForProgram(ProgramCatalogItem prog) {
    if (prog.programId == ProgramsCatalog.growthProgramId) {
      return 'Sleep';
    }
    return prog.ageBand;
  }

  String _imageForProgram(ProgramCatalogItem prog) {
    if (prog.programId == ProgramsCatalog.foundationsProgramId) {
      return Assets.v2.images.imgSleepRestore01.path;
    }
    if (prog.programId == ProgramsCatalog.growthProgramId) {
      return Assets.v2.images.imgSleepRestore02.path;
    }
    return Assets.v2.images.imgSleepRestore03.path;
  }

  String _localizedCategory(BuildContext context, String category) {
    switch (category) {
      case 'All':
        return AppLocale.tr(context, LocaleKeys.allFilterLabel, 'All');
      case 'Sleep':
        return AppLocale.tr(context, LocaleKeys.sleep, 'Sleep');
      case '0-6 months':
        return AppLocale.tr(context, LocaleKeys.pcAge0to6, '0-6 months');
      case '3-36 months':
        return AppLocale.tr(context, LocaleKeys.pcAge3to36, '3-36 months');
      default:
        return category;
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<ProgramCatalogItem> filteredPrograms = _catalogPrograms.where((
      ProgramCatalogItem prog,
    ) {
      if (selectedCategory == 'All') {
        return true;
      }
      if (selectedCategory == 'Sleep') {
        return _categoryForProgram(prog) == 'Sleep';
      }
      return prog.ageBand == selectedCategory;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFEF8F4),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _buildHeader(context),
          12.spaceH,
          _buildCategoryChips(),
          16.spaceH,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Column(
              children: [
                if (filteredPrograms.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 32.h),
                    child: AppLocale.tr(
                      context,
                      LocaleKeys.noProgramsInCategoryEmpty,
                      "No programs available in this category.",
                    ).appText(color: greyColor, fontSize: 14),
                  )
                else
                  ...filteredPrograms.map(
                    (ProgramCatalogItem prog) => Padding(
                      padding: EdgeInsets.only(bottom: 12.h),
                      child: _buildProgramCard(
                        prog.programId,
                        _imageForProgram(prog),
                        prog.title,
                        prog.subtitle,
                        '${prog.ageBand} · ${prog.modules.length}',
                      ),
                    ),
                  ),
                12.spaceH,
                _buildInfoCard(
                  AppLocale.tr(
                    context,
                    LocaleKeys.whyThisIsRecommendedHeading,
                    "Why this is recommended",
                  ),
                  AppLocale.tr(
                    context,
                    LocaleKeys.whyRecommendedSleepProgramDesc,
                    "The changes you've tried haven't settled into a pattern yet. A guided sleep journey may help you build a more consistent routine.",
                  ),
                ),
                16.spaceH,
                _buildInfoCard(
                  AppLocale.tr(
                    context,
                    LocaleKeys.whatsIncludedHeading,
                    "What's included",
                  ),
                  AppLocale.tr(
                    context,
                    LocaleKeys.sixWeekPlanTwoSessionsDesc,
                    "A weekly plan, two sessions with a guide, and check-ins between them over six weeks.",
                  ),
                ),
                32.spaceH,
                AppButton(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.viewAllProgramsLink,
                    "View All programs",
                  ),
                  onTap: () {
                    final PilotFeatureFlags flags = PilotFeatureFlags.instance;
                    if (flags.enableProgramsTab) {
                      context.push(RoutePaths.programs);
                    } else if (flags.enableOneOnOneExperts) {
                      context.push(RoutePaths.mentorshipLanding);
                    } else {
                      context.push(RoutePaths.myExperts);
                    }
                  },
                  backgroundColor: primaryColor,
                  textColor: Colors.white,
                ),
                16.spaceH,
                TextButton(
                  onPressed: () => AppBackButton.popOrHome(context),
                  child: AppLocale.tr(context, LocaleKeys.notNow, "Not now")
                      .appText(
                        fontSize: 16,
                        color: greyColor,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                100.spaceH,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            height: 350,
            width: MediaQuery.of(context).size.width,
            decoration: BoxDecoration(
              image: DecorationImage(
                fit: BoxFit.cover,
                image: AssetImage(Assets.v2.images.imgSleepBackground.path),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 16,
          right: 16,
          child: Container(
            height: 150,
            width: MediaQuery.of(context).size.width / 3,
            decoration: BoxDecoration(
              image: DecorationImage(
                fit: BoxFit.contain,
                image: AssetImage(
                  Assets.v2.images.imgNoriProgramRecommendation.path,
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => AppBackButton.popOrHome(context),
                child: Container(
                  margin: EdgeInsets.only(left: 16.w, top: 16.h),
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.arrow_back, color: darkBlue, size: 24.sp),
                ),
              ),
              32.spaceH,
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppLocale.tr(
                      context,
                      LocaleKeys.wouldSomeGuidedSupportHelpTitle,
                      "Would some guided support help?",
                    ).appText(
                      fontSize: 28,
                      color: Colors.white,
                      fraunces: true,
                      textAlign: TextAlign.start,
                    ),
                    16.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.bedtimeUnsettledTwoWeeksSub,
                      "Bedtime has been unsettled for two weeks now.",
                    ).appText(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.8),
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChips() {
    final List<String> categories = <String>[
      'All',
      '0-6 months',
      '3-36 months',
      'Sleep',
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Row(
        children: categories.map((String cat) {
          final bool isSelected = cat == selectedCategory;
          return GestureDetector(
            onTap: () {
              setState(() {
                selectedCategory = cat;
              });
            },
            child: Container(
              margin: EdgeInsets.only(right: 8.w),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: isSelected ? orangeLightColor : Colors.white,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(
                  color: isSelected ? Colors.transparent : primaryColor,
                ),
              ),
              child: _localizedCategory(context, cat).appText(
                color: primaryColor,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildProgramCard(
    String programId,
    String imagePath,
    String title,
    String subtitle,
    String duration,
  ) {
    return GestureDetector(
      onTap: () {
        context.push(RoutePaths.programmeDetail, extra: programId);
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: EdgeInsets.all(12.w),
        child: Row(
          children: [
            Container(
              width: 80.w,
              height: 80.w,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                image: DecorationImage(
                  fit: BoxFit.cover,
                  image: AssetImage(imagePath),
                ),
              ),
            ),
            12.spaceW,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title.appText(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                    textAlign: TextAlign.start,
                  ),
                  4.spaceH,
                  subtitle.appText(
                    fontSize: 12,
                    color: greyColor,
                    textAlign: TextAlign.start,
                  ),
                  8.spaceH,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: duration.appText(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: primaryColor,
                        ),
                      ),
                      8.spaceW,
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: primaryColor,
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.journeyViewProgram,
                              "View program",
                            ).appText(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, String description) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info, color: primaryColor, size: 16.sp),
              8.spaceW,
              title.appText(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: primaryColor,
                letterSpacing: 1.2,
              ),
            ],
          ),
          12.spaceH,
          description.appText(
            fontSize: 12,
            color: greyColor,
            textAlign: TextAlign.start,
            height: 1.5,
          ),
        ],
      ),
    );
  }
}
