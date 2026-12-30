import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/calm_plan/bloc/calm_plan_cubit.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_state.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

class HeadsUpCard extends StatelessWidget {
  final bool isHealthNote;

  const HeadsUpCard({super.key, this.isHealthNote = false});

  @override
  Widget build(BuildContext context) {
    final TodayState state = context.watch<TodayCubit>().state;

    // Copy comes only from TodayHomeAssembler / engines — never invent fallbacks.
    final String resolvedTitle = isHealthNote
        ? state.healthHeadsUpTitle
        : state.headsUpHeadline;

    final String resolvedSubtitle = isHealthNote
        ? state.healthHeadsUpSubtitle
        : state.headsUpReason;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoChip(
            chipTitle: isHealthNote
                ? AppLocale.tr(
                    context,
                    LocaleKeys.healthNoteChip,
                    'Health note',
                  )
                : AppLocale.tr(
                    context,
                    LocaleKeys.calmHeadsUpChip,
                    'Calm heads-up',
                  ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(16.r),
            onTap: isHealthNote
                ? null
                : () {
                    context.push(RoutePaths.calmHeadsUp);
                  },
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 16.h),
                      resolvedTitle.appText(
                        fontSize: 24,
                        fraunces: true,
                        textAlign: TextAlign.start,
                      ),
                      SizedBox(height: 8.h),
                      resolvedSubtitle.appText(
                        fontSize: 12,
                        color: greyColor6,
                        height: 1.4,
                        textAlign: TextAlign.start,
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 150.w,
                  height: 180.w,
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      fit: BoxFit.cover,
                      image: AssetImage(Assets.v2.images.imgHumi.path),
                    ),
                  ),
                ).appPadding(top: 20),
              ],
            ),
          ),
          if (!isHealthNote) ...[
            16.spaceH,
            AppButton(
              title: AppLocale.tr(
                context,
                LocaleKeys.seeCalmPlanButton,
                'See calm plan',
              ),
              onTap: () {
                context.push(RoutePaths.calmPlan);
              },
            ),
            12.spaceH,
            Builder(
              builder: (BuildContext innerCtx) {
                CalmPlanCubit? calmCubit;
                try {
                  calmCubit = innerCtx.watch<CalmPlanCubit>();
                } catch (_) {
                  calmCubit = null;
                }
                final bool isPlaying = calmCubit?.state.isAudioPlaying ?? false;
                return AppButton(
                  title: isPlaying
                      ? AppLocale.tr(
                          context,
                          LocaleKeys.pauseAudioBtn,
                          'Pause audio',
                        )
                      : AppLocale.tr(
                          context,
                          LocaleKeys.playAudioButton,
                          'Play audio',
                        ),
                  backgroundColor: Colors.white,
                  textColor: greyColor9,
                  onTap: calmCubit == null ? null : calmCubit.toggleAudio,
                );
              },
            ),
          ],
        ],
      ).appPadding(all: 16),
    );
  }
}
