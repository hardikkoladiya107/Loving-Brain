import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_state.dart';

class NoticedRow extends StatelessWidget {
  const NoticedRow({super.key});

  @override
  Widget build(BuildContext context) {
    final TodayState state = context.watch<TodayCubit>().state;
    final bool showHeadsUp = state.showBehaviourHeadsUp;
    final bool showNoticed = state.showNoticed;

    if (!showHeadsUp && !showNoticed) {
      return const SizedBox.shrink();
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12.w,
        children: [
          if (showHeadsUp)
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: Ink(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20.r),
                    onTap: () {
                      context.push(RoutePaths.calmHeadsUp);
                    },
                    child: Padding(
                      padding: EdgeInsets.all(16.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 140.h,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              image: DecorationImage(
                                fit: BoxFit.contain,
                                image: AssetImage(
                                  Assets.v2.images.imgHeadsUp.path,
                                ),
                              ),
                            ),
                          ),
                          14.spaceH,
                          InfoChip(
                            chipTitle: AppLocale.tr(
                              context,
                              LocaleKeys.headsUpChip,
                              'Heads-up',
                            ),
                          ),
                          12.spaceH,
                          state.headsUpHeadline.appText(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.start,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (showNoticed)
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: Ink(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20.r),
                    onTap: () {
                      if (state.noticedDestination ==
                          TodayNoticedDestination.behaviourPattern) {
                        context.push(RoutePaths.behaviourPattern);
                      } else {
                        context.push(RoutePaths.sleepPattern);
                      }
                    },
                    child: Padding(
                      padding: EdgeInsets.all(16.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InfoChip(
                            chipTitle: AppLocale.tr(
                              context,
                              LocaleKeys.noticedBadge,
                              'Noticed',
                            ),
                          ),
                          10.spaceH,
                          state.noticedTitle.appText(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.start,
                          ),
                          12.spaceH,
                          Expanded(
                            child: Container(
                              constraints: BoxConstraints(minHeight: 120.h),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                image: DecorationImage(
                                  fit: BoxFit.contain,
                                  image: AssetImage(
                                    Assets.v2.images.imgNoticed.path,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
