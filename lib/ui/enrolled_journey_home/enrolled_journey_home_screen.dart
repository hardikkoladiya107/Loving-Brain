import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

import 'bloc/enrolled_journey_home_cubit.dart';
import 'bloc/enrolled_journey_home_state.dart';

/// Screen 49: Enrolled Sleep Reset Journey and structured catalog modules.
/// Conforms strictly to AGENTS.md Rules 3, 5, and 6.
class EnrolledJourneyHomeScreen extends StatefulWidget {
  const EnrolledJourneyHomeScreen({super.key, this.programId = ''});

  final String programId;

  @override
  State<EnrolledJourneyHomeScreen> createState() =>
      _EnrolledJourneyHomeScreenState();
}

class _EnrolledJourneyHomeScreenState extends State<EnrolledJourneyHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final EnrolledJourneyHomeCubit cubit = context
          .read<EnrolledJourneyHomeCubit>();
      final String requestedId = widget.programId.trim();
      if (requestedId.isNotEmpty) {
        cubit.openCatalogProgram(programId: requestedId);
      } else {
        cubit.init();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<EnrolledJourneyHomeCubit, EnrolledJourneyHomeState>(
      listener: (BuildContext context, EnrolledJourneyHomeState state) {
        final ApiResultStatus status = state.fetchStatus;
        if (status is Loging) {
          EasyLoading.show();
        } else if (status is Data) {
          EasyLoading.dismiss();
        } else if (status is Error) {
          EasyLoading.dismiss();
          showSnackBar(
            message: status.error.toString().replaceAll('Exception: ', ''),
            type: SnackBarType.ERROR,
          );
        }
      },
      builder: (BuildContext context, EnrolledJourneyHomeState state) {
        if (!state.canViewPlans) {
          return Scaffold(
            backgroundColor: const Color(0xFFFEF8F4),
            body: SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    8.spaceH,
                    const AppBackButton(),
                    const Spacer(),
                    AppLocale.tr(
                      context,
                      LocaleKeys.plansRestrictedPrivacy,
                      'Learning plans are restricted by parent privacy settings.',
                    ).appText(
                      fontSize: 16,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          );
        }

        if (state.catalogProgram != null) {
          return _buildCatalogProgramScaffold(
            context,
            state.catalogProgram!,
            state,
          );
        }

        if (!state.isEnrolled || state.program == null) {
          return Scaffold(
            backgroundColor: const Color(0xFFFEF8F4),
            body: SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    8.spaceH,
                    InkWell(
                      onTap: () => AppBackButton.popOrHome(context),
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
                    const Spacer(),
                    LocaleKeys.journeyNotEnrolledTitle.tr().appText(
                      fontSize: 28,
                      color: greyColor9,
                      fraunces: true,
                      textAlign: TextAlign.start,
                    ),
                    12.spaceH,
                    LocaleKeys.journeyNotEnrolledBody.tr().appText(
                      fontSize: 14,
                      color: greyColor,
                      textAlign: TextAlign.start,
                      height: 1.4,
                    ),
                    24.spaceH,
                    AppButton(
                      title: LocaleKeys.journeyViewProgram.tr(),
                      onTap: () {
                        context.pushReplacement(RoutePaths.programmeDetail);
                      },
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          );
        }

        final EnrolledProgramModel program = state.program!;
        final int totalWeeks = program.totalWeeks <= 0 ? 6 : program.totalWeeks;
        final double progress = (program.currentWeek / totalWeeks).clamp(
          0.0,
          1.0,
        );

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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.w,
                        vertical: 8.h,
                      ),
                      child: InkWell(
                        onTap: () => AppBackButton.popOrHome(context),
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
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        children: [
                          16.spaceH,
                          program.localizedTitle.appText(
                            fontSize: 32,
                            color: greyColor9,
                            fraunces: true,
                            textAlign: TextAlign.start,
                          ),
                          24.spaceH,
                          _buildProgressCard(program, progress),
                          if (PilotFeatureFlags
                              .instance
                              .enableOneOnOneExperts) ...<Widget>[
                            16.spaceH,
                            _buildActionRow(
                              iconPath: Assets.v2.icons.icNextSession.path,
                              iconBgColor: orangeLightColor,
                              iconColor: primaryColor,
                              title: AppLocale.tr(
                                context,
                                LocaleKeys.nextSessionTitle,
                                "Next session",
                              ),
                              subtitle: AppLocale.tr(
                                context,
                                LocaleKeys.confirmedWithGuideEmailDesc,
                                "Confirmed with ${program.guideName}. Details sent by email.",
                                namedArgs: <String, String>{
                                  'guideName': program.guideName,
                                },
                              ),
                              onTap: () {
                                context.push(RoutePaths.requestSession);
                              },
                            ),
                          ],
                          16.spaceH,
                          _buildActionRow(
                            iconData: Icons.check_circle_outline,
                            iconBgColor: const Color(0xFFF1EEFF),
                            iconColor: secondaryColor,
                            title: AppLocale.tr(
                              context,
                              LocaleKeys.postSessionPlanTitle,
                              "Post-session plan",
                            ),
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.actionItemsAgreedWithGuide,
                              "Action items agreed with ${program.guideName}",
                              namedArgs: <String, String>{
                                'guideName': program.guideName,
                              },
                            ),
                            onTap: () {
                              context.push(RoutePaths.postSessionPlan);
                            },
                          ),
                          16.spaceH,
                          _buildActionRow(
                            iconData: state.isPlayingAudio
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            iconBgColor: const Color(0xFFFCE4EC),
                            iconColor: const Color(0xFFE91E63),
                            title: program.localizedRecordedModuleTitle,
                            subtitle: state.isPlayingAudio
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.pauseAudioBtn,
                                    'Pause audio',
                                  )
                                : AppLocale.tr(
                                    context,
                                    LocaleKeys.recordedModuleDuration,
                                    "Recorded module · ${program.recordedModuleDuration}",
                                    namedArgs: <String, String>{
                                      'duration':
                                          program.recordedModuleDuration,
                                    },
                                  ),
                            trailing: IconButton(
                              onPressed: () => context
                                  .read<EnrolledJourneyHomeCubit>()
                                  .toggleModuleCompleted(),
                              icon: Icon(
                                program.isModuleCompleted
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                color: program.isModuleCompleted
                                    ? secondaryColor
                                    : greyColor,
                                size: 22.sp,
                              ),
                            ),
                            onTap: () => context
                                .read<EnrolledJourneyHomeCubit>()
                                .toggleAudioPlayback(),
                          ),
                          16.spaceH,
                          _buildQuoteCard(program),
                          140.spaceH,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProgressCard(EnrolledProgramModel program, double progress) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoChip(
            chipTitle: AppLocale.tr(
              context,
              LocaleKeys.oneSmallThingToTryHeading,
              "One small thing to try",
            ),
            iconData: Icons.stars,
            color: primaryColor,
            bgColor: orangeLightColor,
          ),
          16.spaceH,
          program.currentFocus.appText(
            fontSize: 20,
            color: greyColor9,
            fraunces: true,
            textAlign: TextAlign.start,
            height: 1.2,
          ),
          24.spaceH,
          LinearProgressIndicator(
            value: progress,
            backgroundColor: greyColor.withValues(alpha: 0.2),
            valueColor: const AlwaysStoppedAnimation<Color>(secondaryColor),
            minHeight: 6.h,
            borderRadius: BorderRadius.circular(4.r),
          ),
          8.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.weekXOfY,
            "Week ${program.currentWeek} of ${program.totalWeeks}",
            namedArgs: <String, String>{
              'current': '${program.currentWeek}',
              'total': '${program.totalWeeks}',
            },
          ).appText(fontSize: 12, color: greyColor, textAlign: TextAlign.start),
        ],
      ),
    );
  }

  Widget _buildCatalogProgramScaffold(
    BuildContext context,
    ProgramCatalogItem catalog,
    EnrolledJourneyHomeState state,
  ) {
    final Set<String> completedIds =
        state.catalogProgress?.completedModuleIds.toSet() ?? <String>{};
    final int total = catalog.modules.length;
    final double pct = total <= 0
        ? 0.0
        : (completedIds.length / total).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFFFEF8F4),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: const AppBackButton(),
            ),
            16.spaceH,
            InfoChip(
              chipTitle: catalog.ageBand,
              iconData: Icons.menu_book_rounded,
              color: primaryColor,
              bgColor: orangeLightColor,
            ),
            12.spaceH,
            catalog.title.appText(
              fontSize: 28,
              color: greyColor9,
              fraunces: true,
              textAlign: TextAlign.start,
            ),
            8.spaceH,
            catalog.subtitle.appText(
              fontSize: 14,
              color: greyColor6,
              textAlign: TextAlign.start,
              height: 1.4,
            ),
            16.spaceH,
            Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  LinearProgressIndicator(
                    value: pct,
                    backgroundColor: greyColor.withValues(alpha: 0.2),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      secondaryColor,
                    ),
                    minHeight: 6.h,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  8.spaceH,
                  '${completedIds.length} / $total ${LocaleKeys.completedLabel.tr()}'
                      .appText(
                        fontSize: 12,
                        color: greyColor6,
                        textAlign: TextAlign.start,
                      ),
                ],
              ),
            ),
            16.spaceH,
            for (final ProgramModuleItem module in catalog.modules) ...<Widget>[
              _buildCatalogModuleCard(
                context,
                module,
                isCompleted: completedIds.contains(module.moduleId),
                isLocked: !module.isFreePreview && !state.hasFullAccess,
              ),
              12.spaceH,
            ],
            if (!state.hasFullAccess) ...<Widget>[
              8.spaceH,
              AppButton(
                title: AppLocale.tr(
                  context,
                  LocaleKeys.carePassAccessTitle,
                  'Care Pass Access',
                ),
                onTap: () => context.push(RoutePaths.carePassEntry),
              ),
            ],
            32.spaceH,
          ],
        ),
      ),
    );
  }

  Widget _buildCatalogModuleCard(
    BuildContext context,
    ProgramModuleItem module, {
    required bool isCompleted,
    required bool isLocked,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20.r),
      onTap: isLocked
          ? () => context.push(RoutePaths.carePassEntry)
          : () => context
                .read<EnrolledJourneyHomeCubit>()
                .toggleCatalogModuleCompleted(module.moduleId),
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isCompleted
                ? secondaryColor.withValues(alpha: 0.4)
                : const Color(0xFFF0E9E2),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              isLocked
                  ? Icons.lock_outline_rounded
                  : (isCompleted
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked),
              color: isLocked
                  ? greyColor
                  : (isCompleted ? secondaryColor : primaryColor),
              size: 22.sp,
            ),
            12.spaceW,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  module.title.appText(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                  ),
                  4.spaceH,
                  module.durationLabel.appText(
                    fontSize: 12,
                    color: secondaryColor,
                    textAlign: TextAlign.start,
                  ),
                  6.spaceH,
                  module.summary.appText(
                    fontSize: 13,
                    color: greyColor6,
                    height: 1.4,
                    textAlign: TextAlign.start,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionRow({
    IconData? iconData,
    String? iconPath,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: primaryColor.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            Container(
              width: 48.w,
              height: 48.w,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Center(
                child: iconPath != null
                    ? Image.asset(
                        iconPath,
                        width: 30.sp,
                        height: 30.sp,
                        fit: BoxFit.contain,
                      )
                    : Icon(iconData, color: iconColor, size: 30.sp),
              ),
            ),
            16.spaceW,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title.appText(
                    fontSize: 16,
                    color: greyColor9,
                    fontWeight: FontWeight.w500,
                    textAlign: TextAlign.start,
                  ),
                  4.spaceH,
                  subtitle.appText(
                    fontSize: 14,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
                ],
              ),
            ),
            8.spaceW,
            trailing ??
                Icon(Icons.chevron_right, color: greyColor, size: 24.sp),
          ],
        ),
      ),
    );
  }

  Widget _buildQuoteCard(EnrolledProgramModel program) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        color: indigoLight,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          "\"${program.recentQuote}\"".appText(
            fontSize: 18,
            color: greyColor9,
            fraunces: true,
            textAlign: TextAlign.start,
            fontWeight: FontWeight.w600,
          ),
          16.spaceH,
          Row(
            children: [
              Container(
                width: 24.w,
                height: 24.w,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFCC80),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(Icons.person, size: 16.sp, color: Colors.white),
                ),
              ),
              8.spaceW,
              program.quoteAuthorAndTime.appText(
                fontSize: 14,
                color: greyColor,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
