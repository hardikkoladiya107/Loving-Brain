import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_state.dart';

/// Rest Together recommendation card displayed on Today for both standard
/// and Clinic Care Pass parents until dismissed or enrolled.
class RestTogetherCard extends StatelessWidget {
  const RestTogetherCard({super.key});

  String _formatInr(int amount) {
    final String formatted = NumberFormat.decimalPattern(
      'en_IN',
    ).format(amount);
    return '₹$formatted';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TodayCubit, TodayState>(
      builder: (BuildContext context, TodayState state) {
        final MembershipConfig config = PilotConfigRepo.instance.activeConfig;
        final String subtitle = AppLocale.tr(
          context,
          LocaleKeys.restTogetherDefaultSubtitle,
          'Bedtime has been inconsistent over the past two weeks.',
        );

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(color: const Color(0xFFF0E9E2)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.045),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21.r),
            child: Stack(
              children: <Widget>[
                Positioned(
                  top: 0,
                  right: 0,
                  width: 186.w,
                  height: 148.h,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Image.asset(
                        Assets.v2.images.imgRestTogetherFamily.path,
                        fit: BoxFit.cover,
                        alignment: const Alignment(0.25, -0.35),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            stops: const <double>[0.0, 0.20, 0.48, 0.78],
                            colors: <Color>[
                              Colors.white,
                              Colors.white.withValues(alpha: 0.86),
                              Colors.white.withValues(alpha: 0.24),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            stops: const <double>[0.0, 0.14, 0.38],
                            colors: <Color>[
                              Colors.white,
                              Colors.white.withValues(alpha: 0.55),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(18.w, 16.h, 16.w, 15.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Padding(
                        padding: EdgeInsets.only(right: 132.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3CF),
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                              child:
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.recommendedForYou,
                                    'Recommended for you',
                                  ).appText(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF7B5800),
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
                              height: 1.12,
                            ),
                            6.spaceH,
                            subtitle.appText(
                              fontSize: 12.5,
                              color: greyColor,
                              fontWeight: FontWeight.w500,
                              textAlign: TextAlign.start,
                              height: 1.32,
                            ),
                          ],
                        ),
                      ),
                      6.spaceH,
                      Padding(
                        padding: EdgeInsets.only(right: 112.w),
                        child:
                            AppLocale.tr(
                              context,
                              LocaleKeys.restTogetherDaysMeta,
                              '21 days · Mentor-led support',
                            ).appText(
                              fontSize: 12,
                              color: greyColor6,
                              fontWeight: FontWeight.w600,
                              textAlign: TextAlign.start,
                            ),
                      ),
                      16.spaceH,
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          _formatInr(config.restTogetherPriceInr).appText(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: darkBlue,
                            letterSpacing: 0,
                          ),
                          10.spaceW,
                          Flexible(
                            child: Material(
                              color: primaryColor,
                              borderRadius: BorderRadius.circular(20.r),
                              elevation: 0,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20.r),
                                onTap: () =>
                                    context.push(RoutePaths.restTogether),
                                child: Container(
                                  constraints: BoxConstraints(minHeight: 34.h),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 18.w,
                                    vertical: 7.h,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child:
                                        AppLocale.tr(
                                          context,
                                          LocaleKeys.exploreProgramAction,
                                          'Explore program',
                                        ).appText(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                          letterSpacing: 0,
                                        ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          10.spaceW,
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12.r),
                              onTap: () => context
                                  .read<TodayCubit>()
                                  .dismissSupportOffer(),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6.w,
                                  vertical: 6.h,
                                ),
                                child:
                                    AppLocale.tr(
                                      context,
                                      LocaleKeys.notNow,
                                      'Not now',
                                    ).appText(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: greyColor6,
                                      letterSpacing: 0,
                                    ),
                              ),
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
      },
    );
  }
}
