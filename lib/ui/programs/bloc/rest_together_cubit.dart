import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/ui/programs/bloc/rest_together_state.dart';

/// Cubit managing Rest Together overview accordions, enrollment state,
/// and interactive 21-day guided plan progress.
class RestTogetherCubit extends Cubit<RestTogetherState> {
  RestTogetherCubit() : super(const RestTogetherState());

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const RestTogetherState());
  }

  void init() {
    final MembershipStateData loaded = MembershipRepo.instance.loadState();
    final MembershipConfig activeConfig = PilotConfigRepo.instance.activeConfig;
    if (!loaded.restTogetherEnrolled) {
      CarePartnerAnalytics.instance.trackPaidProgramOffered(
        programId: 'rest_together_21d',
      );
    }
    changeProps(
      membership: loaded,
      config: activeConfig,
      showEnrolledView: loaded.restTogetherEnrolled,
      enrolledTabIndex: 0,
      loadStatus: const ApiResultStatus.data(data: true),
    );
    unawaited(_syncRemoteProgress());
  }

  Future<void> _syncRemoteProgress() async {
    await MembershipRepo.instance.syncEntitlementsFromRemote();
    final bool changed = await MembershipRepo.instance.syncProgressFromRemote();
    if (isClosed) {
      return;
    }
    final MembershipStateData refreshed = MembershipRepo.instance.loadState();
    if (changed ||
        refreshed.restTogetherEnrolled !=
            state.membership.restTogetherEnrolled ||
        refreshed.isPlusActive != state.membership.isPlusActive) {
      changeProps(
        membership: refreshed,
        showEnrolledView:
            state.showEnrolledView || refreshed.restTogetherEnrolled,
      );
    }
  }

  void changeProps({
    MembershipStateData? membership,
    MembershipConfig? config,
    int? expandedWeek,
    bool? showEnrolledView,
    int? enrolledTabIndex,
    ApiResultStatus? loadStatus,
    ApiResultStatus? actionStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        membership: membership ?? state.membership,
        config: config ?? state.config,
        expandedWeek: expandedWeek ?? state.expandedWeek,
        showEnrolledView: showEnrolledView ?? state.showEnrolledView,
        enrolledTabIndex: enrolledTabIndex ?? state.enrolledTabIndex,
        loadStatus: loadStatus ?? const ApiResultStatus.initial(),
        actionStatus: actionStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void toggleWeek(int week) {
    changeProps(expandedWeek: state.expandedWeek == week ? 0 : week);
  }

  void setEnrolledView(bool value) {
    changeProps(showEnrolledView: value);
  }

  void setEnrolledTab(int index) {
    changeProps(enrolledTabIndex: index);
  }

  Future<void> togglePlanStep(int stepNumber) async {
    final MembershipStateData updated = await MembershipRepo.instance
        .toggleRestTogetherStep(stepNumber);
    changeProps(
      membership: updated,
      actionStatus: ApiResultStatus.data(
        data: AppLocale.trStatic(LocaleKeys.stepUpdatedToast, 'Step updated.'),
      ),
    );
  }
}
