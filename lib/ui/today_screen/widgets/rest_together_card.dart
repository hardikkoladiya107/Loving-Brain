import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_state.dart';
import 'package:loving_brain/ui/today_screen/sheets/view_support_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Rest Together recommendation card displayed on Today for both standard
/// and Clinic Care Pass parents until dismissed or enrolled.
class RestTogetherCard extends StatelessWidget {
  const RestTogetherCard({super.key});

  String _formatInr(int amount) {
    final String formatted = NumberFormat.decimalPattern('en_IN').format(amount);
    return '₹$formatted';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TodayCubit, TodayState>(
      builder: (BuildContext context, TodayState state) {
        final MembershipConfig config = PilotConfigRepo.instance.activeConfig;
        final String subtitle = state.hasMultiDayPatterns && state.showSupportOffer
            ? AppLocale.tr(
                context,
                LocaleKeys.bedtimeInconsistentDesc,
                'Bedtime has been inconsistent over the past two weeks.',
              )
            : AppLocale.tr(
                context,
                LocaleKeys.bedtimeInconsistentDesc,
                'Bedtime has been inconsistent over the past two weeks.',
              );

        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(color: const Color(0xFFF0E9E2)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF4D2),
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                          child: AppLocale.tr(
                            context,
                            LocaleKeys.recommendedForYou,
                            'Recommended for you',
                          ).appText(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF7D5A00),
                            letterSpacing: 0,
                          ),
                        ),
                        8.spaceH,
                        AppLocale.tr(
                          context,
                          LocaleKeys.restTogetherTitle,
                          'Rest Together',
                        ).appText(
                          fraunces: true,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                          letterSpacing: 0,
                          height: 1.15,
                        ),
                        6.spaceH,
                        subtitle.appText(
                          fontSize: 12.5,
                          color: greyColor6,
                          fontWeight: FontWeight.w500,
                          textAlign: TextAlign.start,
                          height: 1.35,
                        ),
                        6.spaceH,
                        '21 days · Mentor-led support'.appText(
                          fontSize: 12,
                          color: darkBlue,
                          fontWeight: FontWeight.w600,
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ),
                  ),
                  12.spaceW,
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16.r),
                    child: Image.asset(
                      Assets.v2.images.imgRestTogetherFamily.path,
                      width: 116.w,
                      height: 102.h,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
              ),
              14.spaceH,
              Row(
                children: <Widget>[
                  _formatInr(config.restTogetherPriceInr).appText(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: darkBlue,
                    letterSpacing: 0,
                  ),
                  14.spaceW,
                  Expanded(
                    child: AppButton(
                      height: 40.h,
                      padding: EdgeInsets.zero,
                      contentPadding: EdgeInsets.symmetric(horizontal: 10.w),
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.exploreProgramAction,
                        'Explore program',
                      ),
                      fontSize: 13.5,
                      borderRadius: 20,
                      onTap: () => showViewSupportSheet(context),
                    ),
                  ),
                  12.spaceW,
                  GestureDetector(
                    onTap: () =>
                        context.read<TodayCubit>().dismissSupportOffer(),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 4.w,
                        vertical: 6.h,
                      ),
                      child: AppLocale.tr(
                        context,
                        LocaleKeys.notNow,
                        'Not now',
                      ).appText(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: greyColor6,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
