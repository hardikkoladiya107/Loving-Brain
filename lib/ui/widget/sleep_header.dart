import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/today_screen/sheets/child_switcher_sheet.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';

class SleepHeader extends StatelessWidget {
  final Widget titleWidget;
  final String chipText;
  final IconData chipIcon;
  final String timeText;
  final String estimateText;
  final String cloudImagePath;
  final bool showBackButton;
  final VoidCallback? onBackTap;
  final VoidCallback? onChildSwitched;
  final VoidCallback? onParentProfileReturned;
  final String? childName;

  const SleepHeader({
    super.key,
    required this.titleWidget,
    required this.chipText,
    this.chipIcon = Icons.info,
    required this.timeText,
    required this.estimateText,
    required this.cloudImagePath,
    this.showBackButton = true,
    this.onBackTap,
    this.onChildSwitched,
    this.onParentProfileReturned,
    this.childName,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                fit: BoxFit.cover,
                image: AssetImage(Assets.v2.images.imgSleepBackground.path),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 12.h,
          right: 12.w,
          child: SizedBox(
            height: 120.h,
            width: 105.w,
            child: Image.asset(cloudImagePath, fit: BoxFit.contain),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showBackButton || onChildSwitched != null)
                Row(
                  children: <Widget>[
                    if (showBackButton)
                      GestureDetector(
                        onTap: () {
                          if (onBackTap != null) {
                            onBackTap!();
                          } else {
                            AppBackButton.popOrHome(context);
                          }
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 40.w,
                          height: 40.w,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.arrow_back,
                            color: darkBlue,
                            size: 22.sp,
                          ),
                        ),
                      ),
                    const Spacer(),
                    if (onChildSwitched != null)
                      GestureDetector(
                        onTap: () async {
                          await showChildSwitcherSheet(context);
                          if (context.mounted) {
                            onChildSwitched!();
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 6.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(24.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              CircleAvatar(
                                radius: 11.r,
                                backgroundColor: const Color(0xFFF6C65B),
                                child: Icon(
                                  Icons.person,
                                  size: 13.sp,
                                  color: Colors.white,
                                ),
                              ),
                              6.spaceW,
                              ConstrainedBox(
                                constraints: BoxConstraints(maxWidth: 120.w),
                                child:
                                    ((childName?.trim().isNotEmpty ?? false)
                                            ? childName!.trim()
                                            : AppLocale.tr(
                                                context,
                                                LocaleKeys.child,
                                                'Child',
                                              ))
                                        .appText(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: darkBlue,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.start,
                                        ),
                              ),
                              4.spaceW,
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 16.sp,
                                color: greyColor6,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              16.spaceH,
              Padding(
                padding: EdgeInsets.only(right: 110.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    titleWidget,
                    16.spaceH,
                    InfoChip(
                      chipTitle: chipText,
                      iconData: chipIcon,
                      color: secondaryColor,
                      bgColor: Colors.white,
                    ),
                    16.spaceH,
                    timeText.appText(
                      fontSize: 24,
                      fontWeight: FontWeight.w400,
                      color: Colors.white,
                      fraunces: true,
                      textAlign: TextAlign.start,
                    ),
                    4.spaceH,
                    estimateText.appText(
                      fontSize: 13,
                      color: greyColor2,
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
            ],
          ).appPadding(left: 16.w, right: 16.w, top: 8.h, bottom: 16.h),
        ),
      ],
    );
  }
}
