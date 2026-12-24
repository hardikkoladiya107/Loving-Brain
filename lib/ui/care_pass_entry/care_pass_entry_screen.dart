import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_loading_indicator.dart';
import 'package:loving_brain/ui/widget/app_text_field.dart';

import 'bloc/care_pass_entry_cubit.dart';
import 'bloc/care_pass_entry_state.dart';
import 'widgets/qr_partner_scanner_sheet.dart';

class CarePassEntryScreen extends StatefulWidget {
  const CarePassEntryScreen({
    super.key,
    this.fromOnboarding = false,
    this.initialCode = '',
  });

  final bool fromOnboarding;
  final String initialCode;

  @override
  State<CarePassEntryScreen> createState() => _CarePassEntryScreenState();
}

class _CarePassEntryScreenState extends State<CarePassEntryScreen> {
  late final TextEditingController _codeController;

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: widget.initialCode);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final CarePassEntryCubit cubit = context.read<CarePassEntryCubit>();
      await cubit.init(
        fromOnboarding: widget.fromOnboarding,
        initialCode: widget.initialCode,
      );
      if (mounted &&
          _codeController.text.isEmpty &&
          cubit.state.codeInput.isNotEmpty) {
        _codeController.text = cubit.state.codeInput;
      }
    });
  }

  @override
  void dispose() {
    if (EasyLoading.isShow) {
      unawaited(EasyLoading.dismiss(animation: false));
    }
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _openQrScanner(BuildContext context) async {
    final String? scanned = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => const QrPartnerScannerSheet(),
    );
    if (scanned != null && scanned.isNotEmpty && context.mounted) {
      context.read<CarePassEntryCubit>().updateCodeInput(scanned);
      _codeController.text = context.read<CarePassEntryCubit>().state.codeInput;
      await context.read<CarePassEntryCubit>().previewCode(
        context.read<CarePassEntryCubit>().state.codeInput,
      );
    }
  }

  void _finishFlow(BuildContext context) {
    if (widget.fromOnboarding) {
      context.go(RoutePaths.base);
    } else if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(RoutePaths.base);
    }
  }

  Future<void> _confirmUnlinkClinic(
    BuildContext context,
    String clinicName,
  ) async {
    final CarePassEntryCubit cubit = context.read<CarePassEntryCubit>();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
          ),
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AppLocale.tr(
                  context,
                  LocaleKeys.unlinkClinicConfirmTitle,
                  'Unlink $clinicName?',
                  namedArgs: <String, String>{'clinicName': clinicName},
                ).appText(fontSize: 20, fraunces: true, color: darkBlue),
                10.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.unlinkClinicConfirmBody,
                  'Removing this clinic relationship may end clinic-sponsored program access. Your child logs, Journey history, and Brainy notes stay saved.',
                ).appText(fontSize: 13, color: greyColor6, height: 1.4),
                20.spaceH,
                AppButton(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.yesUnlinkClinicBtn,
                    'Yes, unlink clinic',
                  ),
                  backgroundColor: const Color(0xFFD84315),
                  borderColor: const Color(0xFFD84315),
                  onTap: () => Navigator.of(dialogContext).pop(true),
                ),
                10.spaceH,
                AppButton(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.keepClinicLinkedBtn,
                    'Keep clinic linked',
                  ),
                  backgroundColor: const Color(0xFFF8F5F2),
                  borderColor: const Color(0xFFE9E2DC),
                  textColor: greyColor9,
                  onTap: () => Navigator.of(dialogContext).pop(false),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (confirmed == true && context.mounted) {
      await cubit.unlinkClinic();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CarePassEntryCubit, CarePassEntryState>(
      listener: (BuildContext context, CarePassEntryState state) {
        state.previewStatus.whenOrNull(
          loading: () => EasyLoading.show(
            status: AppLocale.tr(
              context,
              LocaleKeys.checkingClinicInviteLoading,
              'Checking clinic invite...',
            ),
          ),
          data: (_) {
            EasyLoading.dismiss();
          },
          error: (Exception error) {
            EasyLoading.dismiss();
            if (_codeController.text != state.codeInput) {
              _codeController.text = state.codeInput;
            }
            final String msg = error.toString().replaceAll('Exception: ', '');
            showSnackBar(
              message: msg.isNotEmpty
                  ? msg
                  : AppLocale.tr(
                      context,
                      LocaleKeys.carePassInvalidOrExpiredStayNormal,
                      'This clinic invite link is invalid or expired. You can continue using Loving Brain normally.',
                    ),
              type: SnackBarType.ERROR,
            );
          },
        );

        state.submitStatus.whenOrNull(
          loading: () => EasyLoading.show(
            status: AppLocale.tr(
              context,
              LocaleKeys.checkingCarePassLoading,
              'Checking Care Pass...',
            ),
          ),
          data: (dynamic msg) {
            EasyLoading.dismiss();
            showSnackBar(
              message:
                  msg?.toString() ??
                  AppLocale.tr(
                    context,
                    LocaleKeys.yourCarePassIsActive,
                    'Your Care Pass is active',
                  ),
              type: SnackBarType.SUCCESS,
            );
            if (widget.fromOnboarding || widget.initialCode.trim().isNotEmpty) {
              _finishFlow(context);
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

        state.personalPassStatus.whenOrNull(
          loading: () => EasyLoading.show(
            status: AppLocale.tr(
              context,
              LocaleKeys.activatingPassLoading,
              'Activating pass...',
            ),
          ),
          data: (dynamic msg) {
            EasyLoading.dismiss();
            showSnackBar(
              message:
                  msg?.toString() ??
                  AppLocale.tr(
                    context,
                    LocaleKeys.personalCarePassActiveStatus,
                    'Personal Care Pass is active',
                  ),
              type: SnackBarType.SUCCESS,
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

        state.unlinkStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic msg) {
            EasyLoading.dismiss();
            showSnackBar(
              message:
                  msg?.toString() ??
                  AppLocale.tr(
                    context,
                    LocaleKeys.clinicUnlinkedToast,
                    'Clinic unlinked',
                  ),
              type: SnackBarType.SUCCESS,
            );
            if (context.canPop()) {
              context.pop(true);
            } else {
              context.go(RoutePaths.base);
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
      builder: (BuildContext context, CarePassEntryState state) {
        final CarePassEntryCubit cubit = context.read<CarePassEntryCubit>();
        final CarePartnerSnapshot? snap = state.snapshot;
        final ClinicPartnerModel? currentClinic =
            state.activatedClinic ?? snap?.clinicPartner;
        final CarePassModel? pass = snap?.carePass;
        final bool hasActiveSponsored =
            pass != null && pass.hasFullProgramAccess();
        final bool isClinicLinked =
            (state.isActivatedBannerVisible && currentClinic != null) ||
            (snap != null && snap.isLinkedToClinic && currentClinic != null);
        final bool showConfirmationMode =
            !isClinicLinked && state.previewClinic != null;

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 10.h,
                  ),
                  child: Row(
                    children: <Widget>[
                      if (!widget.fromOnboarding)
                        InkWell(
                          onTap: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(RoutePaths.base);
                            }
                          },
                          child: Container(
                            padding: EdgeInsets.all(8.r),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_back,
                              color: darkBlue,
                              size: 22.sp,
                            ),
                          ),
                        ),
                      const Spacer(),
                      if (widget.fromOnboarding &&
                          !state.isActivatedBannerVisible &&
                          !showConfirmationMode)
                        TextButton(
                          onPressed: () async {
                            await cubit.declinePendingInvite();
                            if (context.mounted) {
                              _finishFlow(context);
                            }
                          },
                          child:
                              AppLocale.tr(
                                context,
                                LocaleKeys.notNow,
                                'Not now',
                              ).appText(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: greyColor6,
                              ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        8.spaceH,
                        InfoChip(
                          chipTitle: AppLocale.tr(
                            context,
                            LocaleKeys.carePassUpper,
                            'CARE PASS',
                          ),
                        ),
                        12.spaceH,
                        (isClinicLinked
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.yourClinicCarePartnerHeading,
                                    'Your Clinic Care Partner',
                                  )
                                : showConfirmationMode
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.connectYourClinicTitle,
                                    'Connect your clinic',
                                  )
                                : AppLocale.tr(
                                    context,
                                    LocaleKeys.doYouHaveCarePassQuestion,
                                    'Do you have a Clinic or Hospital Care Pass?',
                                  ))
                            .appText(
                              fontSize: 28,
                              fraunces: true,
                              color: darkBlue,
                              textAlign: TextAlign.start,
                              height: 1.15,
                            ),
                        10.spaceH,
                        (isClinicLinked
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.linkedCarePassIntroDesc,
                                    'Your pediatrician or clinic Care Pass is linked below. Open Care Timeline for visits and schedules, or unlink anytime without losing any family history.',
                                  )
                                : showConfirmationMode
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.connectYourClinicSubtitle,
                                    'Your pediatrician invited your family to a free Loving Brain Care Pass.',
                                  )
                                : AppLocale.tr(
                                    context,
                                    LocaleKeys.enterOrScanPartnerCodeDesc,
                                    'Enter or scan the partner code from your pediatrician to unlock Care Pass clinic features—without losing any existing history.',
                                  ))
                            .appText(
                              fontSize: 14,
                              color: greyColor6,
                              textAlign: TextAlign.start,
                              height: 1.45,
                            ),
                        20.spaceH,
                        if ((state.loadStatus is Loging && snap == null) ||
                            state.previewStatus is Loging)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(child: AppLoadingIndicator()),
                          ),
                        if (state.isActivatedBannerVisible &&
                            currentClinic != null) ...<Widget>[
                          _buildConfirmedBanner(context, currentClinic, pass),
                          20.spaceH,
                        ] else if (snap != null &&
                            snap.isLinkedToClinic &&
                            currentClinic != null) ...<Widget>[
                          _buildExistingClinicCard(
                            context,
                            currentClinic,
                            pass!,
                          ),
                          20.spaceH,
                        ],
                        if (showConfirmationMode)
                          _buildClinicPreviewCard(
                            context,
                            cubit,
                            state,
                            state.previewClinic!,
                          )
                        else if (!isClinicLinked ||
                            (pass?.effectiveStatus() ==
                                    CarePassStatus.expired &&
                                !state.isActivatedBannerVisible))
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(18.w),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24.r),
                              border: Border.all(
                                color: const Color(0xFFF0E9E2),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.clinicOrHospitalPartnerCodeLabel,
                                  'Clinic or Hospital Partner Code',
                                ).appText(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: darkBlue,
                                  textAlign: TextAlign.start,
                                ),
                                12.spaceH,
                                AppTextField(
                                  controller: _codeController,
                                  title: AppLocale.tr(
                                    context,
                                    LocaleKeys.partnerCodeTitle,
                                    'Partner Code',
                                  ),
                                  hint: AppLocale.tr(
                                    context,
                                    LocaleKeys.partnerCodeExampleHint,
                                    'e.g. KOCHI-ARUN150',
                                  ),
                                  error: state.codeError,
                                  border: Border.all(
                                    color: state.codeError.isNotEmpty
                                        ? Colors.red
                                        : secondaryColor.withValues(alpha: 0.4),
                                  ),
                                  borderRadius: BorderRadius.circular(18.r),
                                  onChanged: cubit.updateCodeInput,
                                ),
                                12.spaceH,
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      flex: 4,
                                      child: AppButton(
                                        padding: EdgeInsets.zero,
                                        height: 48.h,
                                        backgroundColor: const Color(
                                          0xFFF3F2FF,
                                        ),
                                        borderColor: secondaryColor.withValues(
                                          alpha: 0.35,
                                        ),
                                        textColor: secondaryColor,
                                        widget: Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 10.w,
                                          ),
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: <Widget>[
                                                Icon(
                                                  Icons.qr_code_scanner_rounded,
                                                  size: 17.sp,
                                                  color: secondaryColor,
                                                ),
                                                6.spaceW,
                                                AppLocale.tr(
                                                  context,
                                                  LocaleKeys.scanQrBtn,
                                                  'Scan QR',
                                                ).appText(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700,
                                                  color: secondaryColor,
                                                  maxLines: 1,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        onTap: () => _openQrScanner(context),
                                      ),
                                    ),
                                    10.spaceW,
                                    Expanded(
                                      flex: 6,
                                      child: AppButton(
                                        padding: EdgeInsets.zero,
                                        height: 48.h,
                                        widget: Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 10.w,
                                          ),
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child:
                                                AppLocale.tr(
                                                  context,
                                                  LocaleKeys
                                                      .activateCarePassBtn,
                                                  'Activate Care Pass',
                                                ).appText(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                  maxLines: 1,
                                                ),
                                          ),
                                        ),
                                        onTap: cubit.redeemCode,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        16.spaceH,
                        if (!widget.fromOnboarding &&
                            !showConfirmationMode &&
                            !hasActiveSponsored &&
                            PilotFeatureFlags.instance.enablePaidSubscriptions)
                          _buildPersonalPassCard(context, cubit),
                        24.spaceH,
                      ],
                    ),
                  ),
                ),
                if (showConfirmationMode)
                  Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        AppButton(
                          padding: EdgeInsets.zero,
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.activateCarePassBtn,
                            'Activate Care Pass',
                          ),
                          onTap: cubit.redeemCode,
                        ),
                        6.spaceH,
                        TextButton(
                          onPressed: () async {
                            await cubit.declinePendingInvite();
                            if (context.mounted) {
                              _finishFlow(context);
                            }
                          },
                          child:
                              AppLocale.tr(
                                context,
                                LocaleKeys.notNow,
                                'Not now',
                              ).appText(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: greyColor6,
                              ),
                        ),
                      ],
                    ),
                  )
                else if (widget.fromOnboarding)
                  Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
                    child: AppButton(
                      padding: EdgeInsets.zero,
                      title: state.isActivatedBannerVisible
                          ? AppLocale.tr(
                              context,
                              LocaleKeys.continueBtn,
                              'Continue',
                            )
                          : AppLocale.tr(context, LocaleKeys.notNow, 'Not now'),
                      backgroundColor: state.isActivatedBannerVisible
                          ? primaryColor
                          : Colors.white,
                      borderColor: state.isActivatedBannerVisible
                          ? primaryColor
                          : const Color(0xFFE6DFD8),
                      textColor: state.isActivatedBannerVisible
                          ? Colors.white
                          : darkBlue,
                      onTap: () async {
                        if (!state.isActivatedBannerVisible) {
                          await cubit.declinePendingInvite();
                        }
                        if (context.mounted) {
                          _finishFlow(context);
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildClinicPreviewCard(
    BuildContext context,
    CarePassEntryCubit cubit,
    CarePassEntryState state,
    ClinicPartnerModel clinic,
  ) {
    final String childDisplayName = state.selectedChildName.isNotEmpty
        ? state.selectedChildName
        : AppLocale.tr(context, LocaleKeys.child, 'Child');
    final String localeCode = Localizations.localeOf(context).languageCode;
    final String validUntilText = state.previewExpiresAt != null
        ? AppLocale.tr(
            context,
            LocaleKeys.carePassValidUntil,
            'Valid until {date}',
            namedArgs: <String, String>{
              'date': DateFormat(
                'd MMM yyyy',
                localeCode,
              ).format(state.previewExpiresAt!),
            },
          )
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(18.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: const Color(0xFFEFE7DF)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 44.w,
                    height: 44.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4DC),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Icon(
                      Icons.local_hospital_rounded,
                      color: const Color(0xFFD98200),
                      size: 22.sp,
                    ),
                  ),
                  12.spaceW,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        clinic.name.appText(
                          fontSize: 18,
                          fraunces: true,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                        if (clinic.location.isNotEmpty) ...<Widget>[
                          3.spaceH,
                          clinic.location.appText(
                            fontSize: 13,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              14.spaceH,
              const Divider(height: 1, color: Color(0xFFF1EAE3)),
              14.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.carePassChildPrefix,
                'Child: {childName}',
                namedArgs: <String, String>{'childName': childDisplayName},
              ).appText(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              if (state.children.length > 1) ...<Widget>[
                10.spaceH,
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: state.children.map((ChildModel child) {
                    final String id = child.reference?.id ?? '';
                    final bool selected =
                        id.isNotEmpty && id == state.selectedChildId;
                    return InkWell(
                      onTap: () => cubit.selectChild(child),
                      borderRadius: BorderRadius.circular(16.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 7.h,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? secondaryColor.withValues(alpha: 0.12)
                              : const Color(0xFFF9F6F3),
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(
                            color: selected
                                ? secondaryColor
                                : const Color(0xFFE7DFD7),
                          ),
                        ),
                        child:
                            (child.childName ??
                                    AppLocale.tr(
                                      context,
                                      LocaleKeys.child,
                                      'Child',
                                    ))
                                .appText(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: selected ? secondaryColor : darkBlue,
                                ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              if (validUntilText.isNotEmpty) ...<Widget>[
                8.spaceH,
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF7EF),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: validUntilText.appText(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: greenColor,
                    textAlign: TextAlign.start,
                  ),
                ),
              ],
              16.spaceH,
              '${AppLocale.tr(context, LocaleKeys.carePassIncludedTitle, 'Included in your Care Pass')}:'
                  .appText(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                  ),
              10.spaceH,
              _buildCheckItem(
                AppLocale.tr(
                  context,
                  LocaleKeys.carePassBenefitOpd,
                  'Direct OPD booking',
                ),
              ),
              8.spaceH,
              _buildCheckItem(
                AppLocale.tr(
                  context,
                  LocaleKeys.carePassBenefitReminders,
                  'Vaccination reminders',
                ),
              ),
              8.spaceH,
              _buildCheckItem(
                AppLocale.tr(
                  context,
                  LocaleKeys.carePassBenefitPreOpd,
                  'Pre-OPD summaries you approve',
                ),
              ),
            ],
          ),
        ),
        14.spaceH,
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F2FF),
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: secondaryColor.withValues(alpha: 0.2)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.lock_outline_rounded,
                color: secondaryColor,
                size: 18.sp,
              ),
              10.spaceW,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppLocale.tr(
                      context,
                      LocaleKeys.carePassPrivacyTitle,
                      'You control what is shared',
                    ).appText(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    3.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.carePassPrivacySubtitle,
                      'Your logs and Brainy chats are never shared automatically.',
                    ).appText(
                      fontSize: 12,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                      height: 1.35,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCheckItem(String label) {
    return Row(
      children: <Widget>[
        Container(
          width: 20.w,
          height: 20.w,
          decoration: const BoxDecoration(
            color: Color(0xFFEAF7EF),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.check_rounded, color: greenColor, size: 13.sp),
        ),
        10.spaceW,
        Expanded(
          child: label.appText(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: greyColor9,
            textAlign: TextAlign.start,
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmedBanner(
    BuildContext context,
    ClinicPartnerModel clinic,
    CarePassModel? pass,
  ) {
    final String localeCode = Localizations.localeOf(context).languageCode;
    final String validUntil = pass?.expiresAt != null
        ? AppLocale.tr(
            context,
            LocaleKeys.carePassValidUntil,
            'Valid until {date}',
            namedArgs: <String, String>{
              'date': DateFormat(
                'd MMM yyyy',
                localeCode,
              ).format(pass!.expiresAt!),
            },
          )
        : AppLocale.tr(
            context,
            LocaleKeys.sponsoredProgramAccessUnlocked,
            'Sponsored 0-3 program access unlocked',
          );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF7EF),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: const Color(0xFF9ED5B5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.verified_rounded, color: greenColor, size: 24.sp),
              10.spaceW,
              Expanded(
                child:
                    AppLocale.tr(
                      context,
                      LocaleKeys.yourCarePassIsActive,
                      'Your Care Pass is active',
                    ).appText(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
              ),
            ],
          ),
          8.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.linkedCarePartnerName,
            'Linked Care Partner: ${clinic.name}',
            namedArgs: <String, String>{'name': clinic.name},
          ).appText(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: greyColor9,
            textAlign: TextAlign.start,
          ),
          if (clinic.location.isNotEmpty) ...<Widget>[
            4.spaceH,
            clinic.location.appText(
              fontSize: 13,
              color: greyColor6,
              textAlign: TextAlign.start,
            ),
          ],
          6.spaceH,
          validUntil.appText(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: greenColor,
            textAlign: TextAlign.start,
          ),
          if (!widget.fromOnboarding) ...<Widget>[
            12.spaceH,
            _buildClinicActionsRow(context, clinic.name),
          ],
        ],
      ),
    );
  }

  Widget _buildClinicActionsRow(BuildContext context, String clinicName) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Flexible(
          child: TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () async {
              await context.push(RoutePaths.careTimeline);
              if (context.mounted) {
                context.read<CarePassEntryCubit>().refreshSnapshot();
              }
            },
            child:
                AppLocale.tr(
                  context,
                  LocaleKeys.openCareTimelineBtn,
                  'Open Care Timeline',
                ).appText(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                ),
          ),
        ),
        8.spaceW,
        Flexible(
          child: TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => _confirmUnlinkClinic(context, clinicName),
            child:
                AppLocale.tr(
                  context,
                  LocaleKeys.unlinkClinicBtn,
                  'Unlink clinic',
                ).appText(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFD84315),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                ),
          ),
        ),
      ],
    );
  }

  Widget _buildExistingClinicCard(
    BuildContext context,
    ClinicPartnerModel clinic,
    CarePassModel pass,
  ) {
    final CarePassStatus eff = pass.effectiveStatus();
    final String statusLabel = eff == CarePassStatus.expiringSoon
        ? AppLocale.tr(
            context,
            LocaleKeys.passExpiringSoon,
            'Pass Expiring Soon',
          )
        : (eff == CarePassStatus.expired
              ? AppLocale.tr(
                  context,
                  LocaleKeys.sponsoredPassExpiredLabel,
                  'Sponsored Pass Expired',
                )
              : AppLocale.tr(context, LocaleKeys.activeStatusBadge, 'Active'));
    final String localeCode = Localizations.localeOf(context).languageCode;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: const Color(0xFFE6DFD8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InfoChip(chipTitle: statusLabel),
          10.spaceH,
          clinic.name.appText(
            fontSize: 18,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          if (clinic.location.isNotEmpty) ...<Widget>[
            4.spaceH,
            clinic.location.appText(
              fontSize: 13,
              color: greyColor6,
              textAlign: TextAlign.start,
            ),
          ],
          if (pass.expiresAt != null) ...<Widget>[
            6.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.carePassValidUntil,
              'Valid until {date}',
              namedArgs: <String, String>{
                'date': DateFormat(
                  'd MMM yyyy',
                  localeCode,
                ).format(pass.expiresAt!),
              },
            ).appText(
              fontSize: 13,
              color: secondaryColor,
              fontWeight: FontWeight.w600,
              textAlign: TextAlign.start,
            ),
          ],
          12.spaceH,
          _buildClinicActionsRow(context, clinic.name),
        ],
      ),
    );
  }

  Widget _buildPersonalPassCard(
    BuildContext context,
    CarePassEntryCubit cubit,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F2FF),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: secondaryColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InfoChip(
            chipTitle: AppLocale.tr(
              context,
              LocaleKeys.personalCarePassUpper,
              'PERSONAL CARE PASS',
            ),
          ),
          10.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.unlockAllProgramsYourselfTitle,
            'Unlock all 0-3 programs yourself',
          ).appText(
            fontSize: 18,
            fraunces: true,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.noClinicCodeActivatePersonalDesc,
            'No clinic code? Activate a Personal Care Pass for 6 months of full Foundations & Growth programs while keeping any linked pediatrician visible.',
          ).appText(
            fontSize: 13,
            color: greyColor6,
            textAlign: TextAlign.start,
            height: 1.4,
          ),
          14.spaceH,
          AppButton(
            padding: EdgeInsets.zero,
            height: 48.h,
            title: AppLocale.tr(
              context,
              LocaleKeys.getPersonalCarePassBtn,
              'Get Personal Care Pass',
            ),
            backgroundColor: secondaryColor,
            borderColor: secondaryColor,
            onTap: cubit.activatePersonalPass,
          ),
        ],
      ),
    );
  }
}
