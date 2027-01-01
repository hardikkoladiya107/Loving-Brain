import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_text_field.dart';

import 'bloc/my_experts_cubit.dart';
import 'bloc/my_experts_state.dart';

class MyExpertsScreen extends StatefulWidget {
  const MyExpertsScreen({super.key, this.initialCategory = 'All'});

  final String initialCategory;

  @override
  State<MyExpertsScreen> createState() => _MyExpertsScreenState();
}

class _MyExpertsScreenState extends State<MyExpertsScreen> {
  static const List<String> _slots = <String>[
    'Tomorrow · 10:30 AM',
    'Tomorrow · 4:30 PM',
    'This Weekend · 11:00 AM',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MyExpertsCubit>().init(
        initialCategory: widget.initialCategory,
      );
    });
  }

  DateTime _slotDateTimeForLabel(String label) {
    final DateTime now = DateTime.now();
    if (label.contains('10:30 AM')) {
      final DateTime tomorrow = now.add(const Duration(days: 1));
      return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 10, 30);
    }
    if (label.contains('4:30 PM')) {
      final DateTime tomorrow = now.add(const Duration(days: 1));
      return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 16, 30);
    }
    final int daysUntilSaturday = (DateTime.saturday - now.weekday + 7) % 7;
    final int offset = daysUntilSaturday == 0 ? 7 : daysUntilSaturday;
    final DateTime weekend = now.add(Duration(days: offset));
    return DateTime(weekend.year, weekend.month, weekend.day, 11, 0);
  }

  void _openBookingSheet(
    BuildContext context,
    MyExpertsCubit cubit,
    GuideProfileModel guide,
  ) {
    final List<String> candidateSlots = guide.availableSlots.isNotEmpty
        ? guide.availableSlots
        : _slots;
    final Set<String> bookedSlots = cubit.state.bookings
        .where(
          (ExpertBookingModel b) =>
              b.specialistId == guide.id &&
              b.status.toLowerCase() != 'cancelled',
        )
        .map((ExpertBookingModel b) => b.slotLabel.trim().toLowerCase())
        .toSet();
    final List<String> availableSlots = candidateSlots
        .where(
          (String slot) => !bookedSlots.contains(slot.trim().toLowerCase()),
        )
        .toList();
    if (availableSlots.isEmpty) {
      showSnackBar(
        message: AppLocale.tr(
          context,
          LocaleKeys.noGuidesAvailableRightNow,
          'No guides available right now.',
        ),
        type: SnackBarType.None,
      );
      return;
    }
    cubit.logProfileViewed(guide);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        return _BookExpertSheet(
          guide: guide,
          slots: availableSlots,
          onSubmit:
              ({
                required String category,
                required String language,
                required String slotLabel,
                required String notes,
              }) async {
                Navigator.pop(sheetContext);
                await cubit.bookSpecialist(
                  guide: guide,
                  category: category,
                  language: language,
                  slotLabel: slotLabel,
                  slotAt: _slotDateTimeForLabel(slotLabel),
                  notes: notes,
                );
              },
        );
      },
    );
  }

  void _openCompletePlanDialog(
    BuildContext context,
    MyExpertsCubit cubit,
    ExpertBookingModel booking,
  ) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _CompleteSessionDialog(
          onSubmit: (String plan) async {
            Navigator.pop(dialogContext);
            await cubit.completeSession(
              bookingId: booking.bookingId,
              agreedPlan: plan,
            );
          },
        );
      },
    );
  }

  String _localizedCategory(BuildContext context, String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'all':
        return AppLocale.tr(context, LocaleKeys.allFilterLabel, 'All');
      case 'lactation':
        return AppLocale.tr(context, LocaleKeys.categoryLactation, 'Lactation');
      case 'sleep & routine':
        return AppLocale.tr(
          context,
          LocaleKeys.categorySleepRoutine,
          'Sleep & Routine',
        );
      case 'parent coach':
        return AppLocale.tr(
          context,
          LocaleKeys.parentCoachLabel,
          'Parent Coach',
        );
      case 'sleep':
        return AppLocale.tr(context, LocaleKeys.sleepTitle, 'Sleep');
      case 'behaviour':
        return AppLocale.tr(context, LocaleKeys.behaviourTitle, 'Behaviour');
      case 'co-parenting':
        return AppLocale.tr(
          context,
          LocaleKeys.supportAreaCoParenting,
          'Co-parenting',
        );
      default:
        return raw;
    }
  }

  String _localizedLanguageName(BuildContext context, String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'english':
        return AppLocale.tr(context, LocaleKeys.languageEnglish, 'English');
      case 'malayalam':
        return AppLocale.tr(context, LocaleKeys.languageMalayalam, 'Malayalam');
      case 'hindi':
        return AppLocale.tr(context, LocaleKeys.languageHindi, 'Hindi');
      case 'tamil':
        return AppLocale.tr(context, LocaleKeys.languageTamil, 'Tamil');
      case 'spanish':
        return AppLocale.tr(context, LocaleKeys.languageSpanish, 'Spanish');
      default:
        return raw;
    }
  }

  String _localizedExpertTitle(BuildContext context, GuideProfileModel guide) {
    if (guide.id == 'expert_lactation_ananya' ||
        guide.title == 'Certified Lactation & Newborn Feeding Specialist') {
      return AppLocale.tr(
        context,
        LocaleKeys.specialistTitleAnanya,
        guide.title,
      );
    }
    if (guide.id == 'expert_sleep_elena' ||
        guide.id == 'guide_elena_01' ||
        guide.title == 'Pediatric Sleep & Routine Specialist') {
      return AppLocale.tr(
        context,
        LocaleKeys.specialistTitleElena,
        guide.title,
      );
    }
    if (guide.id == 'expert_coach_priya' ||
        guide.title == 'Certified Parent Coach & Co-Regulation Mentor') {
      return AppLocale.tr(
        context,
        LocaleKeys.specialistTitlePriya,
        guide.title,
      );
    }
    if (guide.id == 'guide_marcus_02' ||
        guide.title == 'Toddler Behaviour & Emotional Regulation Specialist') {
      return AppLocale.tr(
        context,
        LocaleKeys.specialistTitleMarcus,
        guide.title,
      );
    }
    if (guide.id == 'guide_priya_03' ||
        guide.title == 'Family Rhythms & Co-Parenting Mentor') {
      return AppLocale.tr(
        context,
        LocaleKeys.guideTitlePriyaCoParenting,
        guide.title,
      );
    }
    return guide.title;
  }

  String _localizedBookingStatus(BuildContext context, String status) {
    switch (status.trim().toLowerCase()) {
      case 'booked':
        return AppLocale.tr(context, LocaleKeys.expertStatusBooked, 'Booked');
      case 'confirmed':
        return AppLocale.tr(
          context,
          LocaleKeys.expertStatusConfirmed,
          'Confirmed',
        );
      case 'completed':
        return AppLocale.tr(context, LocaleKeys.completedLabel, 'Completed');
      case 'cancelled':
        return AppLocale.tr(
          context,
          LocaleKeys.expertStatusCancelled,
          'Cancelled',
        );
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: PilotFeatureFlags.instance.changes,
      builder: (BuildContext context, int _, Widget? _) {
        return BlocConsumer<MyExpertsCubit, MyExpertsState>(
          listener: (BuildContext context, MyExpertsState state) {
            state.bookingStatus.whenOrNull(
              loading: () => EasyLoading.show(),
              data: (dynamic msg) {
                EasyLoading.dismiss();
                showSnackBar(
                  message:
                      msg?.toString() ??
                      AppLocale.tr(
                        context,
                        LocaleKeys.bookingUpdatedToast,
                        'Booking updated',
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
          },
          builder: (BuildContext context, MyExpertsState state) {
            final MyExpertsCubit cubit = context.read<MyExpertsCubit>();
            final List<GuideProfileModel> list = cubit.filteredSpecialists();
            final bool comingSoonOnly =
                !PilotFeatureFlags.instance.enableOneOnOneExperts;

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
                          InkWell(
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
                                size: 22.sp,
                              ),
                            ),
                          ),
                          12.spaceW,
                          Expanded(
                            child:
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.myExpertsScreenTitle,
                                  'My Experts',
                                ).appText(
                                  fontSize: 20,
                                  fraunces: true,
                                  color: darkBlue,
                                  textAlign: TextAlign.start,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: comingSoonOnly
                          ? _buildComingSoonView(context)
                          : ListView(
                              padding: EdgeInsets.fromLTRB(
                                20.w,
                                6.h,
                                20.w,
                                32.h,
                              ),
                              children: <Widget>[
                                Container(
                                  padding: EdgeInsets.all(14.w),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3F2FF),
                                    borderRadius: BorderRadius.circular(18.r),
                                  ),
                                  child:
                                      AppLocale.tr(
                                        context,
                                        LocaleKeys
                                            .bookNonMedicalSpecialistsDesc,
                                        'Book 1-on-1 non-medical specialists in Lactation, Sleep & Routine, or Parent Coaching. Your partner pediatrician remains your medical Care Partner.',
                                      ).appText(
                                        fontSize: 12,
                                        color: darkBlue,
                                        textAlign: TextAlign.start,
                                        height: 1.4,
                                      ),
                                ),
                                14.spaceH,
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: MyExpertsCubit.categories.map((
                                      String cat,
                                    ) {
                                      final bool selected =
                                          state.selectedCategory == cat;
                                      return Padding(
                                        padding: EdgeInsets.only(right: 8.w),
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(
                                            24.r,
                                          ),
                                          onTap: () =>
                                              cubit.selectCategory(cat),
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 14.w,
                                              vertical: 8.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: selected
                                                  ? primaryColor
                                                  : Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(24.r),
                                              border: Border.all(
                                                color: selected
                                                    ? primaryColor
                                                    : const Color(0xFFE5DDD5),
                                              ),
                                            ),
                                            child:
                                                _localizedCategory(
                                                  context,
                                                  cat,
                                                ).appText(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: selected
                                                      ? Colors.white
                                                      : darkBlue,
                                                ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                                16.spaceH,
                                ...list.map(
                                  (GuideProfileModel guide) => Padding(
                                    padding: EdgeInsets.only(bottom: 12.h),
                                    child: Container(
                                      padding: EdgeInsets.all(16.w),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(
                                          22.r,
                                        ),
                                        border: Border.all(
                                          color: const Color(0xFFF0E9E2),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: <Widget>[
                                              Flexible(
                                                child: InfoChip(
                                                  chipTitle:
                                                      guide
                                                          .supportAreas
                                                          .isNotEmpty
                                                      ? _localizedCategory(
                                                          context,
                                                          guide
                                                              .supportAreas
                                                              .first,
                                                        )
                                                      : AppLocale.tr(
                                                          context,
                                                          LocaleKeys
                                                              .specialistFallbackRole,
                                                          'Specialist',
                                                        ),
                                                ),
                                              ),
                                              8.spaceW,
                                              '${guide.currency} ${guide.priceAmount.toStringAsFixed(0)} · ${guide.sessionDurationMinutes}m'
                                                  .appText(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: primaryColor,
                                                  ),
                                            ],
                                          ),
                                          10.spaceH,
                                          guide.name.appText(
                                            fontSize: 18,
                                            fraunces: true,
                                            color: darkBlue,
                                            textAlign: TextAlign.start,
                                          ),
                                          4.spaceH,
                                          _localizedExpertTitle(
                                            context,
                                            guide,
                                          ).appText(
                                            fontSize: 13,
                                            color: greyColor6,
                                            textAlign: TextAlign.start,
                                          ),
                                          6.spaceH,
                                          AppLocale.tr(
                                            context,
                                            LocaleKeys.languagesColonList,
                                            'Languages: ${guide.languages.join(', ')}',
                                            namedArgs: <String, String>{
                                              'languages': guide.languages
                                                  .map(
                                                    (String l) =>
                                                        _localizedLanguageName(
                                                          context,
                                                          l,
                                                        ),
                                                  )
                                                  .join(', '),
                                            },
                                          ).appText(
                                            fontSize: 12,
                                            color: greyColor4,
                                            textAlign: TextAlign.start,
                                          ),
                                          12.spaceH,
                                          AppButton(
                                            padding: EdgeInsets.zero,
                                            height: 44.h,
                                            fontSize: 13,
                                            title: AppLocale.tr(
                                              context,
                                              LocaleKeys.selectSlotAndBookBtn,
                                              'Select slot & book',
                                            ),
                                            onTap: () => _openBookingSheet(
                                              context,
                                              cubit,
                                              guide,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                if (state.bookings.isNotEmpty) ...<Widget>[
                                  16.spaceH,
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.yourExpertBookingsUpper,
                                    'YOUR EXPERT BOOKINGS',
                                  ).appText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: secondaryColor,
                                    textAlign: TextAlign.start,
                                  ),
                                  10.spaceH,
                                  ...state.bookings.map(
                                    (ExpertBookingModel booking) => Padding(
                                      padding: EdgeInsets.only(bottom: 10.h),
                                      child: Container(
                                        padding: EdgeInsets.all(14.w),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            18.r,
                                          ),
                                        ),
                                        child: Row(
                                          children: <Widget>[
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: <Widget>[
                                                  '${booking.specialistName} (${_localizedCategory(context, booking.category)})'
                                                      .appText(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: darkBlue,
                                                        textAlign:
                                                            TextAlign.start,
                                                      ),
                                                  4.spaceH,
                                                  '${_localizedSlotLabel(context, booking.slotLabel)} · ${_localizedBookingStatus(context, booking.status)}'
                                                      .appText(
                                                        fontSize: 12,
                                                        color: greyColor6,
                                                        textAlign:
                                                            TextAlign.start,
                                                      ),
                                                ],
                                              ),
                                            ),
                                            if (booking.status != 'completed')
                                              TextButton(
                                                onPressed: () =>
                                                    _openCompletePlanDialog(
                                                      context,
                                                      cubit,
                                                      booking,
                                                    ),
                                                child:
                                                    AppLocale.tr(
                                                      context,
                                                      LocaleKeys.completeAction,
                                                      'Complete',
                                                    ).appText(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: secondaryColor,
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
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildComingSoonView(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 32.h),
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: const Color(0xFFEBE4DC)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F2FF),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child:
                    AppLocale.tr(
                      context,
                      LocaleKeys.comingSoonBadge,
                      'Coming soon',
                    ).appText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: secondaryColor,
                    ),
              ),
              12.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.oneOnOneConsultationsHeading,
                '1:1 specialist consultations',
              ).appText(
                fontSize: 24,
                fraunces: true,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              8.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.oneOnOnePilotClosedDesc,
                'Individual 1:1 bookings and specialist payments are not open during this pilot phase. Your partner clinic remains your primary clinical care contact.',
              ).appText(
                fontSize: 13.5,
                color: greyColor6,
                height: 1.45,
                textAlign: TextAlign.start,
              ),
              18.spaceH,
              AppButton(
                height: 48.h,
                padding: EdgeInsets.zero,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.journeyBackToJourney,
                  'Back to Journey',
                ),
                onTap: () => AppBackButton.popOrHome(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BookExpertSheet extends StatefulWidget {
  const _BookExpertSheet({
    required this.guide,
    required this.slots,
    required this.onSubmit,
  });

  final GuideProfileModel guide;
  final List<String> slots;
  final Future<void> Function({
    required String category,
    required String language,
    required String slotLabel,
    required String notes,
  })
  onSubmit;

  @override
  State<_BookExpertSheet> createState() => _BookExpertSheetState();
}

class _BookExpertSheetState extends State<_BookExpertSheet> {
  late String _selectedSlot;
  late String _selectedLanguage;
  late final TextEditingController _notesCtrl;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _selectedSlot = widget.slots.first;
    _selectedLanguage = widget.guide.languages.isNotEmpty
        ? widget.guide.languages.first
        : 'English';
    _notesCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String category = widget.guide.supportAreas.isNotEmpty
        ? widget.guide.supportAreas.first
        : 'Parent Coach';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20.w,
          16.h,
          20.w,
          MediaQuery.of(context).viewInsets.bottom + 20.h,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              InfoChip(chipTitle: _localizedCategoryStatic(context, category)),
              10.spaceH,
              widget.guide.name.appText(
                fontSize: 22,
                fraunces: true,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              4.spaceH,
              '${_localizedGuideTitle(context, widget.guide)} · ${widget.guide.sessionDurationMinutes} min · ${widget.guide.currency} ${widget.guide.priceAmount.toStringAsFixed(0)}'
                  .appText(
                    fontSize: 13,
                    color: greyColor6,
                    textAlign: TextAlign.start,
                  ),
              10.spaceH,
              _localizedGuideBio(context, widget.guide).appText(
                fontSize: 13,
                color: greyColor9,
                textAlign: TextAlign.start,
                height: 1.4,
              ),
              14.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.selectSlotUpper,
                'SELECT SLOT',
              ).appText(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: secondaryColor,
                textAlign: TextAlign.start,
              ),
              8.spaceH,
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: widget.slots.map((String slot) {
                  return ChoiceChip(
                    label: Text(_localizedSlotLabel(context, slot)),
                    selected: slot == _selectedSlot,
                    onSelected: (_) => setState(() => _selectedSlot = slot),
                  );
                }).toList(),
              ),
              12.spaceH,
              AppLocale.tr(
                context,
                LocaleKeys.languageUpper,
                'LANGUAGE',
              ).appText(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: secondaryColor,
                textAlign: TextAlign.start,
              ),
              8.spaceH,
              Wrap(
                spacing: 8.w,
                children: widget.guide.languages.map((String lang) {
                  return ChoiceChip(
                    label: Text(_localizedLanguage(context, lang)),
                    selected: lang == _selectedLanguage,
                    onSelected: (_) => setState(() => _selectedLanguage = lang),
                  );
                }).toList(),
              ),
              12.spaceH,
              AppTextField(
                controller: _notesCtrl,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.whatWouldYouFocusOnUpper,
                  'WHAT WOULD YOU LIKE TO FOCUS ON?',
                ),
                hint: AppLocale.tr(
                  context,
                  LocaleKeys.nonMedicalNotesHint,
                  'Non-medical sleep, feeding, or routine notes',
                ),
                maxLines: 2,
                border: Border.all(color: const Color(0xFFE5DDD5)),
                borderRadius: BorderRadius.circular(16.r),
              ),
              16.spaceH,
              AppButton(
                padding: EdgeInsets.zero,
                isLoading: _submitting,
                title: AppLocale.tr(
                  context,
                  LocaleKeys.bookAndPayAmountBtn,
                  'Book & Pay · ${widget.guide.currency} ${widget.guide.priceAmount.toStringAsFixed(0)}',
                  namedArgs: <String, String>{
                    'currency': widget.guide.currency,
                    'price': widget.guide.priceAmount.toStringAsFixed(0),
                  },
                ),
                onTap: () async {
                  if (_submitting) {
                    return;
                  }
                  setState(() => _submitting = true);
                  try {
                    await widget.onSubmit(
                      category: category,
                      language: _selectedLanguage,
                      slotLabel: _selectedSlot,
                      notes: _notesCtrl.text.trim(),
                    );
                  } finally {
                    if (mounted) {
                      setState(() => _submitting = false);
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompleteSessionDialog extends StatefulWidget {
  const _CompleteSessionDialog({required this.onSubmit});

  final Future<void> Function(String plan) onSubmit;

  @override
  State<_CompleteSessionDialog> createState() => _CompleteSessionDialogState();
}

class _CompleteSessionDialogState extends State<_CompleteSessionDialog> {
  late final TextEditingController _planCtrl;
  bool _submitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _planCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _planCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AppLocale.tr(
              context,
              LocaleKeys.completeSessionTitle,
              'Complete session',
            ).appText(
              fontSize: 20,
              fraunces: true,
              color: darkBlue,
              textAlign: TextAlign.start,
            ),
            8.spaceH,
            AppLocale.tr(
              context,
              LocaleKeys.addAgreedNonMedicalStepDesc,
              'Add the agreed non-medical routine step so it appears in Journey.',
            ).appText(
              fontSize: 13,
              color: greyColor6,
              textAlign: TextAlign.start,
            ),
            12.spaceH,
            AppTextField(
              controller: _planCtrl,
              hint: AppLocale.tr(
                context,
                LocaleKeys.shiftBedtimeExampleHint,
                'e.g. Shift bedtime 15 mins earlier for 5 nights',
              ),
              maxLines: 2,
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
              border: Border.all(color: const Color(0xFFE5DDD5)),
              borderRadius: BorderRadius.circular(16.r),
            ),
            if (_errorText != null) ...<Widget>[
              6.spaceH,
              _errorText!.appText(
                fontSize: 12,
                color: Colors.red,
                textAlign: TextAlign.start,
              ),
            ],
            16.spaceH,
            AppButton(
              padding: EdgeInsets.zero,
              isLoading: _submitting,
              title: AppLocale.tr(
                context,
                LocaleKeys.saveAndCompleteBtn,
                'Save & Complete',
              ),
              onTap: () async {
                if (_submitting) {
                  return;
                }
                final String plan = _planCtrl.text.trim();
                if (plan.length < 5) {
                  setState(
                    () => _errorText = AppLocale.tr(
                      context,
                      LocaleKeys.enterAtLeast5CharsAgreedStepError,
                      'Please enter at least 5 characters for the agreed step.',
                    ),
                  );
                  return;
                }
                setState(() => _submitting = true);
                try {
                  await widget.onSubmit(plan);
                } finally {
                  if (mounted) {
                    setState(() => _submitting = false);
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _localizedSlotLabel(BuildContext context, String raw) {
  switch (raw) {
    case 'Tomorrow · 10:30 AM':
      return AppLocale.tr(context, LocaleKeys.slotTomorrowMorning, raw);
    case 'Tomorrow · 4:30 PM':
      return AppLocale.tr(context, LocaleKeys.slotTomorrowEvening, raw);
    case 'This Weekend · 11:00 AM':
      return AppLocale.tr(context, LocaleKeys.slotWeekendMorning, raw);
    default:
      return raw;
  }
}

String _localizedCategoryStatic(BuildContext context, String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'lactation':
      return AppLocale.tr(context, LocaleKeys.categoryLactation, raw);
    case 'sleep & routine':
    case 'sleep':
      return AppLocale.tr(context, LocaleKeys.categorySleepRoutine, raw);
    case 'parent coach':
    case 'co-parenting':
    case 'behaviour':
      return AppLocale.tr(context, LocaleKeys.parentCoachLabel, raw);
    default:
      return raw;
  }
}

String _localizedLanguage(BuildContext context, String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'english':
      return AppLocale.tr(context, LocaleKeys.languageEnglish, raw);
    case 'malayalam':
      return AppLocale.tr(context, LocaleKeys.languageMalayalam, raw);
    case 'hindi':
      return AppLocale.tr(context, LocaleKeys.languageHindi, raw);
    case 'tamil':
      return AppLocale.tr(context, LocaleKeys.languageTamil, raw);
    default:
      return raw;
  }
}

String _localizedGuideTitle(BuildContext context, GuideProfileModel guide) {
  if (guide.id == 'expert_lactation_ananya' ||
      guide.title == 'Certified Lactation & Newborn Feeding Specialist') {
    return AppLocale.tr(context, LocaleKeys.specialistTitleAnanya, guide.title);
  }
  if (guide.id == 'expert_sleep_elena' ||
      guide.title == 'Pediatric Sleep & Routine Specialist') {
    return AppLocale.tr(context, LocaleKeys.specialistTitleElena, guide.title);
  }
  if (guide.id == 'expert_coach_priya' ||
      guide.title == 'Certified Parent Coach & Co-Regulation Mentor') {
    return AppLocale.tr(context, LocaleKeys.specialistTitlePriya, guide.title);
  }
  return guide.title;
}

String _localizedGuideBio(BuildContext context, GuideProfileModel guide) {
  if (guide.id == 'expert_lactation_ananya' ||
      guide.bio.startsWith('Supports latch comfort')) {
    return AppLocale.tr(context, LocaleKeys.specialistBioAnanya, guide.bio);
  }
  if (guide.id == 'expert_sleep_elena' ||
      guide.bio.startsWith('Gentle, developmentally-attuned')) {
    return AppLocale.tr(context, LocaleKeys.specialistBioElena, guide.bio);
  }
  if (guide.id == 'expert_coach_priya' ||
      guide.bio.startsWith('Guides parents through tantrums')) {
    return AppLocale.tr(context, LocaleKeys.specialistBioPriya, guide.bio);
  }
  return guide.bio;
}
