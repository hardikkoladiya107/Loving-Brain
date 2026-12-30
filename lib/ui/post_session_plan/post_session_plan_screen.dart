import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/base_button.dart';
import 'package:loving_brain/ui/widget/common_info_card.dart';

import 'bloc/post_session_plan_cubit.dart';
import 'bloc/post_session_plan_state.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';

/// Screen 50: Post-Session Plan.
/// Conforms strictly to AGENTS.md Rules 3, 5, and 6.
class PostSessionPlanScreen extends StatefulWidget {
  const PostSessionPlanScreen({super.key});

  @override
  State<PostSessionPlanScreen> createState() => _PostSessionPlanScreenState();
}

class _PostSessionPlanScreenState extends State<PostSessionPlanScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PostSessionPlanCubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PostSessionPlanCubit, PostSessionPlanState>(
      listener: (BuildContext context, PostSessionPlanState state) {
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
      builder: (BuildContext context, PostSessionPlanState state) {
        if (state.plan == null) {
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
                    LocaleKeys.journeyNoPostSessionPlan.tr().appText(
                      fontSize: 24,
                      color: greyColor9,
                      fraunces: true,
                      textAlign: TextAlign.start,
                    ),
                    24.spaceH,
                    AppButton(
                      title: LocaleKeys.journeyBackToJourney.tr(),
                      onTap: () => AppBackButton.popOrHome(context),
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          );
        }

        final PostSessionPlanModel plan = state.plan!;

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
                          AppLocale.tr(
                            context,
                            LocaleKeys.yourPlanTitle,
                            "Your plan",
                          ).appText(
                            fontSize: 32,
                            color: greyColor9,
                            fraunces: true,
                            textAlign: TextAlign.start,
                          ),
                          24.spaceH,
                          _buildPlanCard(plan),
                          16.spaceH,
                          _buildNegativeGuidanceCard(plan),
                          160.spaceH,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildBottomActions(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlanCard(PostSessionPlanModel plan) {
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
              LocaleKeys.agreedWithGuideLabel,
              "Agreed with ${plan.guideName.toLowerCase()}",
              namedArgs: <String, String>{'name': plan.guideName.toLowerCase()},
            ),
            iconData: Icons.stars,
            color: secondaryColor,
            bgColor: const Color(0xFFF1EEFF),
          ),
          24.spaceH,
          ...plan.tasks.map((PlanTaskItem task) {
            return Padding(
              padding: EdgeInsets.only(bottom: 16.h),
              child: _buildChecklistItem(
                taskId: task.id,
                title: task.title,
                subtitle: task.subtitle,
                isChecked: task.isCompleted,
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildChecklistItem({
    required String taskId,
    required String title,
    required String subtitle,
    required bool isChecked,
  }) {
    return InkWell(
      onTap: () {
        context.read<PostSessionPlanCubit>().toggleTask(taskId);
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24.w,
            height: 24.w,
            decoration: BoxDecoration(
              color: isChecked ? secondaryColor : indigoLight,
              border: Border.all(color: secondaryColor),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check,
              size: 16.sp,
              color: isChecked ? Colors.white : Colors.transparent,
            ),
          ),
          12.spaceW,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title.appText(
                  fontSize: 16,
                  color: greyColor9,
                  fontWeight: FontWeight.w500,
                  textAlign: TextAlign.start,
                  height: 1.3,
                ),
                4.spaceH,
                subtitle.appText(
                  fontSize: 12,
                  color: greyColor,
                  textAlign: TextAlign.start,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNegativeGuidanceCard(PostSessionPlanModel plan) {
    if (plan.negativeGuidanceTitle.trim().isEmpty &&
        plan.negativeGuidanceSubtitle.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    return CommonInfoCard(
      chipTitle: AppLocale.tr(
        context,
        LocaleKeys.inTheMeantimeChip,
        'In the meantime',
      ),
      chipIcon: Icons.cancel,
      chipColor: primaryColor,
      chipBgColor: orangeLightColor,
      title: plan.negativeGuidanceTitle,
      titleFontSize: 20.sp,
      subtitle: plan.negativeGuidanceSubtitle,
    );
  }

  Widget _buildBottomActions(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.only(
            top: 32.h,
            bottom: 32.h,
            left: 20.w,
            right: 20.w,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFFFEF8F4).withValues(alpha: 0.0),
                const Color(0xFFFEF8F4),
                const Color(0xFFFEF8F4),
              ],
              stops: const [0.0, 0.4, 1.0],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppButton(
                title: AppLocale.tr(
                  context,
                  LocaleKeys.journeyBackToJourney,
                  "Back to Journey",
                ),
                onTap: () => AppBackButton.popOrHome(context),
              ),
              16.spaceH,
              BaseButton(
                child:
                    AppLocale.tr(
                      context,
                      LocaleKeys.viewYourRequestBtn,
                      "View your request",
                    ).appText(
                      fontSize: 14,
                      color: greyColor,
                      fontWeight: FontWeight.w500,
                      textAlign: TextAlign.center,
                    ),
                onTap: () {
                  context.push(RoutePaths.parentSuccessGuide);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
