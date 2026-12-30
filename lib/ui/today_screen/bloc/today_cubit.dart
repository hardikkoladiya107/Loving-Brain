import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/energy_bridge_behaviour_calculator.dart';
import 'package:loving_brain/core/energy_bridge_sleep_calculator.dart';
import 'package:loving_brain/core/today_home_assembler.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/mood_log_model.dart';
import 'package:loving_brain/model/notification_preferences_model.dart';
import 'package:loving_brain/model/quick_note_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/other/v2_notification_scheduler.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/ui/care_timeline/sheets/dose_confirmation_sheet.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

import 'today_state.dart';

/// Cubit managing Today tab dashboard state and the 5 Quick Update logging flows.
class TodayCubit extends Cubit<TodayState> {
  TodayCubit() : super(_initialState());

  static TodayState _initialState() {
    final int hour = DateTime.now().hour;
    String greeting = AppLocale.trStatic(
      LocaleKeys.homeGreetingGoodMorning,
      'GOOD MORNING',
    );
    if (hour >= 12 && hour < 17) {
      greeting = AppLocale.trStatic(
        LocaleKeys.homeGreetingGoodAfternoon,
        'GOOD AFTERNOON',
      );
    } else if (hour >= 17) {
      greeting = AppLocale.trStatic(
        LocaleKeys.homeGreetingGoodEvening,
        'GOOD EVENING',
      );
    }

    final UserModel? user = preferences.getUserModel();
    final ChildModel? child = preferences.getChildModel();

    String pName =
        user?.parentName ?? AppLocale.trStatic(LocaleKeys.roleParent, 'Parent');
    if (pName.trim().isEmpty) {
      pName = AppLocale.trStatic(LocaleKeys.roleParent, 'Parent');
    }

    String cName = child?.childName ?? user?.childName ?? '';
    final String finalChildId;
    if (child != null &&
        ((child.reference != null && child.reference!.id.isNotEmpty) ||
            (child.childName?.trim().isNotEmpty ?? false))) {
      finalChildId = child.reference?.id ?? 'local_${child.childName!.trim()}';
    } else {
      finalChildId = '';
      cName = '';
    }

    final bool isUserLoggedIn =
        preferences.getBool(SharedPreference.isLogin, defValue: false) ?? false;
    final bool initialLoading = isUserLoggedIn && finalChildId.isEmpty;

    return TodayState(
      isLoading: initialLoading,
      timeOfDayGreeting: greeting,
      parentName: pName.toUpperCase(),
      childName: cName,
      activeChildId: finalChildId,
    );
  }

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _childDocSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _permissionsSubscription;
  String _lastLoggedCardClinicId = '';

  void reset() {
    _childDocSubscription?.cancel();
    _childDocSubscription = null;
    _permissionsSubscription?.cancel();
    _permissionsSubscription = null;
    _lastLoggedCardClinicId = '';
    if (isClosed) return;
    emit(const TodayState());
  }

  @override
  Future<void> close() {
    _childDocSubscription?.cancel();
    _permissionsSubscription?.cancel();
    return super.close();
  }

  /// Centralized state emission obeying AGENTS.md rule 4.2.
  /// All ApiResultStatus parameters default to ApiResultStatus.initial() when null.
  void changeProps({
    bool? isLoading,
    bool? isSuccess,
    TodayMode? mode,
    String? childName,
    String? parentName,
    String? activeChildId,
    String? timeOfDayGreeting,
    String? sleepForecastStart,
    String? sleepForecastEnd,
    String? bedtimeEstimate,
    String? forecastSubtitle,
    String? confidenceLevel,
    int? confidenceDots,
    String? sleepForecastReason,
    bool? hasSleepLogs,
    bool? hasMultiDayPatterns,
    bool? hasAnyLogs,
    int? loggedDaysCount,
    bool? didForecastChangeSignificantly,
    String? forecastChangeReason,
    SleepLogModel? duplicateSleepLogDetected,
    bool clearDuplicateSleep = false,
    bool? showHealthHeadsUp,
    String? healthHeadsUpTitle,
    String? healthHeadsUpSubtitle,
    bool? showBehaviourHeadsUp,
    String? headsUpHeadline,
    String? headsUpReason,
    String? headsUpWindowStart,
    String? headsUpWindowEnd,
    bool? showNiceWork,
    String? niceWorkTitle,
    String? niceWorkSubtitle,
    bool? showNoticed,
    String? noticedTitle,
    TodayNoticedDestination? noticedDestination,
    bool? showSupportOffer,
    bool? isSupportOfferDismissed,
    int? supportInconsistentDays,
    String? onboardingFocusLine,
    bool? prioritiseSleepFirst,
    String? instantResultTitle,
    String? instantResultAction,
    String? instantResultActionSubtitle,
    String? fellAsleepTime,
    String? wokeUpTime,
    bool? includeNaps,
    List<NapDraft>? napDrafts,
    bool clearSleepInputs = false,
    bool clearNapInputs = false,
    bool? showSleepUpdateErrors,
    int? selectedChildMoodIndex,
    String? selectedParentMood,
    bool? showMoodUpdateErrors,
    String? tantrumWhatHappened,
    String? tantrumTime,
    double? tantrumIntensity,
    List<String>? selectedTantrumTriggers,
    String? tantrumWhatHelped,
    bool? showTantrumUpdateErrors,
    List<String>? selectedHealthIssues,
    String? healthNotes,
    bool? showHealthUpdateErrors,
    bool? isNightWaking,
    int? sleepQualityIndex,
    String? quickNoteText,
    bool? showNotesUpdateErrors,
    CarePartnerSnapshot? carePartnerSnapshot,
    ApiResultStatus? carePartnerStatus,
    ApiResultStatus? saveStatus,
  }) {
    if (isClosed) return;
    emit(
      state.copyWith(
        isLoading: isLoading ?? state.isLoading,
        isSuccess: isSuccess ?? state.isSuccess,
        mode: mode ?? state.mode,
        childName: childName ?? state.childName,
        parentName: parentName ?? state.parentName,
        activeChildId: activeChildId ?? state.activeChildId,
        timeOfDayGreeting: timeOfDayGreeting ?? state.timeOfDayGreeting,
        sleepForecastStart: sleepForecastStart ?? state.sleepForecastStart,
        sleepForecastEnd: sleepForecastEnd ?? state.sleepForecastEnd,
        bedtimeEstimate: bedtimeEstimate ?? state.bedtimeEstimate,
        forecastSubtitle: forecastSubtitle ?? state.forecastSubtitle,
        confidenceLevel: confidenceLevel ?? state.confidenceLevel,
        confidenceDots: confidenceDots ?? state.confidenceDots,
        sleepForecastReason: sleepForecastReason ?? state.sleepForecastReason,
        hasSleepLogs: hasSleepLogs ?? state.hasSleepLogs,
        hasMultiDayPatterns: hasMultiDayPatterns ?? state.hasMultiDayPatterns,
        hasAnyLogs: hasAnyLogs ?? state.hasAnyLogs,
        loggedDaysCount: loggedDaysCount ?? state.loggedDaysCount,
        didForecastChangeSignificantly:
            didForecastChangeSignificantly ??
            state.didForecastChangeSignificantly,
        forecastChangeReason:
            forecastChangeReason ?? state.forecastChangeReason,
        duplicateSleepLogDetected: clearDuplicateSleep
            ? null
            : (duplicateSleepLogDetected ?? state.duplicateSleepLogDetected),
        showHealthHeadsUp: showHealthHeadsUp ?? state.showHealthHeadsUp,
        healthHeadsUpTitle: healthHeadsUpTitle ?? state.healthHeadsUpTitle,
        healthHeadsUpSubtitle:
            healthHeadsUpSubtitle ?? state.healthHeadsUpSubtitle,
        showBehaviourHeadsUp:
            showBehaviourHeadsUp ?? state.showBehaviourHeadsUp,
        headsUpHeadline: headsUpHeadline ?? state.headsUpHeadline,
        headsUpReason: headsUpReason ?? state.headsUpReason,
        headsUpWindowStart: headsUpWindowStart ?? state.headsUpWindowStart,
        headsUpWindowEnd: headsUpWindowEnd ?? state.headsUpWindowEnd,
        showNiceWork: showNiceWork ?? state.showNiceWork,
        niceWorkTitle: niceWorkTitle ?? state.niceWorkTitle,
        niceWorkSubtitle: niceWorkSubtitle ?? state.niceWorkSubtitle,
        showNoticed: showNoticed ?? state.showNoticed,
        noticedTitle: noticedTitle ?? state.noticedTitle,
        noticedDestination: noticedDestination ?? state.noticedDestination,
        showSupportOffer: showSupportOffer ?? state.showSupportOffer,
        isSupportOfferDismissed:
            isSupportOfferDismissed ?? state.isSupportOfferDismissed,
        supportInconsistentDays:
            supportInconsistentDays ?? state.supportInconsistentDays,
        onboardingFocusLine: onboardingFocusLine ?? state.onboardingFocusLine,
        prioritiseSleepFirst:
            prioritiseSleepFirst ?? state.prioritiseSleepFirst,
        instantResultTitle: instantResultTitle ?? state.instantResultTitle,
        instantResultAction: instantResultAction ?? state.instantResultAction,
        instantResultActionSubtitle:
            instantResultActionSubtitle ?? state.instantResultActionSubtitle,
        fellAsleepTime: clearSleepInputs
            ? null
            : (fellAsleepTime ?? state.fellAsleepTime),
        wokeUpTime: clearSleepInputs ? null : (wokeUpTime ?? state.wokeUpTime),
        includeNaps: (clearSleepInputs || clearNapInputs)
            ? false
            : (includeNaps ?? state.includeNaps),
        napDrafts: (clearSleepInputs || clearNapInputs)
            ? const <NapDraft>[]
            : (napDrafts ?? state.napDrafts),
        showSleepUpdateErrors:
            showSleepUpdateErrors ?? state.showSleepUpdateErrors,
        selectedChildMoodIndex:
            selectedChildMoodIndex ?? state.selectedChildMoodIndex,
        selectedParentMood: selectedParentMood ?? state.selectedParentMood,
        showMoodUpdateErrors:
            showMoodUpdateErrors ?? state.showMoodUpdateErrors,
        tantrumWhatHappened: tantrumWhatHappened ?? state.tantrumWhatHappened,
        tantrumTime: tantrumTime ?? state.tantrumTime,
        tantrumIntensity: tantrumIntensity ?? state.tantrumIntensity,
        selectedTantrumTriggers:
            selectedTantrumTriggers ?? state.selectedTantrumTriggers,
        tantrumWhatHelped: tantrumWhatHelped ?? state.tantrumWhatHelped,
        showTantrumUpdateErrors:
            showTantrumUpdateErrors ?? state.showTantrumUpdateErrors,
        selectedHealthIssues:
            selectedHealthIssues ?? state.selectedHealthIssues,
        healthNotes: healthNotes ?? state.healthNotes,
        showHealthUpdateErrors:
            showHealthUpdateErrors ?? state.showHealthUpdateErrors,
        isNightWaking: isNightWaking ?? state.isNightWaking,
        sleepQualityIndex: sleepQualityIndex ?? state.sleepQualityIndex,
        quickNoteText: quickNoteText ?? state.quickNoteText,
        showNotesUpdateErrors:
            showNotesUpdateErrors ?? state.showNotesUpdateErrors,
        carePartnerSnapshot: carePartnerSnapshot ?? state.carePartnerSnapshot,
        carePartnerStatus: carePartnerStatus ?? const ApiResultStatus.initial(),
        saveStatus: saveStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  Future<void> refreshCarePartnerSnapshot({
    String? childId,
    bool syncCareSchedule = true,
  }) async {
    final String resolvedId = (childId != null && childId.isNotEmpty)
        ? childId
        : state.activeChildId;
    if (resolvedId.isEmpty || resolvedId.startsWith('local_')) {
      return;
    }
    final ApiResultStatus<CarePartnerSnapshot> res = await CarePartnerRepo
        .instance
        .loadSnapshot(childId: resolvedId, syncCareSchedule: syncCareSchedule);
    if (res is Data<CarePartnerSnapshot>) {
      if (isClosed ||
          (state.activeChildId.isNotEmpty &&
              state.activeChildId != resolvedId)) {
        return;
      }
      changeProps(carePartnerSnapshot: res.data);
      final String clinicId = res.data.clinicPartner?.clinicPartnerId ?? '';
      if (res.data.isLinkedToClinic &&
          clinicId.isNotEmpty &&
          clinicId != _lastLoggedCardClinicId) {
        _lastLoggedCardClinicId = clinicId;
        await CarePartnerAnalytics.instance.logEvent(
          CarePartnerAnalytics.carePartnerCardViewed,
          parameters: <String, Object>{'clinic_partner_id': clinicId},
        );
        if (res.data.carePass.effectiveStatus() ==
            CarePassStatus.expiringSoon) {
          await CarePartnerAnalytics.instance.logEvent(
            CarePartnerAnalytics.passExpiryBannerViewed,
          );
        }
      }
    }
  }

  Future<void> updateCareEventFromToday({
    required String careEventId,
    required CareEventStatus status,
    DateTime? confirmedDate,
  }) async {
    final String childId = _resolveTargetChildId();
    if (childId.isEmpty) {
      return;
    }
    changeProps(carePartnerStatus: const ApiResultStatus.loading());
    final ApiResultStatus<bool> res = await CarePartnerRepo.instance
        .updateCareEventStatus(
          childId: childId,
          careEventId: careEventId,
          status: status,
          confirmedDate: confirmedDate,
        );
    if (res is Data<bool>) {
      changeProps(
        carePartnerSnapshot: CarePartnerRepo.instance.cachedSnapshot,
        carePartnerStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.careVisitUpdatedToast,
            'Care visit updated.',
          ),
        ),
      );
    } else if (res is Error<bool>) {
      changeProps(carePartnerStatus: res);
    }
  }

  /// Marks clinic visit attended without marking any vaccine doses given.
  Future<void> recordCareVisitAttendedFromToday({
    required String careEventId,
    DateTime? attendedAt,
  }) async {
    final String childId = _resolveTargetChildId();
    if (childId.isEmpty) {
      return;
    }
    final ApiResultStatus<bool> res = await CarePartnerRepo.instance
        .updateCareVisitAndDoses(
          childId: childId,
          stageId: careEventId,
          visitStatus: StageVisitStatus.attended,
          visitAttendedAt: attendedAt ?? DateTime.now(),
        );
    if (res is Data<bool>) {
      changeProps(carePartnerSnapshot: CarePartnerRepo.instance.cachedSnapshot);
    } else if (res is Error<bool>) {
      changeProps(carePartnerStatus: res);
    }
  }

  /// Saves per-dose outcomes from Today's "What was given today?" sheet.
  Future<void> saveDoseOutcomesFromToday({
    required String stageId,
    required DoseConfirmationResult result,
  }) async {
    final String childId = _resolveTargetChildId();
    if (childId.isEmpty) {
      return;
    }
    changeProps(carePartnerStatus: const ApiResultStatus.loading());
    final ApiResultStatus<bool> res = await CarePartnerRepo.instance
        .updateCareVisitAndDoses(
          childId: childId,
          stageId: stageId,
          visitStatus: StageVisitStatus.attended,
          visitAttendedAt: result.visitAttendedAt,
          doseUpdates: result.doseStatusMap,
          doseGivenDates: result.doseGivenDates,
          clinicConfirmedFollowupAt: result.clinicConfirmedFollowupAt,
          clearFollowupDate: result.clearFollowupDate,
        );
    if (res is Data<bool>) {
      changeProps(
        carePartnerSnapshot: CarePartnerRepo.instance.cachedSnapshot,
        carePartnerStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.visitDoseOutcomesSavedToast,
            'Visit & dose outcomes saved.',
          ),
        ),
      );
    } else if (res is Error<bool>) {
      changeProps(carePartnerStatus: res);
    }
  }

  Future<void> activatePersonalCarePassFromToday() async {
    changeProps(carePartnerStatus: const ApiResultStatus.loading());
    final ApiResultStatus<CarePassModel> res = await CarePartnerRepo.instance
        .activatePersonalCarePass();
    if (res is Data<CarePassModel>) {
      changeProps(
        carePartnerSnapshot: CarePartnerRepo.instance.cachedSnapshot,
        carePartnerStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.personalCarePassActiveToast,
            'Personal Care Pass is active.',
          ),
        ),
      );
    } else if (res is Error<CarePassModel>) {
      changeProps(carePartnerStatus: res);
    }
  }

  Future<void> openClinicBookingFromToday() async {
    final ClinicPartnerModel? clinic = state.carePartnerSnapshot?.clinicPartner;
    if (clinic == null) {
      return;
    }
    final bool launched = await CarePartnerRepo.instance.launchClinicBooking(
      clinic,
    );
    if (!launched) {
      changeProps(
        carePartnerStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.couldNotOpenClinicBookingLink,
              'Could not open clinic booking link right now.',
            ),
          ),
        ),
      );
    }
  }

  void applyHomeSnapshot(
    TodayHomeSnapshot snapshot, {
    bool? isSupportDismissed,
  }) {
    bool resolvedDismissed = isSupportDismissed ?? false;
    if (isSupportDismissed == null) {
      final String childId = _resolveTargetChildId();
      if (childId.isNotEmpty) {
        final String? dismissedRaw = preferences.getString(
          TodayHomeAssembler.supportDismissalKey(childId),
        );
        final DateTime? dismissedAt =
            dismissedRaw != null && dismissedRaw.isNotEmpty
            ? DateTime.tryParse(dismissedRaw)
            : null;
        if (dismissedAt != null &&
            DateTime.now().difference(dismissedAt).inDays <
                TodayHomeAssembler.supportCoolingOffDays) {
          resolvedDismissed = true;
        }
      }
    }
    changeProps(
      mode: snapshot.mode,
      sleepForecastStart: snapshot.sleepForecastStart,
      sleepForecastEnd: snapshot.sleepForecastEnd,
      bedtimeEstimate: snapshot.bedtimeEstimate,
      forecastSubtitle: snapshot.forecastSubtitle,
      confidenceLevel: snapshot.confidenceLevel,
      confidenceDots: snapshot.confidenceDots,
      sleepForecastReason: snapshot.sleepForecastReason,
      hasSleepLogs: snapshot.hasSleepLogs,
      hasMultiDayPatterns: snapshot.hasMultiDayPatterns,
      hasAnyLogs: snapshot.hasAnyLogs,
      loggedDaysCount: snapshot.loggedDaysCount,
      showHealthHeadsUp: snapshot.showHealthHeadsUp,
      healthHeadsUpTitle: snapshot.healthHeadsUpTitle,
      healthHeadsUpSubtitle: snapshot.healthHeadsUpSubtitle,
      showBehaviourHeadsUp: snapshot.showBehaviourHeadsUp,
      headsUpHeadline: snapshot.headsUpHeadline,
      headsUpReason: snapshot.headsUpReason,
      headsUpWindowStart: snapshot.headsUpWindowStart,
      headsUpWindowEnd: snapshot.headsUpWindowEnd,
      showNiceWork: snapshot.showNiceWork,
      niceWorkTitle: snapshot.niceWorkTitle,
      niceWorkSubtitle: snapshot.niceWorkSubtitle,
      showNoticed: snapshot.showNoticed,
      noticedTitle: snapshot.noticedTitle,
      noticedDestination: snapshot.noticedDestination,
      showSupportOffer: snapshot.showSupportOffer,
      isSupportOfferDismissed: resolvedDismissed,
      supportInconsistentDays: snapshot.supportInconsistentDays,
      onboardingFocusLine: snapshot.onboardingFocusLine,
      prioritiseSleepFirst: snapshot.prioritiseSleepFirst,
    );
  }

  Future<void> dismissSupportOffer() async {
    final String childId = _resolveTargetChildId();
    if (childId.isNotEmpty) {
      await preferences.putString(
        TodayHomeAssembler.supportDismissalKey(childId),
        DateTime.now().toIso8601String(),
      );
    }
    changeProps(showSupportOffer: false, isSupportOfferDismissed: true);
  }

  Future<void> _cacheHomeSnapshot(
    String childId,
    TodayHomeSnapshot snapshot,
  ) async {
    if (childId.isEmpty || childId.startsWith('local_')) {
      return;
    }
    await preferences.putString(
      TodayHomeAssembler.homeCacheKey(childId),
      json.encode(snapshot.toCacheMap()),
    );
  }

  TodayHomeSnapshot? _loadCachedHomeSnapshot(String childId) {
    if (childId.isEmpty) {
      return null;
    }
    final String? raw = preferences.getString(
      TodayHomeAssembler.homeCacheKey(childId),
    );
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final Object? decoded = json.decode(raw);
      TodayHomeSnapshot? snapshot;
      if (decoded is Map<String, dynamic>) {
        snapshot = TodayHomeSnapshot.fromCacheMap(decoded);
      } else if (decoded is Map) {
        snapshot = TodayHomeSnapshot.fromCacheMap(
          Map<String, dynamic>.from(decoded),
        );
      }
      if (snapshot != null && snapshot.localeCode == AppLocale.currentCode) {
        return snapshot;
      }
    } catch (_) {}
    return null;
  }

  void toggleMode() {
    final TodayMode current = state.mode;
    if (current == TodayMode.normal) {
      changeProps(mode: TodayMode.newParent);
    } else if (current == TodayMode.newParent) {
      changeProps(mode: TodayMode.importantHeadsUp);
    } else {
      changeProps(mode: TodayMode.normal);
    }
  }

  Future<void> init() async {
    unawaited(CarePartnerAnalytics.instance.trackRetentionCheckpoint());
    final int hour = DateTime.now().hour;
    String greeting = AppLocale.trStatic(
      LocaleKeys.homeGreetingGoodMorning,
      'GOOD MORNING',
    );
    if (hour >= 12 && hour < 17) {
      greeting = AppLocale.trStatic(
        LocaleKeys.homeGreetingGoodAfternoon,
        'GOOD AFTERNOON',
      );
    } else if (hour >= 17) {
      greeting = AppLocale.trStatic(
        LocaleKeys.homeGreetingGoodEvening,
        'GOOD EVENING',
      );
    }

    UserModel? user = preferences.getUserModel();
    ChildModel? child = preferences.getChildModel();
    final String? userUid = user?.uid;

    String pName =
        user?.parentName ?? AppLocale.trStatic(LocaleKeys.roleParent, 'Parent');
    String cName = child?.childName ?? user?.childName ?? '';
    if (pName.trim().isEmpty) {
      pName = AppLocale.trStatic(LocaleKeys.roleParent, 'Parent');
    }

    String currentChildId = '';
    if (child != null &&
        ((child.reference != null && child.reference!.id.isNotEmpty) ||
            (child.childName?.trim().isNotEmpty ?? false))) {
      currentChildId =
          child.reference?.id ?? 'local_${child.childName!.trim()}';
    } else {
      cName = '';
    }

    // Immediately present cached child profile & snapshots to eliminate delay
    if (state.activeChildId != currentChildId ||
        (userUid != null && state.parentName != pName.toUpperCase())) {
      final TodayHomeSnapshot? cachedHome =
          (currentChildId.isNotEmpty && !currentChildId.startsWith('local_'))
          ? _loadCachedHomeSnapshot(currentChildId)
          : null;
      final CarePartnerSnapshot? cachedCare =
          (currentChildId.isNotEmpty && !currentChildId.startsWith('local_'))
          ? CarePartnerRepo.instance.cachedSnapshotFor(childId: currentChildId)
          : null;
      if (isClosed) return;
      emit(
        TodayState(
          isLoading:
              currentChildId.isEmpty && (userUid != null && userUid.isNotEmpty),
          timeOfDayGreeting: greeting,
          parentName: pName.toUpperCase(),
          childName: cName,
          activeChildId: currentChildId,
          carePartnerSnapshot: cachedCare,
        ),
      );
      if (cachedHome != null) {
        applyHomeSnapshot(cachedHome);
      }
    } else {
      if (currentChildId.isNotEmpty) {
        final TodayHomeSnapshot? cachedHome =
            !currentChildId.startsWith('local_')
            ? _loadCachedHomeSnapshot(currentChildId)
            : null;
        final CarePartnerSnapshot? cachedCare =
            !currentChildId.startsWith('local_')
            ? CarePartnerRepo.instance.cachedSnapshotFor(
                childId: currentChildId,
              )
            : null;
        if (cachedHome != null && !state.hasAnyLogs) {
          applyHomeSnapshot(cachedHome);
        }
        changeProps(
          isLoading: false,
          timeOfDayGreeting: greeting,
          parentName: pName.toUpperCase(),
          childName: cName,
          activeChildId: currentChildId,
          carePartnerSnapshot: state.carePartnerSnapshot ?? cachedCare,
        );
      } else if (userUid != null && userUid.isNotEmpty) {
        // User is logged in but local cache has no child yet; show loading indicator while syncing
        changeProps(
          isLoading: true,
          timeOfDayGreeting: greeting,
          parentName: pName.toUpperCase(),
          activeChildId: '',
          childName: '',
        );
      } else {
        changeProps(
          isLoading: false,
          timeOfDayGreeting: greeting,
          parentName: pName.toUpperCase(),
          activeChildId: '',
          childName: '',
        );
      }
    }

    // Kick off cached child data fetches in parallel with user sync when
    // active child id is already known locally to eliminate serial waterfalls.
    final bool canPreFetchCurrentChild =
        currentChildId.isNotEmpty && !currentChildId.startsWith('local_');
    Future<void>? preForecastFuture;
    Future<void>? preCarePartnerFuture;
    if (canPreFetchCurrentChild) {
      unawaited(OfflineSyncRepo.instance.syncPendingUpdates());
      preForecastFuture = recalculateForecast(childOverride: child);
      preCarePartnerFuture = refreshCarePartnerSnapshot(
        childId: currentChildId,
      );
    }

    // Sync user and default child concurrently with the pre-fetches above
    if (userUid != null && userUid.isNotEmpty) {
      try {
        final UserModel? freshUser = await AuthRepo.instance
            .syncUserAndDefaultChild(uId: userUid);
        if (freshUser != null) {
          user = freshUser;
        }
      } catch (_) {}
    } else {
      final DocumentReference<Object?>? defChild = user?.defaultChild;
      if (defChild != null) {
        try {
          final DocumentSnapshot<Object?> childSnap = await defChild.get();
          final Object? childData = childSnap.data();
          if (childData is Map<String, dynamic>) {
            final ChildModel c = ChildModel.fromJson(
              childData,
              childSnap.reference,
            );
            await preferences.saveChildModel(c);
          }
        } catch (_) {}
      }
    }

    final ChildModel? updatedChild = preferences.getChildModel();
    pName =
        user?.parentName ?? AppLocale.trStatic(LocaleKeys.roleParent, 'Parent');
    cName = updatedChild?.childName ?? user?.childName ?? '';
    if (pName.trim().isEmpty) {
      pName = AppLocale.trStatic(LocaleKeys.roleParent, 'Parent');
    }

    final String finalChildId;
    if (updatedChild != null &&
        ((updatedChild.reference != null &&
                updatedChild.reference!.id.isNotEmpty) ||
            (updatedChild.childName?.trim().isNotEmpty ?? false))) {
      finalChildId =
          updatedChild.reference?.id ??
          'local_${updatedChild.childName!.trim()}';
    } else {
      finalChildId = '';
      cName = '';
    }

    if (finalChildId.isEmpty) {
      cName = '';
    } else if (cName.trim().isEmpty) {
      cName = AppLocale.trStatic(LocaleKeys.child, 'Child');
    }

    changeProps(
      isLoading: false,
      timeOfDayGreeting: greeting,
      parentName: pName.toUpperCase(),
      childName: cName,
      activeChildId: finalChildId,
    );

    _childDocSubscription?.cancel();
    _permissionsSubscription?.cancel();
    if (finalChildId.isNotEmpty &&
        !finalChildId.startsWith('local_') &&
        userUid != null &&
        userUid.isNotEmpty) {
      unawaited(
        TodayLogRepo.instance.syncCurrentCaregiverPermissions(
          childId: finalChildId,
        ),
      );
      try {
        _childDocSubscription = FirebaseFirestore.instance
            .collection('children')
            .doc(finalChildId)
            .snapshots()
            .listen(
              (DocumentSnapshot<Map<String, dynamic>> snap) async {
                if (isClosed) return;
                if (!snap.exists) {
                  _childDocSubscription?.cancel();
                  _permissionsSubscription?.cancel();
                  final UserModel? refreshed = await AuthRepo.instance
                      .syncUserAndDefaultChild(uId: userUid);
                  final String nextId =
                      refreshed?.defaultChild?.id ??
                      preferences.getChildModel()?.reference?.id ??
                      '';
                  changeProps(
                    activeChildId: nextId,
                    childName: preferences.getChildModel()?.childName ?? '',
                    mode: nextId.isEmpty
                        ? TodayMode.newParent
                        : TodayMode.normal,
                  );
                  if (nextId.isNotEmpty) {
                    init();
                  }
                  return;
                }

                final List<dynamic>? pIds =
                    snap.data()?['parent_reference_ids'] as List<dynamic>?;
                if (pIds != null && !pIds.contains(userUid)) {
                  _childDocSubscription?.cancel();
                  _permissionsSubscription?.cancel();
                  final UserModel? refreshed = await AuthRepo.instance
                      .syncUserAndDefaultChild(uId: userUid);
                  final String nextId =
                      refreshed?.defaultChild?.id ??
                      preferences.getChildModel()?.reference?.id ??
                      '';
                  changeProps(
                    activeChildId: nextId,
                    childName: preferences.getChildModel()?.childName ?? '',
                    mode: nextId.isEmpty
                        ? TodayMode.newParent
                        : TodayMode.normal,
                  );
                  if (nextId.isNotEmpty) {
                    init();
                  }
                  return;
                }

                if (snap.data() != null) {
                  final ChildModel updatedChild = ChildModel.fromJson(
                    snap.data()!,
                    snap.reference,
                  );
                  final ChildModel? current = preferences.getChildModel();
                  final bool profileChanged =
                      current == null ||
                      current.childName != updatedChild.childName ||
                      current.childDob != updatedChild.childDob ||
                      current.expectedDueDate != updatedChild.expectedDueDate ||
                      current.childAge != updatedChild.childAge ||
                      current.primaryConcern != updatedChild.primaryConcern ||
                      (current.concerns ?? const <String>[]).join('|') !=
                          (updatedChild.concerns ?? const <String>[]).join('|');
                  if (profileChanged) {
                    await preferences.saveChildModel(updatedChild);
                    changeProps(
                      childName: updatedChild.childName ?? state.childName,
                    );
                    unawaited(recalculateForecast(childOverride: updatedChild));
                  }
                }
              },
              onError: (_) async {
                if (isClosed) return;
                _childDocSubscription?.cancel();
                _permissionsSubscription?.cancel();
                final UserModel? refreshed = await AuthRepo.instance
                    .syncUserAndDefaultChild(uId: userUid);
                final String nextId =
                    refreshed?.defaultChild?.id ??
                    preferences.getChildModel()?.reference?.id ??
                    '';
                changeProps(
                  activeChildId: nextId,
                  childName: preferences.getChildModel()?.childName ?? '',
                  mode: nextId.isEmpty ? TodayMode.newParent : TodayMode.normal,
                );
                if (nextId.isNotEmpty) {
                  init();
                }
              },
            );
      } catch (_) {}

      try {
        _permissionsSubscription = FirebaseFirestore.instance
            .collection('children')
            .doc(finalChildId)
            .collection('caregiver_permissions')
            .doc(userUid)
            .snapshots()
            .listen(
              (DocumentSnapshot<Map<String, dynamic>> pSnap) async {
                if (isClosed) return;
                if (pSnap.exists && pSnap.data() != null) {
                  final Map<String, dynamic> serialized =
                      Map<String, dynamic>.from(
                        OfflineSyncRepo.sanitizeForJson(pSnap.data()!) as Map,
                      );
                  await preferences.saveCaregiverPermissions(serialized);
                  await preferences.putString(
                    'caregiver_permissions_${finalChildId}_$userUid',
                    json.encode(serialized),
                  );
                  await preferences.putString(
                    'caregiver_permissions_$userUid',
                    json.encode(serialized),
                  );
                  await recalculateForecast(
                    childOverride: preferences.getChildModel(),
                  );
                }
              },
              onError: (_) async {
                if (isClosed) return;
                await AuthRepo.instance.syncUserAndDefaultChild(uId: userUid);
                if (!isClosed) init();
              },
            );
      } catch (_) {}
    }

    if (finalChildId.isNotEmpty) {
      if (canPreFetchCurrentChild && finalChildId == currentChildId) {
        await Future.wait<void>(<Future<void>>[
          if (preForecastFuture != null) preForecastFuture,
          if (preCarePartnerFuture != null) preCarePartnerFuture,
        ]);
      } else {
        unawaited(OfflineSyncRepo.instance.syncPendingUpdates());
        await Future.wait<void>(<Future<void>>[
          recalculateForecast(childOverride: updatedChild),
          refreshCarePartnerSnapshot(childId: finalChildId),
        ]);
      }
    } else {
      changeProps(
        mode: TodayMode.newParent,
        hasAnyLogs: false,
        hasSleepLogs: false,
        hasMultiDayPatterns: false,
        forecastSubtitle: '',
        sleepForecastStart: '',
        sleepForecastEnd: '',
        bedtimeEstimate: '',
        confidenceLevel: '',
        showBehaviourHeadsUp: false,
        showHealthHeadsUp: false,
        showNiceWork: false,
        showNoticed: false,
        showSupportOffer: false,
      );
    }
  }

  Future<void> switchActiveChild(ChildModel newChild) async {
    await preferences.saveChildModel(newChild);
    await preferences.saveDefaultChildModel(newChild);

    final UserModel? user = preferences.getUserModel();
    if (user != null) {
      await preferences.saveUserModel(
        user.copyWith(
          defaultChild: newChild.reference ?? user.defaultChild,
          childName: newChild.childName ?? user.childName,
          childAge: newChild.childAge ?? user.childAge,
        ),
      );
    }

    final String? userUid = user?.uid;
    if (userUid != null && userUid.isNotEmpty && newChild.reference != null) {
      try {
        await AuthRepo.instance.updateUserToFireStore(
          uId: userUid,
          request: <String, dynamic>{
            'default_child': newChild.reference,
            'child_name': newChild.childName ?? '',
            'child_age': newChild.childAge ?? '',
          },
        );
        await AuthRepo.instance.syncUserAndDefaultChild(uId: userUid);
      } catch (_) {}
    }

    await init();
  }

  /// Dynamically computes Energy Bridge sleep + behaviour home using child profile and recent logs.
  Future<void> recalculateForecast({ChildModel? childOverride}) async {
    final ChildModel? child = childOverride ?? preferences.getChildModel();
    final String childId = child?.reference?.id ?? _resolveTargetChildId();
    List<SleepLogModel> sleepLogs = <SleepLogModel>[];
    List<TantrumLogModel> tantrumLogs = <TantrumLogModel>[];
    List<MoodLogModel> moodLogs = <MoodLogModel>[];
    List<HealthLogModel> healthLogs = <HealthLogModel>[];
    HealthLogModel? todayHealthLog;
    bool hasTantrumToday = false;
    bool sleepFetchFailed = false;

    final bool canViewHealth = TodayLogRepo.instance
        .canCurrentCaregiverViewHealth();

    if (childId.isNotEmpty) {
      await Future.wait<void>(<Future<void>>[
        TodayLogRepo.instance.getRecentSleepLogs(childId, limit: 14).then((
          ApiResultStatus<List<SleepLogModel>> sleepResult,
        ) {
          if (sleepResult is Data<List<SleepLogModel>>) {
            sleepLogs = sleepResult.data;
          } else if (sleepResult is Error<List<SleepLogModel>>) {
            sleepFetchFailed = true;
          }
        }),
        if (canViewHealth)
          TodayLogRepo.instance.getRecentHealthLogs(childId, limit: 10).then((
            ApiResultStatus<List<HealthLogModel>> healthResult,
          ) {
            if (healthResult is Data<List<HealthLogModel>>) {
              healthLogs = healthResult.data;
              final DateTime now = DateTime.now();
              for (final HealthLogModel h in healthLogs) {
                if (h.timestamp.year == now.year &&
                    h.timestamp.month == now.month &&
                    h.timestamp.day == now.day) {
                  todayHealthLog = h;
                  break;
                }
              }
            }
          }),
        TodayLogRepo.instance.getRecentTantrumLogs(childId, limit: 20).then((
          ApiResultStatus<List<TantrumLogModel>> tantrumResult,
        ) {
          if (tantrumResult is Data<List<TantrumLogModel>>) {
            tantrumLogs = tantrumResult.data;
            final DateTime now = DateTime.now();
            for (final TantrumLogModel t in tantrumLogs) {
              if (t.timestamp.year == now.year &&
                  t.timestamp.month == now.month &&
                  t.timestamp.day == now.day) {
                hasTantrumToday = true;
                break;
              }
            }
          }
        }),
        TodayLogRepo.instance.getRecentMoodLogs(childId, limit: 10).then((
          ApiResultStatus<List<MoodLogModel>> moodResult,
        ) {
          if (moodResult is Data<List<MoodLogModel>>) {
            moodLogs = moodResult.data;
          }
        }),
      ]);
    }

    if (sleepFetchFailed) {
      final TodayHomeSnapshot? cached = _loadCachedHomeSnapshot(childId);
      if (cached != null) {
        applyHomeSnapshot(cached);
        return;
      }
    }

    final SleepForecastResult forecast = EnergyBridgeSleepCalculator.calculate(
      child: child,
      sleepLogs: sleepLogs,
      todayHealthLog: canViewHealth ? todayHealthLog : null,
    );

    final BehaviourForecastResult behaviour =
        EnergyBridgeBehaviourCalculator.calculate(
          childModel: child,
          tantrumLogs: tantrumLogs,
          sleepLogs: sleepLogs,
          moodLogs: moodLogs,
          healthLogs: canViewHealth ? healthLogs : <HealthLogModel>[],
        );

    DateTime? supportDismissedAt;
    if (childId.isNotEmpty) {
      final String? dismissedRaw = preferences.getString(
        TodayHomeAssembler.supportDismissalKey(childId),
      );
      if (dismissedRaw != null && dismissedRaw.isNotEmpty) {
        supportDismissedAt = DateTime.tryParse(dismissedRaw);
      }
    }

    final TodayHomeSnapshot snapshot = TodayHomeAssembler.assemble(
      child: child,
      sleepForecast: forecast,
      behaviourForecast: behaviour,
      sleepLogs: sleepLogs,
      tantrumLogs: tantrumLogs,
      todayHealthLog: canViewHealth ? todayHealthLog : null,
      supportDismissedAt: supportDismissedAt,
    );

    final bool isSupportDismissed =
        supportDismissedAt != null &&
        DateTime.now().difference(supportDismissedAt).inDays <
            TodayHomeAssembler.supportCoolingOffDays;
    applyHomeSnapshot(snapshot, isSupportDismissed: isSupportDismissed);
    await _cacheHomeSnapshot(childId, snapshot);

    // Schedule Sleep Window notification if confidence >= moderate (Doc 03 §1)
    if (childId.isNotEmpty &&
        (forecast.confidenceTier == ConfidenceTier.moderate ||
            forecast.confidenceTier == ConfidenceTier.high)) {
      DateTime? windDownStart;
      if (forecast.planSteps.isNotEmpty) {
        windDownStart = forecast.planSteps.first.scheduledTime;
      } else {
        windDownStart = forecast.bedtimeEstimateDateTime.subtract(
          const Duration(minutes: 30),
        );
      }
      if (windDownStart.isAfter(DateTime.now())) {
        final NotificationPreferencesModel notifPrefs =
            V2NotificationScheduler.loadPreferences();
        DateTime? userDefinedNotifyTime;
        if (notifPrefs.sleepReminderTimeCustomized) {
          userDefinedNotifyTime =
              NotificationPreferencesModel.resolveDateTimeOn(
                day: DateTime.now(),
                timeString: notifPrefs.sleepReminderTime,
              );
        }
        await V2NotificationScheduler.scheduleSleepWindow(
          childId: childId,
          childName: child?.childName ?? state.childName,
          windDownStart: windDownStart,
          userDefinedNotifyTime: userDefinedNotifyTime,
        );
      }
    }

    // Schedule Gentle Check-In at user-selected time (default ~8:30 PM) if no logs today
    if (childId.isNotEmpty) {
      final DateTime now = DateTime.now();
      final NotificationPreferencesModel notifPrefs =
          V2NotificationScheduler.loadPreferences();
      final DateTime checkInTime =
          NotificationPreferencesModel.resolveDateTimeOn(
            day: now,
            timeString: notifPrefs.checkInReminderTime,
          ) ??
          DateTime(now.year, now.month, now.day, 20, 30);
      if (checkInTime.isAfter(now)) {
        final bool hasLogsToday =
            sleepLogs.any(
              (SleepLogModel l) =>
                  l.date.year == now.year &&
                  l.date.month == now.month &&
                  l.date.day == now.day,
            ) ||
            (todayHealthLog != null) ||
            hasTantrumToday;
        await V2NotificationScheduler.scheduleGentleCheckIn(
          childId: childId,
          checkInTime: checkInTime,
          hasLogsToday: hasLogsToday,
        );
      }

      // Schedule Weekly Review notification for next Sunday 9:00 AM only when enough meaningful data exists (Doc 03 §5)
      final bool hasMeaningfulWeeklyData =
          snapshot.hasMultiDayPatterns || sleepLogs.length >= 2;
      if (hasMeaningfulWeeklyData) {
        DateTime nextSunday = DateTime(now.year, now.month, now.day, 9, 0);
        int daysUntilSunday = (DateTime.sunday - now.weekday) % 7;
        if (daysUntilSunday == 0 && now.hour >= 9) {
          daysUntilSunday = 7;
        }
        nextSunday = nextSunday.add(Duration(days: daysUntilSunday));
        await V2NotificationScheduler.scheduleWeeklyReview(
          sundayDate: nextSunday,
        );
      }
    }
  }

  // Helper to obtain the active child ID safely
  String _resolveTargetChildId() {
    if (state.activeChildId.isNotEmpty) {
      return state.activeChildId;
    }
    final String? prefChildId = preferences.getChildModel()?.reference?.id;
    if (prefChildId != null && prefChildId.isNotEmpty) {
      changeProps(activeChildId: prefChildId);
      return prefChildId;
    }
    final String? userChildId = preferences.getUserModel()?.defaultChild?.id;
    if (userChildId != null && userChildId.isNotEmpty) {
      changeProps(activeChildId: userChildId);
      return userChildId;
    }
    final String? resolved = TodayLogRepo.instance.resolveActiveChildId();
    if (resolved != null && resolved.isNotEmpty) {
      changeProps(activeChildId: resolved);
      return resolved;
    }
    return '';
  }

  // Helper to obtain current user UID
  String _resolveUserUid() {
    return preferences.getUserModel()?.uid ?? '';
  }

  // =========================================================================
  // Sleep Update
  // =========================================================================

  void setSleepQuality(int index) => changeProps(sleepQualityIndex: index);

  void setFellAsleepTime(String time) =>
      changeProps(fellAsleepTime: time, showSleepUpdateErrors: false);

  void setWokeUpTime(String time) =>
      changeProps(wokeUpTime: time, showSleepUpdateErrors: false);

  static const int maxNapsPerUpdate = 4;
  static String get napOverlapError => AppLocale.trStatic(
    LocaleKeys.napOverlapsAnother,
    'This nap overlaps another nap',
  );

  void setIncludeNaps(bool value) {
    if (!value) {
      changeProps(
        includeNaps: false,
        clearNapInputs: true,
        showSleepUpdateErrors: false,
      );
      return;
    }
    final List<NapDraft> drafts = state.napDrafts.isEmpty
        ? const <NapDraft>[NapDraft()]
        : state.napDrafts;
    changeProps(
      includeNaps: true,
      napDrafts: drafts,
      showSleepUpdateErrors: false,
    );
  }

  void addNapDraft() {
    if (!state.includeNaps || state.napDrafts.length >= maxNapsPerUpdate) {
      return;
    }
    final List<NapDraft> next = List<NapDraft>.from(state.napDrafts)
      ..add(const NapDraft());
    changeProps(napDrafts: next, showSleepUpdateErrors: false);
  }

  /// Extra naps can be removed. The first nap stays until the switch is turned off.
  void removeNapDraft(int index) {
    if (index <= 0 || index >= state.napDrafts.length) {
      return;
    }
    final List<NapDraft> next = List<NapDraft>.from(state.napDrafts)
      ..removeAt(index);
    changeProps(napDrafts: next, showSleepUpdateErrors: false);
    _refreshNapOverlapErrors();
  }

  void setNapDraftStart(int index, String time) {
    _replaceNapDraft(index, start: time, clearError: true);
    _refreshNapOverlapErrors();
  }

  void setNapDraftEnd(int index, String time) {
    _replaceNapDraft(index, end: time, clearError: true);
    _refreshNapOverlapErrors();
  }

  void _replaceNapDraft(
    int index, {
    String? start,
    String? end,
    String? error,
    bool clearError = false,
  }) {
    if (index < 0 || index >= state.napDrafts.length) {
      return;
    }
    final List<NapDraft> next = List<NapDraft>.from(state.napDrafts);
    final NapDraft current = next[index];
    next[index] = current.copyWith(
      start: start,
      end: end,
      error: clearError ? '' : error,
    );
    changeProps(napDrafts: next, showSleepUpdateErrors: false);
  }

  void clearNapTimes() => changeProps(clearNapInputs: true);

  void triggerSleepUpdateErrors() => changeProps(showSleepUpdateErrors: true);

  void toggleNightWaking(bool val) => changeProps(isNightWaking: val);

  void clearDuplicateSleepAlert() => changeProps(clearDuplicateSleep: true);

  /// Checks if an existing sleep log already covers the proposed interval (Doc 06 §3).
  Future<SleepLogModel?> findOverlappingSleepLog({
    required DateTime bedTime,
    required DateTime wakeTime,
  }) async {
    final String childId = _resolveTargetChildId();
    if (childId.isEmpty) return null;
    final ApiResultStatus<List<SleepLogModel>> result = await TodayLogRepo
        .instance
        .getRecentSleepLogs(childId, limit: 10);
    if (result is Data<List<SleepLogModel>>) {
      for (final SleepLogModel log in result.data) {
        final DateTime startMax = bedTime.isAfter(log.bedTime)
            ? bedTime
            : log.bedTime;
        final DateTime endMin = wakeTime.isBefore(log.wakeTime)
            ? wakeTime
            : log.wakeTime;
        if (endMin.isAfter(startMax) &&
            endMin.difference(startMax).inMinutes >= 30) {
          return log;
        }
      }
    }
    return null;
  }

  int? _clockMinutes(String text) {
    try {
      final DateTime parsed = TodayLogRepo.parseTimeString(
        text,
        referenceDate: DateTime(2026, 1, 1),
      );
      return parsed.hour * 60 + parsed.minute;
    } catch (_) {
      return null;
    }
  }

  /// Indexes of naps that share any time with another nap.
  /// A nap that ends at the same minute the next one starts is not an overlap.
  Set<int> _overlappingNapIndexes(List<NapDraft> drafts) {
    final List<({int index, int start, int end})> spans =
        <({int index, int start, int end})>[];
    for (int index = 0; index < drafts.length; index++) {
      final NapDraft draft = drafts[index];
      if (!draft.isComplete) {
        continue;
      }
      if (draft.error.isNotEmpty && draft.error != napOverlapError) {
        continue;
      }
      final int? startMin = _clockMinutes(draft.start!);
      final int? endMin = _clockMinutes(draft.end!);
      if (startMin == null || endMin == null || endMin <= startMin) {
        continue;
      }
      if ((endMin - startMin) >= 720) {
        continue;
      }
      spans.add((index: index, start: startMin, end: endMin));
    }

    final Set<int> overlapping = <int>{};
    for (int left = 0; left < spans.length; left++) {
      for (int right = left + 1; right < spans.length; right++) {
        final bool sharesTime =
            spans[left].start < spans[right].end &&
            spans[right].start < spans[left].end;
        if (sharesTime) {
          overlapping.add(spans[left].index);
          overlapping.add(spans[right].index);
        }
      }
    }
    return overlapping;
  }

  void _refreshNapOverlapErrors() {
    if (!state.includeNaps) {
      return;
    }
    final List<NapDraft> drafts = List<NapDraft>.from(state.napDrafts);
    for (int index = 0; index < drafts.length; index++) {
      if (drafts[index].error == napOverlapError) {
        drafts[index] = drafts[index].copyWith(error: '');
      }
    }
    final Set<int> overlapping = _overlappingNapIndexes(drafts);
    for (final int index in overlapping) {
      drafts[index] = drafts[index].copyWith(error: napOverlapError);
    }
    final bool hasError = drafts.any(
      (NapDraft draft) => draft.error.trim().isNotEmpty,
    );
    changeProps(napDrafts: drafts, showSleepUpdateErrors: hasError);
  }

  /// Returns false and paints field errors when night or nap input cannot be saved.
  bool _applySleepFormValidation({required DateTime now}) {
    final bool nightStart =
        state.fellAsleepTime != null && state.fellAsleepTime!.trim().isNotEmpty;
    final bool nightEnd =
        state.wokeUpTime != null && state.wokeUpTime!.trim().isNotEmpty;
    final bool nightComplete = nightStart && nightEnd;
    final bool nightPartial = nightStart != nightEnd;

    final List<NapDraft> marked = <NapDraft>[];
    bool napsValid = !state.includeNaps || state.napDrafts.isNotEmpty;

    if (state.includeNaps) {
      for (final NapDraft draft in state.napDrafts) {
        String error = '';
        if (!draft.hasStart || !draft.hasEnd) {
          error = AppLocale.trStatic(LocaleKeys.requiredFieldLabel, 'Required');
        } else {
          final int? startMin = _clockMinutes(draft.start!);
          final int? endMin = _clockMinutes(draft.end!);
          if (startMin == null || endMin == null) {
            error = AppLocale.trStatic(
              LocaleKeys.chooseValidTimeError,
              'Choose a valid time',
            );
          } else if (endMin <= startMin) {
            error = AppLocale.trStatic(
              LocaleKeys.napMustEndAfterStart,
              'Nap must end after it starts',
            );
          } else if ((endMin - startMin) >= 720) {
            error = AppLocale.trStatic(
              LocaleKeys.napCannotExceed12Hours,
              'Nap cannot be longer than 12 hours',
            );
          } else {
            final DateTime startDt = TodayLogRepo.parseTimeString(
              draft.start!,
              referenceDate: now,
            );
            final DateTime endDt = TodayLogRepo.parseTimeString(
              draft.end!,
              referenceDate: now,
            );
            final bool startAhead = startDt.isAfter(now);
            final bool endAhead = endDt.isAfter(now);
            if (startAhead && endAhead) {
              error = AppLocale.trStatic(
                LocaleKeys.napBothTimesFuture,
                '${draft.start} and ${draft.end} haven’t happened yet. Change both to times that are already past.',
                namedArgs: <String, String>{
                  'start': draft.start!,
                  'end': draft.end!,
                },
              );
            } else if (endAhead) {
              error = AppLocale.trStatic(
                LocaleKeys.napEndTimeFuture,
                '${draft.end} hasn’t happened yet. Change Nap ended to a time that is already past.',
                namedArgs: <String, String>{'end': draft.end!},
              );
            } else if (startAhead) {
              error = AppLocale.trStatic(
                LocaleKeys.napStartTimeFuture,
                '${draft.start} hasn’t happened yet. Change Nap started to a time that is already past.',
                namedArgs: <String, String>{'start': draft.start!},
              );
            }
          }
        }
        if (error.isNotEmpty) {
          napsValid = false;
        }
        marked.add(draft.copyWith(error: error));
      }

      final Set<int> overlapping = _overlappingNapIndexes(marked);
      if (overlapping.isNotEmpty) {
        napsValid = false;
        for (final int index in overlapping) {
          if (marked[index].error.isEmpty) {
            marked[index] = marked[index].copyWith(error: napOverlapError);
          }
        }
      }

      if (napsValid && nightComplete) {
        final ResolvedSleepInterval night = TodayLogRepo.resolveSleepInterval(
          bedTimeText: state.fellAsleepTime!,
          wakeTimeText: state.wokeUpTime!,
          now: now,
        );
        for (int i = 0; i < marked.length; i++) {
          final NapDraft draft = marked[i];
          if (!draft.isComplete) {
            continue;
          }
          final DateTime startDt = TodayLogRepo.parseTimeString(
            draft.start!,
            referenceDate: now,
          );
          final DateTime endDt = TodayLogRepo.parseTimeString(
            draft.end!,
            referenceDate: now,
          );
          final bool overlapsNight =
              startDt.isBefore(night.wakeTime) && night.bedTime.isBefore(endDt);
          if (overlapsNight) {
            napsValid = false;
            marked[i] = draft.copyWith(
              error: AppLocale.trStatic(
                LocaleKeys.napOverlapsNightSleep,
                'This nap overlaps night sleep',
              ),
            );
          }
        }
      }
    }

    final bool nothingToSave = !nightComplete && !state.includeNaps;
    final bool invalid = nightPartial || nothingToSave || !napsValid;
    if (invalid) {
      changeProps(
        napDrafts: state.includeNaps ? marked : state.napDrafts,
        showSleepUpdateErrors: true,
      );
      return false;
    }

    final bool staleErrors = state.napDrafts.any(
      (NapDraft draft) => draft.error.isNotEmpty,
    );
    if (state.includeNaps && (staleErrors || state.showSleepUpdateErrors)) {
      changeProps(napDrafts: marked, showSleepUpdateErrors: false);
    } else if (state.showSleepUpdateErrors) {
      changeProps(showSleepUpdateErrors: false);
    }
    return true;
  }

  Future<void> saveSleepLog({bool forceSave = false}) async {
    final DateTime now = DateTime.now();
    if (!_applySleepFormValidation(now: now)) {
      return;
    }

    final bool hasNight =
        state.fellAsleepTime != null &&
        state.fellAsleepTime!.trim().isNotEmpty &&
        state.wokeUpTime != null &&
        state.wokeUpTime!.trim().isNotEmpty;
    final List<NapDraft> napsToSave = state.includeNaps
        ? state.napDrafts.where((NapDraft draft) => draft.isComplete).toList()
        : const <NapDraft>[];

    final String childId = _resolveTargetChildId();
    final String userUid = _resolveUserUid();
    final int qualityIndex = state.sleepQualityIndex;

    // Check for duplicate sleep interval if not forced (Doc 06 §3)
    if (!forceSave) {
      final List<({DateTime bed, DateTime wake})> intervals =
          <({DateTime bed, DateTime wake})>[];
      if (hasNight) {
        final ResolvedSleepInterval night = TodayLogRepo.resolveSleepInterval(
          bedTimeText: state.fellAsleepTime!,
          wakeTimeText: state.wokeUpTime!,
          now: now,
        );
        intervals.add((bed: night.bedTime, wake: night.wakeTime));
      }
      for (final NapDraft draft in napsToSave) {
        intervals.add((
          bed: TodayLogRepo.parseTimeString(draft.start!, referenceDate: now),
          wake: TodayLogRepo.parseTimeString(draft.end!, referenceDate: now),
        ));
      }
      for (final ({DateTime bed, DateTime wake}) interval in intervals) {
        final SleepLogModel? duplicate = await findOverlappingSleepLog(
          bedTime: interval.bed,
          wakeTime: interval.wake,
        );
        if (duplicate != null) {
          changeProps(duplicateSleepLogDetected: duplicate);
          return;
        }
      }
    }

    changeProps(isLoading: true, saveStatus: const ApiResultStatus.loading());

    final String prevEstimate = state.bedtimeEstimate;
    final String prevConfidence = state.confidenceLevel;
    ApiResultStatus<String> result = const ApiResultStatus.initial();

    if (hasNight) {
      final ResolvedSleepInterval interval = TodayLogRepo.resolveSleepInterval(
        bedTimeText: state.fellAsleepTime!,
        wakeTimeText: state.wokeUpTime!,
        now: now,
      );
      final DateTime bedTime = interval.bedTime;
      final DateTime wakeTime = interval.wakeTime;
      if (wakeTime.isAfter(now.add(const Duration(minutes: 1)))) {
        changeProps(
          isLoading: false,
          saveStatus: ApiResultStatus.error(
            error: Exception(
              AppLocale.trStatic(
                LocaleKeys.wakeTimeFutureError,
                'Wake time cannot be in the future.',
              ),
            ),
          ),
        );
        return;
      }
      final int durationMins = wakeTime.difference(bedTime).inMinutes;
      if (durationMins <= 0) {
        changeProps(
          isLoading: false,
          saveStatus: ApiResultStatus.error(
            error: Exception(
              AppLocale.trStatic(
                LocaleKeys.wakeMustBeAfterSleep,
                'Wake time must be after sleep time',
              ),
            ),
          ),
        );
        return;
      }
      if (durationMins >= 1440) {
        changeProps(
          isLoading: false,
          saveStatus: ApiResultStatus.error(
            error: Exception(
              AppLocale.trStatic(
                LocaleKeys.sleepCannotExceed24Hours,
                'Sleep duration cannot exceed 24 hours',
              ),
            ),
          ),
        );
        return;
      }

      result = await TodayLogRepo.instance.addSleepLog(
        childId: childId,
        log: SleepLogModel(
          id: null,
          date: DateTime(now.year, now.month, now.day),
          bedTime: bedTime,
          wakeTime: wakeTime,
          fellAsleepTime: state.fellAsleepTime,
          wokeUpTime: state.wokeUpTime,
          isNightWaking: state.isNightWaking,
          sleepQualityIndex: qualityIndex,
          durationMinutes: durationMins,
          userId: userUid,
          childId: childId,
          createdAt: now,
        ),
      );
      if (result is Error<String>) {
        changeProps(isLoading: false, isSuccess: false, saveStatus: result);
        return;
      }
    }

    for (final NapDraft draft in napsToSave) {
      final ResolvedSleepInterval napInterval =
          TodayLogRepo.resolveSleepInterval(
            bedTimeText: draft.start!,
            wakeTimeText: draft.end!,
            now: now,
          );
      final DateTime napBed = napInterval.bedTime;
      final DateTime napWake = napInterval.wakeTime;
      final int napDurationMins = napWake.difference(napBed).inMinutes;
      if (napDurationMins <= 0 || napDurationMins >= 1440) {
        changeProps(
          isLoading: false,
          saveStatus: ApiResultStatus.error(
            error: Exception(
              AppLocale.trStatic(
                LocaleKeys.checkNapStartEndTimes,
                'Please check nap start and end times.',
              ),
            ),
          ),
        );
        return;
      }
      result = await TodayLogRepo.instance.addSleepLog(
        childId: childId,
        log: SleepLogModel(
          id: null,
          date: DateTime(napBed.year, napBed.month, napBed.day),
          bedTime: napBed,
          wakeTime: napWake,
          fellAsleepTime: draft.start,
          wokeUpTime: draft.end,
          isNightWaking: false,
          isExplicitNap: true,
          sleepQualityIndex: qualityIndex,
          durationMinutes: napDurationMins,
          userId: userUid,
          childId: childId,
          createdAt: now,
        ),
      );
      if (result is Error<String>) {
        changeProps(isLoading: false, isSuccess: false, saveStatus: result);
        return;
      }
    }

    if (result is Data<String>) {
      await _finishSleepSaveSuccess(
        childId: childId,
        result: result,
        prevEstimate: prevEstimate,
        prevConfidence: prevConfidence,
        now: now,
      );
    } else if (result is Error<String>) {
      changeProps(isLoading: false, isSuccess: false, saveStatus: result);
    }
  }

  Future<void> _finishSleepSaveSuccess({
    required String childId,
    required ApiResultStatus<String> result,
    required String prevEstimate,
    required String prevConfidence,
    required DateTime now,
  }) async {
    await recalculateForecast();

    bool changedSignificantly = false;
    String changeReason = state.sleepForecastReason;
    String instantTitle = '';
    String instantAction = '';
    String instantActionSubtitle = '';

    if (prevEstimate != '--:--' &&
        state.bedtimeEstimate != '--:--' &&
        state.bedtimeEstimate.isNotEmpty) {
      try {
        final DateTime prevDt = TodayLogRepo.parseTimeString(
          prevEstimate,
          referenceDate: now,
        );
        final DateTime newDt = TodayLogRepo.parseTimeString(
          state.bedtimeEstimate,
          referenceDate: now,
        );
        final int diffMinutes =
            EnergyBridgeSleepCalculator.signedCircularDiffMinutes(
              prevDt,
              newDt,
            );
        if (diffMinutes.abs() >= 15) {
          changedSignificantly = true;
          final bool earlier = diffMinutes < 0;
          instantTitle = earlier
              ? AppLocale.trStatic(
                  LocaleKeys.bedtimeMayShiftEarlier,
                  'Bedtime may shift a little earlier',
                )
              : AppLocale.trStatic(
                  LocaleKeys.bedtimeShiftLaterTitle,
                  'Bedtime may shift a little later',
                );
          changeReason = state.sleepForecastReason.isNotEmpty
              ? state.sleepForecastReason
              : AppLocale.trStatic(
                  LocaleKeys.bedtimeEstimateMovedTo,
                  'Bedtime estimate moved to ${state.bedtimeEstimate}.',
                  namedArgs: <String, String>{'time': state.bedtimeEstimate},
                );
          final DateTime windDown = newDt.subtract(const Duration(minutes: 30));
          final String windDownLabel = DateFormat('h:mm a').format(windDown);
          instantAction = AppLocale.trStatic(
            LocaleKeys.startWindDownAtTime,
            'Start wind-down at $windDownLabel',
            namedArgs: <String, String>{'time': windDownLabel},
          );
          instantActionSubtitle = earlier
              ? AppLocale.trStatic(
                  LocaleKeys.minutesEarlierThanUsual,
                  'About ${diffMinutes.abs()} minutes earlier than usual tonight.',
                  namedArgs: <String, String>{
                    'mins': diffMinutes.abs().toString(),
                  },
                )
              : AppLocale.trStatic(
                  LocaleKeys.minutesLaterThanUsual,
                  'About ${diffMinutes.abs()} minutes later than usual tonight.',
                  namedArgs: <String, String>{
                    'mins': diffMinutes.abs().toString(),
                  },
                );
        }
      } catch (_) {}
    }

    if (!changedSignificantly &&
        state.confidenceLevel != prevConfidence &&
        state.confidenceLevel != 'none' &&
        state.confidenceLevel.isNotEmpty) {
      changedSignificantly = true;
      instantTitle = AppLocale.trStatic(
        LocaleKeys.stillLearningPatternTitle,
        'Still learning this pattern',
      );
      changeReason = state.sleepForecastReason.isNotEmpty
          ? state.sleepForecastReason
          : AppLocale.trStatic(
              LocaleKeys.confidenceUpdatedRestData,
              'Confidence updated based on latest rest data.',
            );
      instantAction = AppLocale.trStatic(
        LocaleKeys.checkUpdatedSleepPlan,
        'Check updated sleep plan',
      );
      instantActionSubtitle = AppLocale.trStatic(
        LocaleKeys.windDownReflectsLatestRest,
        'Wind-down timing reflects latest rest data.',
      );
    }

    await V2NotificationScheduler.cancelSleepWindow(childId);
    await V2NotificationScheduler.cancelGentleCheckIn(childId);

    if (changedSignificantly && state.bedtimeEstimate != '--:--') {
      await V2NotificationScheduler.notifySleepEstimateChanged(
        childId: childId,
        childName: state.childName,
        newBedtime: state.bedtimeEstimate,
      );
    }

    changeProps(
      isLoading: false,
      isSuccess: true,
      saveStatus: result,
      didForecastChangeSignificantly: changedSignificantly,
      forecastChangeReason: changeReason,
      instantResultTitle: instantTitle,
      instantResultAction: instantAction,
      instantResultActionSubtitle: instantActionSubtitle,
      clearSleepInputs: true,
      clearDuplicateSleep: true,
      isNightWaking: false,
      sleepQualityIndex: -1,
      showSleepUpdateErrors: false,
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
    changeProps(isSuccess: false);
  }

  /// Updates an overlapping sleep log instead of inserting a duplicate entry (QA Audit X1).
  Future<void> updateDuplicateSleepLog() async {
    final SleepLogModel? dup = state.duplicateSleepLogDetected;
    if (dup == null || dup.id == null) {
      await saveSleepLog(forceSave: true);
      return;
    }

    final String childId = _resolveTargetChildId();
    final String userUid = _resolveUserUid();
    final DateTime now = DateTime.now();
    final String prevEstimate = state.bedtimeEstimate;
    final String prevConfidence = state.confidenceLevel;

    String fellAsleep = state.fellAsleepTime ?? '';
    String wokeUp = state.wokeUpTime ?? '';
    if (fellAsleep.isEmpty || wokeUp.isEmpty) {
      for (final NapDraft draft in state.napDrafts) {
        if (draft.isComplete) {
          fellAsleep = draft.start!;
          wokeUp = draft.end!;
          break;
        }
      }
    }
    if (fellAsleep.isEmpty || wokeUp.isEmpty) {
      triggerSleepUpdateErrors();
      return;
    }

    final ResolvedSleepInterval interval = TodayLogRepo.resolveSleepInterval(
      bedTimeText: fellAsleep,
      wakeTimeText: wokeUp,
      now: now,
    );

    final SleepLogModel updated = SleepLogModel(
      id: dup.id,
      ref: dup.ref,
      date: dup.date,
      bedTime: interval.bedTime,
      wakeTime: interval.wakeTime,
      fellAsleepTime: fellAsleep,
      wokeUpTime: wokeUp,
      isNightWaking: state.isNightWaking,
      sleepQualityIndex: state.sleepQualityIndex,
      durationMinutes: interval.wakeTime.difference(interval.bedTime).inMinutes,
      userId: userUid,
      childId: childId,
      createdAt: dup.createdAt,
    );

    changeProps(
      isLoading: true,
      saveStatus: const ApiResultStatus.loading(),
      clearDuplicateSleep: true,
    );

    final ApiResultStatus<bool> result = await TodayLogRepo.instance
        .updateSleepLog(childId: childId, logId: dup.id!, log: updated);

    if (result is Data<bool>) {
      final bool hasNightInput =
          (state.fellAsleepTime ?? '').trim().isNotEmpty &&
          (state.wokeUpTime ?? '').trim().isNotEmpty;
      if (hasNightInput && state.includeNaps) {
        for (final NapDraft draft in state.napDrafts) {
          if (!draft.isComplete) continue;
          final ResolvedSleepInterval napInterval =
              TodayLogRepo.resolveSleepInterval(
                bedTimeText: draft.start!,
                wakeTimeText: draft.end!,
                now: now,
              );
          final int napMins = napInterval.wakeTime
              .difference(napInterval.bedTime)
              .inMinutes;
          if (napMins <= 0 || napMins >= 1440) continue;
          final bool overlapsDup =
              napInterval.bedTime.isBefore(interval.wakeTime) &&
              napInterval.wakeTime.isAfter(interval.bedTime);
          if (overlapsDup) continue;
          await TodayLogRepo.instance.addSleepLog(
            childId: childId,
            log: SleepLogModel(
              id: null,
              date: DateTime(
                napInterval.bedTime.year,
                napInterval.bedTime.month,
                napInterval.bedTime.day,
              ),
              bedTime: napInterval.bedTime,
              wakeTime: napInterval.wakeTime,
              fellAsleepTime: draft.start,
              wokeUpTime: draft.end,
              isExplicitNap: true,
              durationMinutes: napMins,
              userId: userUid,
              childId: childId,
              createdAt: now,
            ),
          );
        }
      }
      await V2NotificationScheduler.cancelSleepWindow(childId);
      await V2NotificationScheduler.cancelGentleCheckIn(childId);
      await _finishSleepSaveSuccess(
        childId: childId,
        result: const ApiResultStatus.data(data: 'updated'),
        prevEstimate: prevEstimate,
        prevConfidence: prevConfidence,
        now: now,
      );
    } else {
      changeProps(isLoading: false, isSuccess: false, saveStatus: result);
    }
  }

  // =========================================================================
  // Mood Update
  // =========================================================================

  void setChildMood(int index) =>
      changeProps(selectedChildMoodIndex: index, showMoodUpdateErrors: false);

  void setParentMood(String mood) => changeProps(selectedParentMood: mood);

  void triggerMoodUpdateErrors() => changeProps(showMoodUpdateErrors: true);

  Future<void> saveMoodLog() async {
    if (state.selectedChildMoodIndex == -1) {
      triggerMoodUpdateErrors();
      return;
    }

    final String childId = _resolveTargetChildId();
    final String userUid = _resolveUserUid();

    changeProps(isLoading: true, saveStatus: const ApiResultStatus.loading());

    final List<String> moodLabels = <String>[
      'Very happy',
      'Content',
      'Neutral',
      'Unsettled',
      'Upset',
    ];
    final String childMoodLabel =
        (state.selectedChildMoodIndex >= 0 &&
            state.selectedChildMoodIndex < moodLabels.length)
        ? moodLabels[state.selectedChildMoodIndex]
        : 'Neutral';

    final DateTime now = DateTime.now();
    final MoodLogModel log = MoodLogModel(
      childMood: childMoodLabel,
      childMoodIndex: state.selectedChildMoodIndex,
      parentMood: state.selectedParentMood,
      logTime: now,
      userId: userUid,
      childId: childId,
      createdAt: now,
    );

    final ApiResultStatus<String> result = await TodayLogRepo.instance
        .addMoodLog(childId: childId, log: log);

    if (result is Data<String>) {
      await V2NotificationScheduler.cancelGentleCheckIn(childId);
      changeProps(
        isLoading: false,
        isSuccess: true,
        saveStatus: result,
        selectedChildMoodIndex: -1,
        selectedParentMood: '',
        showMoodUpdateErrors: false,
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
      changeProps(isSuccess: false);
      await recalculateForecast();
    } else if (result is Error<String>) {
      changeProps(isLoading: false, isSuccess: false, saveStatus: result);
    }
  }

  // =========================================================================
  // Tantrum / Meltdown Update
  // =========================================================================

  void setTantrumWhatHappened(String val) =>
      changeProps(tantrumWhatHappened: val, showTantrumUpdateErrors: false);

  void setTantrumTime(String time) =>
      changeProps(tantrumTime: time, showTantrumUpdateErrors: false);

  void setTantrumIntensity(double value) =>
      changeProps(tantrumIntensity: value);

  void toggleTantrumTrigger(String trigger) {
    final List<String> triggers = List<String>.from(
      state.selectedTantrumTriggers,
    );
    if (triggers.contains(trigger)) {
      triggers.remove(trigger);
    } else {
      triggers.add(trigger);
    }
    changeProps(
      selectedTantrumTriggers: triggers,
      showTantrumUpdateErrors: false,
    );
  }

  void setTantrumWhatHelped(String val) =>
      changeProps(tantrumWhatHelped: val, showTantrumUpdateErrors: false);

  void triggerTantrumUpdateErrors() =>
      changeProps(showTantrumUpdateErrors: true);

  Future<void> saveTantrumLog() async {
    // What happened + time are required; trigger and what helped are optional (Doc 06 §4).
    if (state.tantrumWhatHappened.trim().isEmpty || state.tantrumTime == null) {
      triggerTantrumUpdateErrors();
      return;
    }

    final String childId = _resolveTargetChildId();
    final String userUid = _resolveUserUid();

    changeProps(isLoading: true, saveStatus: const ApiResultStatus.loading());

    final DateTime now = DateTime.now();
    final DateTime eventTime = state.tantrumTime != null
        ? TodayLogRepo.parseTimeString(state.tantrumTime!, referenceDate: now)
        : now;

    if (eventTime.isAfter(now)) {
      changeProps(
        isLoading: false,
        showTantrumUpdateErrors: true,
        saveStatus: const ApiResultStatus.initial(),
      );
      return;
    }

    final TantrumLogModel log = TantrumLogModel(
      whatHappened: state.tantrumWhatHappened.trim(),
      time: state.tantrumTime,
      timestamp: eventTime,
      intensity: state.tantrumIntensity,
      triggers: List<String>.from(state.selectedTantrumTriggers),
      whatHelped: state.tantrumWhatHelped.trim(),
      userId: userUid,
      childId: childId,
      createdAt: now,
    );

    final ApiResultStatus<String> result = await TodayLogRepo.instance
        .addTantrumLog(childId: childId, log: log);

    if (result is Data<String>) {
      await V2NotificationScheduler.cancelGentleCheckIn(childId);
      // Recalculate combined behaviour risk using the same multi-log engine as Calm Heads-Up (Doc 04 §4)
      final ChildModel? activeChild = preferences.getChildModel();
      List<TantrumLogModel> recentTantrums = <TantrumLogModel>[log];
      List<SleepLogModel> recentSleep = <SleepLogModel>[];
      List<MoodLogModel> recentMood = <MoodLogModel>[];
      List<HealthLogModel> recentHealth = <HealthLogModel>[];

      try {
        final ApiResultStatus<List<TantrumLogModel>> tRes = await TodayLogRepo
            .instance
            .getRecentTantrumLogs(childId);
        if (tRes is Data<List<TantrumLogModel>>) {
          recentTantrums = <TantrumLogModel>[
            log,
            ...tRes.data.where((TantrumLogModel t) => t.id != result.data),
          ];
        }
        final ApiResultStatus<List<SleepLogModel>> sRes = await TodayLogRepo
            .instance
            .getRecentSleepLogs(childId);
        if (sRes is Data<List<SleepLogModel>>) {
          recentSleep = sRes.data;
        }
        final ApiResultStatus<List<MoodLogModel>> mRes = await TodayLogRepo
            .instance
            .getRecentMoodLogs(childId);
        if (mRes is Data<List<MoodLogModel>>) {
          recentMood = mRes.data;
        }
        final ApiResultStatus<List<HealthLogModel>> hRes = await TodayLogRepo
            .instance
            .getRecentHealthLogs(childId);
        if (hRes is Data<List<HealthLogModel>>) {
          recentHealth = hRes.data;
        }
      } catch (_) {}

      final BehaviourForecastResult prevResult =
          EnergyBridgeBehaviourCalculator.calculate(
            childModel: activeChild,
            tantrumLogs: recentTantrums
                .where((TantrumLogModel t) => t != log)
                .toList(),
            sleepLogs: recentSleep,
            moodLogs: recentMood,
            healthLogs: recentHealth,
          );

      final BehaviourForecastResult updatedResult =
          EnergyBridgeBehaviourCalculator.calculate(
            childModel: activeChild,
            tantrumLogs: recentTantrums,
            sleepLogs: recentSleep,
            moodLogs: recentMood,
            healthLogs: recentHealth,
          );

      final bool hasEnoughHistory = recentTantrums.length >= 3;
      final bool behaviourShifted =
          hasEnoughHistory &&
          updatedResult.isPushWorthy &&
          (updatedResult.riskLevel != prevResult.riskLevel ||
              updatedResult.windowStart != prevResult.windowStart);

      changeProps(
        isLoading: false,
        isSuccess: true,
        saveStatus: result,
        tantrumWhatHappened: '',
        tantrumTime: null,
        tantrumIntensity: 0.5,
        selectedTantrumTriggers: <String>[],
        tantrumWhatHelped: '',
        showTantrumUpdateErrors: false,
        didForecastChangeSignificantly: behaviourShifted,
        forecastChangeReason: behaviourShifted ? updatedResult.reason : '',
        instantResultTitle: behaviourShifted ? updatedResult.headline : '',
        instantResultAction: behaviourShifted
            ? AppLocale.trStatic(
                LocaleKeys.exploreCalmPlanButton,
                'Explore Calm Plan',
              )
            : '',
        instantResultActionSubtitle: behaviourShifted
            ? AppLocale.trStatic(
                LocaleKeys.strategiesChallengingWindow,
                'Strategies for the upcoming challenging window.',
              )
            : '',
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
      changeProps(isSuccess: false);
      await recalculateForecast();
    } else if (result is Error<String>) {
      changeProps(
        isLoading: false,
        isSuccess: false,
        saveStatus: result,
        didForecastChangeSignificantly: false,
        forecastChangeReason: null,
      );
    }
  }

  // =========================================================================
  // Health Update
  // =========================================================================

  void toggleHealthIssue(String issue) {
    final List<String> issues = List<String>.from(state.selectedHealthIssues);
    if (issues.contains(issue)) {
      issues.remove(issue);
    } else {
      issues.add(issue);
    }
    changeProps(selectedHealthIssues: issues, showHealthUpdateErrors: false);
  }

  void setHealthNotes(String val) =>
      changeProps(healthNotes: val, showHealthUpdateErrors: false);

  void triggerHealthUpdateErrors() => changeProps(showHealthUpdateErrors: true);

  Future<void> saveHealthLog() async {
    if (state.selectedHealthIssues.isEmpty) {
      triggerHealthUpdateErrors();
      return;
    }

    final String childId = _resolveTargetChildId();
    final String userUid = _resolveUserUid();

    changeProps(isLoading: true, saveStatus: const ApiResultStatus.loading());

    final DateTime now = DateTime.now();
    final HealthLogModel log = HealthLogModel(
      issues: List<String>.from(state.selectedHealthIssues),
      notes: state.healthNotes.trim(),
      timestamp: now,
      userId: userUid,
      childId: childId,
      createdAt: now,
    );

    final ApiResultStatus<String> result = await TodayLogRepo.instance
        .addHealthLog(childId: childId, log: log);

    if (result is Data<String>) {
      await V2NotificationScheduler.cancelGentleCheckIn(childId);
      changeProps(
        isLoading: false,
        isSuccess: true,
        saveStatus: result,
        selectedHealthIssues: <String>[],
        healthNotes: '',
        showHealthUpdateErrors: false,
      );
      await recalculateForecast();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      changeProps(isSuccess: false);
    } else if (result is Error<String>) {
      changeProps(isLoading: false, isSuccess: false, saveStatus: result);
    }
  }

  // =========================================================================
  // Notes Update
  // =========================================================================

  void setQuickNoteText(String val) =>
      changeProps(quickNoteText: val, showNotesUpdateErrors: false);

  void triggerNotesUpdateErrors() => changeProps(showNotesUpdateErrors: true);

  Future<void> saveQuickNote({
    String? audioLocalPath,
    int? audioDurationSeconds,
  }) async {
    final bool hasText = state.quickNoteText.trim().isNotEmpty;
    final bool hasAudio =
        audioLocalPath != null && audioLocalPath.trim().isNotEmpty;

    if (!hasText && !hasAudio) {
      triggerNotesUpdateErrors();
      return;
    }

    final String childId = _resolveTargetChildId();
    final String userUid = _resolveUserUid();

    changeProps(isLoading: true, saveStatus: const ApiResultStatus.loading());

    final DateTime now = DateTime.now();
    final String resolvedText = hasText
        ? state.quickNoteText.trim()
        : AppLocale.trStatic(LocaleKeys.chipVoiceNote, 'Voice note');

    final QuickNoteModel log = QuickNoteModel(
      note: resolvedText,
      audioLocalPath: hasAudio ? audioLocalPath.trim() : null,
      audioDurationSeconds: hasAudio ? audioDurationSeconds : null,
      timestamp: now,
      userId: userUid,
      childId: childId,
      createdAt: now,
    );

    final ApiResultStatus<String> result = await TodayLogRepo.instance
        .addQuickNote(childId: childId, log: log);

    if (result is Data<String>) {
      await V2NotificationScheduler.cancelGentleCheckIn(childId);
      changeProps(
        isLoading: false,
        isSuccess: true,
        saveStatus: result,
        quickNoteText: '',
        showNotesUpdateErrors: false,
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
      changeProps(isSuccess: false);
      await recalculateForecast();
    } else if (result is Error<String>) {
      changeProps(isLoading: false, isSuccess: false, saveStatus: result);
    }
  }

  /// Backward-compatible saveUpdate handler (dispatches to relevant active log).
  Future<void> saveUpdate() async {
    if (state.fellAsleepTime != null && state.wokeUpTime != null) {
      await saveSleepLog();
    } else if (state.tantrumWhatHappened.trim().isNotEmpty) {
      await saveTantrumLog();
    } else if (state.selectedChildMoodIndex != -1) {
      await saveMoodLog();
    } else if (state.selectedHealthIssues.isNotEmpty) {
      await saveHealthLog();
    } else if (state.quickNoteText.trim().isNotEmpty) {
      await saveQuickNote();
    } else {
      triggerNotesUpdateErrors();
      return;
    }
  }
}
