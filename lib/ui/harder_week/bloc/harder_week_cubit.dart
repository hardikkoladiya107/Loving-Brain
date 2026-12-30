import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/journey_insights_engine.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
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
import 'harder_week_state.dart';

class HarderWeekCubit extends Cubit<HarderWeekState> {
  HarderWeekCubit() : super(const HarderWeekState());

  static const int _twoWeekLogLimit = 40;

  void init() {
    if (isClosed) {
      return;
    }
    emit(const HarderWeekState());
    _loadHarderWeekData();
  }

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const HarderWeekState());
  }

  void changeProps({
    ChildModel? child,
    WeeklyInsightsResult? insights,
    ApiResultStatus? fetchStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        child: child ?? state.child,
        insights: insights ?? state.insights,
        fetchStatus: fetchStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  Future<void> _loadHarderWeekData() async {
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

    changeProps(
      child: child,
      insights: insights,
      fetchStatus: const ApiResultStatus.data(data: null),
    );
  }

  String buildBrainyDisruptionPrompt() {
    final String name =
        state.child?.childName ??
        AppLocale.trStatic(LocaleKeys.ourFamilyLabel, 'our family');
    final String reason =
        state.insights?.harderExplanation ??
        AppLocale.trStatic(
          LocaleKeys.travelIllnessDisruptedDefault,
          'Travel or illness disrupted our usual routine',
        );
    return AppLocale.trStatic(
      LocaleKeys.harderWeekBrainyPrompt,
      'This week was harder for $name. $reason. How can we gently get back to our rhythm without putting extra pressure on anyone?',
      namedArgs: <String, String>{'childName': name, 'reason': reason},
    );
  }
}
