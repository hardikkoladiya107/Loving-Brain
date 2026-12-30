import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/caregiver_permissions_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/co_parent_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/invite_caregiver/sheets/enter_partner_code_dialog.dart';
import 'package:loving_brain/ui/invite_caregiver/sheets/invite_method_chooser_sheet.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/info_box.dart';
import 'package:loving_brain/ui/widget/person_card.dart';
import 'package:loving_brain/ui/widget/status_pill.dart';

import 'bloc/family_menu_cubit.dart';
import 'bloc/family_menu_state.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';

/// Screen 54: Family Menu.
/// Conforms strictly to AGENTS.md Rules 3, 5, and 6.
class FamilyMenuScreen extends StatefulWidget {
  const FamilyMenuScreen({super.key});

  @override
  State<FamilyMenuScreen> createState() => _FamilyMenuScreenState();
}

class _FamilyMenuScreenState extends State<FamilyMenuScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FamilyMenuCubit>().init();
    });
  }

  String _localizeRole(BuildContext context, String rawRole) {
    switch (rawRole.trim()) {
      case 'Partner':
        return AppLocale.tr(context, LocaleKeys.rolePartner, 'Partner');
      case 'Parent':
        return AppLocale.tr(context, LocaleKeys.roleParent, 'Parent');
      case 'Co-Parent':
        return AppLocale.tr(context, LocaleKeys.roleCoParent, 'Co-Parent');
      case 'Primary Parent':
        return AppLocale.tr(
          context,
          LocaleKeys.rolePrimaryParent,
          'Primary Parent',
        );
      case 'Grandparent':
        return AppLocale.tr(context, LocaleKeys.roleGrandparent, 'Grandparent');
      case 'Nanny':
        return AppLocale.tr(context, LocaleKeys.roleNanny, 'Nanny');
      case 'Mother':
        return AppLocale.tr(context, LocaleKeys.roleMother, 'Mother');
      case 'Father':
        return AppLocale.tr(context, LocaleKeys.roleFather, 'Father');
      case 'Guardian':
        return AppLocale.tr(context, LocaleKeys.roleGuardian, 'Guardian');
      case 'Caregiver':
        return AppLocale.tr(context, LocaleKeys.roleCaregiver, 'Caregiver');
      case 'Other':
        return AppLocale.tr(context, LocaleKeys.otherLabel, 'Other');
      default:
        return rawRole;
    }
  }

  String _buildCaregiverSubtitle(BuildContext context, CaregiverItem c) {
    final String localizedRole = _localizeRole(context, c.role);
    final String childId = preferences.getChildModel()?.reference?.id ?? '';
    Map<String, dynamic>? saved;
    if (childId.isNotEmpty) {
      if (c.id.isNotEmpty) {
        saved ??= preferences.getCaregiverPermissions('${childId}_${c.id}');
      }
      if (c.email.isNotEmpty) {
        saved ??= preferences.getCaregiverPermissions('${childId}_${c.email}');
      }
    }
    if (c.id.isNotEmpty) {
      saved ??= preferences.getCaregiverPermissions(c.id);
    }
    if (saved == null && c.email.isNotEmpty) {
      saved = preferences.getCaregiverPermissions(c.email);
    }
    if (saved != null) {
      final CaregiverPermissionsModel p = CaregiverPermissionsModel.fromMap(
        saved,
      );
      final List<String> parts = <String>[];
      if (p.canViewSleep) {
        parts.add(
          AppLocale.tr(context, LocaleKeys.sleepTitle, 'Sleep').toLowerCase(),
        );
      }
      if (p.canViewFeeding) {
        parts.add(
          AppLocale.tr(
            context,
            LocaleKeys.feedingTitle,
            'Feeding',
          ).toLowerCase(),
        );
      }
      if (p.canViewBehaviour) {
        parts.add(
          AppLocale.tr(
            context,
            LocaleKeys.behaviourTitle,
            'Behaviour',
          ).toLowerCase(),
        );
      }
      if (p.canViewHealthNotes) {
        parts.add(
          AppLocale.tr(context, LocaleKeys.healthTitle, 'Health').toLowerCase(),
        );
      }
      if (p.canViewVaccination) {
        parts.add(
          AppLocale.tr(
            context,
            LocaleKeys.vaccinationTitle,
            'Vaccination',
          ).toLowerCase(),
        );
      }
      if (p.canViewPlans) {
        parts.add(
          AppLocale.tr(
            context,
            LocaleKeys.permUpcomingVisitReminders,
            'Upcoming visit reminders',
          ).toLowerCase(),
        );
      }
      if (p.canViewChildEssentials) {
        parts.add(
          AppLocale.tr(
            context,
            LocaleKeys.childEssentialsTitle,
            'Child essentials',
          ).toLowerCase(),
        );
      }
      if (p.canViewFamilyNotes) {
        parts.add(
          AppLocale.tr(context, LocaleKeys.notes, 'Notes').toLowerCase(),
        );
      }
      if (p.canViewMentorSummaries) {
        parts.add(
          AppLocale.tr(context, LocaleKeys.mentorAccessLabel, 'mentor'),
        );
      }
      if (parts.isNotEmpty) {
        final String summary = parts.join(', ');
        return AppLocale.tr(
          context,
          LocaleKeys.roleWithPermissionsSummary,
          '$localizedRole · $summary',
          namedArgs: <String, String>{
            'role': localizedRole,
            'summary': summary,
          },
        );
      }
    }
    return AppLocale.tr(
      context,
      LocaleKeys.roleLimitedView,
      '$localizedRole · limited view',
      namedArgs: <String, String>{'role': localizedRole},
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FamilyMenuCubit, FamilyMenuState>(
      listener: (BuildContext context, FamilyMenuState state) {
        state.leaveStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic _) {
            EasyLoading.dismiss();
            showSnackBar(
              message: AppLocale.tr(
                context,
                LocaleKeys.leftFamilyProfileToast,
                'You have left the family profile',
              ),
              type: SnackBarType.SUCCESS,
            );
            AppBackButton.popOrHome(context);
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
      builder: (BuildContext context, FamilyMenuState state) {
        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: Stack(
            children: [
              // Top Left Glow
              Positioned(
                left: -150.w,
                top: -150.h,
                child: Container(
                  width: 400.w,
                  height: 400.h,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFFD4C8).withValues(alpha: 0.8),
                        const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),
              ),
              // Bottom Right Glow
              Positioned(
                right: -150.w,
                bottom: 0,
                child: Container(
                  width: 400.w,
                  height: 400.h,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFFD4C8).withValues(alpha: 0.8),
                        const Color(0xFFFFD4C8).withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.w,
                        vertical: 8.h,
                      ),
                      child: InkWell(
                        onTap: () => AppBackButton.popOrHome(context),
                        child: Container(
                          padding: EdgeInsets.all(8.r),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_back,
                            color: darkBlue,
                            size: 24.sp,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        color: primaryColor,
                        onRefresh: () async {
                          await context.read<FamilyMenuCubit>().init();
                        },
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          children: [
                            16.spaceH,
                            AppLocale.tr(
                              context,
                              LocaleKeys.manageFamilyTitle,
                              'Manage family',
                            ).appText(
                              fontSize: 30,
                              color: greyColor9,
                              fraunces: true,
                              textAlign: TextAlign.start,
                            ),
                            6.spaceH,
                            AppLocale.tr(
                              context,
                              LocaleKeys.chooseWhoSeesChildInfo,
                              "Choose who can see ${state.childName}’s information.",
                              namedArgs: <String, String>{
                                'childName': state.childName,
                              },
                            ).appText(
                              fontSize: 14,
                              color: greyColor6,
                              textAlign: TextAlign.start,
                            ),
                            20.spaceH,
                            if (state.linkedCaregivers.isNotEmpty) ...<Widget>[
                              AppLocale.tr(
                                context,
                                LocaleKeys.connectedSectionHeader,
                                'Connected',
                              ).appText(
                                fontSize: 18,
                                fraunces: true,
                                color: darkBlue,
                                textAlign: TextAlign.start,
                              ),
                              10.spaceH,
                            ],
                            ...state.linkedCaregivers.map((CaregiverItem c) {
                              final String localizedRole = _localizeRole(
                                context,
                                c.role,
                              );
                              return Padding(
                                padding: EdgeInsets.only(bottom: 12.h),
                                child: PersonCard(
                                  avatar: Container(
                                    decoration: BoxDecoration(
                                      color: c.isOwner
                                          ? const Color(0xFF665FCE)
                                          : const Color(0xFFFDC21A),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      c.isOwner
                                          ? Icons.shield_rounded
                                          : Icons.face,
                                      size: 30.sp,
                                      color: Colors.white,
                                    ),
                                  ),
                                  name: c.name,
                                  subtitle: c.isOwner
                                      ? AppLocale.tr(
                                          context,
                                          LocaleKeys.roleProfileOwner,
                                          '$localizedRole · Profile Owner',
                                          namedArgs: <String, String>{
                                            'role': localizedRole,
                                          },
                                        )
                                      : _buildCaregiverSubtitle(context, c),
                                  statusPill: c.isOwner
                                      ? const StatusPill(
                                          text: 'Primary Parent',
                                          localeKey:
                                              LocaleKeys.rolePrimaryParent,
                                          textColor: Color(0xFF665FCE),
                                          backgroundColor: Color(0xFFF3F2FE),
                                        )
                                      : StatusPill.linked(),
                                  showChevron: !c.isOwner,
                                  onTap: c.isOwner
                                      ? () {
                                          showPrimaryParentInfoDialog(
                                            context,
                                            c.name,
                                          );
                                        }
                                      : () async {
                                          await context.push(
                                            RoutePaths.permissions,
                                            extra: <String, dynamic>{
                                              'caregiverName': c.name,
                                              'caregiverRole': c.role,
                                              'caregiverId': c.id,
                                              'caregiverEmail': c.email,
                                            },
                                          );
                                          if (context.mounted) {
                                            context
                                                .read<FamilyMenuCubit>()
                                                .init();
                                          }
                                        },
                                ),
                              );
                            }),
                            ...state.incomingInvites.map((CaregiverItem c) {
                              final String localizedRole = _localizeRole(
                                context,
                                c.role,
                              );
                              return Padding(
                                padding: EdgeInsets.only(bottom: 12.h),
                                child: PersonCard(
                                  avatar: Container(
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF665FCE),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.mail_outline,
                                      size: 30.sp,
                                      color: Colors.white,
                                    ),
                                  ),
                                  name: c.name,
                                  subtitle: AppLocale.tr(
                                    context,
                                    LocaleKeys.roleDaysLeft,
                                    '$localizedRole · ${c.daysRemaining} days left',
                                    namedArgs: <String, String>{
                                      'role': localizedRole,
                                      'days': c.daysRemaining.toString(),
                                    },
                                  ),
                                  statusPill: const StatusPill(
                                    text: 'Respond',
                                    localeKey: LocaleKeys.respondActionLabel,
                                    textColor: Color(0xFF665FCE),
                                    backgroundColor: Color(0xFFF3F2FE),
                                  ),
                                  showChevron: true,
                                  onTap: () async {
                                    await context.push(
                                      RoutePaths.inviteRespond,
                                      extra: <String, dynamic>{
                                        'invitationId': c.id,
                                      },
                                    );
                                    if (context.mounted) {
                                      context.read<FamilyMenuCubit>().init();
                                    }
                                  },
                                ),
                              );
                            }),
                            if (state.pendingInvites.isNotEmpty) ...<Widget>[
                              12.spaceH,
                              AppLocale.tr(
                                context,
                                LocaleKeys.pendingInvitationHeader,
                                'Pending invitation',
                              ).appText(
                                fontSize: 18,
                                fraunces: true,
                                color: darkBlue,
                                textAlign: TextAlign.start,
                              ),
                              10.spaceH,
                            ],
                            ...state.pendingInvites.map((CaregiverItem c) {
                              return Container(
                                margin: EdgeInsets.only(bottom: 12.h),
                                padding: EdgeInsets.all(14.w),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20.r),
                                  border: Border.all(
                                    color: const Color(0xFFF0E9E2),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        CircleAvatar(
                                          radius: 18.r,
                                          backgroundColor: const Color(
                                            0xFFFDC21A,
                                          ),
                                          child:
                                              (c.name.isNotEmpty
                                                      ? c.name[0].toUpperCase()
                                                      : 'C')
                                                  .appText(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                    color: Colors.white,
                                                  ),
                                        ),
                                        12.spaceW,
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              c.name.appText(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w700,
                                                color: darkBlue,
                                                textAlign: TextAlign.start,
                                              ),
                                              4.spaceH,
                                              Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 10.w,
                                                  vertical: 3.h,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0xFFFFF2BC,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        12.r,
                                                      ),
                                                ),
                                                child:
                                                    AppLocale.tr(
                                                      context,
                                                      LocaleKeys
                                                          .waitingForAcceptance,
                                                      'Waiting for acceptance',
                                                    ).appText(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: const Color(
                                                        0xFF7D5A00,
                                                      ),
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    10.spaceH,
                                    const Divider(
                                      height: 1,
                                      color: Color(0xFFF2ECE6),
                                    ),
                                    4.spaceH,
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: <Widget>[
                                        if (c.inviteCode.isNotEmpty)
                                          TextButton(
                                            onPressed: () async {
                                              await Clipboard.setData(
                                                ClipboardData(
                                                  text: c.inviteCode,
                                                ),
                                              );
                                              if (context.mounted) {
                                                showSnackBar(
                                                  message: AppLocale.tr(
                                                    context,
                                                    LocaleKeys
                                                        .partnerCodeCopiedMsg,
                                                    'Partner code ${c.inviteCode} copied',
                                                    namedArgs: <String, String>{
                                                      'code': c.inviteCode,
                                                    },
                                                  ),
                                                  type: SnackBarType.SUCCESS,
                                                );
                                              }
                                            },
                                            child:
                                                AppLocale.tr(
                                                  context,
                                                  LocaleKeys.copyCodeAction,
                                                  'Copy code ${c.inviteCode}',
                                                  namedArgs: <String, String>{
                                                    'code': c.inviteCode,
                                                  },
                                                ).appText(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: secondaryColor,
                                                ),
                                          )
                                        else if (c.email.contains('@'))
                                          TextButton(
                                            onPressed: () async {
                                              final ApiResultStatus<dynamic>
                                              res = await CoParentRepo.instance
                                                  .sendInvitationEmail(
                                                    toEmail: c.email,
                                                    fromParentName:
                                                        AppLocale.tr(
                                                          context,
                                                          LocaleKeys
                                                              .yourCoParent,
                                                          'Your co-parent',
                                                        ),
                                                    childrenNames:
                                                        state.childName,
                                                    invitationId: c.id,
                                                  );
                                              if (context.mounted) {
                                                showSnackBar(
                                                  message: res is Data
                                                      ? AppLocale.tr(
                                                          context,
                                                          LocaleKeys
                                                              .invitationResentToast,
                                                          'Invitation resent',
                                                        )
                                                      : AppLocale.tr(
                                                          context,
                                                          LocaleKeys
                                                              .unableToResendInvite,
                                                          'Unable to resend invitation right now.',
                                                        ),
                                                  type: res is Data
                                                      ? SnackBarType.SUCCESS
                                                      : SnackBarType.ERROR,
                                                );
                                              }
                                            },
                                            child:
                                                AppLocale.tr(
                                                  context,
                                                  LocaleKeys.resendInviteButton,
                                                  'Resend invite',
                                                ).appText(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: secondaryColor,
                                                ),
                                          )
                                        else
                                          TextButton(
                                            onPressed: () async {
                                              final String link =
                                                  'https://lovingbrain.app/invite/${c.id}';
                                              await Clipboard.setData(
                                                ClipboardData(text: link),
                                              );
                                              if (context.mounted) {
                                                showSnackBar(
                                                  message: AppLocale.tr(
                                                    context,
                                                    LocaleKeys
                                                        .inviteLinkCopiedToast,
                                                    'Invite link copied to clipboard',
                                                  ),
                                                  type: SnackBarType.SUCCESS,
                                                );
                                              }
                                            },
                                            child:
                                                AppLocale.tr(
                                                  context,
                                                  LocaleKeys.copyInviteLinkBtn,
                                                  'Copy invite link',
                                                ).appText(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: secondaryColor,
                                                ),
                                          ),
                                        TextButton(
                                          onPressed: () async {
                                            await CoParentRepo.instance
                                                .cancelInvitation(
                                                  invitationId: c.id,
                                                );
                                            if (context.mounted) {
                                              context
                                                  .read<FamilyMenuCubit>()
                                                  .init();
                                            }
                                          },
                                          child:
                                              AppLocale.tr(
                                                context,
                                                LocaleKeys.cancel,
                                                'Cancel',
                                              ).appText(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: const Color(0xFFD96443),
                                              ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
                            20.spaceH,
                            InkWell(
                              onTap: () {
                                context.push(RoutePaths.familySharingConsent);
                              },
                              child: InfoBox.orange(
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.carePassPrivacyTitle,
                                  'You control what is shared',
                                ),
                                body: AppLocale.tr(
                                  context,
                                  LocaleKeys.familyPermissionsSafetyNote,
                                  'Change or remove access at any time. Nothing is shared until an invitation is accepted.',
                                ),
                              ),
                            ),
                            140.spaceH,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _buildBottomActions(context, state),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomActions(BuildContext context, FamilyMenuState state) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.only(
            top: 32.h,
            bottom: 32.h,
            left: 20.w,
            right: 20.w,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFFFEF8F4).withValues(alpha: 0.0),
                const Color(0xFFFEF8F4),
                const Color(0xFFFEF8F4),
              ],
              stops: const [0.0, 0.4, 1.0],
            ),
          ),
          child: state.isCurrentUserOwner
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    AppButton(
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.inviteACaregiverButton,
                        'Invite a caregiver',
                      ),
                      onTap: () async {
                        await openInviteCaregiverFlow(
                          context,
                          showEnterPartnerCodeLink: false,
                        );
                        if (context.mounted) {
                          context.read<FamilyMenuCubit>().init();
                        }
                      },
                    ),
                    10.spaceH,
                    AppButton(
                      title: AppLocale.tr(
                        context,
                        LocaleKeys.iHavePartnersCodeButton,
                        "I have my partner's code",
                      ),
                      backgroundColor: Colors.white,
                      borderColor: secondaryColor,
                      textColor: secondaryColor,
                      onTap: () async {
                        await showEnterPartnerCodeDialog(context);
                        if (context.mounted) {
                          context.read<FamilyMenuCubit>().init();
                        }
                      },
                    ),
                  ],
                )
              : AppButton(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.leaveFamilyTitle,
                    'Leave family',
                  ),
                  backgroundColor: Colors.white,
                  borderColor: const Color(0xFFD84315),
                  textColor: const Color(0xFFD84315),
                  onTap: () {
                    _showLeaveConfirmationDialog(context, state);
                  },
                ),
        ),
      ),
    );
  }

  void _showLeaveConfirmationDialog(
    BuildContext context,
    FamilyMenuState state,
  ) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(horizontal: 28.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 20.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52.w,
                  height: 52.w,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFEBEE),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.exit_to_app_rounded,
                    color: const Color(0xFFD84315),
                    size: 26.sp,
                  ),
                ),
                16.spaceH,
                AppLocale.tr(
                  dialogContext,
                  LocaleKeys.leaveFamilyConfirmTitle,
                  'Leave family?',
                ).appText(fontSize: 20, color: greyColor9, fraunces: true),
                8.spaceH,
                AppLocale.tr(
                  dialogContext,
                  LocaleKeys.leaveFamilyConfirmDesc,
                  "Are you sure you want to leave ${state.childName}'s profile? You will no longer see or log updates for this child.",
                  namedArgs: <String, String>{'childName': state.childName},
                ).appText(
                  fontSize: 14,
                  color: greyColor,
                  textAlign: TextAlign.center,
                  height: 1.4,
                ),
                20.spaceH,
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        height: 44.h,
                        padding: EdgeInsets.zero,
                        title: AppLocale.tr(
                          dialogContext,
                          LocaleKeys.cancel,
                          'Cancel',
                        ),
                        backgroundColor: const Color(0xFFF8F5F2),
                        borderColor: const Color(0xFFE9E2DC),
                        textColor: greyColor9,
                        onTap: () => Navigator.pop(dialogContext),
                      ),
                    ),
                    12.spaceW,
                    Expanded(
                      child: AppButton(
                        height: 44.h,
                        padding: EdgeInsets.zero,
                        title: AppLocale.tr(
                          dialogContext,
                          LocaleKeys.leaveAction,
                          'Leave',
                        ),
                        backgroundColor: const Color(0xFFD84315),
                        borderColor: const Color(0xFFD84315),
                        textColor: Colors.white,
                        onTap: () {
                          Navigator.pop(dialogContext);
                          context.read<FamilyMenuCubit>().leaveFamily();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

void showPrimaryParentInfoDialog(BuildContext context, String parentName) {
  showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (BuildContext dialogContext) {
      return Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(horizontal: 28.w),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 20.h),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52.w,
                  height: 52.w,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF3F2FE),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.shield_rounded,
                    color: const Color(0xFF665FCE),
                    size: 26.sp,
                  ),
                ),
                16.spaceH,
                AppLocale.tr(
                  dialogContext,
                  LocaleKeys.rolePrimaryParent,
                  'Primary Parent',
                ).appText(fontSize: 20, color: greyColor9, fraunces: true),
                10.spaceH,
                AppLocale.tr(
                  dialogContext,
                  LocaleKeys.primaryParentLockedDesc,
                  '$parentName is the primary parent and creator of this profile. Their permissions cannot be modified.',
                  namedArgs: <String, String>{'name': parentName},
                ).appText(
                  fontSize: 14,
                  color: greyColor,
                  textAlign: TextAlign.center,
                  height: 1.4,
                ),
                24.spaceH,
                AppButton(
                  height: 44.h,
                  padding: EdgeInsets.zero,
                  title: AppLocale.tr(
                    dialogContext,
                    LocaleKeys.energyBridgeExplainerGotIt,
                    'Got it',
                  ),
                  backgroundColor: primaryColor,
                  borderColor: primaryColor,
                  textColor: Colors.white,
                  onTap: () => Navigator.pop(dialogContext),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
