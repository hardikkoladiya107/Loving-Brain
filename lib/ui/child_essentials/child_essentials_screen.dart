import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/user_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_text_field.dart';
import 'package:loving_brain/ui/widget/text_controller_scope.dart';

import 'bloc/child_essentials_cubit.dart';
import 'bloc/child_essentials_state.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';

/// Screen 53: Child Essentials.
/// Conforms strictly to AGENTS.md Rules 3, 5, and 6.
class ChildEssentialsScreen extends StatefulWidget {
  const ChildEssentialsScreen({super.key});

  @override
  State<ChildEssentialsScreen> createState() => _ChildEssentialsScreenState();
}

class _ChildEssentialsScreenState extends State<ChildEssentialsScreen> {
  String? _coParentName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChildEssentialsCubit>().init();
      _loadCoParentName();
    });
  }

  Future<void> _loadCoParentName() async {
    final UserModel? user = preferences.getUserModel();
    final ChildModel? child = preferences.getChildModel();
    final String selfUid = user?.uid?.trim() ?? '';
    final List<String> candidates =
        <String>[
              ...(child?.parentReferenceIds ?? const <String>[]),
              ...(user?.linkedUserIds ?? const <String>[]),
              if (user?.partnerUserId?.trim().isNotEmpty == true)
                user!.partnerUserId!.trim(),
            ]
            .where((String id) => id.trim().isNotEmpty && id.trim() != selfUid)
            .toSet()
            .toList();
    if (candidates.isNotEmpty) {
      try {
        final UserModel? partnerUser = await UserRepo.instance.getUserById(
          uid: candidates.first,
        );
        if (!mounted) {
          return;
        }
        final String name =
            (partnerUser?.parentName != null &&
                partnerUser!.parentName!.trim().isNotEmpty)
            ? partnerUser.parentName!.trim()
            : (partnerUser?.relationshipToChild ??
                  AppLocale.tr(
                    context,
                    LocaleKeys.coParentFallbackRole,
                    'Co-parent',
                  ));
        if (name.isNotEmpty) {
          setState(() {
            _coParentName = name;
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _showAddItemDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _AddEssentialItemDialog(
          onAdd: (String category, String value) {
            final ChildEssentialsCubit cubit = context
                .read<ChildEssentialsCubit>();
            if (category == 'Allergies') {
              cubit.addAllergy(value);
            } else if (category == 'Medications') {
              cubit.addMedication(value);
            } else if (category == 'EmergencyContacts') {
              cubit.addEmergencyContact(value);
            }
          },
        );
      },
    );
  }

  Future<void> _showPediatricianDialog(
    BuildContext context,
    ChildEssentialsState state,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return TextControllerScope(
          initialTexts: <String>[state.pediatrician],
          builder:
              (BuildContext scopeCtx, List<TextEditingController> controllers) {
                final TextEditingController ctrl = controllers.first;
                return AlertDialog(
                  backgroundColor: const Color(0xFFFEF8F4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  title:
                      AppLocale.tr(
                        context,
                        LocaleKeys.editPediatricianTitle,
                        'Pediatrician',
                      ).appText(
                        fontSize: 20,
                        fraunces: true,
                        color: darkBlue,
                        textAlign: TextAlign.start,
                      ),
                  content: AppTextField(
                    controller: ctrl,
                    hint: AppLocale.tr(
                      context,
                      LocaleKeys.pediatricianExampleHint,
                      'e.g., Dr. Nair · Rainbow Clinic',
                    ),
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: AppLocale.tr(
                        context,
                        LocaleKeys.cancel,
                        'Cancel',
                      ).appText(fontSize: 14, color: greyColor),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      onPressed: () {
                        context.read<ChildEssentialsCubit>().setPediatrician(
                          ctrl.text.trim(),
                        );
                        Navigator.pop(dialogContext);
                      },
                      child: AppLocale.tr(context, LocaleKeys.save, 'Save')
                          .appText(
                            fontSize: 14,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                );
              },
        );
      },
    );
  }

  Future<void> _showEmergencyContactsDialog(
    BuildContext context,
    ChildEssentialsState state,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return TextControllerScope(
          initialTexts: const <String>[''],
          builder:
              (BuildContext scopeCtx, List<TextEditingController> controllers) {
                final TextEditingController ctrl = controllers.first;
                return StatefulBuilder(
                  builder: (BuildContext ctx, StateSetter setLocalState) {
                    final List<String> contacts = context
                        .read<ChildEssentialsCubit>()
                        .state
                        .emergencyContacts;
                    return AlertDialog(
                      backgroundColor: const Color(0xFFFEF8F4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      title:
                          AppLocale.tr(
                            context,
                            LocaleKeys.emergencyContactsTitle,
                            'Emergency contacts',
                          ).appText(
                            fontSize: 20,
                            fraunces: true,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                          ),
                      content: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            for (int i = 0; i < contacts.length; i++)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                title: contacts[i].appText(
                                  fontSize: 14,
                                  color: darkBlue,
                                  textAlign: TextAlign.start,
                                ),
                                trailing: IconButton(
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20.sp,
                                    color: primaryColor,
                                  ),
                                  onPressed: () {
                                    context
                                        .read<ChildEssentialsCubit>()
                                        .removeEmergencyContact(i);
                                    setLocalState(() {});
                                  },
                                ),
                              ),
                            8.spaceH,
                            AppTextField(
                              controller: ctrl,
                              hint: AppLocale.tr(
                                context,
                                LocaleKeys.emergencyContactExampleHint,
                                'e.g., Grandma Meera +91 98...',
                              ),
                            ),
                          ],
                        ),
                      ),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: AppLocale.tr(
                            context,
                            LocaleKeys.closeAction,
                            'Close',
                          ).appText(fontSize: 14, color: greyColor),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                          onPressed: () {
                            final String val = ctrl.text.trim();
                            if (val.isNotEmpty) {
                              context
                                  .read<ChildEssentialsCubit>()
                                  .addEmergencyContact(val);
                              ctrl.clear();
                              setLocalState(() {});
                            } else {
                              Navigator.pop(dialogContext);
                            }
                          },
                          child:
                              AppLocale.tr(
                                context,
                                LocaleKeys.addButton,
                                'Add',
                              ).appText(
                                fontSize: 14,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    );
                  },
                );
              },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChildEssentialsCubit, ChildEssentialsState>(
      listener: (BuildContext context, ChildEssentialsState state) {
        state.fetchStatus.whenOrNull(
          error: (Exception error) {
            showSnackBar(
              message: error.toString().replaceAll('Exception: ', ''),
              type: SnackBarType.ERROR,
            );
          },
        );
      },
      builder: (BuildContext context, ChildEssentialsState state) {
        final String allergiesSubtitle = state.allergies.isEmpty
            ? AppLocale.tr(
                context,
                LocaleKeys.noneRecordedLabel,
                'None recorded',
              )
            : state.allergies.join(', ');
        final String medicationsSubtitle = state.medications.isEmpty
            ? AppLocale.tr(
                context,
                LocaleKeys.noneRecordedLabel,
                'None recorded',
              )
            : state.medications.join(', ');
        final String contactsSubtitle = state.emergencyContacts.isEmpty
            ? AppLocale.tr(
                context,
                LocaleKeys.noneRecordedLabel,
                'None recorded',
              )
            : state.emergencyContacts.join(', ');
        final String pediatricianSubtitle = state.pediatrician.trim().isEmpty
            ? AppLocale.tr(context, LocaleKeys.notSetLabel, 'Not set')
            : state.pediatrician.trim();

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
                      child: ListView(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        children: [
                          16.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.childEssentialsTitle,
                            'Child essentials',
                          ).appText(
                            fontSize: 32,
                            color: greyColor9,
                            fraunces: true,
                            textAlign: TextAlign.start,
                          ),
                          8.spaceH,
                          AppLocale.tr(
                            context,
                            LocaleKeys.fewThingsNeedInHurryDesc,
                            'The few things someone would need in a hurry.',
                          ).appText(
                            fontSize: 14,
                            color: greyColor,
                            textAlign: TextAlign.start,
                          ),
                          24.spaceH,
                          if (!context
                              .read<ChildEssentialsCubit>()
                              .canViewEssentials) ...<Widget>[
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(18.w),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20.r),
                                border: Border.all(
                                  color: const Color(0xFFF0E9E2),
                                ),
                              ),
                              child:
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.childEssentialsRestrictedPrivacy,
                                    'Child essentials are restricted by parent privacy settings.',
                                  ).appText(
                                    fontSize: 14,
                                    color: greyColor6,
                                    textAlign: TextAlign.start,
                                  ),
                            ),
                            24.spaceH,
                          ] else ...<Widget>[
                            _buildListItem(
                              iconPath: Assets.v2.icons.icAllergies.path,
                              iconBgColor: const Color(0xFFFCE4EC),
                              iconColor: const Color(0xFFE91E63),
                              title: AppLocale.tr(
                                context,
                                LocaleKeys.allergiesTitle,
                                'Allergies',
                              ),
                              subtitle: allergiesSubtitle,
                              onTap: () {
                                context.push(RoutePaths.allergies);
                              },
                            ),
                            12.spaceH,
                            _buildListItem(
                              iconPath: Assets.v2.icons.icMedications.path,
                              iconBgColor: orangeLightColor,
                              iconColor: primaryColor,
                              title: AppLocale.tr(
                                context,
                                LocaleKeys.medicationsTitle,
                                'Medications',
                              ),
                              subtitle: medicationsSubtitle,
                              onTap: () {
                                context.push(RoutePaths.medications);
                              },
                            ),
                            12.spaceH,
                            _buildListItem(
                              iconData: Icons.contact_phone_outlined,
                              iconBgColor: const Color(0xFFEAF7EF),
                              iconColor: greenColor,
                              title: AppLocale.tr(
                                context,
                                LocaleKeys.emergencyContactsTitle,
                                'Emergency contacts',
                              ),
                              subtitle: contactsSubtitle,
                              onTap: () =>
                                  _showEmergencyContactsDialog(context, state),
                            ),
                            12.spaceH,
                            _buildListItem(
                              iconData: Icons.medical_information_outlined,
                              iconBgColor: const Color(0xFFF3F1FC),
                              iconColor: secondaryColor,
                              title: AppLocale.tr(
                                context,
                                LocaleKeys.pediatricianTitle,
                                'Pediatrician',
                              ),
                              subtitle: pediatricianSubtitle,
                              onTap: () =>
                                  _showPediatricianDialog(context, state),
                            ),
                            16.spaceH,
                            AppButton(
                              onTap: () => _showAddItemDialog(context),
                              padding: EdgeInsets.zero,
                              backgroundColor: Colors.transparent,
                              borderColor: greyColor.withValues(alpha: 0.3),
                              widget: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12.w,
                                  vertical: 6.h,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add,
                                      color: greyColor14,
                                      size: 20.sp,
                                    ),
                                    8.spaceW,
                                    Flexible(
                                      child:
                                          AppLocale.tr(
                                            context,
                                            LocaleKeys.addAnotherItemBtn,
                                            'Add another item',
                                          ).appText(
                                            fontSize: 18,
                                            color: greyColor14,
                                            fontWeight: FontWeight.w500,
                                            textAlign: TextAlign.center,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            24.spaceH,
                          ],
                          Container(
                            padding: EdgeInsets.all(20.r),
                            decoration: BoxDecoration(
                              color: softPeachOrange,
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.info,
                                      color: greyColor9,
                                      size: 20.sp,
                                    ),
                                    8.spaceW,
                                    Expanded(
                                      child:
                                          AppLocale.tr(
                                            context,
                                            LocaleKeys.whoCanSeeThisHeading,
                                            'Who can see this',
                                          ).appText(
                                            fontSize: 14,
                                            color: greyColor9,
                                            fontWeight: FontWeight.w600,
                                            textAlign: TextAlign.start,
                                          ),
                                    ),
                                  ],
                                ),
                                8.spaceH,
                                ((_coParentName != null &&
                                            _coParentName!.trim().isNotEmpty)
                                        ? AppLocale.tr(
                                            context,
                                            LocaleKeys
                                                .coParentNamedEssentialsScopeDesc,
                                            '$_coParentName, and anyone else you give access to. Keep it to what a carer or clinician would need quickly not a full medical record.',
                                            namedArgs: <String, String>{
                                              'name': _coParentName!,
                                            },
                                          )
                                        : AppLocale.tr(
                                            context,
                                            LocaleKeys
                                                .linkedCoParentsEssentialsScopeDesc,
                                            'Your linked co-parents, and anyone else you give access to. Keep it to what a carer or clinician would need quickly not a full medical record.',
                                          ))
                                    .appText(
                                      fontSize: 14,
                                      color: greyColor9,
                                      textAlign: TextAlign.start,
                                      height: 1.4,
                                    ),
                              ],
                            ),
                          ),
                          140.spaceH,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildListItem({
    IconData? iconData,
    String? iconPath,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.all(20.r),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          children: [
            Container(
              width: 48.w,
              height: 48.w,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Center(
                child: iconPath != null
                    ? Image.asset(
                        iconPath,
                        width: 24.sp,
                        height: 24.sp,
                        fit: BoxFit.contain,
                      )
                    : Icon(iconData, color: iconColor, size: 24.sp),
              ),
            ),
            16.spaceW,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title.appText(
                    fontSize: 16,
                    color: greyColor9,
                    fontWeight: FontWeight.w500,
                    textAlign: TextAlign.start,
                  ),
                  4.spaceH,
                  subtitle.appText(
                    fontSize: 14,
                    color: greyColor,
                    textAlign: TextAlign.start,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: greyColor, size: 24.sp),
          ],
        ),
      ),
    );
  }
}

class _AddEssentialItemDialog extends StatefulWidget {
  final void Function(String category, String value) onAdd;

  const _AddEssentialItemDialog({required this.onAdd});

  @override
  State<_AddEssentialItemDialog> createState() =>
      _AddEssentialItemDialogState();
}

class _AddEssentialItemDialogState extends State<_AddEssentialItemDialog> {
  late final TextEditingController _textController;
  String _selectedCategory = "Allergies";

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFFEF8F4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      title:
          AppLocale.tr(
            context,
            LocaleKeys.addEssentialItemTitle,
            'Add Essential Item',
          ).appText(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: darkBlue,
            textAlign: TextAlign.start,
          ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppLocale.tr(
              context,
              LocaleKeys.selectCategoryColon,
              'Select category:',
            ).appText(
              fontSize: 14,
              color: greyColor,
              textAlign: TextAlign.start,
            ),
            8.spaceH,
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: [
                ChoiceChip(
                  label: Text(
                    AppLocale.tr(
                      context,
                      LocaleKeys.allergySingularLabel,
                      'Allergy',
                    ),
                    style: TextStyle(fontFamily: 'Nunito', fontSize: 12.sp),
                  ),
                  selected: _selectedCategory == "Allergies",
                  selectedColor: orangeLightColor,
                  onSelected: (bool selected) {
                    setState(() => _selectedCategory = "Allergies");
                  },
                ),
                ChoiceChip(
                  label: Text(
                    AppLocale.tr(
                      context,
                      LocaleKeys.symptomMedication,
                      'Medication',
                    ),
                    style: TextStyle(fontFamily: 'Nunito', fontSize: 12.sp),
                  ),
                  selected: _selectedCategory == "Medications",
                  selectedColor: const Color(0xFFF1EEFF),
                  onSelected: (bool selected) {
                    setState(() => _selectedCategory = "Medications");
                  },
                ),
                ChoiceChip(
                  label: Text(
                    AppLocale.tr(
                      context,
                      LocaleKeys.emergencyContactsTitle,
                      'Emergency contacts',
                    ),
                    style: TextStyle(fontFamily: 'Nunito', fontSize: 12.sp),
                  ),
                  selected: _selectedCategory == "EmergencyContacts",
                  selectedColor: const Color(0xFFEAF7EF),
                  onSelected: (bool selected) {
                    setState(() => _selectedCategory = "EmergencyContacts");
                  },
                ),
              ],
            ),
            16.spaceH,
            TextField(
              controller: _textController,
              autofocus: true,
              style: getTextStyle(
                fontSize: 14.sp,
                color: greyColor9,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: AppLocale.tr(
                  context,
                  LocaleKeys.essentialItemExampleHint,
                  'e.g., Peanuts, Ibuprofen 5ml',
                ),
                hintStyle: getTextStyle(
                  fontSize: 14.sp,
                  color: greyColor4,
                  fontWeight: FontWeight.w400,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(
                    color: greyColor.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: AppLocale.tr(
            context,
            LocaleKeys.cancel,
            'Cancel',
          ).appText(fontSize: 14, color: greyColor),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.r),
            ),
          ),
          onPressed: () {
            final String val = _textController.text.trim();
            if (val.isNotEmpty) {
              widget.onAdd(_selectedCategory, val);
            }
            Navigator.pop(context);
          },
          child: AppLocale.tr(context, LocaleKeys.addButton, 'Add').appText(
            fontSize: 14,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
