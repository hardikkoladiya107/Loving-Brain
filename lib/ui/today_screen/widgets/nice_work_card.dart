import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_state.dart';

class NiceWorkCard extends StatelessWidget {
  const NiceWorkCard({super.key});

  @override
  Widget build(BuildContext context) {
    final TodayState state = context.watch<TodayCubit>().state;
    if (!state.showNiceWork) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
      ),
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoChip(
            iconData: Icons.stars_rounded,
            chipTitle: AppLocale.tr(
              context,
              LocaleKeys.niceWorkChip,
              'Nice work',
            ),
          ),
          10.spaceH,
          state.niceWorkTitle.appText(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          state.niceWorkSubtitle.appText(
            fontSize: 12,
            color: greyColor6,
            textAlign: TextAlign.start,
          ),
        ],
      ),
    );
  }
}
