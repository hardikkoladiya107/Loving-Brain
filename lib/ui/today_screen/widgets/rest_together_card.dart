import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_state.dart';
import 'package:loving_brain/ui/today_screen/sheets/view_support_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

/// Feature-flagged dismissible recommendation card for Rest Together.
class RestTogetherCard extends StatelessWidget {
  const RestTogetherCard({super.key});

  @override
  Widget build(BuildContext context) {
    final TodayState state = context.watch<TodayCubit>().state;
    final TodayCubit cubit = context.read<TodayCubit>();
    final int daysCount = state.supportInconsistentDays > 0
        ? state.supportInconsistentDays
        : 4;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF2EC),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: primaryColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 48.w,
                height: 48.w,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  image: DecorationImage(
                    fit: BoxFit.cover,
                    image: AssetImage(
                      Assets.v2.images.imgNoriProgramRecommendation.path,
                    ),
                  ),
                ),
              ),
              12.spaceW,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppLocale.tr(
                      context,
                      LocaleKeys.restTogetherTitle,
                      'Rest Together',
                    ).appText(
                      fontSize: 18,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    3.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.restTogetherDaysMeta,
                      'Based on the last {count} days',
                      namedArgs: <String, String>{'count': '$daysCount'},
                    ).appText(
                      fontSize: 12.5,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
            ],
          ),
          14.spaceH,
          Row(
            children: <Widget>[
              Expanded(
                child: AppButton(
                  height: 44.h,
                  padding: EdgeInsets.zero,
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.exploreProgramBtn,
                    'Explore program',
                  ),
                  onTap: () => showViewSupportSheet(
                    context,
                    daysCount: daysCount,
                  ),
                ),
              ),
              10.spaceW,
              TextButton(
                onPressed: cubit.dismissSupportOffer,
                child: AppLocale.tr(
                  context,
                  LocaleKeys.notNow,
                  'Not now',
                ).appText(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: greyColor6,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
