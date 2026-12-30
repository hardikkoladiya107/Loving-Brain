import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/today_screen/widgets/action_grid.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';

void showAddBehaviourSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: const Color(0xFFF7F7F7),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
    ),
    builder: (BuildContext context) => const AddBehaviourSheet(),
  );
}

class AddBehaviourSheet extends StatelessWidget {
  const AddBehaviourSheet({super.key, this.showCloseButton = false});

  final bool showCloseButton;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showCloseButton)
              const Align(
                alignment: Alignment.centerLeft,
                child: AppBackButton(),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    height: 4.h,
                    width: 48.w,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10.r),
                      color: greyColor7,
                    ),
                  ),
                ],
              ),
            16.spaceH,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppLocale.tr(
                  context,
                  LocaleKeys.whatWouldYouLikeToUpdate,
                  'What would you like to update?',
                ).appText(
                  fontSize: 28,
                  fraunces: true,
                  textAlign: TextAlign.start,
                ),
                8.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.takesAboutTwentySeconds,
                  'Takes about twenty seconds.',
                ).appText(
                  fontSize: 14,
                  color: greyColor6,
                  height: 1.4,
                  textAlign: TextAlign.start,
                ),
              ],
            ),
            16.spaceH,
            const ActionGrid(),
            24.spaceH,
          ],
        ).appPadding(left: 16.w, right: 16.w, top: 12.h, bottom: 16.h),
      ),
    );
  }
}
