import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_text_field.dart';

import 'bloc/pre_opd_brief_cubit.dart';
import 'bloc/pre_opd_brief_state.dart';

class PreOpdBriefScreen extends StatefulWidget {
  const PreOpdBriefScreen({super.key, this.initialQuestion = ''});

  final String initialQuestion;

  @override
  State<PreOpdBriefScreen> createState() => _PreOpdBriefScreenState();
}

class _PreOpdBriefScreenState extends State<PreOpdBriefScreen> {
  late final TextEditingController _sleepCtrl;
  late final TextEditingController _feedingCtrl;
  late final TextEditingController _questionCtrl;

  @override
  void initState() {
    super.initState();
    _sleepCtrl = TextEditingController();
    _feedingCtrl = TextEditingController();
    _questionCtrl = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final PreOpdBriefCubit cubit = context.read<PreOpdBriefCubit>();
      await cubit.init();
      if (!mounted) {
        return;
      }
      _sleepCtrl.text = cubit.state.sleepObservation;
      _feedingCtrl.text = cubit.state.feedingObservation;
      final String existingQuestion = cubit.state.topQuestion.trim();
      final String injected = widget.initialQuestion.trim();
      if (injected.isNotEmpty) {
        if (existingQuestion.isEmpty) {
          _questionCtrl.text = injected;
          cubit.updateTopQuestion(injected);
        } else if (!existingQuestion.toLowerCase().contains(
          injected.toLowerCase(),
        )) {
          final String merged = '$existingQuestion · $injected';
          _questionCtrl.text = merged;
          cubit.updateTopQuestion(merged);
        } else {
          _questionCtrl.text = existingQuestion;
        }
      } else {
        _questionCtrl.text = existingQuestion;
      }
    });
  }

  @override
  void dispose() {
    _sleepCtrl.dispose();
    _feedingCtrl.dispose();
    _questionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PreOpdBriefCubit, PreOpdBriefState>(
      listener: (BuildContext context, PreOpdBriefState state) {
        state.saveStatus.whenOrNull(
          loading: () => EasyLoading.show(),
          data: (dynamic msg) {
            EasyLoading.dismiss();
            showSnackBar(
              message: msg?.toString() ?? 'Pre-OPD summary saved',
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
      builder: (BuildContext context, PreOpdBriefState state) {
        final PreOpdBriefCubit cubit = context.read<PreOpdBriefCubit>();
        final ClinicPartnerModel? clinic = state.snapshot?.clinicPartner;
        final PreOpdBriefModel? saved = state.savedBrief;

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
                        child: 'Prepare for Visit'.appText(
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
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 28.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const InfoChip(chipTitle: 'PRE-OPD BRIEF'),
                        10.spaceH,
                        '3-bullet visit summary'.appText(
                          fontSize: 26,
                          fraunces: true,
                          color: darkBlue,
                          textAlign: TextAlign.start,
                        ),
                        6.spaceH,
                        'Organize your observations for ${state.childName} in under a minute so your pediatrician can read them in 10 seconds. Not a medical diagnosis.'
                            .appText(
                              fontSize: 13,
                              color: greyColor6,
                              textAlign: TextAlign.start,
                              height: 1.4,
                            ),
                        18.spaceH,
                        AppTextField(
                          controller: _sleepCtrl,
                          title: '1. SLEEP (ONE SHORT OBSERVATION)',
                          hint: 'e.g. Waking twice around 2 AM and 4 AM',
                          maxLines: 2,
                          border: Border.all(color: const Color(0xFFE5DDD5)),
                          borderRadius: BorderRadius.circular(18.r),
                          onChanged: cubit.updateSleep,
                        ),
                        12.spaceH,
                        AppTextField(
                          controller: _feedingCtrl,
                          title: '2. FEEDING / ROUTINE (ONE SHORT OBSERVATION)',
                          hint: 'e.g. Shorter evening feeds, fussy after 5 PM',
                          maxLines: 2,
                          border: Border.all(color: const Color(0xFFE5DDD5)),
                          borderRadius: BorderRadius.circular(18.r),
                          onChanged: cubit.updateFeeding,
                        ),
                        12.spaceH,
                        AppTextField(
                          controller: _questionCtrl,
                          title: '3. TOP QUESTION FOR THE DOCTOR',
                          hint: 'What do you most want to ask the doctor?',
                          maxLines: 2,
                          border: Border.all(color: const Color(0xFFE5DDD5)),
                          borderRadius: BorderRadius.circular(18.r),
                          onChanged: cubit.updateTopQuestion,
                        ),
                        if (state.formError.isNotEmpty) ...<Widget>[
                          8.spaceH,
                          state.formError.appText(
                            fontSize: 12,
                            color: Colors.red,
                            textAlign: TextAlign.start,
                          ),
                        ],
                        16.spaceH,
                        AppButton(
                          padding: EdgeInsets.zero,
                          title: saved != null
                              ? 'Update 3-Bullet Summary'
                              : 'Create 3-Bullet Summary',
                          onTap: cubit.generateAndSaveBrief,
                        ),
                        if (saved != null) ...<Widget>[
                          20.spaceH,
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(18.w),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24.r),
                              border: Border.all(
                                color: secondaryColor.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: <Widget>[
                                    const Flexible(
                                      child: InfoChip(
                                        chipTitle: 'READY FOR YOUR VISIT',
                                      ),
                                    ),
                                    TextButton.icon(
                                      onPressed: () async {
                                        await Clipboard.setData(
                                          ClipboardData(
                                            text: saved.summaryText,
                                          ),
                                        );
                                        if (context.mounted) {
                                          showSnackBar(
                                            message:
                                                'Pre-OPD summary copied to clipboard.',
                                            type: SnackBarType.SUCCESS,
                                          );
                                        }
                                      },
                                      icon: Icon(
                                        Icons.copy_rounded,
                                        size: 15.sp,
                                        color: secondaryColor,
                                      ),
                                      label: 'Copy'.appText(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: secondaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                                10.spaceH,
                                ...saved.bullets.map(
                                  (String b) => Padding(
                                    padding: EdgeInsets.only(bottom: 8.h),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        '• '.appText(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: primaryColor,
                                        ),
                                        Expanded(
                                          child: b.appText(
                                            fontSize: 14,
                                            color: darkBlue,
                                            textAlign: TextAlign.start,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                6.spaceH,
                                'Parent-observed notes only. LovingBrain does not diagnose or replace your pediatrician.'
                                    .appText(
                                      fontSize: 11,
                                      color: greyColor4,
                                      textAlign: TextAlign.start,
                                    ),
                                14.spaceH,
                                if (clinic != null)
                                  AppButton(
                                    padding: EdgeInsets.zero,
                                    title: 'Book / Return to ${clinic.name}',
                                    onTap: cubit.openClinicBooking,
                                  )
                                else
                                  AppButton(
                                    padding: EdgeInsets.zero,
                                    title: 'Link a Clinic Care Pass',
                                    backgroundColor: secondaryColor,
                                    borderColor: secondaryColor,
                                    onTap: () async {
                                      await context.push(
                                        RoutePaths.carePassEntry,
                                      );
                                      if (!context.mounted) return;
                                      await context
                                          .read<PreOpdBriefCubit>()
                                          .init();
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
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
