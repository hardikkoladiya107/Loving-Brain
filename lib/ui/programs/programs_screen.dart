import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/content/programs_catalog.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_loading_indicator.dart';

import 'bloc/programs_cubit.dart';
import 'bloc/programs_state.dart';

class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({super.key, this.initialProgramId = ''});

  final String initialProgramId;

  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProgramsCubit>().init(
        initialProgramId: widget.initialProgramId,
      );
    });
  }

  @override
  void dispose() {
    if (EasyLoading.isShow) {
      unawaited(EasyLoading.dismiss(animation: false));
    }
    super.dispose();
  }

  void _openModuleSheet(
    BuildContext context,
    ProgramsCubit cubit,
    ProgramCatalogItem program,
    ProgramModuleItem module,
    bool isCompleted,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                InfoChip(chipTitle: module.durationLabel),
                12.spaceH,
                module.title.appText(
                  fontSize: 22,
                  fraunces: true,
                  color: darkBlue,
                  textAlign: TextAlign.start,
                ),
                10.spaceH,
                module.summary.appText(
                  fontSize: 14,
                  color: greyColor6,
                  textAlign: TextAlign.start,
                  height: 1.45,
                ),
                14.spaceH,
                ...module.keyTakeaways.map(
                  (String tip) => Padding(
                    padding: EdgeInsets.only(bottom: 8.h),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        '• '.appText(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: primaryColor,
                        ),
                        Expanded(
                          child: tip.appText(
                            fontSize: 13,
                            color: darkBlue,
                            textAlign: TextAlign.start,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                18.spaceH,
                AppButton(
                  padding: EdgeInsets.zero,
                  title: isCompleted ? 'Completed' : 'Mark lesson completed',
                  backgroundColor: isCompleted ? greenColor : primaryColor,
                  borderColor: isCompleted ? greenColor : primaryColor,
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    if (!isCompleted) {
                      await cubit.markModuleCompleted(
                        program: program,
                        module: module,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProgramsCubit, ProgramsState>(
      listener: (BuildContext context, ProgramsState state) {
        state.loadStatus.whenOrNull(
          error: (Exception error) {
            if (state.snapshot == null) {
              showSnackBar(
                message: error.toString().replaceAll('Exception: ', ''),
                type: SnackBarType.ERROR,
              );
            }
          },
        );

        state.progressStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic msg) {
            EasyLoading.dismiss();
            showSnackBar(
              message: msg?.toString() ?? 'Progress saved',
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
      builder: (BuildContext context, ProgramsState state) {
        final ProgramsCubit cubit = context.read<ProgramsCubit>();
        final ProgramCatalogItem activeProgram =
            ProgramsCatalog.byId(state.selectedProgramId) ??
            ProgramsCatalog.allPrograms.first;
        final bool unlocked = cubit.isProgramUnlocked(activeProgram.programId);
        final ProgramProgressModel? progress =
            state.snapshot?.programProgress[activeProgram.programId];
        final List<String> completedIds =
            progress?.completedModuleIds ?? <String>[];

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
                      12.spaceW,
                      Expanded(
                        child: '0-3 Programs & Resources'.appText(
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
                  child: state.loadStatus is Loging && state.snapshot == null
                      ? const Center(child: AppLoadingIndicator())
                      : ListView(
                          padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
                          children: <Widget>[
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: ProgramsCatalog.allPrograms.map((
                                  ProgramCatalogItem item,
                                ) {
                                  final bool isSelected =
                                      item.programId == activeProgram.programId;
                                  return Padding(
                                    padding: EdgeInsets.only(right: 10.w),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(24.r),
                                      onTap: () =>
                                          cubit.selectProgram(item.programId),
                                      child: Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 14.w,
                                          vertical: 10.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? secondaryColor
                                              : Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            24.r,
                                          ),
                                          border: Border.all(
                                            color: isSelected
                                                ? secondaryColor
                                                : const Color(0xFFE6DFD8),
                                          ),
                                        ),
                                        child: item.title.appText(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: isSelected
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
                            Container(
                              padding: EdgeInsets.all(18.w),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24.r),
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
                                          chipTitle: unlocked
                                              ? 'UNLOCKED WITH CARE PASS'
                                              : 'FREE PREVIEW · ${activeProgram.freePreviewCount} LESSONS',
                                          bgColor: unlocked
                                              ? const Color(0xFFEAF7EF)
                                              : const Color(0xFFF3F2FF),
                                          color: unlocked
                                              ? greenColor
                                              : secondaryColor,
                                        ),
                                      ),
                                      8.spaceW,
                                      activeProgram.ageBand.appText(
                                        fontSize: 12,
                                        color: greyColor6,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ],
                                  ),
                                  10.spaceH,
                                  activeProgram.title.appText(
                                    fontSize: 22,
                                    fraunces: true,
                                    color: darkBlue,
                                    textAlign: TextAlign.start,
                                  ),
                                  6.spaceH,
                                  activeProgram.subtitle.appText(
                                    fontSize: 13,
                                    color: greyColor6,
                                    textAlign: TextAlign.start,
                                    height: 1.4,
                                  ),
                                  12.spaceH,
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6.r),
                                    child: LinearProgressIndicator(
                                      value: progress?.completion ?? 0.0,
                                      backgroundColor: const Color(0xFFF3F2FF),
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                            secondaryColor,
                                          ),
                                      minHeight: 6.h,
                                    ),
                                  ),
                                  6.spaceH,
                                  '${completedIds.length} of ${activeProgram.modules.length} lessons completed · progress stays saved'
                                      .appText(
                                        fontSize: 11,
                                        color: greyColor6,
                                        textAlign: TextAlign.start,
                                      ),
                                ],
                              ),
                            ),
                            16.spaceH,
                            ...activeProgram.modules.map((
                              ProgramModuleItem mod,
                            ) {
                              final bool isModuleAccessible =
                                  unlocked || mod.isFreePreview;
                              final bool isCompleted = completedIds.contains(
                                mod.moduleId,
                              );
                              return Padding(
                                padding: EdgeInsets.only(bottom: 10.h),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20.r),
                                  onTap: () async {
                                    if (isModuleAccessible) {
                                      _openModuleSheet(
                                        context,
                                        cubit,
                                        activeProgram,
                                        mod,
                                        isCompleted,
                                      );
                                    } else {
                                      await context.push(
                                        RoutePaths.carePassEntry,
                                      );
                                      if (context.mounted) {
                                        cubit.init(
                                          initialProgramId:
                                              activeProgram.programId,
                                        );
                                      }
                                    }
                                  },
                                  child: Container(
                                    padding: EdgeInsets.all(16.w),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20.r),
                                      border: Border.all(
                                        color: isModuleAccessible
                                            ? const Color(0xFFF0E9E2)
                                            : const Color(0xFFE6E2F6),
                                      ),
                                    ),
                                    child: Row(
                                      children: <Widget>[
                                        Icon(
                                          isCompleted
                                              ? Icons.check_circle_rounded
                                              : (isModuleAccessible
                                                    ? Icons
                                                          .play_circle_fill_rounded
                                                    : Icons
                                                          .lock_outline_rounded),
                                          color: isCompleted
                                              ? greenColor
                                              : (isModuleAccessible
                                                    ? primaryColor
                                                    : secondaryColor),
                                          size: 24.sp,
                                        ),
                                        12.spaceW,
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              mod.title.appText(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: darkBlue,
                                                textAlign: TextAlign.start,
                                              ),
                                              4.spaceH,
                                              (isModuleAccessible
                                                      ? mod.durationLabel
                                                      : 'Included with Clinic Care Pass or Personal Pass')
                                                  .appText(
                                                    fontSize: 12,
                                                    color: isModuleAccessible
                                                        ? greyColor6
                                                        : secondaryColor,
                                                    textAlign: TextAlign.start,
                                                  ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          color: greyColor4,
                                          size: 22.sp,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                            12.spaceH,
                            Container(
                              padding: EdgeInsets.all(16.w),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF5EE),
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  'Visit Preparation & 1-on-1 Support'.appText(
                                    fontSize: 16,
                                    fraunces: true,
                                    color: darkBlue,
                                    textAlign: TextAlign.start,
                                  ),
                                  6.spaceH,
                                  'Prepare a 3-bullet Pre-OPD Brief for your pediatrician or book a paid 1-on-1 non-medical specialist session.'
                                      .appText(
                                        fontSize: 12,
                                        color: greyColor6,
                                        textAlign: TextAlign.start,
                                        height: 1.35,
                                      ),
                                  12.spaceH,
                                  Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: AppButton(
                                          padding: EdgeInsets.zero,
                                          height: 44.h,
                                          fontSize: 12,
                                          title: 'Prepare for Visit',
                                          onTap: () => context.push(
                                            RoutePaths.preOpdBrief,
                                          ),
                                        ),
                                      ),
                                      8.spaceW,
                                      Expanded(
                                        child: AppButton(
                                          padding: EdgeInsets.zero,
                                          height: 44.h,
                                          fontSize: 12,
                                          title: 'My Experts',
                                          backgroundColor: secondaryColor,
                                          borderColor: secondaryColor,
                                          onTap: () => context.push(
                                            RoutePaths.myExperts,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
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
