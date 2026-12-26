import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/family_sharing_consent/family_sharing_consent_screen.dart';
import 'package:loving_brain/ui/invite_caregiver/invite_caregiver_screen.dart';
import 'package:loving_brain/ui/invite_caregiver/sheets/enter_partner_code_dialog.dart';

/// User selection from the "How would you like to invite?" bottom sheet.
enum InviteMethodSelection { code, direct, enterPartnerCode }

/// Checks family-sharing consent, shows the invite method chooser bottom sheet,
/// and navigates to the selected dedicated invite flow.
Future<void> openInviteCaregiverFlow(
  BuildContext context, {
  bool showEnterPartnerCodeLink = true,
}) async {
  final bool hasConsented =
      preferences.getBool(SharedPreference.isFamilyConsentGranted) ?? false;
  if (!hasConsented) {
    final GoRouter? router = GoRouter.maybeOf(context);
    final bool? consented = router != null
        ? await router.push<bool>(
            RoutePaths.familySharingConsent,
            extra: const <String, dynamic>{'returnResultOnContinue': true},
          )
        : await Navigator.of(context).push<bool>(
            MaterialPageRoute<bool>(
              builder: (_) => const FamilySharingConsentScreen(
                returnResultOnContinue: true,
              ),
            ),
          );
    if (consented != true || !context.mounted) {
      return;
    }
  }

  FocusManager.instance.primaryFocus?.unfocus();
  final InviteMethodSelection? choice = await showInviteMethodChooserSheet(
    context,
    showEnterPartnerCodeLink: showEnterPartnerCodeLink,
  );
  if (!context.mounted || choice == null) {
    return;
  }

  final GoRouter? router = GoRouter.maybeOf(context);
  switch (choice) {
    case InviteMethodSelection.code:
      if (router != null) {
        await router.push(RoutePaths.inviteCaregiverCode);
      } else {
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) =>
                const InviteCaregiverScreen(mode: InviteCaregiverMode.code),
          ),
        );
      }
    case InviteMethodSelection.direct:
      if (router != null) {
        await router.push(RoutePaths.inviteCaregiverDirect);
      } else {
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) =>
                const InviteCaregiverScreen(mode: InviteCaregiverMode.direct),
          ),
        );
      }
    case InviteMethodSelection.enterPartnerCode:
      await showEnterPartnerCodeDialog(context);
  }
}

/// Modal bottom sheet letting a parent choose between generating a 6-character
/// share code or sending a direct invitation by email or phone.
Future<InviteMethodSelection?> showInviteMethodChooserSheet(
  BuildContext context, {
  bool showEnterPartnerCodeLink = true,
}) {
  final String? cachedChildName = preferences
      .getChildModel()
      ?.childName
      ?.trim();
  final String? userChildName = preferences.getUserModel()?.childName?.trim();
  final String childName =
      (cachedChildName != null && cachedChildName.isNotEmpty)
      ? cachedChildName
      : ((userChildName != null && userChildName.isNotEmpty)
            ? userChildName
            : AppLocale.tr(context, LocaleKeys.yourChild, 'your child'));

  return showModalBottomSheet<InviteMethodSelection>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (BuildContext sheetContext) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0D8D0),
                      borderRadius: BorderRadius.circular(100.r),
                    ),
                  ),
                ),
                16.spaceH,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child:
                          AppLocale.tr(
                            sheetContext,
                            LocaleKeys.inviteMethodSheetTitle,
                            'How would you like to invite?',
                          ).appText(
                            fontSize: 22,
                            fraunces: true,
                            fontWeight: FontWeight.w700,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                            height: 1.2,
                          ),
                    ),
                    8.spaceW,
                    Material(
                      color: const Color(0xFFFAF6F2),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(sheetContext).pop(),
                        child: Padding(
                          padding: EdgeInsets.all(8.w),
                          child: Icon(
                            Icons.close_rounded,
                            size: 18.sp,
                            color: greyColor6,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                6.spaceH,
                AppLocale.tr(
                  sheetContext,
                  LocaleKeys.inviteMethodSheetSubtitle,
                  "Choose how a partner or caregiver joins $childName's profile. You control what they can see next.",
                  namedArgs: <String, String>{'childName': childName},
                ).appText(
                  fontSize: 13,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                  height: 1.4,
                ),
                18.spaceH,
                _InviteMethodOptionCard(
                  icon: Icons.vpn_key_outlined,
                  accentColor: secondaryColor,
                  iconBgColor: const Color(0xFFEEEBFC),
                  cardBgColor: const Color(0xFFFAF9FE),
                  borderColor: const Color(0xFFE2DCF8),
                  badgeText: AppLocale.tr(
                    sheetContext,
                    LocaleKeys.fastestBadgeLabel,
                    'Fastest',
                  ),
                  title: AppLocale.tr(
                    sheetContext,
                    LocaleKeys.inviteViaCodeOptionTitle,
                    'Share a 6-character code',
                  ),
                  subtitle: AppLocale.tr(
                    sheetContext,
                    LocaleKeys.inviteViaCodeOptionSubtitle,
                    'Get an instant code for WhatsApp or SMS, and choose what they can access.',
                  ),
                  onTap: () => Navigator.of(
                    sheetContext,
                  ).pop(InviteMethodSelection.code),
                ),
                12.spaceH,
                _InviteMethodOptionCard(
                  icon: Icons.mail_outline_rounded,
                  accentColor: primaryColor,
                  iconBgColor: const Color(0xFFFFF0EB),
                  cardBgColor: const Color(0xFFFFFAF7),
                  borderColor: const Color(0xFFF4DFD6),
                  title: AppLocale.tr(
                    sheetContext,
                    LocaleKeys.inviteViaDirectOptionTitle,
                    'Invite by email or phone',
                  ),
                  subtitle: AppLocale.tr(
                    sheetContext,
                    LocaleKeys.inviteViaDirectOptionSubtitle,
                    'Send a personal invitation directly to their email address or mobile number.',
                  ),
                  onTap: () => Navigator.of(
                    sheetContext,
                  ).pop(InviteMethodSelection.direct),
                ),
                if (showEnterPartnerCodeLink) ...<Widget>[
                  16.spaceH,
                  Center(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12.r),
                      onTap: () => Navigator.of(
                        sheetContext,
                      ).pop(InviteMethodSelection.enterPartnerCode),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 6.h,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.link_rounded,
                              size: 16.sp,
                              color: secondaryColor,
                            ),
                            6.spaceW,
                            Flexible(
                              child:
                                  AppLocale.tr(
                                    sheetContext,
                                    LocaleKeys.alreadyHavePartnerCodePrompt,
                                    "Already have a partner's code? Enter code",
                                  ).appText(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: secondaryColor,
                                    textAlign: TextAlign.center,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _InviteMethodOptionCard extends StatelessWidget {
  const _InviteMethodOptionCard({
    required this.icon,
    required this.accentColor,
    required this.iconBgColor,
    required this.cardBgColor,
    required this.borderColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badgeText,
  });

  final IconData icon;
  final Color accentColor;
  final Color iconBgColor;
  final Color cardBgColor;
  final Color borderColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardBgColor,
      borderRadius: BorderRadius.circular(20.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(20.r),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: accentColor, size: 22.sp),
              ),
              12.spaceW,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: title.appText(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                        ),
                        if (badgeText != null &&
                            badgeText!.trim().isNotEmpty) ...<Widget>[
                          8.spaceW,
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: iconBgColor,
                              borderRadius: BorderRadius.circular(100.r),
                            ),
                            child: badgeText!.appText(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: accentColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                    4.spaceH,
                    subtitle.appText(
                      fontSize: 12.5,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                      height: 1.35,
                    ),
                  ],
                ),
              ),
              8.spaceW,
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15.sp,
                color: accentColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
