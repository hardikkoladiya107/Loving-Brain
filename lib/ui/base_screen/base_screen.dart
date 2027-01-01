import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/brainy_home/bloc/brainy_home_cubit.dart';
import 'package:loving_brain/ui/brainy_home/brainy_home_screen.dart';
import 'package:loving_brain/ui/journey/bloc/journey_cubit.dart';
import 'package:loving_brain/ui/journey/journey_screen.dart';
import 'package:loving_brain/ui/programs/bloc/programs_cubit.dart';
import 'package:loving_brain/ui/programs/programs_screen.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/today_screen.dart';

import '../../other/app_color.dart';
import 'bloc/base_cubit.dart';
import 'bloc/base_state.dart';

class BaseScreen extends StatefulWidget {
  const BaseScreen({super.key});

  @override
  State<BaseScreen> createState() => _BaseScreenState();
}

class _BaseScreenState extends State<BaseScreen> {
  bool? _lastShowPrograms;

  @override
  void initState() {
    super.initState();
    _lastShowPrograms = PilotFeatureFlags.instance.enableProgramsTab;
    WidgetsBinding.instance.addPostFrameCallback((Duration timeStamp) {
      context.read<BaseCubit>().init();
      _consumePendingPartnerCode();
    });
  }

  Future<void> _consumePendingPartnerCode() async {
    final String pending =
        preferences.getString(SharedPreference.pendingPartnerCode) ?? '';
    if (pending.trim().isEmpty || !mounted) {
      return;
    }
    final String code = pending.trim().toUpperCase();
    final ApiResultStatus<PartnerCodePreviewResult> previewRes =
        await CarePartnerRepo.instance.previewPartnerCode(
          code: code,
          cachePendingPreview: true,
        );
    if (!mounted) {
      return;
    }
    if (previewRes is Data<PartnerCodePreviewResult> &&
        !previewRes.data.ok &&
        previewRes.data.reason != 'unavailable') {
      await CarePartnerRepo.instance.clearPendingPartnerInvite();
      if (!mounted) {
        return;
      }
      final String msg = previewRes.data.message.isNotEmpty
          ? previewRes.data.message
          : AppLocale.tr(
              context,
              LocaleKeys.carePassInvalidOrExpiredStayNormal,
              'This clinic invite link is invalid or expired. You can continue using Loving Brain normally.',
            );
      showSnackBar(message: msg, type: SnackBarType.ERROR);
      return;
    }
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router == null) {
      return;
    }
    await router.push(
      RoutePaths.carePassEntry,
      extra: <String, dynamic>{'initialCode': code},
    );
    if (mounted) {
      context.read<TodayCubit>().refreshCarePartnerSnapshot(
        syncCareSchedule: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: PilotFeatureFlags.instance.changes,
      builder: (BuildContext context, int _, Widget? _) {
        final bool showPrograms = PilotFeatureFlags.instance.enableProgramsTab;
        if (_lastShowPrograms != null && _lastShowPrograms != showPrograms) {
          final bool wasPrograms = _lastShowPrograms!;
          _lastShowPrograms = showPrograms;
          final BaseCubit baseCubit = context.read<BaseCubit>();
          final int currentIdx = baseCubit.state.bottomNavigationIndex;
          if (!wasPrograms && showPrograms && currentIdx == 2) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                context.read<BaseCubit>().changeProps(bottomNavigationIndex: 3);
              }
            });
          } else if (wasPrograms && !showPrograms && currentIdx == 3) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                context.read<BaseCubit>().changeProps(bottomNavigationIndex: 2);
              }
            });
          }
        } else {
          _lastShowPrograms = showPrograms;
        }
        final List<Widget> tabPages = showPrograms
            ? const <Widget>[
                TodayScreen(key: ValueKey<String>('base_tab_today')),
                BrainyHomeScreen(key: ValueKey<String>('base_tab_brainy')),
                ProgramsScreen(key: ValueKey<String>('base_tab_programs')),
                JourneyScreen(key: ValueKey<String>('base_tab_journey')),
              ]
            : const <Widget>[
                TodayScreen(key: ValueKey<String>('base_tab_today')),
                BrainyHomeScreen(key: ValueKey<String>('base_tab_brainy')),
                JourneyScreen(key: ValueKey<String>('base_tab_journey')),
              ];

        return BlocConsumer<BaseCubit, BaseState>(
          listener: (BuildContext context, BaseState state) {},
          builder: (BuildContext context, BaseState state) {
            final int safeIndex = state.bottomNavigationIndex.clamp(
              0,
              tabPages.length - 1,
            );
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.dark,
                statusBarBrightness: Brightness.light,
                systemNavigationBarColor: Colors.white,
                systemNavigationBarIconBrightness: Brightness.dark,
                systemNavigationBarDividerColor: Colors.transparent,
              ),
              child: Scaffold(
                // Match primary tabs so any gap under transparent layers is neutral.
                backgroundColor: Colors.white,
                // Lets tab bodies paint under the nav slot; removes the full-width white
                // plate behind the pill's transparent margins (Scaffold Material is full-screen).
                extendBody: true,
                resizeToAvoidBottomInset: false,
                body: IndexedStack(index: safeIndex, children: tabPages),
                bottomNavigationBar:
                    MediaQuery.of(context).viewInsets.bottom > 0
                    ? null
                    : _floatingBottomNavigation(
                        context,
                        safeIndex,
                        showPrograms: showPrograms,
                      ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _floatingBottomNavigation(
    BuildContext context,
    int selectedIndex, {
    required bool showPrograms,
  }) {
    final int journeyIndex = showPrograms ? 3 : 2;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30.r),
          topRight: Radius.circular(30.r),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            offset: const Offset(0, -5),
            blurRadius: 28,
            spreadRadius: 2,
          ),
        ],
      ),
      padding: EdgeInsets.only(
        top: 8.h,
        bottom: MediaQuery.of(context).padding.bottom + 8.h,
      ),
      child: Row(
        children: <Widget>[
          _animatedNavItem(
            index: 0,
            selectedIndex: selectedIndex,
            iconPath: 'assets/v2/icons/ic_today.svg',
            title: AppLocale.tr(context, LocaleKeys.navToday, 'Today'),
            onTap: () {
              context.read<BaseCubit>().changeProps(bottomNavigationIndex: 0);
              final TodayCubit todayCubit = context.read<TodayCubit>();
              todayCubit.refreshCarePartnerSnapshot(syncCareSchedule: false);
              if (!todayCubit.state.isLoading) {
                unawaited(todayCubit.recalculateForecast());
              }
            },
          ),
          _animatedNavItem(
            index: 1,
            selectedIndex: selectedIndex,
            iconPath: 'assets/v2/icons/ic_brainy.svg',
            title: AppLocale.tr(context, LocaleKeys.navBrainyAi, 'Brainy AI'),
            onTap: () {
              context.read<BaseCubit>().changeProps(bottomNavigationIndex: 1);
              context.read<BrainyHomeCubit>().init();
            },
          ),
          if (showPrograms)
            _animatedNavItem(
              index: 2,
              selectedIndex: selectedIndex,
              iconData: selectedIndex == 2
                  ? Icons.layers_rounded
                  : Icons.layers_outlined,
              title: AppLocale.tr(context, LocaleKeys.navPrograms, 'Programs'),
              onTap: () {
                context.read<BaseCubit>().changeProps(bottomNavigationIndex: 2);
                context.read<ProgramsCubit>().init();
              },
            ),
          _animatedNavItem(
            index: journeyIndex,
            selectedIndex: selectedIndex,
            iconPath: 'assets/v2/icons/ic_journey.svg',
            title: AppLocale.tr(context, LocaleKeys.navJourney, 'Journey'),
            onTap: () {
              context.read<BaseCubit>().changeProps(
                bottomNavigationIndex: journeyIndex,
              );
              context.read<JourneyCubit>().refresh();
            },
          ),
        ],
      ),
    );
  }

  Widget _animatedNavItem({
    required int index,
    required int selectedIndex,
    String? iconPath,
    IconData? iconData,
    required String title,
    required VoidCallback onTap,
  }) {
    final bool isSelected = index == selectedIndex;
    const Color activeColor = Color(0xFFA85F00);
    const Color activePillBg = Color(0xFFFCEFC7);
    const Color inactiveColor = greyColor10;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          color: Colors.transparent,
          padding: EdgeInsets.symmetric(vertical: 6.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutQuint,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: isSelected ? activePillBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(100.r),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: (Widget child, Animation<double> anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: iconPath != null
                      ? SvgPicture.asset(
                          iconPath,
                          key: ValueKey<bool>(isSelected),
                          colorFilter: ColorFilter.mode(
                            isSelected ? activeColor : inactiveColor,
                            BlendMode.srcIn,
                          ),
                          width: 22.w,
                          height: 22.w,
                        )
                      : Icon(
                          iconData ?? Icons.layers_rounded,
                          key: ValueKey<bool>(isSelected),
                          color: isSelected ? activeColor : inactiveColor,
                          size: 22.sp,
                        ),
                ),
              ),
              4.spaceH,
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: title.appText(
                    color: isSelected ? activeColor : inactiveColor,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 12,
                    maxLines: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
