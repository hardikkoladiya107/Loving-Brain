import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/age_utils.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/ui/today_screen/sheets/child_switcher_sheet.dart';

/// Shared top chrome for Phase B hub and history screens:
/// circular back button + right child switcher pill + Fraunces title + subtitle.
class PhaseBHubHeader extends StatelessWidget {
  const PhaseBHubHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.childName,
    this.onChildChanged,
    this.trailingAction,
    this.useLightForeground = false,
  });

  final String title;
  final String? subtitle;
  final String? childName;
  final VoidCallback? onChildChanged;
  final Widget? trailingAction;
  final bool useLightForeground;

  @override
  Widget build(BuildContext context) {
    final ChildModel? activeChild = preferences.getChildModel();
    final String resolvedName = (childName?.trim().isNotEmpty ?? false)
        ? childName!.trim()
        : (activeChild?.childName?.trim().isNotEmpty ?? false)
        ? activeChild!.childName!.trim()
        : AppLocale.tr(context, LocaleKeys.child, 'Child');
    final String resolvedSubtitle = (subtitle != null)
        ? subtitle!
        : AgeUtils.childAgeSubtitle(activeChild);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24.r),
                onTap: () {
                  if (context.canPop()) {
                    context.pop();
                  }
                },
                child: Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    color: useLightForeground
                        ? Colors.white.withValues(alpha: 0.92)
                        : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFF0E9E2)),
                  ),
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: darkBlue,
                    size: 20.sp,
                  ),
                ),
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () async {
                await showChildSwitcherSheet(context);
                if (context.mounted) {
                  onChildChanged?.call();
                }
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: useLightForeground
                      ? Colors.white.withValues(alpha: 0.92)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(24.r),
                  border: Border.all(color: const Color(0xFFF0E9E2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    CircleAvatar(
                      radius: 12.r,
                      backgroundColor: const Color(0xFFF6C65B),
                      child: Icon(
                        Icons.person,
                        size: 14.sp,
                        color: Colors.white,
                      ),
                    ),
                    8.spaceW,
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: 120.w),
                      child: resolvedName.appText(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: darkBlue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
            if (trailingAction != null) ...<Widget>[8.spaceW, trailingAction!],
          ],
        ),
        16.spaceH,
        title.appText(
          fontSize: 30,
          fraunces: true,
          color: useLightForeground ? Colors.white : darkBlue,
          textAlign: TextAlign.start,
          height: 1.12,
        ),
        if (resolvedSubtitle.trim().isNotEmpty) ...<Widget>[
          4.spaceH,
          resolvedSubtitle.appText(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: useLightForeground
                ? Colors.white.withValues(alpha: 0.85)
                : greyColor6,
            textAlign: TextAlign.start,
          ),
        ],
      ],
    );
  }
}
