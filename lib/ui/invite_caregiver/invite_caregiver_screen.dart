import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';

import 'bloc/invite_caregiver_cubit.dart';
import 'bloc/invite_caregiver_state.dart';

/// Invite a Caregiver Screen matching Mockup 12 panel 3:
/// Phone number or email, relationship role, and granular pre-invite
/// access controls before sending.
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

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<InviteCaregiverCubit, InviteCaregiverState>(
      listener: (BuildContext context, InviteCaregiverState state) {
        state.sendStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (_) {
            EasyLoading.dismiss();
            showSnackBar(
              message: 'Invitation sent successfully',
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
              (key: 'sleep', label: 'Sleep updates', checked: state.allowSleep),
              (
                key: 'feeding',
                label: 'Feeding updates',
                checked: state.allowFeeding,
              ),
              (
                key: 'behaviour',
                label: 'Behaviour updates',
                checked: state.allowBehaviour,
              ),
              (
                key: 'health',
                label: 'Health updates',
                checked: state.allowHealth,
              ),
              (
                key: 'vaccination',
                label: 'Vaccination records',
                checked: state.allowVaccination,
              ),
              (
                key: 'plans',
                label: 'Upcoming visit reminders',
                checked: state.allowPlans,
              ),
              (
                key: 'essentials',
                label: 'Child essentials',
                checked: state.allowChildEssentials,
              ),
              (
                key: 'notes',
                label: 'Family notes',
                checked: state.allowFamilyNotes,
              ),
            ];

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        PhaseBHubHeader(
                          title: 'Invite a caregiver',
                          subtitle: 'Give access to the information they need.',
                          childName: state.childName,
                        ),
                        18.spaceH,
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
                            vertical: 6.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18.r),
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
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: 'Enter phone number or email',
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
                        'Their relationship to ${state.childName}'.appText(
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
                              <String>[
                                'Parent',
                                'Grandparent',
                                'Nanny',
                                'Other',
                              ].map((String role) {
                                final bool selected =
                                    state.selectedRole == role;
                                return GestureDetector(
                                  onTap: () => cubit.selectRole(role),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 14.w,
                                      vertical: 8.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? const Color(0xFFEEEBFC)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(22.r),
                                      border: Border.all(
                                        color: selected
                                            ? secondaryColor
                                            : const Color(0xFFE6DFD8),
                                      ),
                                    ),
                                    child: role.appText(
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
                              }).toList(),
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
                        'Select only what you want to share.'.appText(
                          fontSize: 12.5,
                          color: greyColor6,
                          textAlign: TextAlign.start,
                        ),
                        10.spaceH,
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20.r),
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
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 16.h),
                  child: AppButton(
                    padding: EdgeInsets.zero,
                    height: 50.h,
                    backgroundColor: const Color(0xFF4F467A),
                    borderColor: const Color(0xFF4F467A),
                    title: state.isSending ? 'Sending...' : 'Send invite',
                    onTap: state.isSending ? () {} : cubit.sendInvite,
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
