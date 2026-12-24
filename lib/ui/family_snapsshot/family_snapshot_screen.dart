import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/onboarding/widgets/app_card.dart';
import 'package:loving_brain/ui/widget/app_button.dart';

import 'bloc/family_snapshot_cubit.dart';
import 'bloc/family_snapshot_state.dart';

class FamilySnapshotScreen extends StatefulWidget {
  const FamilySnapshotScreen({super.key});

  @override
  State<FamilySnapshotScreen> createState() => _FamilySnapshotScreenState();
}

class _FamilySnapshotScreenState extends State<FamilySnapshotScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FamilySnapshotCubit>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FamilySnapshotCubit, FamilySnapshotState>(
      listener: (BuildContext context, FamilySnapshotState state) {},
      builder: (BuildContext context, FamilySnapshotState state) {
        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Image.asset(
                  Assets.v2.images.imgFamilySnapshotBg.path,
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.topCenter,
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        children: [
                          270.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.heresYourFamilySnapshotTitle,
                            'Here’s your\nfamily snapshot',
                          ).appText(
                            textStyle: getTextStyle(
                              fraunces: true,
                              fontSize: 30,
                              height: 1.1,
                            ),
                          ),
                          10.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.basedOnWhatToldUsAboutChildDesc,
                            'Based on what you’ve told us about ${state.childName}.',
                            namedArgs: <String, String>{
                              'childName': state.childName,
                            },
                          ).appText(color: greyColor),
                          16.spaceH,
                          AppCard(
                            chipTitle: AppLocale.tr(
                              context,
                              LocaleKeys.whatWeNoticedHeading,
                              'What we noticed',
                            ),
                            title: state.whatWeNoticed,
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.shapeCalmRoutinesAroundWindowSub,
                              'We’ll shape your calm routines and daytime rhythms around this window.',
                            ),
                          ),
                          16.spaceH,
                          AppCard(
                            chipTitle: AppLocale.tr(
                              context,
                              LocaleKeys.tryThisFirstHeading,
                              'Try this first',
                            ),
                            title: state.tryThisFirst,
                            subtitle: AppLocale.tr(
                              context,
                              LocaleKeys.smallConsistentShiftsDesc,
                              'Small consistent shifts help bedtime and routines feel predictable.',
                            ),
                          ),
                          20.spaceH,
                        ],
                      ),
                    ),
                    Container(
                      color: Colors.transparent,
                      padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 16.h),
                      child: AppButton(
                        onTap: () {
                          preferences.putBool(SharedPreference.isLogin, true);
                          context.go(RoutePaths.base);
                        },
                        title: AppLocale.tr(
                          context,
                          LocaleKeys.goToToday,
                          'Go to Today',
                        ),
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
}
