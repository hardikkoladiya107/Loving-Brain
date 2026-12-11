import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/journey_insights_engine.dart';
import 'package:loving_brain/model/active_experiment_model.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/model/mood_log_model.dart';
import 'package:loving_brain/model/quick_note_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/model/timeline_event_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/repo/experiment_repo.dart';
import 'package:loving_brain/repo/mentorship_repo.dart';
import 'package:loving_brain/repo/sleep_log_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';
import 'journey_state.dart';

class JourneyCubit extends Cubit<JourneyState> {
  JourneyCubit() : super(const JourneyState());

  static const int _twoWeekLogLimit = 40;

  void init() {
    emit(const JourneyState());
    _loadJourneyData();
  }

  /// Refreshes Journey data in the background without wiping visible cards
  /// or emitting a loading status when returning from pushed screens.
  Future<void> refresh() async {
    await _loadJourneyData(silent: true);
  }

  void reset() {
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
    ApiResultStatus? fetchStatus,
  }) {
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
      await Future.wait<void>(<Future<void>>[
        if (childId.isNotEmpty) ...<Future<void>>[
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
          MentorshipRepo.instance
              .getEnrolledProgram(childId)
              .then((ApiResultStatus<EnrolledProgramModel?> progRes) {
                if (progRes is Data<EnrolledProgramModel?> &&
                    progRes.data != null) {
                  final EnrolledProgramModel program = progRes.data!;
                  isEnrolled = true;
                  currentWeek = program.currentWeek;
                  totalWeeks = program.totalWeeks <= 0 ? 6 : program.totalWeeks;
                }
              })
              .catchError((_) {}),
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
          AuthRepo.instance.userCollection
              .doc(uid)
              .collection('saved_guidance')
              .get()
              .then((QuerySnapshot<Map<String, dynamic>> snap) {
                savedCount = snap.docs.length;
              })
              .catchError((_) {}),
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

    changeProps(
      child: child,
      weeklyInsights: insights,
      activeExperiment: resolvedExperiment,
      postSessionPlan: postSessionPlan,
      mode: calculatedMode,
      savedGuidanceCount: savedCount,
      isSleepJourneyEnrolled: isEnrolled,
      sleepJourneyWeek: currentWeek,
      sleepJourneyTotalWeeks: totalWeeks,
      timelineEventCount: timelineEvents.length,
      fetchStatus: silent
          ? const ApiResultStatus.initial()
          : (resolvedLoadError == null
                ? const ApiResultStatus.data(data: null)
                : ApiResultStatus.error(error: resolvedLoadError)),
    );
  }

  void cycleMode() {
    final int nextIndex = (state.mode.index + 1) % JourneyMode.values.length;
    final JourneyMode nextMode = JourneyMode.values[nextIndex];
    changeProps(mode: nextMode);
  }
}
