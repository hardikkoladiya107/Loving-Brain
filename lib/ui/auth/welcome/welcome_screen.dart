import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/base_button.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  String _selectedCode = 'en';
  String _invitedClinicName = '';

  @override
  void initState() {
    super.initState();
    _selectedCode = AppLocale.optionFor(
      AppLocale.savedCanonicalLanguage(),
    ).code;
    _invitedClinicName =
        (preferences.getString(SharedPreference.pendingPartnerClinicName) ?? '')
            .trim();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPendingClinicInvitation();
    });
  }

  Future<void> _loadPendingClinicInvitation() async {
    final String pendingCode =
        (preferences.getString(SharedPreference.pendingPartnerCode) ?? '')
            .trim();
    if (pendingCode.isEmpty) {
      return;
    }
    final ApiResultStatus<PartnerCodePreviewResult> result =
        await CarePartnerRepo.instance.previewPartnerCode(
          code: pendingCode,
          cachePendingPreview: true,
        );
    if (!mounted) {
      return;
    }
    if (result is Data<PartnerCodePreviewResult>) {
      final PartnerCodePreviewResult preview = result.data;
      if (preview.ok &&
          preview.clinicPartner != null &&
          preview.clinicPartner!.name.trim().isNotEmpty) {
        setState(() {
          _invitedClinicName = preview.clinicPartner!.name.trim();
        });
      } else if (preview.reason != 'unavailable') {
        setState(() {
          _invitedClinicName = '';
        });
        showSnackBar(
          message: AppLocale.tr(
            context,
            LocaleKeys.carePassInvalidOrExpiredStayNormal,
            'This Clinic Care Pass invitation is invalid or expired. Continuing in normal mode.',
          ),
          type: SnackBarType.None,
        );
      }
    }
  }

  Future<void> _onSelectLanguage(AppLanguageOption option) async {
    setState(() {
      _selectedCode = option.code;
    });
    await AppLocale.apply(context, option.code);
  }

  @override
  Widget build(BuildContext context) {
    final List<AppLanguageOption> options = AppLocale.supportedOptions;

    return Scaffold(
      backgroundColor: const Color(0xFFFEF8F4),
      body: Stack(
        children: <Widget>[
          Positioned(
            left: -180.w,
            top: -160.h,
            child: IgnorePointer(
              child: Container(
                width: 420.w,
                height: 420.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      const Color(0xFFFFD8CC).withValues(alpha: 0.75),
                      const Color(0xFFFFD8CC).withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: -140.w,
            bottom: -140.h,
            child: IgnorePointer(
              child: Container(
                width: 340.w,
                height: 340.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      const Color(0xFFF3ECFF).withValues(alpha: 0.75),
                      const Color(0xFFF3ECFF).withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Column(
                            children: <Widget>[
                              16.spaceH,
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Assets.v2.icons.icAppIconSvg.svg(
                                    height: 48.h,
                                    width: 48.w,
                                  ),
                                  10.spaceW,
                                  Assets.v2.icons.icLovingBrainText2.svg(
                                    height: 34.h,
                                  ),
                                ],
                              ),
                              if (_invitedClinicName.isNotEmpty) ...<Widget>[
                                16.spaceH,
                                _ClinicInvitationBanner(
                                  clinicName: _invitedClinicName,
                                ),
                              ],
                              16.spaceH,
                              Image.asset(
                                Assets.v2.images.imgLuma.path,
                                height: 185.h,
                                fit: BoxFit.contain,
                              ),
                              12.spaceH,
                              LocaleKeys.welcomeHeadline.isNotEmpty
                                  ? AppLocale.tr(
                                      context,
                                      LocaleKeys.welcomeHeadline,
                                      'Understand patterns.',
                                    ).appText(
                                      fraunces: true,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      color: darkBlue,
                                      height: 1.12,
                                    )
                                  : const SizedBox.shrink(),
                              6.spaceH,
                              AppLocale.tr(
                                context,
                                LocaleKeys.welcomeSubtitle,
                                'Know what to try next.',
                              ).appText(fontSize: 15, color: greyColor6),
                            ],
                          ),
                          20.spaceH,
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              AppLocale.tr(
                                context,
                                LocaleKeys.chooseYourLanguage,
                                'Choose your language',
                              ).appText(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: darkBlue,
                                textAlign: TextAlign.start,
                              ),
                              10.spaceH,
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: _LanguageOptionCard(
                                      option: options[0],
                                      isSelected:
                                          _selectedCode == options[0].code,
                                      onTap: () =>
                                          _onSelectLanguage(options[0]),
                                    ),
                                  ),
                                  10.spaceW,
                                  Expanded(
                                    child: _LanguageOptionCard(
                                      option: options[1],
                                      isSelected:
                                          _selectedCode == options[1].code,
                                      onTap: () =>
                                          _onSelectLanguage(options[1]),
                                    ),
                                  ),
                                ],
                              ),
                              10.spaceH,
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: _LanguageOptionCard(
                                      option: options[2],
                                      isSelected:
                                          _selectedCode == options[2].code,
                                      onTap: () =>
                                          _onSelectLanguage(options[2]),
                                    ),
                                  ),
                                  10.spaceW,
                                  Expanded(
                                    child: _LanguageOptionCard(
                                      option: options[3],
                                      isSelected:
                                          _selectedCode == options[3].code,
                                      onTap: () =>
                                          _onSelectLanguage(options[3]),
                                    ),
                                  ),
                                ],
                              ),
                              20.spaceH,
                              AppButton(
                                padding: EdgeInsets.zero,
                                height: 52.h,
                                backgroundColor: const Color(0xFFC85B40),
                                borderColor: const Color(0xFFC85B40),
                                title: AppLocale.tr(
                                  context,
                                  LocaleKeys.getStarted,
                                  'Get Started',
                                ),
                                onTap: () {
                                  context.push(RoutePaths.register);
                                },
                              ),
                              14.spaceH,
                              Center(
                                child: BaseButton(
                                  onTap: () {
                                    context.push(RoutePaths.register);
                                  },
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 6.h,
                                      horizontal: 12.w,
                                    ),
                                    child:
                                        AppLocale.tr(
                                          context,
                                          LocaleKeys.alreadyHaveAnAccountLink,
                                          'I already have an account',
                                        ).appText(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: darkBlue,
                                        ),
                                  ),
                                ),
                              ),
                              12.spaceH,
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ClinicInvitationBanner extends StatelessWidget {
  const _ClinicInvitationBanner({required this.clinicName});

  final String clinicName;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFE7DFD8)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5EE),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(
              Icons.local_hospital_outlined,
              color: const Color(0xFF287D55),
              size: 20.sp,
            ),
          ),
          12.spaceW,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppLocale.tr(
                  context,
                  LocaleKeys.invitedByClinicLabel,
                  "You've been invited by",
                ).appText(
                  fontSize: 12,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                ),
                2.spaceH,
                clinicName.appText(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageOptionCard extends StatelessWidget {
  const _LanguageOptionCard({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final AppLanguageOption option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: BaseButton(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: BoxConstraints(minHeight: 62.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFBEBB3) : Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFFB38E39)
                  : const Color(0xFFE6DFD8),
              width: isSelected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    option.nativeLabel.appText(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (option.englishSubtitle.isNotEmpty) ...<Widget>[
                      2.spaceH,
                      option.englishSubtitle.appText(
                        fontSize: 12,
                        color: greyColor6,
                        textAlign: TextAlign.start,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              8.spaceW,
              Container(
                width: 20.w,
                height: 20.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF7B571A)
                        : const Color(0xFFBDB6AF),
                    width: 1.6,
                  ),
                ),
                child: isSelected
                    ? Center(
                        child: Container(
                          width: 10.w,
                          height: 10.w,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF7B571A),
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
