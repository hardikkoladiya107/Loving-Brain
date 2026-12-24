import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_text_field.dart';
import 'package:loving_brain/ui/widget/base_button.dart';

/// Input returned when parent manually adds a doctor-recommended optional vaccine.
class OptionalVaccineDraft {
  const OptionalVaccineDraft({
    required this.vaccineName,
    this.doctorNote = '',
    this.remindMe = false,
    this.reminderDate,
  });

  final String vaccineName;
  final String doctorNote;
  final bool remindMe;
  final DateTime? reminderDate;
}

/// Bottom sheet per v3 Spec §7: Optional doctor-recommended vaccines.
/// Reminder starts OFF by default and never mixes with routine overdue logic.
Future<OptionalVaccineDraft?> showOptionalVaccineSheet(BuildContext context) {
  return showModalBottomSheet<OptionalVaccineDraft>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => const OptionalVaccineSheet(),
  );
}

class OptionalVaccineSheet extends StatefulWidget {
  const OptionalVaccineSheet({super.key});

  @override
  State<OptionalVaccineSheet> createState() => _OptionalVaccineSheetState();
}

class _OptionalVaccineSheetState extends State<OptionalVaccineSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _noteCtrl;
  bool _remindMe = false;
  DateTime? _reminderDate;
  String _errorText = '';

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _noteCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickReminderDate() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime lastDate = today.add(const Duration(days: 730));
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: clampPickerDate(
        _reminderDate ?? today.add(const Duration(days: 7)),
        today,
        lastDate,
      ),
      firstDate: today,
      lastDate: lastDate,
    );
    if (picked != null && mounted) {
      setState(() {
        _reminderDate = picked;
      });
    }
  }

  void _submit() {
    final String name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorText = AppLocale.tr(
          context,
          LocaleKeys.pleaseEnterOrSelectVaccineName,
          'Please enter or select a vaccine name.',
        );
      });
      return;
    }
    Navigator.of(context).pop<OptionalVaccineDraft>(
      OptionalVaccineDraft(
        vaccineName: name,
        doctorNote: _noteCtrl.text.trim(),
        remindMe: _remindMe,
        reminderDate: _remindMe ? _reminderDate : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFFEF8F4),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
          ),
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 44.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: greyColor4,
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),
                14.spaceH,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          InfoChip(
                            chipTitle: AppLocale.tr(
                              context,
                              LocaleKeys.optionalAskPediatricianUpper,
                              'OPTIONAL · ASK PEDIATRICIAN',
                            ),
                            bgColor: const Color(0xFFF3F2FF),
                            color: secondaryColor,
                          ),
                          8.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.addOptionalVaccineNoteTitle,
                            'Add optional vaccine note',
                          ).appText(
                            fontSize: 21,
                            fraunces: true,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                          4.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.optionalNeverMarkedOverdueDesc,
                            'Optional items are never marked overdue or mandatory.',
                          ).appText(
                            fontSize: 12,
                            color: greyColor6,
                            textAlign: TextAlign.start,
                          ),
                        ],
                      ),
                    ),
                    12.spaceW,
                    BaseButton(
                      key: const ValueKey<String>(
                        'optional_vaccine_close_button',
                      ),
                      onTap: () =>
                          Navigator.of(context).pop<OptionalVaccineDraft>(),
                      child: Container(
                        width: 36.w,
                        height: 36.w,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFE5DDD5)),
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          color: darkBlue,
                          size: 20.sp,
                        ),
                      ),
                    ),
                  ],
                ),
                14.spaceH,
                AppLocale.tr(
                  context,
                  LocaleKeys.quickSuggestionsLabel,
                  'Quick suggestions',
                ).appText(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: greyColor9,
                  textAlign: TextAlign.start,
                ),
                8.spaceH,
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: OptionalChildVaccineModel.commonSuggestions.map((
                    String suggestion,
                  ) {
                    final String displaySuggestion =
                        OptionalChildVaccineModel.localizeSuggestion(
                          suggestion,
                        );
                    final bool isPicked =
                        _nameCtrl.text.trim().toLowerCase() ==
                            suggestion.toLowerCase() ||
                        _nameCtrl.text.trim().toLowerCase() ==
                            displaySuggestion.toLowerCase();
                    return InkWell(
                      borderRadius: BorderRadius.circular(20.r),
                      onTap: () {
                        setState(() {
                          _nameCtrl.text = displaySuggestion;
                          _errorText = '';
                        });
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 7.h,
                        ),
                        decoration: BoxDecoration(
                          color: isPicked
                              ? const Color(0xFFF3F2FF)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(
                            color: isPicked
                                ? secondaryColor
                                : const Color(0xFFE4DCD4),
                          ),
                        ),
                        child: displaySuggestion.appText(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isPicked ? secondaryColor : darkBlue,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                14.spaceH,
                AppTextField(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.vaccineNameLabel,
                    'Vaccine name',
                  ),
                  hint: AppLocale.tr(
                    context,
                    LocaleKeys.vaccineExampleFluHint,
                    'e.g. Influenza (Flu)',
                  ),
                  controller: _nameCtrl,
                  error: _errorText.isNotEmpty ? _errorText : null,
                  onChanged: (_) {
                    if (_errorText.isNotEmpty) {
                      setState(() => _errorText = '');
                    }
                  },
                ),
                10.spaceH,
                AppTextField(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.pediatricianOpNoteOptionalLabel,
                    'Pediatrician / OP note (optional)',
                  ),
                  hint: AppLocale.tr(
                    context,
                    LocaleKeys.vaccineOpNoteExampleHint,
                    'e.g. Doctor suggested discussing at 6m check-in',
                  ),
                  controller: _noteCtrl,
                  maxLines: 2,
                  minLines: 2,
                ),
                12.spaceH,
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: const Color(0xFFEAE2DA)),
                  ),
                  child: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.remindMeOffByDefaultTitle,
                                  'Remind me (OFF by default)',
                                ).appText(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: darkBlue,
                                  textAlign: TextAlign.start,
                                ),
                                2.spaceH,
                                AppLocale.tr(
                                  context,
                                  LocaleKeys.turnOnPersonalNoteReminderSub,
                                  'Turn on only if you want a personal note reminder.',
                                ).appText(
                                  fontSize: 11,
                                  color: greyColor6,
                                  textAlign: TextAlign.start,
                                ),
                              ],
                            ),
                          ),
                          Switch.adaptive(
                            value: _remindMe,
                            activeTrackColor: secondaryColor,
                            onChanged: (bool val) {
                              setState(() {
                                _remindMe = val;
                              });
                            },
                          ),
                        ],
                      ),
                      if (_remindMe) ...<Widget>[
                        8.spaceH,
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _pickReminderDate,
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFFE2DAD2)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18.r),
                              ),
                            ),
                            child:
                                (_reminderDate != null
                                        ? AppLocale.tr(
                                            context,
                                            LocaleKeys.reminderDateValue,
                                            'Reminder date: ${DateFormat('d MMM yyyy').format(_reminderDate!)}',
                                            namedArgs: <String, String>{
                                              'date': DateFormat(
                                                'd MMM yyyy',
                                                Localizations.localeOf(
                                                  context,
                                                ).languageCode,
                                              ).format(_reminderDate!),
                                            },
                                          )
                                        : AppLocale.tr(
                                            context,
                                            LocaleKeys
                                                .chooseReminderDateOptionalBtn,
                                            'Choose reminder date (optional)',
                                          ))
                                    .appText(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: secondaryColor,
                                    ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                16.spaceH,
                AppButton(
                  key: const ValueKey<String>('save_optional_vaccine_button'),
                  padding: EdgeInsets.zero,
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.saveOptionalVaccineBtn,
                    'Save Optional Vaccine',
                  ),
                  onTap: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
