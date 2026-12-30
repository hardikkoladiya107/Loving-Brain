import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/co_parent_invitation_helpers.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_text_field.dart';
import 'package:loving_brain/ui/widget/base_button.dart';
import 'package:loving_brain/ui/widget/text_controller_scope.dart';

import 'bloc/onboarding_cubit.dart';
import 'bloc/onboarding_state.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.addAnotherChild = false,
    this.editConcerns = false,
    this.initialConcerns = const <String>[],
  });

  /// Reuses the child details step for a parent who is already onboarded.
  final bool addAnotherChild;

  /// Reuses the concerns step so an existing child profile can change
  /// routines without walking the rest of onboarding.
  final bool editConcerns;
  final List<String> initialConcerns;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController _pageController;
  late final TextEditingController _nameController;
  late final TextEditingController _childNameController;
  late final OnboardingCubit _cubit;

  static const int _totalPages = 2;
  static const int _childFlowStartPage = 1;
  static const Color _accentTerracotta = Color(0xFFC85B40);
  static const Color _accentPurple = Color(0xFF6560CA);

  static const List<({String canonical, String labelKey, String fallback})>
  _roles = <({String canonical, String labelKey, String fallback})>[
    (canonical: 'Mother', labelKey: LocaleKeys.roleMother, fallback: 'Mother'),
    (canonical: 'Father', labelKey: LocaleKeys.roleFather, fallback: 'Father'),
    (
      canonical: 'Guardian',
      labelKey: LocaleKeys.roleGuardian,
      fallback: 'Guardian',
    ),
    (
      canonical: 'Caregiver',
      labelKey: LocaleKeys.roleCaregiver,
      fallback: 'Caregiver',
    ),
  ];

  static const List<({String canonical, String labelKey, String fallback})>
  _genders = <({String canonical, String labelKey, String fallback})>[
    (canonical: 'Boy', labelKey: LocaleKeys.genderBoy, fallback: 'Boy'),
    (canonical: 'Girl', labelKey: LocaleKeys.genderGirl, fallback: 'Girl'),
    (
      canonical: 'Prefer not to say',
      labelKey: LocaleKeys.genderPreferNotToSay,
      fallback: 'Prefer not to say',
    ),
  ];

  int get _flowPageCount {
    if (widget.editConcerns ||
        widget.addAnotherChild ||
        _cubit.skipChildSetup) {
      return 1;
    }
    return _totalPages;
  }

  int get _firstFlowPage {
    if (widget.editConcerns) {
      return 1;
    }
    return widget.addAnotherChild ? _childFlowStartPage : 0;
  }

  int get _lastFlowPage {
    if (widget.editConcerns) {
      return 1;
    }
    if (widget.addAnotherChild) {
      return _childFlowStartPage;
    }
    if (_cubit.skipChildSetup) {
      return 0;
    }
    return _totalPages - 1;
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _cubit = context.read<OnboardingCubit>();
    if (widget.addAnotherChild) {
      _cubit.beginAddAnotherChild();
    } else if (widget.editConcerns) {
      _cubit.beginEditConcerns(widget.initialConcerns);
    } else {
      _cubit.init();
    }
    _nameController = TextEditingController(text: _cubit.state.parentName);
    _childNameController = TextEditingController(text: _cubit.state.childName);

    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted) {
        return;
      }
      if (_nameController.text != _cubit.state.parentName) {
        _nameController.text = _cubit.state.parentName;
      }
      if (_childNameController.text != _cubit.state.childName) {
        _childNameController.text = _cubit.state.childName;
      }
      if (!widget.addAnotherChild &&
          !widget.editConcerns &&
          _pageController.hasClients) {
        final int targetPage = _cubit.state.currentPage.clamp(
          0,
          _flowPageCount - 1,
        );
        if (targetPage != _cubit.state.currentPage) {
          _cubit.onPageChanged(targetPage);
        }
        if (targetPage > 0) {
          _pageController.jumpToPage(targetPage);
        }
      }
    });
  }

  @override
  void dispose() {
    if ((widget.addAnotherChild || widget.editConcerns) && !_cubit.isClosed) {
      _cubit.reset();
    }
    _pageController.dispose();
    _nameController.dispose();
    _childNameController.dispose();
    super.dispose();
  }

  void _onNextTap(OnboardingState state) {
    final bool isValid = _cubit.validateCurrentPage();
    if (!isValid) {
      return;
    }

    if (state.currentPage < _lastFlowPage) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    } else if (widget.addAnotherChild) {
      _cubit.addAnotherChild();
    } else if (widget.editConcerns) {
      AppBackButton.popOrHome(
        context,
        result: List<String>.from(_cubit.state.concerns),
      );
    } else {
      _cubit.completeOnboarding();
    }
  }

  Future<void> _onBackTap(OnboardingState state) async {
    if (state.currentPage > _firstFlowPage) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    } else if (widget.addAnotherChild || widget.editConcerns) {
      AppBackButton.popOrHome(context);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.read<OnboardingCubit>().reset();
      await AuthRepo.instance.logout();
      if (!mounted) {
        return;
      }
      context.go(RoutePaths.welcome);
    }
  }

  Future<void> _pickChildDob(BuildContext context) async {
    final OnboardingCubit cubit = context.read<OnboardingCubit>();
    final bool isEdd = cubit.state.isExpectedDueDate;
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime firstDate = isEdd ? today : DateTime(2010);
    final DateTime lastDate = isEdd
        ? DateTime(now.year + 1, now.month, now.day)
        : today;
    final DateTime defaultDate = isEdd
        ? today.add(const Duration(days: 60))
        : DateTime(now.year - 2, 6, 15);
    DateTime initialDate = cubit.state.childDob ?? defaultDate;
    if (initialDate.isBefore(firstDate)) {
      initialDate = firstDate;
    } else if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDatePickerMode: (!isEdd && cubit.state.childDob == null)
          ? DatePickerMode.year
          : DatePickerMode.day,
      builder: (BuildContext ctx, Widget? child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _accentTerracotta,
              onPrimary: Colors.white,
              onSurface: greyColor9,
            ),
          ),
          child: child ?? const SizedBox(),
        );
      },
    );

    if (picked != null && context.mounted) {
      final String formatted = AppLocale.formatDate(
        picked,
        'dd / MM / yyyy',
        context: context,
      );
      cubit.updateChildDob(formattedDate: formatted, dob: picked);
    }
  }

  void _showEnterInviteCodeDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (BuildContext dialogContext) {
        return TextControllerScope(
          initialTexts: const <String>[''],
          builder: (BuildContext scopeCtx, List<TextEditingController> controllers) {
            final TextEditingController codeController = controllers.first;
            String inlineError = '';
            return StatefulBuilder(
              builder: (BuildContext sbCtx, void Function(void Function()) setModalState) {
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
                      children: <Widget>[
                        Container(
                          width: 52.w,
                          height: 52.w,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF3F2FE),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.diversity_1_rounded,
                            color: _accentPurple,
                            size: 26.sp,
                          ),
                        ),
                        16.spaceH,
                        AppLocale.tr(
                          context,
                          LocaleKeys.enterInvitationCodeTitle,
                          'Enter Invitation Code',
                        ).appText(
                          fontSize: 20,
                          color: greyColor9,
                          fraunces: true,
                          textAlign: TextAlign.center,
                        ),
                        10.spaceH,
                        AppLocale.tr(
                          context,
                          LocaleKeys.enterInvitationCodeDesc,
                          "If another parent invited you to care for their child, enter their 6-character partner code or invite link.",
                        ).appText(
                          fontSize: 14,
                          color: greyColor,
                          textAlign: TextAlign.center,
                          height: 1.4,
                        ),
                        20.spaceH,
                        AppTextField(
                          controller: codeController,
                          error: inlineError.isNotEmpty ? inlineError : null,
                          onChanged: (_) {
                            if (inlineError.isNotEmpty) {
                              setModalState(() => inlineError = '');
                            }
                          },
                          hint: AppLocale.tr(
                            context,
                            LocaleKeys.partnerCodeHint,
                            'e.g. 947DFF or invite link',
                          ),
                          border: Border.all(color: const Color(0xFFE9E2DC)),
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        20.spaceH,
                        AppButton(
                          height: 48.h,
                          padding: EdgeInsets.zero,
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.joinFamily,
                            'Join Family',
                          ),
                          backgroundColor: _accentTerracotta,
                          borderColor: _accentTerracotta,
                          textColor: Colors.white,
                          onTap: () async {
                            final String inviteId =
                                CoParentInvitationHelpers.normalizeInviteCodeOrId(
                                  codeController.text,
                                );
                            if (inviteId.isEmpty) {
                              setModalState(() {
                                inlineError = AppLocale.tr(
                                  dialogContext,
                                  LocaleKeys.pleaseEnterPartnerCodeError,
                                  "Please enter your partner's 6-character code or invite link.",
                                );
                              });
                              return;
                            }
                            Navigator.pop(dialogContext);
                            if (!context.mounted) {
                              return;
                            }
                            await context.push(
                              RoutePaths.inviteRespond,
                              extra: <String, dynamic>{
                                'invitationId': inviteId,
                              },
                            );
                            if (mounted) {
                              _cubit.refreshLinkedChildState();
                            }
                          },
                        ),
                        12.spaceH,
                        AppButton(
                          height: 48.h,
                          padding: EdgeInsets.zero,
                          title: AppLocale.tr(
                            context,
                            LocaleKeys.cancel,
                            'Cancel',
                          ),
                          backgroundColor: const Color(0xFFF8F5F2),
                          borderColor: const Color(0xFFE9E2DC),
                          textColor: greyColor9,
                          onTap: () => Navigator.pop(dialogContext),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildStepHeader(OnboardingState state) {
    final int currentStep = widget.addAnotherChild
        ? 1
        : (state.currentPage + 1).clamp(1, _flowPageCount);
    final double progress = widget.editConcerns
        ? 1.0
        : currentStep / _flowPageCount;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              AppBackButton(
                borderColor: const Color(0xFFEAE2DA),
                onTap: () => _onBackTap(state),
              ),
              const Spacer(),
              if (!widget.editConcerns && !widget.addAnotherChild)
                AppLocale.tr(
                  context,
                  LocaleKeys.onboardingStepLabel,
                  'Step $currentStep of $_flowPageCount',
                  namedArgs: <String, String>{
                    'step': '$currentStep',
                    'total': '$_flowPageCount',
                  },
                ).appText(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: greyColor6,
                ),
            ],
          ),
          if (!widget.editConcerns && !widget.addAnotherChild) ...<Widget>[
            14.spaceH,
            ClipRRect(
              borderRadius: BorderRadius.circular(10.r),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4.h,
                backgroundColor: const Color(0xFFE7DFD8),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  _accentTerracotta,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAboutYouPage(OnboardingState state) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          10.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.onboardingAboutYouTitle,
            'About you',
          ).appText(
            fraunces: true,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.onboardingAboutYouSubtitle,
            'Tell us a little about yourself.',
          ).appText(
            fontSize: 15,
            color: greyColor6,
            textAlign: TextAlign.start,
          ),
          24.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.onboardingYourNameLabel,
            'Your name',
          ).appText(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: state.parentNameError.isNotEmpty ? Colors.red : darkBlue,
            textAlign: TextAlign.start,
          ),
          8.spaceH,
          AppTextField(
            controller: _nameController,
            hint: AppLocale.tr(
              context,
              LocaleKeys.enterYourName,
              'Enter your name',
            ),
            inputFormatters: <TextInputFormatter>[
              LengthLimitingTextInputFormatter(50),
            ],
            border: Border.all(
              color: state.parentNameError.isNotEmpty
                  ? Colors.red
                  : const Color(0xFFE6DFD8),
              width: 1.2,
            ),
            borderRadius: BorderRadius.circular(18.r),
            error: state.parentNameError,
            onChanged: (String value) {
              context.read<OnboardingCubit>().updateParentName(value);
            },
          ),
          24.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.onboardingYouAreChildsLabel,
            'You are the child’s',
          ).appText(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: state.parentRoleError.isNotEmpty ? Colors.red : darkBlue,
            textAlign: TextAlign.start,
          ),
          12.spaceH,
          Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: _RadioRoleCard(
                      label: AppLocale.tr(
                        context,
                        _roles[0].labelKey,
                        _roles[0].fallback,
                      ),
                      isSelected: state.parentRole == _roles[0].canonical,
                      onTap: () => context
                          .read<OnboardingCubit>()
                          .selectParentRole(_roles[0].canonical),
                    ),
                  ),
                  12.spaceW,
                  Expanded(
                    child: _RadioRoleCard(
                      label: AppLocale.tr(
                        context,
                        _roles[1].labelKey,
                        _roles[1].fallback,
                      ),
                      isSelected: state.parentRole == _roles[1].canonical,
                      onTap: () => context
                          .read<OnboardingCubit>()
                          .selectParentRole(_roles[1].canonical),
                    ),
                  ),
                ],
              ),
              12.spaceH,
              Row(
                children: <Widget>[
                  Expanded(
                    child: _RadioRoleCard(
                      label: AppLocale.tr(
                        context,
                        _roles[2].labelKey,
                        _roles[2].fallback,
                      ),
                      isSelected: state.parentRole == _roles[2].canonical,
                      onTap: () => context
                          .read<OnboardingCubit>()
                          .selectParentRole(_roles[2].canonical),
                    ),
                  ),
                  12.spaceW,
                  Expanded(
                    child: _RadioRoleCard(
                      label: AppLocale.tr(
                        context,
                        _roles[3].labelKey,
                        _roles[3].fallback,
                      ),
                      isSelected: state.parentRole == _roles[3].canonical,
                      onTap: () => context
                          .read<OnboardingCubit>()
                          .selectParentRole(_roles[3].canonical),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (state.parentRoleError.isNotEmpty) ...<Widget>[
            8.spaceH,
            state.parentRoleError.appText(
              fontSize: 12,
              color: Colors.red,
              textAlign: TextAlign.start,
            ),
          ],
          if (!_cubit.skipChildSetup && !widget.addAnotherChild) ...<Widget>[
            24.spaceH,
            Center(
              child: BaseButton(
                onTap: () => _showEnterInviteCodeDialog(context),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 8.w),
                  child:
                      AppLocale.tr(
                        context,
                        LocaleKeys.joiningAsCoParentCodeLink,
                        'Joining as a co-parent? Enter invite code',
                      ).appText(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _accentPurple,
                      ),
                ),
              ),
            ),
          ],
          24.spaceH,
        ],
      ),
    );
  }

  Widget _buildAboutChildPage(OnboardingState state) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          10.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.onboardingAboutChildTitle,
            'About your child',
          ).appText(
            fraunces: true,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          6.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.onboardingAboutChildSubtitle,
            'Your child’s age helps us give relevant guidance.',
          ).appText(
            fontSize: 15,
            color: greyColor6,
            textAlign: TextAlign.start,
          ),
          24.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.onboardingChildsNameLabel,
            'Child’s name',
          ).appText(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: state.childNameError.isNotEmpty ? Colors.red : darkBlue,
            textAlign: TextAlign.start,
          ),
          8.spaceH,
          AppTextField(
            controller: _childNameController,
            hint: AppLocale.tr(
              context,
              LocaleKeys.onboardingChildsNameHint,
              'Enter your child’s name',
            ),
            inputFormatters: <TextInputFormatter>[
              LengthLimitingTextInputFormatter(50),
            ],
            border: Border.all(
              color: state.childNameError.isNotEmpty
                  ? Colors.red
                  : const Color(0xFFE6DFD8),
              width: 1.2,
            ),
            borderRadius: BorderRadius.circular(18.r),
            error: state.childNameError,
            onChanged: (String value) {
              context.read<OnboardingCubit>().updateChildName(value);
            },
          ),
          20.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.onboardingDobLabel,
            'Date of birth',
          ).appText(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: state.dateOfBirthError.isNotEmpty ? Colors.red : darkBlue,
            textAlign: TextAlign.start,
          ),
          8.spaceH,
          BaseButton(
            onTap: () => _pickChildDob(context),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 15.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(
                  color: state.dateOfBirthError.isNotEmpty
                      ? Colors.red
                      : const Color(0xFFE6DFD8),
                  width: 1.2,
                ),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child:
                        (state.dateOfBirth.isEmpty
                                ? AppLocale.tr(
                                    context,
                                    LocaleKeys.onboardingDobHint,
                                    'DD / MM / YYYY',
                                  )
                                : state.dateOfBirth)
                            .appText(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: state.dateOfBirth.isEmpty
                                  ? greyColor4
                                  : darkBlue,
                              textAlign: TextAlign.start,
                            ),
                  ),
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 19.sp,
                    color: _accentPurple,
                  ),
                ],
              ),
            ),
          ),
          if (state.dateOfBirthError.isNotEmpty) ...<Widget>[
            6.spaceH,
            state.dateOfBirthError.appText(
              fontSize: 12,
              color: Colors.red,
              textAlign: TextAlign.start,
            ),
          ],
          22.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.onboardingGenderOptionalLabel,
            'Gender (optional)',
          ).appText(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          10.spaceH,
          Wrap(
            spacing: 10.w,
            runSpacing: 10.h,
            children: <Widget>[
              for (final ({String canonical, String labelKey, String fallback})
                  item
                  in _genders)
                _GenderPillChip(
                  label: AppLocale.tr(context, item.labelKey, item.fallback),
                  isSelected: state.childGender == item.canonical,
                  onTap: () => context
                      .read<OnboardingCubit>()
                      .selectChildGender(item.canonical),
                ),
            ],
          ),
          24.spaceH,
        ],
      ),
    );
  }

  Widget _buildEditConcernsPage(OnboardingState state) {
    final List<({String id, String title, String subtitle})> concernOptions =
        <({String id, String title, String subtitle})>[
          (
            id: 'Sleep',
            title: AppLocale.tr(context, LocaleKeys.sleep, 'Sleep'),
            subtitle: AppLocale.tr(
              context,
              LocaleKeys.concernSleepSubtitle,
              'Bedtime, naps, night waking',
            ),
          ),
          (
            id: 'Tantrums',
            title: AppLocale.tr(
              context,
              LocaleKeys.concernTantrumsTitle,
              'Tantrums',
            ),
            subtitle: AppLocale.tr(
              context,
              LocaleKeys.concernTantrumsSubtitle,
              'Big feelings, hard moments',
            ),
          ),
          (
            id: 'Routine',
            title: AppLocale.tr(
              context,
              LocaleKeys.concernRoutineTitle,
              'Routine',
            ),
            subtitle: AppLocale.tr(
              context,
              LocaleKeys.concernRoutineSubtitle,
              'Days feel unpredictable',
            ),
          ),
          (
            id: 'Parenting stress',
            title: AppLocale.tr(
              context,
              LocaleKeys.concernParentingStressTitle,
              'Parenting stress',
            ),
            subtitle: AppLocale.tr(
              context,
              LocaleKeys.concernParentingStressSubtitle,
              'Support for you, too',
            ),
          ),
        ];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          10.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.updateFocusAreasTitle,
            'Update focus areas',
          ).appText(
            fraunces: true,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
          8.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.chooseWhatMattersMost,
            'Choose what matters most right now.',
          ).appText(
            fontSize: 14,
            color: greyColor6,
            textAlign: TextAlign.start,
          ),
          20.spaceH,
          for (final ({String id, String title, String subtitle}) item
              in concernOptions) ...<Widget>[
            BaseButton(
              onTap: () =>
                  context.read<OnboardingCubit>().selectConcern(item.id),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                decoration: BoxDecoration(
                  color: state.concerns.contains(item.id)
                      ? const Color(0xFFF3F2FE)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(
                    color: state.concerns.contains(item.id)
                        ? _accentPurple
                        : const Color(0xFFE6DFD8),
                    width: 1.4,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          item.title.appText(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                          2.spaceH,
                          item.subtitle.appText(
                            fontSize: 12,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                        ],
                      ),
                    ),
                    12.spaceW,
                    Icon(
                      state.concerns.contains(item.id)
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      size: 20.sp,
                      color: state.concerns.contains(item.id)
                          ? _accentPurple
                          : greyColor4,
                    ),
                  ],
                ),
              ),
            ),
            10.spaceH,
          ],
          if (state.concernsError.isNotEmpty)
            state.concernsError.appText(
              fontSize: 12,
              color: Colors.red,
              textAlign: TextAlign.start,
            ),
          20.spaceH,
        ],
      ),
    );
  }

  bool _isCurrentStepReady(OnboardingState state) {
    if (widget.editConcerns) {
      return state.concerns.isNotEmpty;
    }
    if (widget.addAnotherChild || state.currentPage == 1) {
      return state.childName.trim().isNotEmpty && state.childDob != null;
    }
    return state.parentName.trim().isNotEmpty && state.parentRole.isNotEmpty;
  }

  String _ctaTitle(OnboardingState state) {
    if (widget.editConcerns) {
      return AppLocale.tr(context, LocaleKeys.save, 'Save');
    }
    if (widget.addAnotherChild) {
      return AppLocale.tr(context, LocaleKeys.addChild, 'Add Child');
    }
    if (state.currentPage >= _lastFlowPage) {
      return AppLocale.tr(context, LocaleKeys.goToToday, 'Go to Today');
    }
    return AppLocale.tr(context, LocaleKeys.continueBtn, 'Continue');
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OnboardingCubit, OnboardingState>(
      listener: (BuildContext context, OnboardingState state) {
        state.completeStatus.whenOrNull(
          data: (dynamic _) {
            if (widget.editConcerns) {
              return;
            }
            if (widget.addAnotherChild) {
              if (context.canPop()) {
                context.pop(true);
              }
              return;
            }
            final String pendingCode =
                (preferences.getString(SharedPreference.pendingPartnerCode) ??
                        '')
                    .trim();
            if (pendingCode.isNotEmpty) {
              context.go(
                RoutePaths.carePassEntry,
                extra: <String, dynamic>{
                  'fromOnboarding': true,
                  'initialCode': pendingCode,
                },
              );
              return;
            }
            context.go(RoutePaths.base);
          },
          error: (Exception exception) {
            showSnackBar(
              message: exception.toString().replaceAll('Exception: ', ''),
              type: SnackBarType.ERROR,
            );
          },
        );
      },
      builder: (BuildContext context, OnboardingState state) {
        final bool isStepReady = _isCurrentStepReady(state);
        final bool isSubmitting = state.completeStatus.maybeWhen(
          loading: () => true,
          orElse: () => false,
        );

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: PopScope(
            canPop: false,
            onPopInvokedWithResult: (bool didPop, Object? result) {
              if (didPop) {
                return;
              }
              _onBackTap(state);
            },
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFFEF8F4),
                image: DecorationImage(
                  fit: BoxFit.cover,
                  image: AssetImage(Assets.v2.images.imgBg.path),
                ),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    12.spaceH,
                    _buildStepHeader(state),
                    14.spaceH,
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        physics: const NeverScrollableScrollPhysics(),
                        onPageChanged: (int index) {
                          if (widget.editConcerns) {
                            return;
                          }
                          final int page = widget.addAnotherChild
                              ? index + _childFlowStartPage
                              : index;
                          _cubit.onPageChanged(page);
                        },
                        children: widget.editConcerns
                            ? <Widget>[_buildEditConcernsPage(state)]
                            : widget.addAnotherChild
                            ? <Widget>[_buildAboutChildPage(state)]
                            : _cubit.skipChildSetup
                            ? <Widget>[_buildAboutYouPage(state)]
                            : <Widget>[
                                _buildAboutYouPage(state),
                                _buildAboutChildPage(state),
                              ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        20.w,
                        10.h,
                        20.w,
                        MediaQuery.of(context).viewInsets.bottom > 0
                            ? 10.h
                            : 24.h,
                      ),
                      child: AppButton(
                        padding: EdgeInsets.zero,
                        height: 52.h,
                        onTap: () => _onNextTap(state),
                        title: _ctaTitle(state),
                        backgroundColor: isStepReady
                            ? _accentTerracotta
                            : const Color(0xFFD8D2CC),
                        borderColor: isStepReady
                            ? _accentTerracotta
                            : const Color(0xFFD8D2CC),
                        textColor: isStepReady
                            ? Colors.white
                            : const Color(0xFF706B66),
                        isLoading: isSubmitting,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RadioRoleCard extends StatelessWidget {
  const _RadioRoleCard({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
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
          duration: const Duration(milliseconds: 160),
          constraints: BoxConstraints(minHeight: 54.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFFF5EE) : Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFFC85B40)
                  : const Color(0xFFE6DFD8),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 20.w,
                height: 20.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFFC85B40)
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
                            color: Color(0xFFC85B40),
                          ),
                        ),
                      )
                    : null,
              ),
              10.spaceW,
              Expanded(
                child: label.appText(
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GenderPillChip extends StatelessWidget {
  const _GenderPillChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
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
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 11.h),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFFF5EE) : Colors.white,
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFFC85B40)
                  : const Color(0xFFE6DFD8),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: label.appText(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? const Color(0xFFC85B40) : darkBlue,
          ),
        ),
      ),
    );
  }
}
