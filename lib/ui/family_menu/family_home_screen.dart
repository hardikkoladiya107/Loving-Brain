import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/gen/assets.gen.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/model/quick_note_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';
import 'package:loving_brain/ui/widget/text_controller_scope.dart';

import 'bloc/family_home_cubit.dart';
import 'bloc/family_home_state.dart';

/// Family Home Screen matching Mockup 12 panel 1 ("Family"):
/// Lives cleanly under Journey; shows connected caregivers, shared updates,
/// shared family handover notes (never private parent notes/Brainy chats),
/// and Child essentials.
class FamilyHomeScreen extends StatefulWidget {
  const FamilyHomeScreen({super.key});

  @override
  State<FamilyHomeScreen> createState() => _FamilyHomeScreenState();
}

class _FamilyHomeScreenState extends State<FamilyHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FamilyHomeCubit>().init();
    });
  }

  String _formatNoteTimestamp(DateTime dt) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime target = DateTime(dt.year, dt.month, dt.day);
    final String timeStr = DateFormat('h:mm a').format(dt);
    if (target == today) {
      return 'Today, $timeStr';
    }
    return '${DateFormat('d MMM').format(dt)}, $timeStr';
  }

  Future<void> _openAddNoteDialog(
    BuildContext context,
    FamilyHomeCubit cubit,
  ) async {
    final String? savedText = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return TextControllerScope(
          initialTexts: const <String>[''],
          builder:
              (BuildContext scopeCtx, List<TextEditingController> controllers) {
                final TextEditingController ctrl = controllers.first;
                return AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22.r),
                  ),
                  title: AppLocale.tr(
                    dialogContext,
                    LocaleKeys.noteForFamilyTitle,
                    'Note for the family',
                  ).appText(fontSize: 20, fraunces: true, color: darkBlue),
                  content: TextField(
                    controller: ctrl,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Favourite cup is in the daycare bag.',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: 'Cancel'.appText(color: greyColor6),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.pop(dialogContext, ctrl.text.trim()),
                      child: 'Post note'.appText(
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
    if (savedText != null && savedText.isNotEmpty && context.mounted) {
      await cubit.addFamilyNote(savedText);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FamilyHomeCubit, FamilyHomeState>(
      listener: (BuildContext context, FamilyHomeState state) {},
      builder: (BuildContext context, FamilyHomeState state) {
        final FamilyHomeCubit cubit = context.read<FamilyHomeCubit>();
        final SleepLogModel? sleep = state.latestSleep;
        final FeedingLogModel? feed = state.latestFeeding;
        final bool hasAnyUpdate =
            sleep != null || feed != null || state.nextVisitLabel.isNotEmpty;

        return Scaffold(
          backgroundColor: const Color(0xFFFEF8F4),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 32.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  PhaseBHubHeader(
                    title: AppLocale.tr(
                      context,
                      LocaleKeys.familyTitle,
                      'Family',
                    ),
                    subtitle:
                        'Stay in sync with the people caring for ${state.childName}.',
                    childName: state.childName,
                    onChildChanged: cubit.init,
                  ),
                  14.spaceH,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(14.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF2BC),
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(color: const Color(0xFFF3DE96)),
                    ),
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 18.r,
                          backgroundColor: Colors.white,
                          child: Image.asset(
                            Assets.v2.images.imgCuteCloud.path,
                            width: 24.w,
                            height: 24.w,
                            fit: BoxFit.contain,
                          ),
                        ),
                        10.spaceW,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              (state.connectedLeadLabel.isNotEmpty
                                      ? state.connectedLeadLabel
                                      : 'Your care circle')
                                  .appText(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: darkBlue,
                                    textAlign: TextAlign.start,
                                  ),
                              2.spaceH,
                              (state.connectedCount > 1
                                      ? '● Connected'
                                      : 'Only you right now')
                                  .appText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: state.connectedCount > 1
                                        ? greenColor
                                        : const Color(0xFF7D5A00),
                                    textAlign: TextAlign.start,
                                  ),
                            ],
                          ),
                        ),
                        8.spaceW,
                        TextButton(
                          onPressed: () async {
                            await context.push(RoutePaths.familyMenu);
                            if (context.mounted) {
                              cubit.init();
                            }
                          },
                          child:
                              AppLocale.tr(
                                context,
                                LocaleKeys.manageFamilyTitle,
                                'Manage family',
                              ).appText(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF7D5A00),
                              ),
                        ),
                      ],
                    ),
                  ),
                  20.spaceH,
                  AppLocale.tr(
                    context,
                    LocaleKeys.sharedChildUpdatesTitle,
                    'Shared child updates',
                  ).appText(
                    fontSize: 19,
                    fraunces: true,
                    color: darkBlue,
                    textAlign: TextAlign.start,
                  ),
                  10.spaceH,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(14.w),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22.r),
                      border: Border.all(color: const Color(0xFFF0E9E2)),
                    ),
                    child: !hasAnyUpdate
                        ? 'No shared updates recorded yet. New sleep, feeding, or visit updates permitted caregivers add will appear here.'
                              .appText(
                                fontSize: 13.5,
                                color: greyColor6,
                                height: 1.4,
                                textAlign: TextAlign.start,
                              )
                        : Column(
                            children: <Widget>[
                              if (sleep != null)
                                _SharedUpdateRow(
                                  icon: Icons.nightlight_round,
                                  iconBg: const Color(0xFFF3F1FC),
                                  iconColor: secondaryColor,
                                  title: sleep.isNap
                                      ? 'Last nap'
                                      : 'Latest sleep',
                                  subtitle: sleep.isStillSleeping
                                      ? '${DateFormat('h:mm a').format(sleep.bedTime)} – Still sleeping'
                                      : '${DateFormat('h:mm a').format(sleep.bedTime)} – ${DateFormat('h:mm a').format(sleep.wakeTime)}',
                                  attribution:
                                      sleep.caregiverName.trim().isNotEmpty
                                      ? sleep.caregiverName
                                      : 'You',
                                ),
                              if (sleep != null && feed != null)
                                const Divider(
                                  height: 18,
                                  color: Color(0xFFF2ECE6),
                                ),
                              if (feed != null)
                                _SharedUpdateRow(
                                  icon: Icons.local_drink_outlined,
                                  iconBg: const Color(0xFFFFF4DC),
                                  iconColor: const Color(0xFFB87000),
                                  title: 'Last feeding',
                                  subtitle:
                                      '${DateFormat('h:mm a').format(feed.timestamp)} · ${feed.displayTitle}',
                                  attribution:
                                      feed.caregiverName.trim().isNotEmpty
                                      ? feed.caregiverName
                                      : 'You',
                                ),
                              if (state.nextVisitLabel.isNotEmpty) ...<Widget>[
                                if (sleep != null || feed != null)
                                  const Divider(
                                    height: 18,
                                    color: Color(0xFFF2ECE6),
                                  ),
                                _SharedUpdateRow(
                                  icon: Icons.calendar_today_outlined,
                                  iconBg: const Color(0xFFFFEFE9),
                                  iconColor: const Color(0xFFD96443),
                                  title: 'Next visit',
                                  subtitle: state.nextVisitLabel,
                                  attribution: state.nextVisitSourceLabel,
                                ),
                              ],
                            ],
                          ),
                  ),
                  if (state.canViewFamilyNotes) ...<Widget>[
                    20.spaceH,
                    AppLocale.tr(
                      context,
                      LocaleKeys.noteForFamilyTitle,
                      'Note for the family',
                    ).appText(
                      fontSize: 19,
                      fraunces: true,
                      color: darkBlue,
                      textAlign: TextAlign.start,
                    ),
                    10.spaceH,
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(14.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22.r),
                        border: Border.all(color: const Color(0xFFF0E9E2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (state.sharedNotes.isEmpty)
                            'Leave a quick shared handover note for permitted caregivers (private reflections and Brainy chats never appear here).'
                                .appText(
                                  fontSize: 13,
                                  color: greyColor6,
                                  height: 1.4,
                                  textAlign: TextAlign.start,
                                )
                          else
                            ...state.sharedNotes.map(
                              (QuickNoteModel note) => Padding(
                                padding: EdgeInsets.only(bottom: 10.h),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    '${note.authorName.trim().isNotEmpty ? note.authorName : 'You'} · ${_formatNoteTimestamp(note.timestamp)}'
                                        .appText(
                                          fontSize: 12,
                                          color: greyColor6,
                                          textAlign: TextAlign.start,
                                        ),
                                    3.spaceH,
                                    note.note.appText(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: darkBlue,
                                      textAlign: TextAlign.start,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const Divider(height: 14, color: Color(0xFFF2ECE6)),
                          InkWell(
                            onTap: () => _openAddNoteDialog(context, cubit),
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 4.h),
                              child:
                                  AppLocale.tr(
                                    context,
                                    LocaleKeys.addANoteAction,
                                    '+ Add a note',
                                  ).appText(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: secondaryColor,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (state.canViewChildEssentials) ...<Widget>[
                    16.spaceH,
                    InkWell(
                      borderRadius: BorderRadius.circular(22.r),
                      onTap: () => context.push(RoutePaths.essentials),
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22.r),
                          border: Border.all(color: const Color(0xFFF0E9E2)),
                        ),
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 40.w,
                              height: 40.w,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F1FC),
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Icon(
                                Icons.list_alt_rounded,
                                color: secondaryColor,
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
                                    LocaleKeys.childEssentialsTitle,
                                    'Child essentials',
                                  ).appText(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: darkBlue,
                                    textAlign: TextAlign.start,
                                  ),
                                  2.spaceH,
                                  'Allergies, contacts and key details'.appText(
                                    fontSize: 12.5,
                                    color: greyColor6,
                                    textAlign: TextAlign.start,
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: greyColor6,
                              size: 20.sp,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SharedUpdateRow extends StatelessWidget {
  const _SharedUpdateRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.attribution,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String attribution;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 36.w,
          height: 36.w,
          decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
          child: Icon(icon, color: iconColor, size: 18.sp),
        ),
        12.spaceW,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              title.appText(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: darkBlue,
                textAlign: TextAlign.start,
              ),
              2.spaceH,
              subtitle.appText(
                fontSize: 12.5,
                color: greyColor6,
                textAlign: TextAlign.start,
              ),
            ],
          ),
        ),
        if (attribution.isNotEmpty) ...<Widget>[
          8.spaceW,
          attribution.appText(fontSize: 12, color: greyColor6),
        ],
      ],
    );
  }
}
