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
import 'package:loving_brain/ui/invite_pending/invite_pending_screen.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_check_tile.dart';
import 'package:share_plus/share_plus.dart';

import 'bloc/invite_caregiver_cubit.dart';
import 'bloc/invite_caregiver_state.dart';

/// Supported dedicated invitation modes launched from the Invite Method Chooser.
enum InviteCaregiverMode { code, direct }

/// Dedicated Invite Partner / Caregiver screen for either instant 6-character
/// code sharing (`InviteCaregiverMode.code`) or direct email / phone invitation
/// (`InviteCaregiverMode.direct`), both with full role & category access controls.
class InviteCaregiverScreen extends StatefulWidget {
  const InviteCaregiverScreen({
    super.key,
    this.mode = InviteCaregiverMode.code,
  });

  final InviteCaregiverMode mode;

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
      context.read<InviteCaregiverCubit>().init(
        loadPartnerCode: widget.mode == InviteCaregiverMode.code,
      );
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
    final String code = (await cubit.ensurePartnerCodeSynced()).trim();
    if (!mounted) {
      return;
    }
    if (code.isEmpty) {
      if (cubit.state.codeError.trim().isEmpty) {
        showSnackBar(
          message: AppLocale.tr(
            context,
            LocaleKeys.unableGeneratePartnerCode,
            'Unable to generate a partner code right now. Please try again or invite by email or phone.',
          ),
          type: SnackBarType.ERROR,
        );
      }
      return;
    }
    await SharePlus.instance.share(
      ShareParams(text: cubit.buildShareMessage(), subject: shareSubject),
    );
  }

  void _switchToDirectInvite(BuildContext context) {
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      router.pushReplacement(RoutePaths.inviteCaregiverDirect);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            const InviteCaregiverScreen(mode: InviteCaregiverMode.direct),
      ),
    );
  }

  List<
    ({
      String key,
      String label,
      bool checked,
      IconData icon,
      IconData selectedIcon,
    })
  >
  _permissionItems(BuildContext context, InviteCaregiverState state) {
    return <
      ({
        String key,
        String label,
        bool checked,
        IconData icon,
        IconData selectedIcon,
      })
    >[
      (
        key: 'sleep',
        label: AppLocale.tr(
          context,
          LocaleKeys.permSleepUpdates,
          'Sleep updates',
        ),
        checked: state.allowSleep,
        icon: Icons.bedtime_outlined,
        selectedIcon: Icons.bedtime_rounded,
      ),
      (
        key: 'feeding',
        label: AppLocale.tr(
          context,
          LocaleKeys.permFeedingUpdates,
          'Feeding updates',
        ),
        checked: state.allowFeeding,
        icon: Icons.restaurant_outlined,
        selectedIcon: Icons.restaurant_rounded,
      ),
      (
        key: 'behaviour',
        label: AppLocale.tr(
          context,
          LocaleKeys.permBehaviourUpdates,
          'Behaviour updates',
        ),
        checked: state.allowBehaviour,
        icon: Icons.emoji_emotions_outlined,
        selectedIcon: Icons.emoji_emotions_rounded,
      ),
      (
        key: 'health',
        label: AppLocale.tr(
          context,
          LocaleKeys.permHealthUpdates,
          'Health updates',
        ),
        checked: state.allowHealth,
        icon: Icons.favorite_outline_rounded,
        selectedIcon: Icons.favorite_rounded,
      ),
      (
        key: 'vaccination',
        label: AppLocale.tr(
          context,
          LocaleKeys.permVaccinationRecords,
          'Vaccination records',
        ),
        checked: state.allowVaccination,
        icon: Icons.vaccines_outlined,
        selectedIcon: Icons.vaccines_rounded,
      ),
      (
        key: 'plans',
        label: AppLocale.tr(
          context,
          LocaleKeys.permUpcomingVisitReminders,
          'Upcoming visit reminders',
        ),
        checked: state.allowPlans,
        icon: Icons.event_note_outlined,
        selectedIcon: Icons.event_note_rounded,
      ),
      (
        key: 'essentials',
        label: AppLocale.tr(
          context,
          LocaleKeys.childEssentialsTitle,
          'Child essentials',
        ),
        checked: state.allowChildEssentials,
        icon: Icons.child_care_outlined,
        selectedIcon: Icons.child_care_rounded,
      ),
      (
        key: 'notes',
        label: AppLocale.tr(
          context,
          LocaleKeys.permFamilyNotes,
          'Family notes',
        ),
        checked: state.allowFamilyNotes,
        icon: Icons.sticky_note_2_outlined,
        selectedIcon: Icons.sticky_note_2_rounded,
      ),
    ];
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
            final GoRouter? router = GoRouter.maybeOf(context);
            final Map<String, dynamic> extra = <String, dynamic>{
              'invitationId': state.createdInvitationId,
              'recipientEmail': state.email.trim(),
              'role': state.selectedRole,
              'childName': state.childName,
            };
            if (router != null) {
              router.pushReplacement(RoutePaths.invitePending, extra: extra);
            } else {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => InvitePendingScreen(
                    invitationId: state.createdInvitationId,
                    recipientEmail: state.email.trim(),
                    role: state.selectedRole,
                    childName: state.childName,
                  ),
                ),
              );
            }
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
                  if (widget.mode == InviteCaregiverMode.code)
                    ..._buildCodeInviteFlow(context, cubit, state)
                  else
                    _buildDirectInviteCard(context, cubit, state),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    final String title = widget.mode == InviteCaregiverMode.code
        ? AppLocale.tr(
            context,
            LocaleKeys.inviteByCodeNavTitle,
            'Invite by code',
          )
        : AppLocale.tr(
            context,
            LocaleKeys.inviteByDirectNavTitle,
            'Invite by email or phone',
          );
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
          child: title.appText(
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

  List<Widget> _buildCodeInviteFlow(
    BuildContext context,
    InviteCaregiverCubit cubit,
    InviteCaregiverState state,
  ) {
    return <Widget>[
      _buildPartnerCodeHeroCard(context, cubit, state),
      18.spaceH,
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
              LocaleKeys.whatCanTheyAccessTitle,
              'What can they access?',
            ).appText(
              fontSize: 19,
              fraunces: true,
              fontWeight: FontWeight.w700,
              color: darkBlue,
              textAlign: TextAlign.start,
            ),
            4.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.codePermissionsSubtitle,
              'Choose their relationship and customize what this 6-character code shares once accepted.',
            ).appText(
              fontSize: 12.5,
              color: greyColor6,
              textAlign: TextAlign.start,
              height: 1.4,
            ),
            16.spaceH,
            _buildRoleAndPermissionsContent(
              context,
              cubit,
              state,
              enabled: state.isPrimaryParent,
              showPermissionsHeading: false,
            ),
          ],
        ),
      ),
    ];
  }

  Widget _buildDirectInviteCard(
    BuildContext context,
    InviteCaregiverCubit cubit,
    InviteCaregiverState state,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 20.h),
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
            LocaleKeys.directInviteCardTitle,
            'Send a personal invite',
          ).appText(
            fontSize: 20,
            fraunces: true,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          4.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.directInviteCardSubtitle,
            'Enter their phone number or email, choose their role, and pick what they can access.',
          ).appText(
            fontSize: 12.5,
            color: greyColor6,
            textAlign: TextAlign.start,
            height: 1.4,
          ),
          18.spaceH,
          if (!state.isPrimaryParent) ...<Widget>[
            _buildNonPrimaryBanner(context, state),
            18.spaceH,
          ],
          IgnorePointer(
            ignoring: !state.isPrimaryParent,
            child: Opacity(
              opacity: state.isPrimaryParent ? 1.0 : 0.55,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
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
                      enabled: state.isPrimaryParent,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autocorrect: false,
                      onChanged: cubit.updateEmailOrPhone,
                      onSubmitted: (_) => FocusScope.of(context).unfocus(),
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
                ],
              ),
            ),
          ),
          18.spaceH,
          _buildRoleAndPermissionsContent(
            context,
            cubit,
            state,
            enabled: state.isPrimaryParent,
            showPermissionsHeading: true,
          ),
          16.spaceH,
          AppButton(
            padding: EdgeInsets.zero,
            height: 50.h,
            backgroundColor: state.isPrimaryParent
                ? const Color(0xFF4F467A)
                : const Color(0xFF4F467A).withValues(alpha: 0.38),
            borderColor: state.isPrimaryParent
                ? const Color(0xFF4F467A)
                : Colors.transparent,
            title: state.isSending
                ? AppLocale.tr(context, LocaleKeys.sendingAction, 'Sending...')
                : AppLocale.tr(
                    context,
                    LocaleKeys.sendInviteAction,
                    'Send invite',
                  ),
            onTap: (!state.isPrimaryParent || state.isSending)
                ? () {}
                : cubit.sendInvite,
          ),
        ],
      ),
    );
  }

  Widget _buildRoleAndPermissionsContent(
    BuildContext context,
    InviteCaregiverCubit cubit,
    InviteCaregiverState state, {
    required bool enabled,
    required bool showPermissionsHeading,
  }) {
    final List<
      ({
        String key,
        String label,
        bool checked,
        IconData icon,
        IconData selectedIcon,
      })
    >
    perms = _permissionItems(context, state);

    const List<({String canonical, String labelKey, String fallback})>
    roles = <({String canonical, String labelKey, String fallback})>[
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
      (canonical: 'Nanny', labelKey: LocaleKeys.roleNanny, fallback: 'Nanny'),
      (canonical: 'Other', labelKey: LocaleKeys.otherLabel, fallback: 'Other'),
    ];

    return IgnorePointer(
      ignoring: !enabled,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.55,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AppLocale.tr(
              context,
              LocaleKeys.theirRelationshipToChild,
              'Their relationship to ${state.childName}',
              namedArgs: <String, String>{'childName': state.childName},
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
              children: roles.map((
                ({String canonical, String labelKey, String fallback}) role,
              ) {
                final bool selected = state.selectedRole == role.canonical;
                return GestureDetector(
                  onTap: () => cubit.selectRole(role.canonical),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFFEEEBFC)
                          : const Color(0xFFFCF9F6),
                      borderRadius: BorderRadius.circular(22.r),
                      border: Border.all(
                        color: selected
                            ? secondaryColor
                            : const Color(0xFFE6DFD8),
                      ),
                    ),
                    child: AppLocale.tr(context, role.labelKey, role.fallback)
                        .appText(
                          fontSize: 13.5,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected ? secondaryColor : darkBlue,
                        ),
                  ),
                );
              }).toList(),
            ),
            if (showPermissionsHeading) ...<Widget>[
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
            ] else
              18.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.selectOnlyWhatToShare,
              'Select only what you want to share.',
            ).appText(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: greyColor6,
              textAlign: TextAlign.start,
            ),
            10.spaceH,
            for (int i = 0; i < perms.length; i++) ...<Widget>[
              AppCheckTile(
                value: perms[i].checked,
                label: perms[i].label,
                trailingIcon: perms[i].icon,
                trailingSelectedIcon: perms[i].selectedIcon,
                onChanged: (_) => cubit.togglePermission(perms[i].key),
              ),
              if (i < perms.length - 1) 8.spaceH,
            ],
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
          ],
        ),
      ),
    );
  }

  Widget _buildPartnerCodeHeroCard(
    BuildContext context,
    InviteCaregiverCubit cubit,
    InviteCaregiverState state,
  ) {
    final String code = state.partnerInviteCode.trim();
    final bool hasCode = code.isNotEmpty;
    final bool hasError =
        !hasCode &&
        !state.isLoadingCode &&
        state.isPrimaryParent &&
        state.codeError.trim().isNotEmpty;
    final bool canShare =
        !state.isLoadingCode && state.isPrimaryParent && (hasCode || !hasError);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(18.w, 20.h, 18.w, 18.h),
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
          14.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.parentingIsATeamSport,
            'Parenting is a team sport',
          ).appText(
            fontSize: 24,
            fraunces: true,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.center,
            height: 1.15,
          ),
          6.spaceH,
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
          16.spaceH,
          if (!state.isPrimaryParent)
            _buildNonPrimaryBanner(context, state)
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
          if (hasError) ...<Widget>[
            10.spaceH,
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4EA),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: const Color(0xFFF6D4B8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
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
                  6.spaceH,
                  InkWell(
                    onTap: () => _switchToDirectInvite(context),
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 2.h),
                      child:
                          AppLocale.tr(
                            context,
                            LocaleKeys.switchToEmailInviteAction,
                            'Invite by email or phone instead',
                          ).appText(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: secondaryColor,
                            textAlign: TextAlign.start,
                          ),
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
          14.spaceH,
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: 48.h,
              minWidth: double.infinity,
            ),
            child: ElevatedButton(
              onPressed: canShare
                  ? () => _sharePartnerCode(cubit, state)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: secondaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: secondaryColor.withValues(alpha: 0.38),
                disabledForegroundColor: Colors.white.withValues(alpha: 0.85),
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
        ],
      ),
    );
  }

  Widget _buildNonPrimaryBanner(
    BuildContext context,
    InviteCaregiverState state,
  ) {
    final String message = widget.mode == InviteCaregiverMode.code
        ? (state.codeError.trim().isNotEmpty
              ? state.codeError.trim()
              : AppLocale.tr(
                  context,
                  LocaleKeys.onlyPrimaryParentCanShareCode,
                  'Only the primary parent can share an invite code for ${state.childName}.',
                  namedArgs: <String, String>{'childName': state.childName},
                ))
        : AppLocale.tr(
            context,
            LocaleKeys.onlyPrimaryParentCanInvite,
            'Only the primary parent can invite caregivers for ${state.childName}.',
            namedArgs: <String, String>{'childName': state.childName},
          );
    return Container(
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
          Icon(Icons.info_outline_rounded, size: 18.sp, color: secondaryColor),
          10.spaceW,
          Expanded(
            child: message.appText(
              fontSize: 13,
              color: greyColor,
              textAlign: TextAlign.start,
              height: 1.4,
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
