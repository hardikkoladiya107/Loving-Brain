import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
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

  void _openBookingSheet(
    BuildContext context,
    MyExpertsCubit cubit,
    GuideProfileModel guide,
  ) {
    cubit.logProfileViewed(guide);
    String selectedSlot = _slots.first;
    String selectedLanguage = guide.languages.isNotEmpty
        ? guide.languages.first
        : 'English';
    final String category = guide.supportAreas.isNotEmpty
        ? guide.supportAreas.first
        : 'Parent Coach';
    final TextEditingController notesCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20.w,
                  16.h,
                  20.w,
                  MediaQuery.of(ctx).viewInsets.bottom + 20.h,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      InfoChip(chipTitle: category),
                      10.spaceH,
                      guide.name.appText(
                        fontSize: 22,
                        fraunces: true,
                        color: darkBlue,
                        textAlign: TextAlign.start,
                      ),
                      4.spaceH,
                      '${guide.title} · ${guide.sessionDurationMinutes} min · ${guide.currency} ${guide.priceAmount.toStringAsFixed(0)}'
                          .appText(
                            fontSize: 13,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                      10.spaceH,
                      guide.bio.appText(
                        fontSize: 13,
                        color: greyColor9,
                        textAlign: TextAlign.start,
                        height: 1.4,
                      ),
                      14.spaceH,
                      'SELECT SLOT'.appText(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: secondaryColor,
                        textAlign: TextAlign.start,
                      ),
                      8.spaceH,
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 8.h,
                        children: _slots.map((String slot) {
                          final bool active = slot == selectedSlot;
                          return ChoiceChip(
                            label: Text(slot),
                            selected: active,
                            onSelected: (_) =>
                                setModalState(() => selectedSlot = slot),
                          );
                        }).toList(),
                      ),
                      12.spaceH,
                      'LANGUAGE'.appText(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: secondaryColor,
                        textAlign: TextAlign.start,
                      ),
                      8.spaceH,
                      Wrap(
                        spacing: 8.w,
                        children: guide.languages.map((String lang) {
                          final bool active = lang == selectedLanguage;
                          return ChoiceChip(
                            label: Text(lang),
                            selected: active,
                            onSelected: (_) =>
                                setModalState(() => selectedLanguage = lang),
                          );
                        }).toList(),
                      ),
                      12.spaceH,
                      AppTextField(
                        controller: notesCtrl,
                        title: 'WHAT WOULD YOU LIKE TO FOCUS ON?',
                        hint: 'Non-medical sleep, feeding, or routine notes',
                        maxLines: 2,
                        border: Border.all(color: const Color(0xFFE5DDD5)),
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      16.spaceH,
                      AppButton(
                        padding: EdgeInsets.zero,
                        title:
                            'Book & Pay · ${guide.currency} ${guide.priceAmount.toStringAsFixed(0)}',
                        onTap: () async {
                          final String noteText = notesCtrl.text.trim();
                          Navigator.pop(sheetContext);
                          await cubit.bookSpecialist(
                            guide: guide,
                            category: category,
                            language: selectedLanguage,
                            slotLabel: selectedSlot,
                            notes: noteText,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(notesCtrl.dispose);
  }

  void _openCompletePlanDialog(
    BuildContext context,
    MyExpertsCubit cubit,
    ExpertBookingModel booking,
  ) {
    final TextEditingController planCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
          ),
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                'Complete session'.appText(
                  fontSize: 20,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                8.spaceH,
                'Add the agreed non-medical routine step so it appears in Journey.'
                    .appText(
                      fontSize: 13,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                    ),
                12.spaceH,
                AppTextField(
                  controller: planCtrl,
                  hint: 'e.g. Shift bedtime 15 mins earlier for 5 nights',
                  maxLines: 2,
                  border: Border.all(color: const Color(0xFFE5DDD5)),
                  borderRadius: BorderRadius.circular(16.r),
                ),
                16.spaceH,
                AppButton(
                  padding: EdgeInsets.zero,
                  title: 'Save & Complete',
                  onTap: () async {
                    final String plan = planCtrl.text.trim();
                    Navigator.pop(dialogContext);
                    await cubit.completeSession(
                      bookingId: booking.bookingId,
                      agreedPlan: plan,
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(planCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MyExpertsCubit, MyExpertsState>(
      listener: (BuildContext context, MyExpertsState state) {
        state.bookingStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic msg) {
            EasyLoading.dismiss();
            showSnackBar(
              message: msg?.toString() ?? 'Booking updated',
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
                        onTap: () => context.pop(),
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
                        child: 'My Experts'.appText(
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
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(20.w, 6.h, 20.w, 32.h),
                    children: <Widget>[
                      Container(
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F2FF),
                          borderRadius: BorderRadius.circular(18.r),
                        ),
                        child:
                            'Book 1-on-1 non-medical specialists in Lactation, Sleep & Routine, or Parent Coaching. Your partner pediatrician remains your medical Care Partner.'
                                .appText(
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
                          children: MyExpertsCubit.categories.map((String cat) {
                            final bool selected = state.selectedCategory == cat;
                            return Padding(
                              padding: EdgeInsets.only(right: 8.w),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(24.r),
                                onTap: () => cubit.selectCategory(cat),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 14.w,
                                    vertical: 8.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? primaryColor
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(24.r),
                                    border: Border.all(
                                      color: selected
                                          ? primaryColor
                                          : const Color(0xFFE5DDD5),
                                    ),
                                  ),
                                  child: cat.appText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: selected ? Colors.white : darkBlue,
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
                              borderRadius: BorderRadius.circular(22.r),
                              border: Border.all(
                                color: const Color(0xFFF0E9E2),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: <Widget>[
                                    Flexible(
                                      child: InfoChip(
                                        chipTitle: guide.supportAreas.isNotEmpty
                                            ? guide.supportAreas.first
                                            : 'Specialist',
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
                                guide.title.appText(
                                  fontSize: 13,
                                  color: greyColor6,
                                  textAlign: TextAlign.start,
                                ),
                                6.spaceH,
                                'Languages: ${guide.languages.join(', ')}'
                                    .appText(
                                      fontSize: 12,
                                      color: greyColor4,
                                      textAlign: TextAlign.start,
                                    ),
                                12.spaceH,
                                AppButton(
                                  padding: EdgeInsets.zero,
                                  height: 44.h,
                                  fontSize: 13,
                                  title: 'Select slot & book',
                                  onTap: () =>
                                      _openBookingSheet(context, cubit, guide),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (state.bookings.isNotEmpty) ...<Widget>[
                        16.spaceH,
                        'YOUR EXPERT BOOKINGS'.appText(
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
                                borderRadius: BorderRadius.circular(18.r),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        '${booking.specialistName} (${booking.category})'
                                            .appText(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: darkBlue,
                                              textAlign: TextAlign.start,
                                            ),
                                        4.spaceH,
                                        '${booking.slotLabel} · ${booking.status}'
                                            .appText(
                                              fontSize: 12,
                                              color: greyColor6,
                                              textAlign: TextAlign.start,
                                            ),
                                      ],
                                    ),
                                  ),
                                  if (booking.status != 'completed')
                                    TextButton(
                                      onPressed: () => _openCompletePlanDialog(
                                        context,
                                        cubit,
                                        booking,
                                      ),
                                      child: 'Complete'.appText(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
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
  }
}
