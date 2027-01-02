import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/ui/feeding/bloc/feeding_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/text_controller_scope.dart';

/// Single Add / Edit / Repeat Feeding popup matching Mockups 6 & 7:
/// `Breastfeed`, `Bottle`, `Food`.
Future<bool> showAddFeedingSheet(
  BuildContext context, {
  FeedingLogModel? existingLog,
  FeedingLogModel? repeatFromBottle,
  FeedingType initialType = FeedingType.breastfeed,
}) async {
  final bool? saved = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) => _AddFeedingSheet(
      existingLog: existingLog,
      repeatFromBottle: repeatFromBottle,
      initialType: initialType,
    ),
  );
  if (saved == true && context.mounted) {
    try {
      context.read<TodayCubit>().init();
    } catch (_) {}
  }
  return saved == true;
}

class _AddFeedingSheet extends StatefulWidget {
  const _AddFeedingSheet({
    this.existingLog,
    this.repeatFromBottle,
    required this.initialType,
  });

  final FeedingLogModel? existingLog;
  final FeedingLogModel? repeatFromBottle;
  final FeedingType initialType;

  @override
  State<_AddFeedingSheet> createState() => _AddFeedingSheetState();
}

class _AddFeedingSheetState extends State<_AddFeedingSheet> {
  static const List<String> _defaultFoodOptions = <String>[
    'Banana',
    'Rice & dal',
    'Idli',
    'Khichdi',
    'Curd',
  ];

  late FeedingType _selectedType;
  late DateTime _timestamp;
  BreastSide? _breastSide;
  int? _durationMinutes;
  MilkType? _milkType;
  int? _bottleAmountMl;
  MealType _mealType = MealType.snack;
  late List<String> _availableFoods;
  late List<String> _selectedFoods;
  FoodAmount? _foodAmount;
  late final TextEditingController _notesCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _availableFoods = List<String>.from(_defaultFoodOptions);
    final FeedingLogModel? seed = widget.existingLog ?? widget.repeatFromBottle;
    _notesCtrl = TextEditingController(text: seed?.notes ?? '');
    if (seed != null) {
      _selectedType = seed.type;
      _timestamp = widget.existingLog != null ? seed.timestamp : DateTime.now();
      _breastSide = seed.breastSide;
      _durationMinutes = seed.durationMinutes;
      _milkType = seed.milkType;
      _bottleAmountMl = seed.bottleAmountMl;
      _mealType = seed.mealType ?? MealType.snack;
      _selectedFoods = List<String>.from(seed.foodItems);
      for (final String f in _selectedFoods) {
        if (!_availableFoods.contains(f)) {
          _availableFoods.add(f);
        }
      }
      _foodAmount = seed.foodAmount;
    } else {
      _selectedType = widget.initialType;
      _timestamp = DateTime.now();
      _selectedFoods = <String>[];
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTimestamp() async {
    final DateTime now = DateTime.now();
    final DateTime firstDate = now.subtract(const Duration(days: 30));
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: clampPickerDate(_timestamp, firstDate, now),
      firstDate: firstDate,
      lastDate: now,
    );
    if (pickedDate == null || !mounted) {
      return;
    }
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_timestamp),
    );
    if (pickedTime == null || !mounted) {
      return;
    }
    final DateTime combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    setState(() {
      _timestamp = combined.isAfter(DateTime.now()) ? DateTime.now() : combined;
    });
  }

  Future<void> _promptCustomDuration() async {
    final int? value = await showDialog<int>(
      context: context,
      builder: (BuildContext dialogContext) {
        return TextControllerScope(
          initialTexts: <String>[(_durationMinutes ?? 15).toString()],
          builder:
              (BuildContext scopeCtx, List<TextEditingController> controllers) {
                final TextEditingController ctrl = controllers.first;
                return AlertDialog(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.durationMinutesTitle,
                    'Duration (minutes)',
                  ).appText(fontSize: 18, fraunces: true, color: darkBlue),
                  content: TextField(
                    controller: ctrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: AppLocale.tr(
                        context,
                        LocaleKeys.hintEg25,
                        'e.g. 25',
                      ),
                    ),
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, -1),
                      child: AppLocale.tr(
                        context,
                        LocaleKeys.clearAction,
                        'Clear',
                      ).appText(color: greyColor6),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: AppLocale.tr(
                        context,
                        LocaleKeys.cancel,
                        'Cancel',
                      ).appText(color: greyColor6),
                    ),
                    TextButton(
                      onPressed: () {
                        final int? parsed = int.tryParse(ctrl.text.trim());
                        if (parsed == null || parsed < 1 || parsed > 180) {
                          showSnackBar(
                            message: AppLocale.tr(
                              context,
                              LocaleKeys.enterDuration1to180Error,
                              'Enter a duration between 1 and 180 minutes.',
                            ),
                            type: SnackBarType.ERROR,
                          );
                          return;
                        }
                        Navigator.pop(dialogContext, parsed);
                      },
                      child: AppLocale.tr(context, LocaleKeys.done, 'Done')
                          .appText(
                            color: secondaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                );
              },
        );
      },
    );
    if (value != null && mounted) {
      setState(() => _durationMinutes = value < 0 ? null : value);
    }
  }

  Future<void> _promptCustomAmount() async {
    final int? value = await showDialog<int>(
      context: context,
      builder: (BuildContext dialogContext) {
        return TextControllerScope(
          initialTexts: <String>[(_bottleAmountMl ?? 120).toString()],
          builder:
              (BuildContext scopeCtx, List<TextEditingController> controllers) {
                final TextEditingController ctrl = controllers.first;
                return AlertDialog(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.amountMlTitle,
                    'Amount (ml)',
                  ).appText(fontSize: 18, fraunces: true, color: darkBlue),
                  content: TextField(
                    controller: ctrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: AppLocale.tr(
                        context,
                        LocaleKeys.hintEg120,
                        'e.g. 120',
                      ),
                    ),
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, -1),
                      child: AppLocale.tr(
                        context,
                        LocaleKeys.clearAction,
                        'Clear',
                      ).appText(color: greyColor6),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: AppLocale.tr(
                        context,
                        LocaleKeys.cancel,
                        'Cancel',
                      ).appText(color: greyColor6),
                    ),
                    TextButton(
                      onPressed: () {
                        final int? parsed = int.tryParse(ctrl.text.trim());
                        if (parsed == null || parsed < 1 || parsed > 1000) {
                          showSnackBar(
                            message: AppLocale.tr(
                              context,
                              LocaleKeys.enterAmount1to1000Error,
                              'Enter an amount between 1 and 1000 ml.',
                            ),
                            type: SnackBarType.ERROR,
                          );
                          return;
                        }
                        Navigator.pop(dialogContext, parsed);
                      },
                      child: AppLocale.tr(context, LocaleKeys.done, 'Done')
                          .appText(
                            color: secondaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                );
              },
        );
      },
    );
    if (value != null && mounted) {
      setState(() => _bottleAmountMl = value < 0 ? null : value);
    }
  }

  Future<void> _promptCustomFood() async {
    final String? foodName = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return TextControllerScope(
          initialTexts: const <String>[''],
          builder:
              (BuildContext scopeCtx, List<TextEditingController> controllers) {
                final TextEditingController ctrl = controllers.first;
                return AlertDialog(
                  title: AppLocale.tr(
                    context,
                    LocaleKeys.addFoodItemTitle,
                    'Add food item',
                  ).appText(fontSize: 18, fraunces: true, color: darkBlue),
                  content: TextField(
                    controller: ctrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: AppLocale.tr(
                        context,
                        LocaleKeys.hintEgRagiPorridge,
                        'e.g. Ragi porridge',
                      ),
                    ),
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: AppLocale.tr(
                        context,
                        LocaleKeys.cancel,
                        'Cancel',
                      ).appText(color: greyColor6),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.pop(dialogContext, ctrl.text.trim()),
                      child: AppLocale.tr(context, LocaleKeys.addButton, 'Add')
                          .appText(
                            color: secondaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                );
              },
        );
      },
    );
    if (foodName != null && foodName.isNotEmpty && mounted) {
      setState(() {
        if (!_availableFoods.contains(foodName)) {
          _availableFoods.add(foodName);
        }
        if (!_selectedFoods.contains(foodName)) {
          _selectedFoods.add(foodName);
        }
      });
    }
  }

  String _formattedTimestampLabel() {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime targetDay = DateTime(
      _timestamp.year,
      _timestamp.month,
      _timestamp.day,
    );
    final String timeStr = AppLocale.formatDate(
      _timestamp,
      'h:mm a',
      context: context,
    );
    if (targetDay == today) {
      return AppLocale.tr(
        context,
        LocaleKeys.todayDotTime,
        'Today · $timeStr',
        namedArgs: <String, String>{'time': timeStr},
      );
    }
    if (targetDay == today.subtract(const Duration(days: 1))) {
      return AppLocale.tr(
        context,
        LocaleKeys.yesterdayDotTime,
        'Yesterday · $timeStr',
        namedArgs: <String, String>{'time': timeStr},
      );
    }
    return '${AppLocale.formatDate(_timestamp, 'd MMM', context: context)} · $timeStr';
  }

  Future<void> _save() async {
    if (_isSaving) {
      return;
    }
    setState(() => _isSaving = true);

    final FeedingCubit cubit = context.read<FeedingCubit>();
    final FeedingLogModel model = FeedingLogModel(
      id: widget.existingLog?.id,
      ref: widget.existingLog?.ref,
      type: _selectedType,
      timestamp: _timestamp,
      breastSide: _selectedType == FeedingType.breastfeed ? _breastSide : null,
      durationMinutes: _selectedType == FeedingType.breastfeed
          ? _durationMinutes
          : null,
      milkType: _selectedType == FeedingType.bottle ? _milkType : null,
      bottleAmountMl: _selectedType == FeedingType.bottle
          ? _bottleAmountMl
          : null,
      mealType: _selectedType == FeedingType.food ? _mealType : null,
      foodItems: _selectedType == FeedingType.food
          ? List<String>.from(_selectedFoods)
          : const <String>[],
      foodAmount: _selectedType == FeedingType.food ? _foodAmount : null,
      notes: _notesCtrl.text.trim(),
      caregiverName: widget.existingLog?.caregiverName ?? '',
      userId: widget.existingLog?.userId,
      childId: widget.existingLog?.childId,
      createdAt: widget.existingLog?.createdAt ?? DateTime.now(),
    );

    final bool ok = await cubit.saveFeedingLog(model);
    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);
    if (ok) {
      showSnackBar(
        message: AppLocale.tr(
          context,
          LocaleKeys.feedingSaved,
          'Feeding saved',
        ),
        type: SnackBarType.SUCCESS,
      );
      Navigator.of(context).pop(true);
    } else {
      String errMsg = AppLocale.tr(
        context,
        LocaleKeys.unableSaveFeedingError,
        'Unable to save feeding update.',
      );
      final ApiResultStatus status = cubit.state.saveStatus;
      if (status is Error<dynamic>) {
        errMsg = status.error.toString().replaceAll('Exception: ', '');
      }
      showSnackBar(message: errMsg, type: SnackBarType.ERROR);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? lastBreast = context
        .watch<FeedingCubit>()
        .lastBreastSideLabel;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        ),
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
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
                    color: const Color(0xFFE0D9D2),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
              ),
              12.spaceH,
              Row(
                children: <Widget>[
                  Expanded(
                    child:
                        AppLocale.tr(
                          context,
                          widget.existingLog != null
                              ? LocaleKeys.editFeedingTitle
                              : LocaleKeys.addFeedingModalTitle,
                          widget.existingLog != null
                              ? 'Edit feeding'
                              : 'Add feeding',
                        ).appText(
                          fontSize: 24,
                          fraunces: true,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: Icon(
                      Icons.close_rounded,
                      color: greyColor6,
                      size: 22.sp,
                    ),
                  ),
                ],
              ),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.access_time_rounded,
                    size: 16.sp,
                    color: greyColor6,
                  ),
                  6.spaceW,
                  Expanded(
                    child: _formattedTimestampLabel().appText(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: greyColor6,
                      textAlign: TextAlign.start,
                    ),
                  ),
                  8.spaceW,
                  TextButton(
                    onPressed: _pickTimestamp,
                    child:
                        AppLocale.tr(
                          context,
                          LocaleKeys.changeAction,
                          'Change',
                        ).appText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: secondaryColor,
                        ),
                  ),
                ],
              ),
              10.spaceH,
              Row(
                children: <Widget>[
                  Expanded(
                    child: _FeedingTypeTile(
                      icon: Icons.favorite_border_rounded,
                      label: AppLocale.tr(
                        context,
                        LocaleKeys.breastfeedOption,
                        'Breastfeed',
                      ),
                      selected: _selectedType == FeedingType.breastfeed,
                      onTap: () => setState(
                        () => _selectedType = FeedingType.breastfeed,
                      ),
                    ),
                  ),
                  10.spaceW,
                  Expanded(
                    child: _FeedingTypeTile(
                      icon: Icons.local_drink_outlined,
                      label: AppLocale.tr(
                        context,
                        LocaleKeys.bottleOption,
                        'Bottle',
                      ),
                      selected: _selectedType == FeedingType.bottle,
                      onTap: () =>
                          setState(() => _selectedType = FeedingType.bottle),
                    ),
                  ),
                  10.spaceW,
                  Expanded(
                    child: _FeedingTypeTile(
                      icon: Icons.restaurant_rounded,
                      label: AppLocale.tr(
                        context,
                        LocaleKeys.foodOption,
                        'Food',
                      ),
                      selected: _selectedType == FeedingType.food,
                      onTap: () =>
                          setState(() => _selectedType = FeedingType.food),
                    ),
                  ),
                ],
              ),
              18.spaceH,
              if (_selectedType == FeedingType.breastfeed)
                _buildBreastfeedControls(context, lastBreast)
              else if (_selectedType == FeedingType.bottle)
                _buildBottleControls(context)
              else
                _buildFoodControls(context),
              16.spaceH,
              _sectionHeader(
                AppLocale.tr(
                  context,
                  LocaleKeys.feedingNotesOptionalLabel,
                  'Notes (optional)',
                ),
              ),
              8.spaceH,
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: AppLocale.tr(
                    context,
                    LocaleKeys.feedingNotesOptionalHint,
                    'Add any helpful detail about this feed',
                  ),
                  filled: true,
                  fillColor: const Color(0xFFFAF8F6),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    borderSide: const BorderSide(color: Color(0xFFE6DFD8)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    borderSide: const BorderSide(color: Color(0xFFE6DFD8)),
                  ),
                ),
              ),
              20.spaceH,
              AppButton(
                padding: EdgeInsets.zero,
                height: 50.h,
                backgroundColor: const Color(0xFF4F467A),
                borderColor: const Color(0xFF4F467A),
                isLoading: _isSaving,
                title: _isSaving
                    ? AppLocale.tr(
                        context,
                        LocaleKeys.savingLoading,
                        'Saving...',
                      )
                    : AppLocale.tr(
                        context,
                        LocaleKeys.saveFeedingBtn,
                        'Save feeding',
                      ),
                onTap: _isSaving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBreastfeedControls(BuildContext context, String? lastBreast) {
    final List<int> quickDurations = <int>[5, 10, 15, 20];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionHeader(
          AppLocale.tr(context, LocaleKeys.whichSideLabel, 'Which side?'),
          trailing: AppLocale.tr(context, LocaleKeys.optionalLabel, 'Optional'),
        ),
        10.spaceH,
        Row(
          children: <Widget>[
            Expanded(
              child: _SelectablePill(
                label: AppLocale.tr(context, LocaleKeys.leftLabel, 'Left'),
                selected: _breastSide == BreastSide.left,
                onTap: () => setState(
                  () => _breastSide = _breastSide == BreastSide.left
                      ? null
                      : BreastSide.left,
                ),
              ),
            ),
            8.spaceW,
            Expanded(
              child: _SelectablePill(
                label: AppLocale.tr(context, LocaleKeys.rightLabel, 'Right'),
                selected: _breastSide == BreastSide.right,
                onTap: () => setState(
                  () => _breastSide = _breastSide == BreastSide.right
                      ? null
                      : BreastSide.right,
                ),
              ),
            ),
            8.spaceW,
            Expanded(
              child: _SelectablePill(
                label: AppLocale.tr(context, LocaleKeys.bothLabel, 'Both'),
                selected: _breastSide == BreastSide.both,
                onTap: () => setState(
                  () => _breastSide = _breastSide == BreastSide.both
                      ? null
                      : BreastSide.both,
                ),
              ),
            ),
          ],
        ),
        16.spaceH,
        _sectionHeader(
          AppLocale.tr(context, LocaleKeys.durationLabel, 'Duration'),
          trailing: AppLocale.tr(context, LocaleKeys.optionalLabel, 'Optional'),
        ),
        10.spaceH,
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: <Widget>[
            ...quickDurations.map((int mins) {
              return _CompactChip(
                label: AppLocale.tr(
                  context,
                  LocaleKeys.durationMinutesUnit,
                  '$mins min',
                  namedArgs: <String, String>{'minutes': '$mins'},
                ),
                selected: _durationMinutes == mins,
                onTap: () => setState(
                  () =>
                      _durationMinutes = _durationMinutes == mins ? null : mins,
                ),
              );
            }),
            _CompactChip(
              label:
                  (_durationMinutes != null &&
                      !quickDurations.contains(_durationMinutes))
                  ? AppLocale.tr(
                      context,
                      LocaleKeys.durationMinutesUnit,
                      '${_durationMinutes!} min',
                      namedArgs: <String, String>{
                        'minutes': '${_durationMinutes!}',
                      },
                    )
                  : AppLocale.tr(context, LocaleKeys.otherLabel, 'Other'),
              selected:
                  _durationMinutes != null &&
                  !quickDurations.contains(_durationMinutes),
              onTap: _promptCustomDuration,
            ),
          ],
        ),
        if (lastBreast != null && lastBreast.isNotEmpty) ...<Widget>[
          14.spaceH,
          AppLocale.tr(
            context,
            LocaleKeys.lastBreastUsedLabel,
            'Last breast used: {side}',
            namedArgs: <String, String>{'side': lastBreast},
          ).appText(
            fontSize: 12.5,
            color: greyColor6,
            textAlign: TextAlign.start,
          ),
        ],
      ],
    );
  }

  Widget _buildBottleControls(BuildContext context) {
    final int currentAmount = _bottleAmountMl ?? 120;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionHeader(
          AppLocale.tr(context, LocaleKeys.milkTypeLabel, 'Milk type'),
          trailing: AppLocale.tr(context, LocaleKeys.optionalLabel, 'Optional'),
        ),
        10.spaceH,
        Row(
          children: <Widget>[
            Expanded(
              child: _SelectablePill(
                label: AppLocale.tr(
                  context,
                  LocaleKeys.breastMilkLabel,
                  'Breast milk',
                ),
                selected: _milkType == MilkType.breastMilk,
                onTap: () => setState(
                  () => _milkType = _milkType == MilkType.breastMilk
                      ? null
                      : MilkType.breastMilk,
                ),
              ),
            ),
            8.spaceW,
            Expanded(
              child: _SelectablePill(
                label: AppLocale.tr(
                  context,
                  LocaleKeys.formulaLabel,
                  'Formula',
                ),
                selected: _milkType == MilkType.formula,
                onTap: () => setState(
                  () => _milkType = _milkType == MilkType.formula
                      ? null
                      : MilkType.formula,
                ),
              ),
            ),
            8.spaceW,
            Expanded(
              child: _SelectablePill(
                label: AppLocale.tr(context, LocaleKeys.otherLabel, 'Other'),
                selected: _milkType == MilkType.other,
                onTap: () => setState(
                  () => _milkType = _milkType == MilkType.other
                      ? null
                      : MilkType.other,
                ),
              ),
            ),
          ],
        ),
        16.spaceH,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Expanded(
              child:
                  AppLocale.tr(
                    context,
                    LocaleKeys.amountTakenOptional,
                    'Amount taken (optional)',
                  ).appText(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                  ),
            ),
            TextButton(
              onPressed: () => setState(() => _bottleAmountMl = null),
              child: AppLocale.tr(context, LocaleKeys.clearAction, 'Clear')
                  .appText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: secondaryColor,
                  ),
            ),
          ],
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F3FC),
            borderRadius: BorderRadius.circular(18.r),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              _CircleStepBtn(
                icon: Icons.remove_rounded,
                onTap: () => setState(() {
                  final int next = (currentAmount - 10).clamp(10, 500);
                  _bottleAmountMl = next;
                }),
              ),
              GestureDetector(
                onTap: _promptCustomAmount,
                child: Column(
                  children: <Widget>[
                    (_bottleAmountMl != null
                            ? AppLocale.tr(
                                context,
                                LocaleKeys.amountMlUnit,
                                '${_bottleAmountMl!} ml',
                                namedArgs: <String, String>{
                                  'amount': '${_bottleAmountMl!}',
                                },
                              )
                            : AppLocale.tr(
                                context,
                                LocaleKeys.notSetLabel,
                                'Not set',
                              ))
                        .appText(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: darkBlue,
                        ),
                    AppLocale.tr(
                      context,
                      LocaleKeys.tapAmountToEdit,
                      'Tap amount to edit',
                    ).appText(fontSize: 11.5, color: greyColor6),
                  ],
                ),
              ),
              _CircleStepBtn(
                icon: Icons.add_rounded,
                onTap: () => setState(() {
                  final int base = _bottleAmountMl ?? 110;
                  _bottleAmountMl = (base + 10).clamp(10, 500);
                }),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFoodControls(BuildContext context) {
    final List<({MealType type, String label})> meals =
        <({MealType type, String label})>[
          (
            type: MealType.breakfast,
            label: AppLocale.tr(
              context,
              LocaleKeys.breakfastLabel,
              'Breakfast',
            ),
          ),
          (
            type: MealType.lunch,
            label: AppLocale.tr(context, LocaleKeys.lunchLabel, 'Lunch'),
          ),
          (
            type: MealType.dinner,
            label: AppLocale.tr(context, LocaleKeys.dinnerLabel, 'Dinner'),
          ),
          (
            type: MealType.snack,
            label: AppLocale.tr(context, LocaleKeys.snackLabel, 'Snack'),
          ),
        ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionHeader(
          AppLocale.tr(context, LocaleKeys.mealOrSnackLabel, 'Meal or snack'),
        ),
        10.spaceH,
        Row(
          children: meals.map((({MealType type, String label}) m) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: m.type == MealType.snack ? 0 : 6.w,
                ),
                child: _SelectablePill(
                  label: m.label,
                  selected: _mealType == m.type,
                  onTap: () => setState(() => _mealType = m.type),
                ),
              ),
            );
          }).toList(),
        ),
        16.spaceH,
        _sectionHeader(
          AppLocale.tr(
            context,
            LocaleKeys.whatDidTheyEatLabel,
            'What did they eat?',
          ),
          trailing: AppLocale.tr(context, LocaleKeys.optionalLabel, 'Optional'),
        ),
        10.spaceH,
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: <Widget>[
            ..._availableFoods.map((String food) {
              final bool selected = _selectedFoods.contains(food);
              return _CompactChip(
                label: FeedingLogModel.localizeFoodItem(food),
                selected: selected,
                onTap: () {
                  setState(() {
                    if (selected) {
                      _selectedFoods.remove(food);
                    } else {
                      _selectedFoods.add(food);
                    }
                  });
                },
              );
            }),
            _CompactChip(
              label: AppLocale.tr(
                context,
                LocaleKeys.plusOtherButton,
                '+ Other',
              ),
              selected: false,
              onTap: _promptCustomFood,
            ),
          ],
        ),
        16.spaceH,
        _sectionHeader(
          AppLocale.tr(context, LocaleKeys.howMuchLabel, 'How much?'),
          trailing: AppLocale.tr(context, LocaleKeys.optionalLabel, 'Optional'),
        ),
        10.spaceH,
        Row(
          children: <Widget>[
            Expanded(
              child: _SelectablePill(
                label: AppLocale.tr(context, LocaleKeys.littleLabel, 'Little'),
                selected: _foodAmount == FoodAmount.little,
                onTap: () => setState(
                  () => _foodAmount = _foodAmount == FoodAmount.little
                      ? null
                      : FoodAmount.little,
                ),
              ),
            ),
            8.spaceW,
            Expanded(
              child: _SelectablePill(
                label: AppLocale.tr(context, LocaleKeys.someLabel, 'Some'),
                selected: _foodAmount == FoodAmount.some,
                onTap: () => setState(
                  () => _foodAmount = _foodAmount == FoodAmount.some
                      ? null
                      : FoodAmount.some,
                ),
              ),
            ),
            8.spaceW,
            Expanded(
              child: _SelectablePill(
                label: AppLocale.tr(context, LocaleKeys.mostLabel, 'Most'),
                selected: _foodAmount == FoodAmount.most,
                onTap: () => setState(
                  () => _foodAmount = _foodAmount == FoodAmount.most
                      ? null
                      : FoodAmount.most,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _sectionHeader(String title, {String? trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Expanded(
          child: title.appText(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
        ),
        if (trailing != null) ...<Widget>[
          8.spaceW,
          trailing.appText(fontSize: 12, color: greyColor6),
        ],
      ],
    );
  }
}

class _FeedingTypeTile extends StatelessWidget {
  const _FeedingTypeTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 6.w),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF2BC) : const Color(0xFFFAF8F6),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: selected ? const Color(0xFFE7C96B) : const Color(0xFFEBE4DD),
          ),
        ),
        child: Column(
          children: <Widget>[
            Icon(icon, size: 20.sp, color: darkBlue),
            6.spaceH,
            FittedBox(
              fit: BoxFit.scaleDown,
              child: label.appText(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: darkBlue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectablePill extends StatelessWidget {
  const _SelectablePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 6.w),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEEEBFC) : Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: selected ? secondaryColor : const Color(0xFFE6DFD8),
          ),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: label.appText(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected ? secondaryColor : darkBlue,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactChip extends StatelessWidget {
  const _CompactChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 9.h),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEEEBFC) : Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: selected ? secondaryColor : const Color(0xFFE6DFD8),
          ),
        ),
        child: label.appText(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: selected ? secondaryColor : darkBlue,
        ),
      ),
    );
  }
}

class _CircleStepBtn extends StatelessWidget {
  const _CircleStepBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20.r),
      onTap: onTap,
      child: Container(
        width: 36.w,
        height: 36.w,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: secondaryColor.withValues(alpha: 0.3)),
        ),
        child: Icon(icon, color: secondaryColor, size: 18.sp),
      ),
    );
  }
}
