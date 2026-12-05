import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/pending_invitation_manager.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_text_field.dart';
import 'package:loving_brain/ui/widget/base_button.dart';
import 'package:loving_brain/ui/widget/location_picker_sheet.dart';

import 'bloc/onboarding_cubit.dart';
import 'bloc/onboarding_state.dart';
import 'widgets/onboarding_page_indicator.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.addAnotherChild = false,
    this.editConcerns = false,
    this.initialConcerns = const <String>[],
  });

  /// Reuses the child pages (little one, usual day, hardest times)
  /// for a parent who is already onboarded.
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

  static const int _totalPages = 6;
  static const int _childFlowStartPage = 3;
  static const Color _accentPurple = Color(0xFF6560CA);
  static const Color _chipSelectedBg = Color(0xFFEAE9FD);
  static const Color _chipUnselectedText = Color(0xFFA1A6AB);

  static const List<String> _roles = <String>[
    'Mother',
    'Father',
    'Guardian',
    'Caregiver',
  ];

  static const List<String> _languages = <String>['English', 'Hindi', 'Other'];

  static const List<String> _genders = <String>[
    'Boy',
    'Girl',
    'Prefer not to say',
  ];

  static const List<String> _nightWakingsOptions = <String>[
    'None',
    '1-2',
    '3+',
    'Varies',
  ];

  static const List<String> _difficultTimes = <String>[
    'Before meals',
    'Bedtime',
    'Transitions',
    'Public outings',
    'Morning rush',
  ];

  static const List<String> _possibleTriggers = <String>[
    'Tiredness',
    'Hunger',
    'Overstimulation',
    'Routine change',
    'Not sure yet',
  ];

  late final OnboardingCubit _cubit;

  int get _flowPageCount {
    if (widget.editConcerns) {
      return 1;
    }
    if (widget.addAnotherChild || _cubit.skipChildSetup) {
      return 3;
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
      return _totalPages - 1;
    }
    if (_cubit.skipChildSetup) {
      return 2;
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
      if (!mounted) return;
      if (_nameController.text != _cubit.state.parentName) {
        _nameController.text = _cubit.state.parentName;
      }
      if (_childNameController.text != _cubit.state.childName) {
        _childNameController.text = _cubit.state.childName;
      }
      if (!widget.addAnotherChild &&
          !widget.editConcerns &&
          _cubit.state.currentPage > 0 &&
          _pageController.hasClients) {
        _pageController.jumpToPage(_cubit.state.currentPage);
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

    if (!isValid) return;

    if (state.currentPage < _lastFlowPage) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOut,
      );
    } else if (widget.addAnotherChild) {
      _cubit.addAnotherChild();
    } else if (widget.editConcerns) {
      context.pop(List<String>.from(_cubit.state.concerns));
    } else {
      _cubit.completeOnboarding();
    }
  }

  Future<void> _onBackTap(OnboardingState state) async {
    if (state.currentPage > _firstFlowPage) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOut,
      );
    } else if (widget.addAnotherChild || widget.editConcerns) {
      if (context.canPop()) {
        context.pop();
      }
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.read<OnboardingCubit>().reset();
      await AuthRepo.instance.logout();
      if (!mounted) return;
      context.go(RoutePaths.welcome);
    }
  }

  void _showChangeLocationSheet(BuildContext context, String currentLocation) {
    final OnboardingCubit cubit = context.read<OnboardingCubit>();
    showLocationPickerSheet(
      context,
      initialLocation: currentLocation,
      initialLocationData: cubit.locationData,
      onLocationSelected: cubit.updateLocationData,
    );
  }

  Widget _buildChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return BaseButton(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isSelected ? _chipSelectedBg : Colors.white,
          borderRadius: BorderRadius.circular(30.r),
          border: Border.all(
            color: isSelected ? _accentPurple : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: label.appText(
          textAlign: TextAlign.center,
          fontSize: 14,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          color: isSelected ? _accentPurple : _chipUnselectedText,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Page 2: "What brings you to LovingBrain?" (matches screenshot design)
  // ---------------------------------------------------------------------------
  Widget _buildPage2(OnboardingState state) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Main Headline
          "What brings you to\nLoving Brain?"
              .appText2(
                fontSize: 26,
                textAlign: TextAlign.start,
                color: state.concernsError.isNotEmpty ? Colors.red : null,
              )
              .appPadding(left: 20.r, right: 20.r),
          8.spaceH,

          // Subtitle
          "Pick the one that feels biggest right now. You can change this later."
              .appText(
                textAlign: TextAlign.start,
                fontSize: 14,
                color: greyColor,
                height: 1.35,
              )
              .appPadding(left: 20.r, right: 20.r),
          22.spaceH,

          // 2x2 Grid of Concern Cards
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    _buildGridCard(
                      title: "Sleep",
                      subtitle: "Bedtime, naps, night waking",
                      isSelected: state.concerns.contains("Sleep"),
                      onTap: () => context
                          .read<OnboardingCubit>()
                          .selectConcern("Sleep"),
                      iconPlaceholder: Assets.v2.icons.icSleep.image(
                        width: 44.r,
                        height: 44.r,
                      ),
                    ),
                    12.spaceW,
                    _buildGridCard(
                      title: "Tantrums",
                      subtitle: "Big feelings, hard moments",
                      isSelected: state.concerns.contains("Tantrums"),
                      onTap: () => context
                          .read<OnboardingCubit>()
                          .selectConcern("Tantrums"),
                      iconPlaceholder: Assets.v2.icons.icTantrums.image(
                        width: 44.r,
                        height: 44.r,
                      ),
                    ),
                  ],
                ),
                12.spaceH,
                Row(
                  children: <Widget>[
                    _buildGridCard(
                      title: "Routine",
                      subtitle: "Days feel unpredictable",
                      isSelected: state.concerns.contains("Routine"),
                      onTap: () => context
                          .read<OnboardingCubit>()
                          .selectConcern("Routine"),
                      iconPlaceholder: Assets.v2.icons.icRoutine.image(
                        width: 44.r,
                        height: 44.r,
                      ),
                    ),
                    12.spaceW,
                    _buildGridCard(
                      title: "Parenting stress",
                      subtitle: "Support for you, too",
                      isSelected: state.concerns.contains("Parenting stress"),
                      onTap: () => context
                          .read<OnboardingCubit>()
                          .selectConcern("Parenting stress"),
                      iconPlaceholder: Assets.v2.icons.icParentingStress.image(
                        width: 44.r,
                        height: 44.r,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          16.spaceH,

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: BaseButton(
              onTap: () {
                context.read<OnboardingCubit>().toggleMoreThanOne();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 52.h,
                padding: EdgeInsets.symmetric(horizontal: 18.w),
                decoration: BoxDecoration(
                  color: state.isMoreThanOneSelected
                      ? const Color(0xFFF3F2FE)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: state.isMoreThanOneSelected
                        ? _accentPurple
                        : Colors.transparent,
                    width: 1.5,
                  ),
                  boxShadow: state.isMoreThanOneSelected
                      ? null
                      : <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                ),
                child: Row(
                  children: <Widget>[
                    Assets.v2.icons.icMoreThanOne.image(
                      width: 24.r,
                      height: 24.r,
                    ),
                    12.spaceW,
                    Expanded(
                      child: "More than one".appText(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF252360),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (state.concernsError.isNotEmpty) ...[
            12.spaceH,
            state.concernsError
                .appText(
                  fontSize: 12,
                  color: Colors.red,
                  textAlign: TextAlign.start,
                )
                .appPadding(left: 20.r, right: 20.r),
          ],
          40.spaceH,
        ],
      ),
    );
  }

  Widget _buildGridCard({
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
    required Widget iconPlaceholder,
  }) {
    return Expanded(
      child: BaseButton(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 142.h,
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFF3F2FE) : Colors.white,
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(
              color: isSelected ? _accentPurple : Colors.transparent,
              width: 1.5,
            ),
            boxShadow: isSelected
                ? null
                : <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              iconPlaceholder,
              const Spacer(),
              title.appText(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: greyColor9,
                textAlign: TextAlign.start,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              4.spaceH,
              subtitle.appText(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: greyColor6,
                textAlign: TextAlign.start,
                height: 1.25,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Page 3: "What would feel like a win?" (matches screenshot design)
  // ---------------------------------------------------------------------------
  Widget _buildPage3(OnboardingState state) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Main Headline
          "What would feel\nlike a win?"
              .appText2(
                fontSize: 26,
                textAlign: TextAlign.start,
                color: state.successGoalError.isNotEmpty ? Colors.red : null,
              )
              .appPadding(left: 20.r, right: 20.r),
          8.spaceH,

          // Subtitle
          "We’ll shape your weekly focus around this."
              .appText(
                textAlign: TextAlign.start,
                fontSize: 14,
                color: greyColor,
                height: 1.35,
              )
              .appPadding(left: 20.r, right: 20.r),
          24.spaceH,

          // 2x2 Grid of Goal Cards
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    _buildGridCard(
                      title: "Easier bedtimes",
                      subtitle: "Less resistance, calmer nights",
                      isSelected: state.successGoal == "Easier bedtimes",
                      onTap: () => context
                          .read<OnboardingCubit>()
                          .selectSuccessGoal("Easier bedtimes"),
                      iconPlaceholder: Assets.v2.icons.icEasierBedtimes.image(
                        width: 44.r,
                        height: 44.r,
                      ),
                    ),
                    12.spaceW,
                    _buildGridCard(
                      title: "Calmer tantrums",
                      subtitle: "Shorter, less intense",
                      isSelected: state.successGoal == "Calmer tantrums",
                      onTap: () => context
                          .read<OnboardingCubit>()
                          .selectSuccessGoal("Calmer tantrums"),
                      iconPlaceholder: Assets.v2.icons.icCalmerTantrums.image(
                        width: 44.r,
                        height: 44.r,
                      ),
                    ),
                  ],
                ),
                12.spaceH,
                Row(
                  children: <Widget>[
                    _buildGridCard(
                      title: "More confidence",
                      subtitle: "Knowing what to try",
                      isSelected: state.successGoal == "More confidence",
                      onTap: () => context
                          .read<OnboardingCubit>()
                          .selectSuccessGoal("More confidence"),
                      iconPlaceholder: Assets.v2.icons.icMoreConfident.image(
                        width: 44.r,
                        height: 44.r,
                      ),
                    ),
                    12.spaceW,
                    _buildGridCard(
                      title: "Teamwork",
                      subtitle: "Same page as my partner",
                      isSelected: state.successGoal == "Teamwork",
                      onTap: () => context
                          .read<OnboardingCubit>()
                          .selectSuccessGoal("Teamwork"),
                      iconPlaceholder: Assets.v2.icons.icTeamwork.image(
                        width: 44.r,
                        height: 44.r,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (state.successGoalError.isNotEmpty) ...[
            12.spaceH,
            state.successGoalError
                .appText(
                  fontSize: 12,
                  color: Colors.red,
                  textAlign: TextAlign.start,
                )
                .appPadding(left: 20.r, right: 20.r),
          ],
          20.spaceH,
        ],
      ),
    );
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
              primary: _accentPurple,
              onPrimary: Colors.white,
              onSurface: greyColor9,
            ),
          ),
          child: child ?? const SizedBox(),
        );
      },
    );

    if (picked != null) {
      final String formatted = DateFormat('d MMMM yyyy').format(picked);
      cubit.updateChildDob(formattedDate: formatted, dob: picked);
    }
  }

  Future<void> _pickTime({
    required BuildContext context,
    required bool isWakeTime,
  }) async {
    final OnboardingCubit cubit = context.read<OnboardingCubit>();
    final MaterialLocalizations localizations = MaterialLocalizations.of(
      context,
    );
    cubit.setActiveTimeField(isWakeTime ? 'wake' : 'bed');

    final TimeOfDay initial = isWakeTime
        ? const TimeOfDay(hour: 6, minute: 45)
        : const TimeOfDay(hour: 20, minute: 15);

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (BuildContext ctx, Widget? child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _accentPurple,
              onPrimary: Colors.white,
              onSurface: greyColor9,
            ),
          ),
          child: child ?? const SizedBox(),
        );
      },
    );

    if (picked != null && mounted) {
      final String formatted = localizations.formatTimeOfDay(
        picked,
        alwaysUse24HourFormat: false,
      );
      if (isWakeTime) {
        cubit.updateWakeTime(formatted);
      } else {
        cubit.updateBedtime(formatted);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Page 5: "How does a usual day look?" (matches screenshot design)
  // ---------------------------------------------------------------------------
  Widget _buildPage5(OnboardingState state) {
    final bool isWakeSelected = state.activeTimeField == 'wake';
    final bool isBedSelected = state.activeTimeField == 'bed';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Main Headline
          "How does a usual\nday look?"
              .appText2(fontSize: 26, textAlign: TextAlign.start)
              .appPadding(left: 20.r, right: 20.r),
          8.spaceH,

          // Subtitle
          "Rough answers are fine we’ll refine these as you go."
              .appText(
                textAlign: TextAlign.start,
                fontSize: 14,
                color: greyColor,
                height: 1.35,
              )
              .appPadding(left: 20.r, right: 20.r),
          22.spaceH,

          // Card 1: USUAL WAKE TIME
          BaseButton(
            onTap: () => _pickTime(context: context, isWakeTime: true),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 14.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(
                  color: state.usualWakeTimeError.isNotEmpty
                      ? Colors.red
                      : (isWakeSelected ? _accentPurple : Colors.transparent),
                  width: (state.usualWakeTimeError.isNotEmpty || isWakeSelected)
                      ? 1.2
                      : 0,
                ),
                boxShadow: isWakeSelected
                    ? null
                    : <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        "USUAL WAKE TIME".appText(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: state.usualWakeTimeError.isNotEmpty
                              ? Colors.red
                              : greyColor4,
                          letterSpacing: 0.8,
                          textAlign: TextAlign.start,
                        ),
                        4.spaceH,
                        (state.usualWakeTime.isEmpty
                                ? 'Select Time'
                                : state.usualWakeTime)
                            .appText(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: state.usualWakeTime.isEmpty
                                  ? greyColor4
                                  : greyColor9,
                              textAlign: TextAlign.start,
                            ),
                      ],
                    ),
                  ),
                  10.spaceW,
                  Assets.v2.icons.icClock.svg(width: 24.r, height: 24.r),
                ],
              ),
            ),
          ).appPadding(left: 20.r, right: 20.r),
          if (state.usualWakeTimeError.isNotEmpty) ...[
            6.spaceH,
            state.usualWakeTimeError
                .appText(
                  fontSize: 12,
                  color: Colors.red,
                  textAlign: TextAlign.start,
                )
                .appPadding(left: 32.r, right: 20.r),
          ],
          14.spaceH,

          // Card 2: USUAL BEDTIME
          BaseButton(
            onTap: () => _pickTime(context: context, isWakeTime: false),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 14.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(
                  color: state.usualBedtimeError.isNotEmpty
                      ? Colors.red
                      : (isBedSelected ? _accentPurple : Colors.transparent),
                  width: (state.usualBedtimeError.isNotEmpty || isBedSelected)
                      ? 1.2
                      : 0,
                ),
                boxShadow: isBedSelected
                    ? null
                    : <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        "USUAL BEDTIME".appText(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: state.usualBedtimeError.isNotEmpty
                              ? Colors.red
                              : greyColor4,
                          letterSpacing: 0.8,
                          textAlign: TextAlign.start,
                        ),
                        4.spaceH,
                        (state.usualBedtime.isEmpty
                                ? 'Select Time'
                                : state.usualBedtime)
                            .appText(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: state.usualBedtime.isEmpty
                                  ? greyColor4
                                  : greyColor9,
                              textAlign: TextAlign.start,
                            ),
                      ],
                    ),
                  ),
                  10.spaceW,
                  Assets.v2.icons.icClock.svg(width: 24.r, height: 24.r),
                ],
              ),
            ),
          ).appPadding(left: 20.r, right: 20.r),
          if (state.usualBedtimeError.isNotEmpty) ...[
            6.spaceH,
            state.usualBedtimeError
                .appText(
                  fontSize: 12,
                  color: Colors.red,
                  textAlign: TextAlign.start,
                )
                .appPadding(left: 32.r, right: 20.r),
          ],
          14.spaceH,

          // Card 3: Naps per day with Stepper
          Container(
            padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 14.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24.r),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  child: "Naps per day".appText(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: greyColor9,
                    textAlign: TextAlign.start,
                  ),
                ),
                12.spaceW,
                // Stepper control: [ -  2  + ]
                Container(
                  decoration: BoxDecoration(
                    color: _chipSelectedBg,
                    borderRadius: BorderRadius.circular(24.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      BaseButton(
                        onTap: () {
                          context.read<OnboardingCubit>().updateUsualNaps(-1);
                        },
                        child: ColoredBox(
                          color: Colors.transparent,
                          child: SizedBox(
                            width: 44.w,
                            height: 38.h,
                            child: Center(
                              child: Icon(
                                Icons.remove_rounded,
                                size: 20.sp,
                                color: greyColor9,
                              ),
                            ),
                          ),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(minWidth: 24.w),
                        child: Center(
                          child: "${state.usualNaps}".appText(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: greyColor9,
                          ),
                        ),
                      ),
                      BaseButton(
                        onTap: () {
                          context.read<OnboardingCubit>().updateUsualNaps(1);
                        },
                        child: ColoredBox(
                          color: Colors.transparent,
                          child: SizedBox(
                            width: 44.w,
                            height: 38.h,
                            child: Center(
                              child: Icon(
                                Icons.add_rounded,
                                size: 20.sp,
                                color: greyColor9,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ).appPadding(left: 20.r, right: 20.r),
          20.spaceH,

          // Section 4: NIGHT WAKINGS label
          "NIGHT WAKINGS"
              .appText(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: state.nightWakingsError.isNotEmpty
                    ? Colors.red
                    : _accentPurple,
                letterSpacing: 0.8,
                textAlign: TextAlign.start,
              )
              .appPadding(left: 20.r, right: 20.r),
          10.spaceH,

          // 4 Night Wakings Chips: None, 1-2, 3+, Varies
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: Wrap(
              spacing: 10.w,
              runSpacing: 8.h,
              children: <Widget>[
                for (int i = 0; i < _nightWakingsOptions.length; i++)
                  _buildChip(
                    label: _nightWakingsOptions[i],
                    isSelected: state.nightWakings == _nightWakingsOptions[i],
                    onTap: () {
                      context.read<OnboardingCubit>().selectNightWakings(
                        _nightWakingsOptions[i],
                      );
                    },
                  ),
              ],
            ),
          ),
          if (state.nightWakingsError.isNotEmpty) ...[
            6.spaceH,
            state.nightWakingsError
                .appText(
                  fontSize: 12,
                  color: Colors.red,
                  textAlign: TextAlign.start,
                )
                .appPadding(left: 20.r, right: 20.r),
          ],
          20.spaceH,
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Page 4: "Now, about your little one" (matches screenshot design)
  // ---------------------------------------------------------------------------
  Widget _buildPage4(OnboardingState state) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Main Headline
          "Now, about your\nlittle one"
              .appText2(fontSize: 26, textAlign: TextAlign.start)
              .appPadding(left: 20.r, right: 20.r),
          8.spaceH,

          // Subtitle
          "Age is what shapes most of our guidance."
              .appText(
                textAlign: TextAlign.start,
                fontSize: 14,
                color: greyColor,
                height: 1.35,
              )
              .appPadding(left: 20.r, right: 20.r),
          20.spaceH,

          Center(
            child: GestureDetector(
              onTap: () => _pickChildPhoto(context),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 100.r,
                    height: 100.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFE8E5F3),
                      border: Border.all(color: _accentPurple, width: 2),
                    ),
                    child: ClipOval(
                      child: state.childPhotoPath.isNotEmpty
                          ? Image.file(
                              File(state.childPhotoPath),
                              width: 100.r,
                              height: 100.r,
                              fit: BoxFit.cover,
                            )
                          : Assets.v2.icons.icChild.image(
                              width: 100.r,
                              height: 100.r,
                              fit: BoxFit.cover,
                            ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: EdgeInsets.all(6.r),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Icon(
                        Icons.camera_alt_outlined,
                        color: Colors.white,
                        size: 16.sp,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          24.spaceH,

          // Field 1: CHILD'S NAME
          AppTextField(
            controller: _childNameController,
            title: "Child's name",
            titleColor: state.childNameError.isNotEmpty ? Colors.red : null,
            hint: "Ingredia Nutrisha",
            inputFormatters: <TextInputFormatter>[
              LengthLimitingTextInputFormatter(50),
            ],
            border: Border.all(
              color: state.childNameError.isNotEmpty
                  ? Colors.red
                  : _accentPurple,
              width: 1.2,
            ),
            borderRadius: BorderRadius.circular(24.r),
            error: state.childNameError,
            onChanged: (String value) {
              context.read<OnboardingCubit>().updateChildName(value);
            },
          ).appPadding(left: 20.r, right: 20.r),
          16.spaceH,

          // Field 2: DATE OF BIRTH / EXPECTED DUE DATE
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: Wrap(
              spacing: 10.w,
              runSpacing: 8.h,
              children: <Widget>[
                _buildChip(
                  label: 'Date of birth',
                  isSelected: !state.isExpectedDueDate,
                  onTap: () => context
                      .read<OnboardingCubit>()
                      .setExpectedDueDateMode(false),
                ),
                _buildChip(
                  label: 'Expected due date',
                  isSelected: state.isExpectedDueDate,
                  onTap: () => context
                      .read<OnboardingCubit>()
                      .setExpectedDueDateMode(true),
                ),
              ],
            ),
          ),
          12.spaceH,
          BaseButton(
            onTap: () => _pickChildDob(context),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 14.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24.r),
                border: state.dateOfBirthError.isNotEmpty
                    ? Border.all(color: Colors.red, width: 1.2)
                    : null,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        (state.isExpectedDueDate
                                ? "EXPECTED DUE DATE"
                                : "DATE OF BIRTH")
                            .appText(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: state.dateOfBirthError.isNotEmpty
                                  ? Colors.red
                                  : greyColor4,
                              letterSpacing: 0.8,
                              textAlign: TextAlign.start,
                            ),
                        4.spaceH,
                        (state.dateOfBirth.isEmpty
                                ? 'Select Date'
                                : state.dateOfBirth)
                            .appText(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: state.dateOfBirth.isEmpty
                                  ? greyColor4
                                  : greyColor9,
                              textAlign: TextAlign.start,
                            ),
                      ],
                    ),
                  ),
                  10.spaceW,
                  const SizedBox(width: 26, height: 26),
                ],
              ),
            ),
          ).appPadding(left: 20.r, right: 20.r),
          if (state.dateOfBirthError.isNotEmpty) ...[
            6.spaceH,
            state.dateOfBirthError
                .appText(
                  fontSize: 12,
                  color: Colors.red,
                  textAlign: TextAlign.start,
                )
                .appPadding(left: 32.r, right: 20.r),
          ],
          20.spaceH,

          // GENDER label
          "GENDER"
              .appText(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: state.childGenderError.isNotEmpty
                    ? Colors.red
                    : _accentPurple,
                letterSpacing: 0.8,
                textAlign: TextAlign.start,
              )
              .appPadding(left: 20.r, right: 20.r),
          10.spaceH,

          // 3 Gender Pill Chips: Boy, Girl, Prefer not to say
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: Wrap(
              spacing: 10.w,
              runSpacing: 8.h,
              children: <Widget>[
                for (int i = 0; i < _genders.length; i++)
                  _buildChip(
                    label: _genders[i],
                    isSelected: state.childGender == _genders[i],
                    onTap: () {
                      context.read<OnboardingCubit>().selectChildGender(
                        _genders[i],
                      );
                    },
                  ),
              ],
            ),
          ),
          if (state.childGenderError.isNotEmpty) ...[
            6.spaceH,
            state.childGenderError
                .appText(
                  fontSize: 12,
                  color: Colors.red,
                  textAlign: TextAlign.start,
                )
                .appPadding(left: 20.r, right: 20.r),
          ],
          20.spaceH,
        ],
      ),
    );
  }

  Widget _buildPage1(OnboardingState state) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Main Headline
          "First, a little about you"
              .appText2(fontSize: 26, textAlign: TextAlign.start)
              .appPadding(left: 20.r, right: 20.r),
          8.spaceH,

          // Subtitle
          "This helps us speak to you in the right language and time zone."
              .appText(
                textAlign: TextAlign.start,
                fontSize: 14,
                color: greyColor,
                height: 1.35,
              )
              .appPadding(left: 20.r, right: 20.r),
          22.spaceH,

          // Input Field: YOUR NAME
          AppTextField(
            controller: _nameController,
            title: "Your name",
            titleColor: state.parentNameError.isNotEmpty ? Colors.red : null,
            hint: "Russell Sprout",
            inputFormatters: <TextInputFormatter>[
              LengthLimitingTextInputFormatter(50),
            ],
            border: Border.all(
              color: state.parentNameError.isNotEmpty
                  ? Colors.red
                  : _accentPurple,
              width: 1.2,
            ),
            borderRadius: BorderRadius.circular(24.r),
            error: state.parentNameError,
            onChanged: (String value) {
              context.read<OnboardingCubit>().updateParentName(value);
            },
          ).appPadding(left: 20.r, right: 20.r),
          22.spaceH,

          // Section 2: "You are the child’s"
          "You are the child’s"
              .appText2(
                fontSize: 20,
                textAlign: TextAlign.start,
                color: state.parentRoleError.isNotEmpty ? Colors.red : null,
              )
              .appPadding(left: 20.r, right: 20.r),
          12.spaceH,

          // 4 Relationship chips: Mother, Father, Guardian, Caregiver
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: Wrap(
              spacing: 10.w,
              runSpacing: 8.h,
              children: <Widget>[
                for (int i = 0; i < _roles.length; i++)
                  _buildChip(
                    label: _roles[i],
                    isSelected: state.parentRole == _roles[i],
                    onTap: () {
                      context.read<OnboardingCubit>().selectParentRole(
                        _roles[i],
                      );
                    },
                  ),
              ],
            ),
          ),
          if (state.parentRoleError.isNotEmpty) ...[
            6.spaceH,
            state.parentRoleError
                .appText(
                  fontSize: 12,
                  color: Colors.red,
                  textAlign: TextAlign.start,
                )
                .appPadding(left: 20.r, right: 20.r),
          ],
          22.spaceH,

          // Section 3: "Preferred Language"
          "Preferred Language"
              .appText2(
                fontSize: 20,
                textAlign: TextAlign.start,
                color: state.preferredLanguageError.isNotEmpty
                    ? Colors.red
                    : null,
              )
              .appPadding(left: 20.r, right: 20.r),
          12.spaceH,

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: Wrap(
              spacing: 10.w,
              runSpacing: 8.h,
              children: <Widget>[
                for (int i = 0; i < _languages.length; i++)
                  _buildChip(
                    label: _languages[i],
                    isSelected: state.preferredLanguage == _languages[i],
                    onTap: () {
                      context.read<OnboardingCubit>().selectPreferredLanguage(
                        _languages[i],
                      );
                    },
                  ),
              ],
            ),
          ),
          if (state.preferredLanguageError.isNotEmpty) ...[
            6.spaceH,
            state.preferredLanguageError
                .appText(
                  fontSize: 12,
                  color: Colors.red,
                  textAlign: TextAlign.start,
                )
                .appPadding(left: 20.r, right: 20.r),
          ],
          22.spaceH,

          // Section 4: Location card with "Change" button
          BaseButton(
            onTap: () => _showChangeLocationSheet(context, state.location),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 14.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(
                  color: state.locationError.isNotEmpty
                      ? Colors.red
                      : _accentPurple,
                  width: 1.2,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        "LOCATION".appText(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: state.locationError.isNotEmpty
                              ? Colors.red
                              : greyColor4,
                          letterSpacing: 0.8,
                          textAlign: TextAlign.start,
                        ),
                        4.spaceH,
                        (state.location.isEmpty
                                ? 'Select Location'
                                : state.location)
                            .appText(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: state.location.isEmpty
                                  ? greyColor
                                  : greyColor9,
                              textAlign: TextAlign.start,
                            ),
                      ],
                    ),
                  ),
                  10.spaceW,
                  "Change".appText(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _accentPurple,
                  ),
                ],
              ),
            ),
          ).appPadding(left: 20.r, right: 20.r),
          if (state.locationError.isNotEmpty) ...[
            6.spaceH,
            state.locationError
                .appText(
                  fontSize: 12,
                  color: Colors.red,
                  textAlign: TextAlign.start,
                )
                .appPadding(left: 32.r, right: 20.r),
          ],
          if (!_cubit.skipChildSetup) ...<Widget>[
            24.spaceH,
            Center(
              child: BaseButton(
                onTap: () {
                  _showEnterInviteCodeDialog(context);
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: const Color(0xFFEAE9FD)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.mail_outline_rounded,
                        size: 18.sp,
                        color: _accentPurple,
                      ),
                      8.spaceW,
                      "Joining as a co-parent? Enter invite code".appText(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _accentPurple,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          20.spaceH,
        ],
      ),
    );
  }

  void _showEnterInviteCodeDialog(BuildContext context) {
    final TextEditingController codeController = TextEditingController();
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
                "Enter Invitation Code".appText(
                  fontSize: 20.sp,
                  color: greyColor9,
                  fraunces: true,
                  textAlign: TextAlign.center,
                ),
                10.spaceH,
                "If another parent invited you to care for their child, paste the invite code or link from your email."
                    .appText(
                      fontSize: 14.sp,
                      color: greyColor,
                      textAlign: TextAlign.center,
                      height: 1.4,
                    ),
                20.spaceH,
                AppTextField(
                  controller: codeController,
                  hint: "e.g. inv_abc123 or invite link",
                  border: Border.all(color: const Color(0xFFE9E2DC)),
                  borderRadius: BorderRadius.circular(16.r),
                ),
                20.spaceH,
                AppButton(
                  height: 48.h,
                  padding: EdgeInsets.zero,
                  title: 'Join Family',
                  backgroundColor: primaryColor,
                  borderColor: primaryColor,
                  textColor: Colors.white,
                  onTap: () async {
                    final String rawInput = codeController.text.trim();
                    if (rawInput.isEmpty) return;

                    String inviteId = rawInput;
                    if (rawInput.contains('/')) {
                      inviteId = rawInput.split('/').last.trim();
                    }

                    Navigator.pop(dialogContext);
                    await PendingInvitationManager.save(
                      invitationId: inviteId,
                      invitationEmail: preferences.getUserModel()?.email ?? '',
                    );
                    if (!context.mounted) return;
                    context.push(
                      RoutePaths.inviteRespond,
                      extra: <String, dynamic>{'invitationId': inviteId},
                    );
                  },
                ),
                12.spaceH,
                AppButton(
                  height: 48.h,
                  padding: EdgeInsets.zero,
                  title: 'Cancel',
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
    ).whenComplete(codeController.dispose);
  }

  // ---------------------------------------------------------------------------
  // Page 6: "When are things hardest?" (matches screenshot design)
  // ---------------------------------------------------------------------------
  Widget _buildPage6(OnboardingState state) {
    final String childDisplayName = state.childName.trim().isNotEmpty
        ? state.childName.trim()
        : "your child";

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Main Headline
          "When are things\nhardest?"
              .appText2(fontSize: 26, textAlign: TextAlign.start)
              .appPadding(left: 20.r, right: 20.r),
          8.spaceH,

          // Subtitle
          "Choose any that apply. This helps us spot patterns sooner."
              .appText(
                textAlign: TextAlign.start,
                fontSize: 14,
                color: greyColor,
                height: 1.35,
              )
              .appPadding(left: 20.r, right: 20.r),
          22.spaceH,

          // Section 1: DIFFICULT TIMES label
          "DIFFICULT TIMES"
              .appText(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: state.difficultTimesError.isNotEmpty
                    ? Colors.red
                    : _accentPurple,
                letterSpacing: 0.8,
                textAlign: TextAlign.start,
              )
              .appPadding(left: 20.r, right: 20.r),
          12.spaceH,

          // Difficult times chips
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: Wrap(
              spacing: 8.w,
              runSpacing: 10.h,
              children: <Widget>[
                for (final String time in _difficultTimes)
                  _buildChip(
                    label: time,
                    isSelected: state.difficultTimes.contains(time),
                    onTap: () {
                      context.read<OnboardingCubit>().toggleDifficultTime(time);
                    },
                  ),
              ],
            ),
          ),
          if (state.difficultTimesError.isNotEmpty) ...[
            6.spaceH,
            state.difficultTimesError
                .appText(
                  fontSize: 12,
                  color: Colors.red,
                  textAlign: TextAlign.start,
                )
                .appPadding(left: 20.r, right: 20.r),
          ],
          22.spaceH,

          // Section 2: POSSIBLE TRIGGERS label
          "POSSIBLE TRIGGERS"
              .appText(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: state.possibleTriggersError.isNotEmpty
                    ? Colors.red
                    : _accentPurple,
                letterSpacing: 0.8,
                textAlign: TextAlign.start,
              )
              .appPadding(left: 20.r, right: 20.r),
          12.spaceH,

          // Possible triggers chips
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: Wrap(
              spacing: 8.w,
              runSpacing: 10.h,
              children: <Widget>[
                for (final String trigger in _possibleTriggers)
                  _buildChip(
                    label: trigger,
                    isSelected: state.possibleTriggers.contains(trigger),
                    onTap: () {
                      context.read<OnboardingCubit>().togglePossibleTrigger(
                        trigger,
                      );
                    },
                  ),
              ],
            ),
          ),
          if (state.possibleTriggersError.isNotEmpty) ...[
            6.spaceH,
            state.possibleTriggersError
                .appText(
                  fontSize: 12,
                  color: Colors.red,
                  textAlign: TextAlign.start,
                )
                .appPadding(left: 20.r, right: 20.r),
          ],
          26.spaceH,

          // Info Banner Note
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: orangeLightColor,
              borderRadius: BorderRadius.circular(20.r),
              boxShadow: const [
                BoxShadow(color: Colors.white, spreadRadius: 2, blurRadius: 20),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Assets.v2.icons.icInfo.svg(width: 16.r, height: 16.r),
                8.spaceW,
                Flexible(
                  child:
                      "You can add or change these any time from $childDisplayName’s profile."
                          .appText(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                ),
              ],
            ),
          ).appPadding(left: 20.r, right: 20.r),
          20.spaceH,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OnboardingCubit, OnboardingState>(
      listener: (BuildContext context, OnboardingState state) {
        state.completeStatus.whenOrNull(
          data: (dynamic _) {
            if (widget.editConcerns) return;
            if (widget.addAnotherChild) {
              if (context.canPop()) {
                context.pop(true);
              }
              return;
            }
            context.push(
              RoutePaths.carePassEntry,
              extra: <String, dynamic>{'fromOnboarding': true},
            );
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
                    // Top navigation row with back button
                    BaseButton(
                      child: Assets.v2.icons.icBack.svg(),
                      onTap: () => _onBackTap(state),
                    ),
                    10.spaceH,

                    if (!widget.editConcerns) ...<Widget>[
                      OnboardingPageIndicator(
                        totalPages: _flowPageCount,
                        currentPage: widget.addAnotherChild
                            ? state.currentPage - _childFlowStartPage
                            : state.currentPage,
                        controller: _pageController,
                        activeColor: _accentPurple,
                        onSegmentTap: (int index) {
                          _pageController.animateToPage(
                            index,
                            duration: const Duration(milliseconds: 320),
                            curve: Curves.easeOut,
                          );
                        },
                      ).appPadding(left: 20.r, right: 20.r),
                      20.spaceH,
                    ],

                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        physics: const NeverScrollableScrollPhysics(),
                        onPageChanged: (int index) {
                          if (widget.editConcerns) return;
                          final int page = widget.addAnotherChild
                              ? index + _childFlowStartPage
                              : index;
                          _cubit.onPageChanged(page);
                        },
                        children: widget.editConcerns
                            ? <Widget>[_buildPage2(state)]
                            : widget.addAnotherChild
                            ? <Widget>[
                                _buildPage4(state),
                                _buildPage5(state),
                                _buildPage6(state),
                              ]
                            : _cubit.skipChildSetup
                            ? <Widget>[
                                _buildPage1(state),
                                _buildPage2(state),
                                _buildPage3(state),
                              ]
                            : <Widget>[
                                _buildPage1(state),
                                _buildPage2(state),
                                _buildPage3(state),
                                _buildPage4(state),
                                _buildPage5(state),
                                _buildPage6(state),
                              ],
                      ),
                    ),

                    // Bottom Action Button: Continue
                    16.spaceH,
                    AppButton(
                      onTap: () => _onNextTap(state),
                      title:
                          widget.addAnotherChild &&
                              state.currentPage >= _totalPages - 1
                          ? "Add child"
                          : "Continue",
                      isLoading: state.completeStatus.maybeWhen(
                        loading: () => true,
                        orElse: () => false,
                      ),
                    ),
                    (MediaQuery.of(context).viewInsets.bottom > 0 ? 8.h : 24.h)
                        .spaceH,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickChildPhoto(BuildContext context) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: "Take a photo".appText(fontSize: 16),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final XFile? photo = await ImagePicker().pickImage(
                      source: ImageSource.camera,
                      imageQuality: 80,
                    );
                    if (photo != null && context.mounted) {
                      context.read<OnboardingCubit>().updateChildPhoto(
                        photo.path,
                      );
                    }
                  } catch (_) {}
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: "Choose from gallery".appText(fontSize: 16),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final XFile? photo = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 80,
                    );
                    if (photo != null && context.mounted) {
                      context.read<OnboardingCubit>().updateChildPhoto(
                        photo.path,
                      );
                    }
                  } catch (_) {}
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
