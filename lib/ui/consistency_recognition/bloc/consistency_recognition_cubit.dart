import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/journey_insights_engine.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/mood_log_model.dart';
import 'package:loving_brain/model/quick_note_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/model/timeline_event_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/sleep_log_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';
import 'consistency_recognition_state.dart';

class ConsistencyRecognitionCubit extends Cubit<ConsistencyRecognitionState> {
  ConsistencyRecognitionCubit() : super(const ConsistencyRecognitionState());

  static const int _twoWeekLogLimit = 40;

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const ConsistencyRecognitionState());
  }

  void init({int? initialDays}) {
    if (isClosed) {
      return;
    }
    emit(const ConsistencyRecognitionState());
    _loadConsistency(preferredDays: initialDays);
  }

  void changeProps({
    int? daysCheckedIn,
    String? consistencyTitle,
    String? consistencySubtitle,
    String? consistencyDetail,
    ChildModel? child,
    ApiResultStatus? fetchStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        daysCheckedIn: daysCheckedIn ?? state.daysCheckedIn,
        consistencyTitle: consistencyTitle ?? state.consistencyTitle,
        consistencySubtitle: consistencySubtitle ?? state.consistencySubtitle,
        consistencyDetail: consistencyDetail ?? state.consistencyDetail,
        child: child ?? state.child,
        fetchStatus: fetchStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  Future<void> _loadConsistency({int? preferredDays}) async {
    changeProps(fetchStatus: const ApiResultStatus.loading());

    final ChildModel? child = preferences.getChildModel();
    final String childId = child?.reference?.id ?? '';

    List<SleepLogModel> sleepLogs = <SleepLogModel>[];
    List<TantrumLogModel> tantrumLogs = <TantrumLogModel>[];
    List<HealthLogModel> healthLogs = <HealthLogModel>[];
    List<QuickNoteModel> quickNotes = <QuickNoteModel>[];
    List<MoodLogModel> moodLogs = <MoodLogModel>[];
    List<TimelineEventModel> timelineEvents = <TimelineEventModel>[];

    if (childId.isNotEmpty) {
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

      await Future.wait<void>(<Future<void>>[
        if (canViewSleep)
          SleepLogRepo.instance
              .getSleepLogsForChild(childId, fromInclusive: sleepFrom)
              .then((ApiResultStatus<List<SleepLogModel>> sleepRes) {
                if (sleepRes is Data<List<SleepLogModel>>) {
                  sleepLogs = sleepRes.data;
                }
              })
              .catchError((_) {}),
        if (canViewBehaviour)
          TodayLogRepo.instance
              .getRecentTantrumLogs(childId, limit: _twoWeekLogLimit)
              .then((ApiResultStatus<List<TantrumLogModel>> tantrumRes) {
                if (tantrumRes is Data<List<TantrumLogModel>>) {
                  tantrumLogs = tantrumRes.data;
                }
              })
              .catchError((_) {}),
        if (canViewHealth)
          TodayLogRepo.instance
              .getRecentHealthLogs(childId, limit: _twoWeekLogLimit)
              .then((ApiResultStatus<List<HealthLogModel>> healthRes) {
                if (healthRes is Data<List<HealthLogModel>>) {
                  healthLogs = healthRes.data;
                }
              })
              .catchError((_) {}),
        if (canViewFamilyNotes)
          TodayLogRepo.instance
              .getRecentQuickNotes(childId, limit: _twoWeekLogLimit)
              .then((ApiResultStatus<List<QuickNoteModel>> notesRes) {
                if (notesRes is Data<List<QuickNoteModel>>) {
                  quickNotes = notesRes.data;
                }
              })
              .catchError((_) {}),
        if (canViewBehaviour)
          TodayLogRepo.instance
              .getRecentMoodLogs(childId, limit: _twoWeekLogLimit)
              .then((ApiResultStatus<List<MoodLogModel>> moodRes) {
                if (moodRes is Data<List<MoodLogModel>>) {
                  moodLogs = moodRes.data;
                }
              })
              .catchError((_) {}),
        TodayLogRepo.instance
            .getTimelineEvents(childId)
            .then((ApiResultStatus<List<TimelineEventModel>> eventsRes) {
              if (eventsRes is Data<List<TimelineEventModel>>) {
                timelineEvents = eventsRes.data;
              }
            })
            .catchError((_) {}),
      ]);
    }

    final WeeklyInsightsResult insights = JourneyInsightsEngine.calculate(
      child: child,
      sleepLogs: sleepLogs,
      tantrumLogs: tantrumLogs,
      healthLogs: healthLogs,
      quickNotes: quickNotes,
      moodLogs: moodLogs,
      timelineEvents: timelineEvents,
    );

    final int days = preferredDays != null && preferredDays > 0
        ? preferredDays
        : insights.daysCheckedIn;

    changeProps(
      daysCheckedIn: days,
      consistencyTitle: insights.consistencyTitle,
      consistencySubtitle: insights.consistencySubtitle,
      consistencyDetail: insights.consistencyDetail,
      child: child,
      fetchStatus: const ApiResultStatus.data(data: null),
    );
  }
}
