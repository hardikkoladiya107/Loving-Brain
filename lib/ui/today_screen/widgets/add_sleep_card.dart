import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/sleep_forecast/sheets/add_sleep_popup_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Soft lavender Sleep Forecast empty state matching Mockup 3 Screen 3.
class AddSleepCard extends StatelessWidget {
  const AddSleepCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F1FC),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: secondaryColor.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InfoChip(
            chipTitle: AppLocale.tr(
              context,
              LocaleKeys.sleepForecastChip,
              'Sleep Forecast',
            ),
            bgColor: Colors.white,
            color: secondaryColor,
          ),
          12.spaceH,
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppLocale.tr(
                      context,
                      LocaleKeys.sleepForecastLearnTitle,
                      "Let’s learn your child’s sleep",
                    ).appText(
                      fontSize: 22,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                      height: 1.2,
                    ),
                    8.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.sleepForecastLearnSubtitle,
                      'Add a sleep update to start building a forecast.',
                    ).appText(
                      fontSize: 13,
                      color: greyColor6,
                      height: 1.4,
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
              10.spaceW,
              Container(
                width: 96.w,
                height: 96.w,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    fit: BoxFit.contain,
                    image: AssetImage(
                      Assets.v2.images.imgNoriSleepForecaste.path,
                    ),
                  ),
                ),
              ),
            ],
          ),
          16.spaceH,
          AppButton(
            padding: EdgeInsets.zero,
            height: 48.h,
            backgroundColor: secondaryColor,
            borderColor: secondaryColor,
            title: AppLocale.tr(
              context,
              LocaleKeys.addSleepUpdateBtn,
              'Add sleep update',
            ),
            onTap: () => showPhaseBAddSleepSheet(context),
          ),
        ],
      ),
    );
  }
}
