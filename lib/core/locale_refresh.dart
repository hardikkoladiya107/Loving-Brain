import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_cubit.dart';
import 'package:loving_brain/ui/behaviour/bloc/behaviour_cubit.dart';
import 'package:loving_brain/ui/brainy_home/bloc/brainy_home_cubit.dart';
import 'package:loving_brain/ui/calm_heads_up/bloc/calm_heads_up_cubit.dart';
import 'package:loving_brain/ui/calm_plan/bloc/calm_plan_cubit.dart';
import 'package:loving_brain/ui/care_timeline/bloc/care_timeline_cubit.dart';
import 'package:loving_brain/ui/child_profile_v2/bloc/child_profile_v2_cubit.dart';
import 'package:loving_brain/ui/enrolled_journey_home/bloc/enrolled_journey_home_cubit.dart';
import 'package:loving_brain/ui/family_menu/bloc/family_home_cubit.dart';
import 'package:loving_brain/ui/family_menu/bloc/family_menu_cubit.dart';
import 'package:loving_brain/ui/feeding/bloc/feeding_cubit.dart';
import 'package:loving_brain/ui/health/bloc/health_cubit.dart';
import 'package:loving_brain/ui/journey/bloc/journey_cubit.dart';
import 'package:loving_brain/ui/journey/bloc/little_milestones_cubit.dart';
import 'package:loving_brain/ui/membership/bloc/membership_cubit.dart';
import 'package:loving_brain/ui/my_experts/bloc/my_experts_cubit.dart';
import 'package:loving_brain/ui/notifications/bloc/notifications_cubit.dart';
import 'package:loving_brain/ui/post_session_plan/bloc/post_session_plan_cubit.dart';
import 'package:loving_brain/ui/pre_opd_brief/bloc/pre_opd_brief_cubit.dart';
import 'package:loving_brain/ui/privacy_data/bloc/privacy_data_cubit.dart';
import 'package:loving_brain/ui/programs/bloc/programs_cubit.dart';
import 'package:loving_brain/ui/programs/bloc/rest_together_cubit.dart';
import 'package:loving_brain/ui/sleep_details/bloc/sleep_details_cubit.dart';
import 'package:loving_brain/ui/sleep_forecast/bloc/sleep_forecast_cubit.dart';
import 'package:loving_brain/ui/sleep_low_confidence/bloc/sleep_low_confidence_cubit.dart';
import 'package:loving_brain/ui/sleep_no_data/bloc/sleep_no_data_cubit.dart';
import 'package:loving_brain/ui/sleep_pattern/bloc/sleep_pattern_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/tonights_plan/bloc/tonights_plan_cubit.dart';
import 'package:loving_brain/ui/weekly_family_review/bloc/weekly_family_review_cubit.dart';

/// Refreshes all active locale-sensitive Cubits after an in-app language change
/// so localized copy assembled inside Cubits updates immediately across tabs.
class LocaleRefresh {
  LocaleRefresh._();

  static void _tryRefresh(void Function() fn) {
    try {
      fn();
    } catch (_) {
      // Safe no-op in partial test trees without every BlocProvider mounted.
    }
  }

  static void refreshAll(BuildContext context) {
    if (!context.mounted) {
      return;
    }
    _tryRefresh(() => context.read<TodayCubit>().init());
    _tryRefresh(() => context.read<BrainyHomeCubit>().init());
    _tryRefresh(() => context.read<JourneyCubit>().init());
    _tryRefresh(() => context.read<ProgramsCubit>().init());
    _tryRefresh(() => context.read<SleepForecastCubit>().init());
    _tryRefresh(() => context.read<SleepDetailsCubit>().init());
    _tryRefresh(() => context.read<SleepLowConfidenceCubit>().init());
    _tryRefresh(() => context.read<SleepNoDataCubit>().init());
    _tryRefresh(() => context.read<SleepPatternCubit>().init());
    _tryRefresh(() => context.read<TonightsPlanCubit>().init());
    _tryRefresh(() => context.read<CalmPlanCubit>().init());
    _tryRefresh(() => context.read<CalmHeadsUpCubit>().init());
    _tryRefresh(() => context.read<FeedingCubit>().init());
    _tryRefresh(() => context.read<HealthCubit>().init());
    _tryRefresh(() => context.read<BehaviourCubit>().init());
    _tryRefresh(() => context.read<LittleMilestonesCubit>().init());
    _tryRefresh(
      () => context.read<CareTimelineCubit>().init(syncSchedule: false),
    );
    _tryRefresh(() => context.read<FamilyHomeCubit>().init());
    _tryRefresh(() => context.read<FamilyMenuCubit>().init());
    _tryRefresh(() => context.read<AskExpertCubit>().init());
    _tryRefresh(() => context.read<MyExpertsCubit>().init());
    _tryRefresh(() => context.read<MembershipCubit>().init());
    _tryRefresh(() => context.read<NotificationsCubit>().init());
    _tryRefresh(() => context.read<ChildProfileV2Cubit>().init());
    _tryRefresh(() => context.read<RestTogetherCubit>().init());
    _tryRefresh(() => context.read<PostSessionPlanCubit>().init());
    _tryRefresh(() => context.read<PreOpdBriefCubit>().init());
    _tryRefresh(() => context.read<PrivacyDataCubit>().init());
    _tryRefresh(() => context.read<WeeklyFamilyReviewCubit>().init());
    _tryRefresh(() => context.read<EnrolledJourneyHomeCubit>().init());
  }
}
