import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/content/milestone_content.dart';
import 'package:loving_brain/core/age_utils.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/journey_insights_engine.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/active_experiment_model.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/model/milestone_model.dart';
import 'package:loving_brain/model/mood_log_model.dart';
import 'package:loving_brain/model/quick_note_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/model/timeline_event_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/ask_expert_repo.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/experiment_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/mentorship_repo.dart';
import 'package:loving_brain/repo/milestone_repo.dart';
import 'package:loving_brain/repo/sleep_log_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';
import 'journey_state.dart';

class JourneyCubit extends Cubit<JourneyState> {
  JourneyCubit() : super(const JourneyState());

  static const int _twoWeekLogLimit = 40;

  void init() {
    if (isClosed) return;
    emit(const JourneyState());
    _loadJourneyData();
  }

  /// Refreshes Journey data in the background without wiping visible cards
  /// or emitting a loading status when returning from pushed screens.
  Future<void> refresh() async {
    await _loadJourneyData(silent: true);
  }

  void reset() {
    if (isClosed) return;
    emit(const JourneyState());
  }

  void changeProps({
    JourneyMode? mode,
    ChildModel? child,
    WeeklyInsightsResult? weeklyInsights,
    ActiveExperimentModel? activeExperiment,
    PostSessionPlanModel? postSessionPlan,
    int? savedGuidanceCount,
    int? timelineEventCount,
    bool? isSleepJourneyEnrolled,
    int? sleepJourneyWeek,
    int? sleepJourneyTotalWeeks,
    bool? isRestTogetherEnrolled,
    int? restTogetherDay,
    bool? isCarePassActive,
    bool? isPlusActive,
    int? childAgeMonths,
    bool clearChildAgeMonths = false,
    List<MilestoneDefinition>? milestonePrompts,
    Map<String, MilestoneObservationModel>? milestoneObservations,
    ApiResultStatus? fetchStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        mode: mode ?? state.mode,
        child: child ?? state.child,
        weeklyInsights: weeklyInsights ?? state.weeklyInsights,
        activeExperiment: activeExperiment ?? state.activeExperiment,
        postSessionPlan: postSessionPlan ?? state.postSessionPlan,
        savedGuidanceCount: savedGuidanceCount ?? state.savedGuidanceCount,
        timelineEventCount: timelineEventCount ?? state.timelineEventCount,
        isSleepJourneyEnrolled:
            isSleepJourneyEnrolled ?? state.isSleepJourneyEnrolled,
        sleepJourneyWeek: sleepJourneyWeek ?? state.sleepJourneyWeek,
        sleepJourneyTotalWeeks:
            sleepJourneyTotalWeeks ?? state.sleepJourneyTotalWeeks,
        isRestTogetherEnrolled:
            isRestTogetherEnrolled ?? state.isRestTogetherEnrolled,
        restTogetherDay: restTogetherDay ?? state.restTogetherDay,
        isCarePassActive: isCarePassActive ?? state.isCarePassActive,
        isPlusActive: isPlusActive ?? state.isPlusActive,
        childAgeMonths: clearChildAgeMonths
            ? null
            : (childAgeMonths ?? state.childAgeMonths),
        milestonePrompts: milestonePrompts ?? state.milestonePrompts,
        milestoneObservations:
            milestoneObservations ?? state.milestoneObservations,
        fetchStatus: fetchStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  Future<void> _loadJourneyData({bool silent = false}) async {
    if (!silent) {
      changeProps(fetchStatus: const ApiResultStatus.loading());
    }

    final ChildModel? child = preferences.getChildModel();
    final String childId = child?.reference?.id ?? '';

    List<SleepLogModel> sleepLogs = <SleepLogModel>[];
    List<TantrumLogModel> tantrumLogs = <TantrumLogModel>[];
    List<HealthLogModel> healthLogs = <HealthLogModel>[];
    List<QuickNoteModel> quickNotes = <QuickNoteModel>[];
    List<MoodLogModel> moodLogs = <MoodLogModel>[];
    List<TimelineEventModel> timelineEvents = <TimelineEventModel>[];
    ActiveExperimentModel? activeExperiment;
    Exception? loadError;

    int savedCount = 0;
    final String uid = preferences.getUserModel()?.uid ?? '';
    bool isEnrolled = false;
    int currentWeek = 1;
    int totalWeeks = 6;
    PostSessionPlanModel? postSessionPlan;

    if (childId.isNotEmpty || uid.isNotEmpty) {
      final DateTime sleepFrom = DateTime.now().subtract(
        const Duration(days: 28),
      );
      final bool canViewSleep = TodayLogRepo.instance
          .canCurrentCaregiverViewSleep();
      final bool canViewBehaviour = TodayLogRepo.instance
          .canCurrentCaregiverViewBehaviour();
      final bool canViewHealth = TodayLogRepo.instance
          .canCurrentCaregiverViewHealth();
      final bool canViewFamilyNotes = TodayLogRepo.instance
          .canCurrentCaregiverViewFamilyNotes();
      final bool canViewPlans = TodayLogRepo.instance
          .canCurrentCaregiverViewPlans();
      final bool canViewMentor = TodayLogRepo.instance
          .canCurrentCaregiverViewMentorSummaries();

      await Future.wait<void>(<Future<void>>[
        if (childId.isNotEmpty) ...<Future<void>>[
          if (canViewSleep)
            SleepLogRepo.instance
                .getSleepLogsForChild(childId, fromInclusive: sleepFrom)
                .then((ApiResultStatus<List<SleepLogModel>> sleepRes) {
                  if (sleepRes is Data<List<SleepLogModel>>) {
                    sleepLogs = sleepRes.data;
                  } else if (sleepRes is Error<List<SleepLogModel>>) {
                    loadError = sleepRes.error;
                  }
                })
                .catchError((Object e) {
                  loadError = Exception(e.toString());
                }),
          if (canViewBehaviour)
            TodayLogRepo.instance
                .getRecentTantrumLogs(childId, limit: _twoWeekLogLimit)
                .then((ApiResultStatus<List<TantrumLogModel>> tantrumRes) {
                  if (tantrumRes is Data<List<TantrumLogModel>>) {
                    tantrumLogs = tantrumRes.data;
                  }
                })
                .catchError((Object e) {
                  loadError = Exception(e.toString());
                }),
          if (canViewHealth)
            TodayLogRepo.instance
                .getRecentHealthLogs(childId, limit: _twoWeekLogLimit)
                .then((ApiResultStatus<List<HealthLogModel>> healthRes) {
                  if (healthRes is Data<List<HealthLogModel>>) {
                    healthLogs = healthRes.data;
                  }
                })
                .catchError((Object e) {
                  loadError = Exception(e.toString());
                }),
          if (canViewFamilyNotes)
            TodayLogRepo.instance
                .getRecentQuickNotes(childId, limit: _twoWeekLogLimit)
                .then((ApiResultStatus<List<QuickNoteModel>> notesRes) {
                  if (notesRes is Data<List<QuickNoteModel>>) {
                    quickNotes = notesRes.data;
                  }
                })
                .catchError((Object e) {
                  loadError = Exception(e.toString());
                }),
          if (canViewBehaviour)
            TodayLogRepo.instance
                .getRecentMoodLogs(childId, limit: _twoWeekLogLimit)
                .then((ApiResultStatus<List<MoodLogModel>> moodRes) {
                  if (moodRes is Data<List<MoodLogModel>>) {
                    moodLogs = moodRes.data;
                  }
                })
                .catchError((Object e) {
                  loadError = Exception(e.toString());
                }),
          TodayLogRepo.instance
              .getTimelineEvents(childId)
              .then((ApiResultStatus<List<TimelineEventModel>> eventsRes) {
                if (eventsRes is Data<List<TimelineEventModel>>) {
                  timelineEvents = eventsRes.data;
                }
              })
              .catchError((Object e) {
                loadError = Exception(e.toString());
              }),
          if (canViewPlans)
            ExperimentRepo.instance
                .getActiveExperiment(childId: childId)
                .then((ApiResultStatus<ActiveExperimentModel?> expRes) {
                  if (expRes is Data<ActiveExperimentModel?>) {
                    activeExperiment = expRes.data;
                  }
                })
                .catchError((Object e) {
                  loadError = Exception(e.toString());
                }),
          if (canViewPlans)
            MentorshipRepo.instance
                .getEnrolledProgram(childId)
                .then((ApiResultStatus<EnrolledProgramModel?> progRes) {
                  if (progRes is Data<EnrolledProgramModel?> &&
                      progRes.data != null) {
                    final EnrolledProgramModel program = progRes.data!;
                    isEnrolled = true;
                    currentWeek = program.currentWeek;
                    totalWeeks = program.totalWeeks <= 0
                        ? 6
                        : program.totalWeeks;
                  }
                })
                .catchError((_) {}),
          if (canViewMentor)
            MentorshipRepo.instance
                .getPostSessionPlan(childId)
                .then((ApiResultStatus<PostSessionPlanModel?> planRes) {
                  if (planRes is Data<PostSessionPlanModel?>) {
                    postSessionPlan = planRes.data;
                  }
                })
                .catchError((_) {}),
        ],
        if (uid.isNotEmpty)
          Future<void>(() async {
            try {
              final QuerySnapshot<Map<String, dynamic>> snap = await AuthRepo
                  .instance
                  .userCollection
                  .doc(uid)
                  .collection('saved_guidance')
                  .get();
              savedCount = snap.docs.length;
            } catch (_) {}
          }),
      ]);
    }
    if (isClosed) return;

    final ActiveExperimentModel? resolvedExperiment = activeExperiment;
    final Exception? resolvedLoadError = loadError;

    final WeeklyInsightsResult insights = JourneyInsightsEngine.calculate(
      child: child,
      sleepLogs: sleepLogs,
      tantrumLogs: tantrumLogs,
      healthLogs: healthLogs,
      quickNotes: quickNotes,
      moodLogs: moodLogs,
      timelineEvents: timelineEvents,
      activeExperiment: resolvedExperiment,
    );

    JourneyMode calculatedMode = JourneyMode.normal;
    if (resolvedExperiment != null && resolvedExperiment.status == 'active') {
      calculatedMode = JourneyMode.trying;
    } else if (insights.isHarderWeek) {
      calculatedMode = JourneyMode.harder;
    } else if (insights.isLearning) {
      calculatedMode = JourneyMode.learning;
    }

    final MembershipStateData membership = MembershipRepo.instance.loadState();
    final int savedExpertCount = AskExpertRepo.instance
        .loadSavedAnswerIds()
        .length;
    final CarePartnerSnapshot? careSnap = CarePartnerRepo.instance
        .cachedSnapshotFor(childId: childId);
    final bool hasActiveCarePass =
        careSnap != null &&
        careSnap.isLinkedToClinic &&
        careSnap.carePass.hasFullProgramAccess();

    final int? ageMonths = AgeUtils.ageInMonthsFromDob(
      child?.childDob ?? child?.expectedDueDate,
    );
    final String cName = (child?.childName?.trim().isNotEmpty ?? false)
        ? child!.childName!.trim()
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');
    final String pName =
        (preferences.getUserModel()?.parentName?.trim().isNotEmpty ?? false)
        ? preferences.getUserModel()!.parentName!.trim()
        : AppLocale.trStatic(LocaleKeys.roleParent, 'Parent');

    List<MilestoneDefinition> prompts = <MilestoneDefinition>[];
    Map<String, MilestoneObservationModel> obsMap =
        <String, MilestoneObservationModel>{};
    if (PilotFeatureFlags.instance.enableMilestones) {
      try {
        prompts = await MilestoneContent.promptsForAgeMonths(
          childName: cName,
          parentName: pName,
          ageInMonths: ageMonths,
        );
        obsMap = await MilestoneRepo.instance.fetchObservations(
          childId: childId.isNotEmpty ? childId : 'local_child',
        );
      } catch (_) {}
    }

    if (isClosed) return;

    int restDay = 1;
    if (membership.restTogetherEnrolledAt != null) {
      final int diff =
          DateTime.now().difference(membership.restTogetherEnrolledAt!).inDays +
          1;
      restDay = diff.clamp(1, 21);
    }

    changeProps(
      child: child,
      weeklyInsights: insights,
      activeExperiment: resolvedExperiment,
      postSessionPlan: postSessionPlan,
      mode: calculatedMode,
      savedGuidanceCount: savedCount + savedExpertCount,
      isSleepJourneyEnrolled: isEnrolled,
      sleepJourneyWeek: currentWeek,
      sleepJourneyTotalWeeks: totalWeeks,
      isRestTogetherEnrolled: membership.restTogetherEnrolled,
      restTogetherDay: restDay,
      isCarePassActive: hasActiveCarePass,
      isPlusActive: membership.isPlusActive,
      childAgeMonths: ageMonths,
      clearChildAgeMonths: ageMonths == null,
      milestonePrompts: prompts,
      milestoneObservations: obsMap,
      timelineEventCount: timelineEvents.length,
      fetchStatus: silent
          ? const ApiResultStatus.initial()
          : (resolvedLoadError == null
                ? const ApiResultStatus.data(data: null)
                : ApiResultStatus.error(error: resolvedLoadError)),
    );
  }

  Future<void> recordMilestoneObservation({
    required String milestoneKey,
    required MilestoneObservationStatus status,
  }) async {
    final String cid =
        state.child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        'local_child';
    final ApiResultStatus<MilestoneObservationModel> res = await MilestoneRepo
        .instance
        .saveObservation(
          childId: cid,
          observation: MilestoneObservationModel(
            milestoneKey: milestoneKey,
            status: status,
          ),
        );
    if (res is Data<MilestoneObservationModel> && !isClosed) {
      final Map<String, MilestoneObservationModel> next =
          Map<String, MilestoneObservationModel>.from(
            state.milestoneObservations,
          );
      next[milestoneKey] = res.data;
      changeProps(
        milestoneObservations: next,
        fetchStatus: const ApiResultStatus.initial(),
      );
    }
  }

  bool _milestonePreviewLoading = false;

  Future<void> loadMilestonePreviewIfNeeded() async {
    if (!PilotFeatureFlags.instance.enableMilestones ||
        state.milestonePrompts.isNotEmpty ||
        _milestonePreviewLoading ||
        isClosed) {
      return;
    }
    _milestonePreviewLoading = true;
    try {
      final ChildModel? child = state.child ?? preferences.getChildModel();
      final String childId =
          child?.reference?.id ??
          TodayLogRepo.instance.resolveActiveChildId() ??
          '';
      final int? ageMonths = AgeUtils.ageInMonthsFromDob(
        child?.childDob ?? child?.expectedDueDate,
      );
      final String cName = (child?.childName?.trim().isNotEmpty ?? false)
          ? child!.childName!.trim()
          : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');
      final String pName =
          (preferences.getUserModel()?.parentName?.trim().isNotEmpty ?? false)
          ? preferences.getUserModel()!.parentName!.trim()
          : AppLocale.trStatic(LocaleKeys.roleParent, 'Parent');
      final List<MilestoneDefinition> prompts =
          await MilestoneContent.promptsForAgeMonths(
            childName: cName,
            parentName: pName,
            ageInMonths: ageMonths,
          );
      final Map<String, MilestoneObservationModel> obsMap = await MilestoneRepo
          .instance
          .fetchObservations(
            childId: childId.isNotEmpty ? childId : 'local_child',
          );
      if (!isClosed) {
        changeProps(milestonePrompts: prompts, milestoneObservations: obsMap);
      }
    } catch (_) {
      // Degrade cleanly if milestone fetch fails offline.
    } finally {
      _milestonePreviewLoading = false;
    }
  }

  void cycleMode() {
    final int nextIndex = (state.mode.index + 1) % JourneyMode.values.length;
    final JourneyMode nextMode = JourneyMode.values[nextIndex];
    changeProps(mode: nextMode);
  }
}
