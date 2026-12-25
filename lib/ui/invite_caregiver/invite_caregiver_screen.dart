import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/invite_caregiver/sheets/enter_partner_code_dialog.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:share_plus/share_plus.dart';

import 'bloc/invite_caregiver_cubit.dart';
import 'bloc/invite_caregiver_state.dart';

/// Invite Partner / Caregiver screen combining instant 6-character partner code
/// sharing (`947DFF` style) with customizable role and category privacy controls.
class InviteCaregiverScreen extends StatefulWidget {
  const InviteCaregiverScreen({super.key});

  @override
  State<InviteCaregiverScreen> createState() => _InviteCaregiverScreenState();
}

class _InviteCaregiverScreenState extends State<InviteCaregiverScreen> {
  late TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<InviteCaregiverCubit>().init();
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  String _formatSpacedCode(String raw) {
    final String clean = raw.trim().toUpperCase();
    if (clean.isEmpty) {
      return '------';
    }
    return clean.split('').join(' ');
  }

  Future<void> _copyPartnerCode(String code) async {
    final String clean = code.trim();
    if (clean.isEmpty) {
      return;
    }
    await Clipboard.setData(ClipboardData(text: clean));
    if (mounted) {
      showSnackBar(
        message: AppLocale.tr(
          context,
          LocaleKeys.partnerCodeCopiedMsg,
          'Partner code $clean copied',
          namedArgs: <String, String>{'code': clean},
        ),
        type: SnackBarType.SUCCESS,
      );
    }
  }

  Future<void> _sharePartnerCode(
    InviteCaregiverCubit cubit,
    InviteCaregiverState state,
  ) async {
    final String shareSubject = AppLocale.tr(
      context,
      LocaleKeys.joinMeOnLovingBrainSubject,
      'Join me on LovingBrain',
    );
    String code = state.partnerInviteCode.trim();
    if (code.isEmpty) {
      code = (await cubit.loadOrCreatePartnerCode()).trim();
    }
    if (!mounted) return;
    if (code.isEmpty) {
      final String err = cubit.state.codeError.trim().isNotEmpty
          ? cubit.state.codeError.trim()
          : AppLocale.tr(
              context,
              LocaleKeys.unableGeneratePartnerCode,
              'Unable to generate a partner code right now. Please try again or use email below.',
            );
      showSnackBar(message: err, type: SnackBarType.ERROR);
      return;
    }
    await SharePlus.instance.share(
      ShareParams(text: cubit.buildShareMessage(), subject: shareSubject),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<InviteCaregiverCubit, InviteCaregiverState>(
      listener: (BuildContext context, InviteCaregiverState state) {
        state.sendStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (_) {
            EasyLoading.dismiss();
            showSnackBar(
              message: AppLocale.tr(
                context,
                LocaleKeys.invitationSentPlainSuccess,
                'Invitation sent successfully',
              ),
              type: SnackBarType.SUCCESS,
            );
            context.pushReplacement(
              RoutePaths.invitePending,
              extra: <String, dynamic>{
                'invitationId': state.createdInvitationId,
                'recipientEmail': state.email.trim(),
                'role': state.selectedRole,
                'childName': state.childName,
              },
            );
          },
          error: (Exception error) {
            EasyLoading.dismiss();
            showSnackBar(
              message: error.toString().replaceAll('Exception: ', ''),
              type: SnackBarType.ERROR,
            );
          },
        );
      },
      builder: (BuildContext context, InviteCaregiverState state) {
        final InviteCaregiverCubit cubit = context.read<InviteCaregiverCubit>();
        final List<({String key, String label, bool checked})> perms =
            <({String key, String label, bool checked})>[
              (
                key: 'sleep',
                label: AppLocale.tr(
                  context,
                  LocaleKeys.permSleepUpdates,
                  'Sleep updates',
                ),
                checked: state.allowSleep,
              ),
              (
                key: 'feeding',
                label: AppLocale.tr(
                  context,
                  LocaleKeys.permFeedingUpdates,
                  'Feeding updates',
                ),
                checked: state.allowFeeding,
              ),
              (
                key: 'behaviour',
                label: AppLocale.tr(
                  context,
                  LocaleKeys.permBehaviourUpdates,
                  'Behaviour updates',
                ),
                checked: state.allowBehaviour,
              ),
              (
                key: 'health',
                label: AppLocale.tr(
                  context,
                  LocaleKeys.permHealthUpdates,
                  'Health updates',
                ),
                checked: state.allowHealth,
              ),
              (
                key: 'vaccination',
                label: AppLocale.tr(
                  context,
                  LocaleKeys.permVaccinationRecords,
                  'Vaccination records',
                ),
                checked: state.allowVaccination,
              ),
              (
                key: 'plans',
                label: AppLocale.tr(
                  context,
                  LocaleKeys.permUpcomingVisitReminders,
                  'Upcoming visit reminders',
                ),
                checked: state.allowPlans,
              ),
              (
                key: 'essentials',
                label: AppLocale.tr(
                  context,
                  LocaleKeys.childEssentialsTitle,
                  'Child essentials',
                ),
                checked: state.allowChildEssentials,
              ),
              (
                key: 'notes',
                label: AppLocale.tr(
                  context,
                  LocaleKeys.permFamilyNotes,
                  'Family notes',
                ),
                checked: state.allowFamilyNotes,
              ),
            ];

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 28.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _buildHeader(context),
                  14.spaceH,
                  _buildPartnerCodeHeroCard(context, cubit, state),
                  22.spaceH,
                  _buildSectionDividerLabel(
                    AppLocale.tr(
                      context,
                      LocaleKeys.customizeAccessEmailUpper,
                      'OR CUSTOMIZE ACCESS & INVITE BY EMAIL / PHONE',
                    ),
                  ),
                  14.spaceH,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 18.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24.r),
                      border: Border.all(color: const Color(0xFFF0E9E2)),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.025),
                          blurRadius: 12.r,
                          offset: Offset(0, 4.h),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        AppLocale.tr(
                          context,
                          LocaleKeys.customizeAccessCardTitle,
                          'Customize access & direct invite',
                        ).appText(
                          fontSize: 18,
                          fraunces: true,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                        4.spaceH,
                        AppLocale.tr(
                          context,
                          LocaleKeys.customizeAccessCardSubtitle,
                          'Choose role defaults and permissions, or invite directly via phone or email.',
                        ).appText(
                          fontSize: 12.5,
                          color: greyColor6,
                          textAlign: TextAlign.start,
                          height: 1.35,
                        ),
                        16.spaceH,
                        AppLocale.tr(
                          context,
                          LocaleKeys.phoneOrEmailLabel,
                          'Phone number or email',
                        ).appText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                        8.spaceH,
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCF9F6),
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(
                              color: state.emailError.isNotEmpty
                                  ? redColor
                                  : const Color(0xFFE6DFD8),
                            ),
                          ),
                          child: TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            onChanged: cubit.updateEmailOrPhone,
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: AppLocale.tr(
                                context,
                                LocaleKeys.enterPhoneOrEmailHint,
                                'Enter phone number or email',
                              ),
                            ),
                          ),
                        ),
                        if (state.emailError.isNotEmpty) ...<Widget>[
                          6.spaceH,
                          state.emailError.appText(
                            fontSize: 12,
                            color: redColor,
                            textAlign: TextAlign.start,
                          ),
                        ],
                        18.spaceH,
                        AppLocale.tr(
                          context,
                          LocaleKeys.theirRelationshipToChild,
                          'Their relationship to ${state.childName}',
                          namedArgs: <String, String>{
                            'childName': state.childName,
                          },
                        ).appText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                        10.spaceH,
                        Wrap(
                          spacing: 8.w,
                          runSpacing: 8.h,
                          children:
                              const <
                                    ({
                                      String canonical,
                                      String labelKey,
                                      String fallback,
                                    })
                                  >[
                                    (
                                      canonical: 'Partner',
                                      labelKey: LocaleKeys.rolePartner,
                                      fallback: 'Partner',
                                    ),
                                    (
                                      canonical: 'Parent',
                                      labelKey: LocaleKeys.roleParent,
                                      fallback: 'Parent',
                                    ),
                                    (
                                      canonical: 'Grandparent',
                                      labelKey: LocaleKeys.roleGrandparent,
                                      fallback: 'Grandparent',
                                    ),
                                    (
                                      canonical: 'Nanny',
                                      labelKey: LocaleKeys.roleNanny,
                                      fallback: 'Nanny',
                                    ),
                                    (
                                      canonical: 'Other',
                                      labelKey: LocaleKeys.otherLabel,
                                      fallback: 'Other',
                                    ),
                                  ]
                                  .map((
                                    ({
                                      String canonical,
                                      String labelKey,
                                      String fallback,
                                    })
                                    role,
                                  ) {
                                    final bool selected =
                                        state.selectedRole == role.canonical;
                                    return GestureDetector(
                                      onTap: () =>
                                          cubit.selectRole(role.canonical),
                                      child: Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 14.w,
                                          vertical: 8.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? const Color(0xFFEEEBFC)
                                              : const Color(0xFFFCF9F6),
                                          borderRadius: BorderRadius.circular(
                                            22.r,
                                          ),
                                          border: Border.all(
                                            color: selected
                                                ? secondaryColor
                                                : const Color(0xFFE6DFD8),
                                          ),
                                        ),
                                        child:
                                            AppLocale.tr(
                                              context,
                                              role.labelKey,
                                              role.fallback,
                                            ).appText(
                                              fontSize: 13.5,
                                              fontWeight: selected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: selected
                                                  ? secondaryColor
                                                  : darkBlue,
                                            ),
                                      ),
                                    );
                                  })
                                  .toList(),
                        ),
                        20.spaceH,
                        AppLocale.tr(
                          context,
                          LocaleKeys.whatCanTheyAccessTitle,
                          'What can they access?',
                        ).appText(
                          fontSize: 17,
                          fraunces: true,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                        2.spaceH,
                        AppLocale.tr(
                          context,
                          LocaleKeys.selectOnlyWhatToShare,
                          'Select only what you want to share.',
                        ).appText(
                          fontSize: 12.5,
                          color: greyColor6,
                          textAlign: TextAlign.start,
                        ),
                        10.spaceH,
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCF9F6),
                            borderRadius: BorderRadius.circular(18.r),
                            border: Border.all(color: const Color(0xFFF0E9E2)),
                          ),
                          child: Column(
                            children: <Widget>[
                              for (
                                int i = 0;
                                i < perms.length;
                                i++
                              ) ...<Widget>[
                                InkWell(
                                  onTap: () =>
                                      cubit.togglePermission(perms[i].key),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 14.w,
                                      vertical: 11.h,
                                    ),
                                    child: Row(
                                      children: <Widget>[
                                        Container(
                                          width: 22.w,
                                          height: 22.w,
                                          decoration: BoxDecoration(
                                            color: perms[i].checked
                                                ? secondaryColor
                                                : Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                            border: Border.all(
                                              color: perms[i].checked
                                                  ? secondaryColor
                                                  : greyColor4,
                                            ),
                                          ),
                                          child: perms[i].checked
                                              ? Icon(
                                                  Icons.check_rounded,
                                                  size: 15.sp,
                                                  color: Colors.white,
                                                )
                                              : null,
                                        ),
                                        12.spaceW,
                                        Expanded(
                                          child: perms[i].label.appText(
                                            fontSize: 14,
                                            fontWeight: perms[i].checked
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: darkBlue,
                                            textAlign: TextAlign.start,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (i < perms.length - 1)
                                  const Divider(
                                    height: 1,
                                    color: Color(0xFFF2ECE6),
                                  ),
                              ],
                            ],
                          ),
                        ),
                        12.spaceH,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 15.sp,
                              color: greyColor6,
                            ),
                            8.spaceW,
                            Expanded(
                              child:
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.privateNotesStayPrivate,
                                    'Your private notes, mood and Brainy AI chats stay private.',
                                  ).appText(
                                    fontSize: 12.5,
                                    color: greyColor6,
                                    textAlign: TextAlign.start,
                                  ),
                            ),
                          ],
                        ),
                        16.spaceH,
                        AppButton(
                          padding: EdgeInsets.zero,
                          height: 50.h,
                          backgroundColor: const Color(0xFF4F467A),
                          borderColor: const Color(0xFF4F467A),
                          title: state.isSending
                              ? AppLocale.tr(
                                  context,
                                  LocaleKeys.sendingAction,
                                  'Sending...',
                                )
                              : AppLocale.tr(
                                  context,
                                  LocaleKeys.sendInviteAction,
                                  'Send invite',
                                ),
                          onTap: state.isSending ? () {} : cubit.sendInvite,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: <Widget>[
        AppBackButton(
          onTap: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              GoRouter.maybeOf(context)?.go(RoutePaths.base);
            }
          },
        ),
        Expanded(
          child:
              AppLocale.tr(
                context,
                LocaleKeys.invitePartnerNavTitle,
                'Invite partner',
              ).appText(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: darkBlue,
                textAlign: TextAlign.center,
              ),
        ),
        SizedBox(width: 40.w),
      ],
    );
  }

  Widget _buildPartnerCodeHeroCard(
    BuildContext context,
    InviteCaregiverCubit cubit,
    InviteCaregiverState state,
  ) {
    final String code = state.partnerInviteCode.trim();
    final bool hasCode = code.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(18.w, 22.h, 18.w, 20.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26.r),
        border: Border.all(color: const Color(0xFFF0E9E2)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          _buildTwinAvatarEmblem(),
          16.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.parentingIsATeamSport,
            'Parenting is a team sport',
          ).appText(
            fontSize: 25,
            fraunces: true,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.center,
            height: 1.15,
          ),
          8.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.sharePartnerCodeSubtitle,
            "Share this code so your partner can join ${state.childName}'s profile on LovingBrain.",
            namedArgs: <String, String>{'childName': state.childName},
          ).appText(
            fontSize: 13.5,
            color: greyColor6,
            textAlign: TextAlign.center,
            height: 1.4,
          ),
          18.spaceH,
          if (!state.isPrimaryParent)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: const Color(0xFFF9F7FE),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: const Color(0xFFE4E0F4)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18.sp,
                    color: secondaryColor,
                  ),
                  10.spaceW,
                  Expanded(
                    child:
                        (state.codeError.trim().isNotEmpty
                                ? state.codeError.trim()
                                : AppLocale.tr(
                                    context,
                                    LocaleKeys.onlyPrimaryParentCanShareCode,
                                    'Only the primary parent can share an invite code for ${state.childName}.',
                                    namedArgs: <String, String>{
                                      'childName': state.childName,
                                    },
                                  ))
                            .appText(
                              fontSize: 13,
                              color: greyColor,
                              textAlign: TextAlign.start,
                              height: 1.4,
                            ),
                  ),
                ],
              ),
            )
          else
            CustomPaint(
              painter: _DashedRRectPainter(
                color: const Color(0xFFBDB4EA),
                radius: 16.r,
              ),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF9FE),
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: state.isLoadingCode
                          ? Row(
                              children: <Widget>[
                                SpinKitThreeBounce(
                                  color: secondaryColor,
                                  size: 16.sp,
                                ),
                                10.spaceW,
                                Flexible(
                                  child:
                                      AppLocale.tr(
                                        context,
                                        LocaleKeys.generatingAction,
                                        'Generating...',
                                      ).appText(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: secondaryColor,
                                        textAlign: TextAlign.start,
                                      ),
                                ),
                              ],
                            )
                          : Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: _formatSpacedCode(code).appText(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: hasCode ? darkBlue : greyColor4,
                                  letterSpacing: 1.5,
                                  textAlign: TextAlign.start,
                                ),
                              ),
                            ),
                    ),
                    if (hasCode || !state.isLoadingCode) 10.spaceW,
                    if (hasCode)
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 130.w),
                        child: Material(
                          color: const Color(0xFFEEEBFC),
                          borderRadius: BorderRadius.circular(12.r),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12.r),
                            onTap: () => _copyPartnerCode(code),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 8.h,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.copy_rounded,
                                      size: 15.sp,
                                      color: secondaryColor,
                                    ),
                                    5.spaceW,
                                    AppLocale.tr(
                                      context,
                                      LocaleKeys.copyButtonLabel,
                                      'Copy',
                                    ).appText(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: secondaryColor,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    else if (!state.isLoadingCode)
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 130.w),
                        child: Material(
                          color: const Color(0xFFEEEBFC),
                          borderRadius: BorderRadius.circular(12.r),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12.r),
                            onTap: () => cubit.loadOrCreatePartnerCode(),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 8.h,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child:
                                    AppLocale.tr(
                                      context,
                                      state.codeError.isNotEmpty
                                          ? LocaleKeys.retryBtn
                                          : LocaleKeys.generateButtonLabel,
                                      state.codeError.isNotEmpty
                                          ? 'Retry'
                                          : 'Generate',
                                    ).appText(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: secondaryColor,
                                    ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (!hasCode &&
              !state.isLoadingCode &&
              state.isPrimaryParent &&
              state.codeError.trim().isNotEmpty) ...<Widget>[
            10.spaceH,
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4EA),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: const Color(0xFFF6D4B8)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.error_outline_rounded,
                    size: 16.sp,
                    color: const Color(0xFFC85B40),
                  ),
                  8.spaceW,
                  Expanded(
                    child: state.codeError.trim().appText(
                      fontSize: 12,
                      color: greyColor9,
                      textAlign: TextAlign.start,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (hasCode) ...<Widget>[
            6.spaceH,
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: state.isLoadingCode
                    ? null
                    : () => cubit.loadOrCreatePartnerCode(forceNew: true),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                  child:
                      AppLocale.tr(
                        context,
                        LocaleKeys.generateNewCode,
                        'Generate new code',
                      ).appText(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: greyColor6,
                      ),
                ),
              ),
            ),
          ],
          16.spaceH,
          _buildBenefitRow(
            icon: Icons.outlined_flag_rounded,
            text: AppLocale.tr(
              context,
              LocaleKeys.bothFollowMilestones,
              "Both of you follow ${state.childName}'s milestones",
              namedArgs: <String, String>{'childName': state.childName},
            ),
          ),
          10.spaceH,
          _buildBenefitRow(
            icon: Icons.play_circle_outline_rounded,
            text: AppLocale.tr(
              context,
              LocaleKeys.sharedAccessDailyLogs,
              'Shared access to daily sleep, feeding & care logs',
            ),
          ),
          10.spaceH,
          _buildBenefitRow(
            icon: Icons.notifications_none_rounded,
            text: AppLocale.tr(
              context,
              LocaleKeys.remindersAndTipsBothPhones,
              'Reminders and tips on both phones',
            ),
          ),
          18.spaceH,
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: 48.h,
              minWidth: double.infinity,
            ),
            child: ElevatedButton(
              onPressed: state.isLoadingCode
                  ? null
                  : () => _sharePartnerCode(cubit, state),
              style: ElevatedButton.styleFrom(
                backgroundColor: secondaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24.r),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(Icons.ios_share_rounded, size: 18.sp),
                  8.spaceW,
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.shareInviteButton,
                            'Share invite',
                          ).appText(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          10.spaceH,
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: 48.h,
              minWidth: double.infinity,
            ),
            child: OutlinedButton(
              onPressed: () => showEnterPartnerCodeDialog(context),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: secondaryColor,
                side: BorderSide(color: secondaryColor.withValues(alpha: 0.5)),
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24.r),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(Icons.link_rounded, size: 18.sp),
                  8.spaceW,
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.iHavePartnersCodeButton,
                            "I have my partner's code",
                          ).appText(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: secondaryColor,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTwinAvatarEmblem() {
    return SizedBox(
      width: 108.w,
      height: 62.h,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Positioned(
            left: 10.w,
            bottom: 0,
            child: Container(
              width: 50.w,
              height: 50.w,
              decoration: const BoxDecoration(
                color: Color(0xFFEEEBFC),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person_outline_rounded,
                color: secondaryColor,
                size: 24.sp,
              ),
            ),
          ),
          Positioned(
            right: 10.w,
            bottom: 0,
            child: Container(
              width: 50.w,
              height: 50.w,
              decoration: const BoxDecoration(
                color: Color(0xFFD6ECD2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person_outline_rounded,
                color: const Color(0xFF2E6B3E),
                size: 24.sp,
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: const Color(0xFFF5B82E),
              size: 18.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefitRow({required IconData icon, required String text}) {
    return Row(
      children: <Widget>[
        Container(
          width: 34.w,
          height: 34.w,
          decoration: const BoxDecoration(
            color: Color(0xFFF3F1FD),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 17.sp, color: secondaryColor),
        ),
        12.spaceW,
        Expanded(
          child: text.appText(
            fontSize: 13,
            color: greyColor9,
            fontWeight: FontWeight.w500,
            textAlign: TextAlign.start,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionDividerLabel(String label) {
    return Row(
      children: <Widget>[
        const Expanded(child: Divider(color: Color(0xFFE6DFD8))),
        Flexible(
          flex: 6,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w),
            child: label.appText(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: greyColor6,
              letterSpacing: 0.5,
              maxLines: 2,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        const Expanded(child: Divider(color: Color(0xFFE6DFD8))),
      ],
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final Path path = Path()..addRRect(rrect);
    for (final ui.PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      const double dash = 6;
      const double gap = 5;
      while (distance < metric.length) {
        final double next = (distance + dash).clamp(0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
