import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/pre_opd_formatter.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

import 'pre_opd_brief_state.dart';

class PreOpdBriefCubit extends Cubit<PreOpdBriefState> {
  PreOpdBriefCubit() : super(const PreOpdBriefState());

  Future<void> init() async {
    final ChildModel? child = preferences.getChildModel();
    final String childId =
        child?.reference?.id ??
        TodayLogRepo.instance.resolveActiveChildId() ??
        '';
    final String childName =
        child?.childName?.trim() ??
        AppLocale.trStatic(LocaleKeys.yourChild, 'your child');

    changeProps(
      childId: childId,
      childName: childName,
      loadStatus: const ApiResultStatus.loading(),
    );

    await CarePartnerAnalytics.instance.logEvent(
      CarePartnerAnalytics.preOpdStarted,
      parameters: <String, Object>{'child_id': childId},
    );

    final ApiResultStatus<CarePartnerSnapshot> res = await CarePartnerRepo
        .instance
        .loadSnapshot(childId: childId, syncCareSchedule: false);
    final CarePartnerSnapshot? snap = res is Data<CarePartnerSnapshot>
        ? res.data
        : CarePartnerRepo.instance.cachedSnapshot;

    final PreOpdBriefModel? latest =
        (snap != null && snap.preOpdBriefs.isNotEmpty)
        ? snap.preOpdBriefs.first
        : null;

    List<SleepLogModel> sleepLogs = <SleepLogModel>[];
    List<FeedingLogModel> feedingLogs = <FeedingLogModel>[];
    List<HealthLogModel> healthLogs = <HealthLogModel>[];
    List<TantrumLogModel> behaviourLogs = <TantrumLogModel>[];

    if (childId.isNotEmpty) {
      final List<dynamic> results =
          await Future.wait<dynamic>(<Future<dynamic>>[
            TodayLogRepo.instance.canCurrentCaregiverViewSleep()
                ? TodayLogRepo.instance.getRecentSleepLogs(childId, limit: 30)
                : Future<ApiResultStatus<List<SleepLogModel>>>.value(
                    const ApiResultStatus.data(data: <SleepLogModel>[]),
                  ),
            TodayLogRepo.instance.canCurrentCaregiverViewFeeding()
                ? TodayLogRepo.instance.getRecentFeedingLogs(childId, limit: 40)
                : Future<ApiResultStatus<List<FeedingLogModel>>>.value(
                    const ApiResultStatus.data(data: <FeedingLogModel>[]),
                  ),
            TodayLogRepo.instance.canCurrentCaregiverViewHealth()
                ? TodayLogRepo.instance.getRecentHealthLogs(childId, limit: 30)
                : Future<ApiResultStatus<List<HealthLogModel>>>.value(
                    const ApiResultStatus.data(data: <HealthLogModel>[]),
                  ),
            TodayLogRepo.instance.canCurrentCaregiverViewBehaviour()
                ? TodayLogRepo.instance.getRecentTantrumLogs(childId, limit: 30)
                : Future<ApiResultStatus<List<TantrumLogModel>>>.value(
                    const ApiResultStatus.data(data: <TantrumLogModel>[]),
                  ),
          ]);
      if (results[0] is Data<List<SleepLogModel>>) {
        sleepLogs = (results[0] as Data<List<SleepLogModel>>).data;
      }
      if (results[1] is Data<List<FeedingLogModel>>) {
        feedingLogs = (results[1] as Data<List<FeedingLogModel>>).data;
      }
      if (results[2] is Data<List<HealthLogModel>>) {
        healthLogs = (results[2] as Data<List<HealthLogModel>>).data;
      }
      if (results[3] is Data<List<TantrumLogModel>>) {
        behaviourLogs = (results[3] as Data<List<TantrumLogModel>>).data;
      }
    }

    final PreOpdSevenDayHighlights highlights =
        PreOpdFormatter.summarizeLast7Days(
          sleepLogs: sleepLogs,
          feedingLogs: feedingLogs,
          healthLogs: healthLogs,
          behaviourLogs: behaviourLogs,
        );

    final DateTime weekCutoff = DateTime.now().subtract(
      const Duration(days: 7),
    );
    final bool hasRecentSleepLogs = sleepLogs.any(
      (SleepLogModel s) => s.bedTime.isAfter(weekCutoff),
    );
    final bool hasRecentFeedingLogs = feedingLogs.any(
      (FeedingLogModel f) => f.timestamp.isAfter(weekCutoff),
    );

    final bool canViewSleep = TodayLogRepo.instance
        .canCurrentCaregiverViewSleep();
    final bool canViewFeeding = TodayLogRepo.instance
        .canCurrentCaregiverViewFeeding();
    final bool canViewHealth = TodayLogRepo.instance
        .canCurrentCaregiverViewHealth();
    final bool canViewBehaviour = TodayLogRepo.instance
        .canCurrentCaregiverViewBehaviour();

    final String resolvedSleep = !canViewSleep
        ? ''
        : (hasRecentSleepLogs
              ? highlights.sleepLine
              : ((latest?.sleepObservation.trim().isNotEmpty ?? false)
                    ? latest!.sleepObservation.trim()
                    : highlights.sleepLine));
    final String resolvedFeeding = !canViewFeeding
        ? ''
        : (hasRecentFeedingLogs
              ? highlights.feedingLine
              : ((latest?.feedingRoutineObservation.trim().isNotEmpty ?? false)
                    ? latest!.feedingRoutineObservation.trim()
                    : highlights.feedingLine));
    final String resolvedHealth = !canViewHealth ? '' : highlights.healthLine;
    final String resolvedBehaviour = !canViewBehaviour
        ? ''
        : highlights.behaviourLine;

    changeProps(
      childId: childId,
      childName: childName,
      sleepObservation: resolvedSleep,
      feedingObservation: resolvedFeeding,
      healthObservation: resolvedHealth,
      behaviourObservation: resolvedBehaviour,
      topQuestion: latest?.topQuestion ?? '',
      savedBrief: latest,
      snapshot: snap,
      loadStatus: res is Error<CarePartnerSnapshot> && snap == null
          ? res
          : const ApiResultStatus.data(data: true),
    );
  }

  void reset() {
    if (isClosed) return;
    emit(const PreOpdBriefState());
  }

  void changeProps({
    String? childId,
    String? childName,
    String? sleepObservation,
    String? feedingObservation,
    String? healthObservation,
    String? behaviourObservation,
    String? topQuestion,
    String? formError,
    PreOpdBriefModel? savedBrief,
    CarePartnerSnapshot? snapshot,
    ApiResultStatus? loadStatus,
    ApiResultStatus? saveStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        childId: childId ?? state.childId,
        childName: childName ?? state.childName,
        sleepObservation: sleepObservation ?? state.sleepObservation,
        feedingObservation: feedingObservation ?? state.feedingObservation,
        healthObservation: healthObservation ?? state.healthObservation,
        behaviourObservation:
            behaviourObservation ?? state.behaviourObservation,
        topQuestion: topQuestion ?? state.topQuestion,
        formError: formError ?? state.formError,
        savedBrief: savedBrief ?? state.savedBrief,
        snapshot: snapshot ?? state.snapshot,
        loadStatus: loadStatus ?? const ApiResultStatus.initial(),
        saveStatus: saveStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  bool get canViewSleep => TodayLogRepo.instance.canCurrentCaregiverViewSleep();
  bool get canViewFeeding =>
      TodayLogRepo.instance.canCurrentCaregiverViewFeeding();
  bool get canViewHealth =>
      TodayLogRepo.instance.canCurrentCaregiverViewHealth();
  bool get canViewBehaviour =>
      TodayLogRepo.instance.canCurrentCaregiverViewBehaviour();

  void updateSleep(String value) {
    if (!canViewSleep) return;
    changeProps(sleepObservation: value, formError: '');
  }

  void updateFeeding(String value) {
    if (!canViewFeeding) return;
    changeProps(feedingObservation: value, formError: '');
  }

  void updateHealth(String value) {
    if (!canViewHealth) return;
    changeProps(healthObservation: value, formError: '');
  }

  void updateBehaviour(String value) {
    if (!canViewBehaviour) return;
    changeProps(behaviourObservation: value, formError: '');
  }

  void updateTopQuestion(String value) =>
      changeProps(topQuestion: value, formError: '');

  String buildShareableSummaryText() {
    final String safeName = state.childName.trim().isNotEmpty
        ? state.childName.trim()
        : AppLocale.trStatic(LocaleKeys.preOpdChildFallback, 'Child');
    final List<String> lines = <String>[
      AppLocale.trStatic(
        LocaleKeys.visitSummaryForChildLast7Days,
        'Visit summary for $safeName (Last 7 days · Parent notes)',
        namedArgs: <String, String>{'childName': safeName},
      ),
      if (canViewSleep && state.sleepObservation.trim().isNotEmpty)
        AppLocale.trStatic(
          LocaleKeys.preOpdBriefBulletSleep,
          '• Sleep: ${state.sleepObservation.trim()}',
          namedArgs: <String, String>{'text': state.sleepObservation.trim()},
        ),
      if (canViewFeeding && state.feedingObservation.trim().isNotEmpty)
        AppLocale.trStatic(
          LocaleKeys.preOpdBriefBulletFeeding,
          '• Feeding: ${state.feedingObservation.trim()}',
          namedArgs: <String, String>{'text': state.feedingObservation.trim()},
        ),
      if (canViewHealth && state.healthObservation.trim().isNotEmpty)
        AppLocale.trStatic(
          LocaleKeys.preOpdBulletHealth,
          '• Health: ${state.healthObservation.trim()}',
          namedArgs: <String, String>{'text': state.healthObservation.trim()},
        ),
      if (state.topQuestion.trim().isNotEmpty)
        AppLocale.trStatic(
          LocaleKeys.preOpdBulletQuestionForDoctor,
          '• Question for doctor: ${state.topQuestion.trim()}',
          namedArgs: <String, String>{'text': state.topQuestion.trim()},
        ),
      AppLocale.trStatic(
        LocaleKeys.sharedIntentionallyNonDiagnosticFooter,
        'Shared intentionally by parent. Non-diagnostic summary.',
      ),
    ];
    return lines.join('\n');
  }

  Future<PreOpdBriefModel?> generateAndSaveBrief() async {
    if (state.sleepObservation.trim().isEmpty &&
        state.feedingObservation.trim().isEmpty &&
        state.healthObservation.trim().isEmpty &&
        state.topQuestion.trim().isEmpty) {
      changeProps(
        formError: AppLocale.trStatic(
          LocaleKeys.addOneObservationOrQuestionFirstError,
          'Add at least one short observation or question first.',
        ),
      );
      return null;
    }

    changeProps(formError: '', saveStatus: const ApiResultStatus.loading());

    final PreOpdSummaryOutput formatted = PreOpdFormatter.build(
      childName: state.childName,
      sleepObservation: state.sleepObservation,
      feedingRoutineObservation: state.feedingObservation,
      topQuestion: state.topQuestion,
    );

    String uid = preferences.getUserModel()?.uid ?? '';
    if (uid.isEmpty && Firebase.apps.isNotEmpty) {
      uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    }
    final PreOpdBriefModel draft = PreOpdBriefModel(
      briefId: state.savedBrief?.briefId ?? '',
      familyId: uid,
      childId: state.childId,
      clinicPartnerId: state.snapshot?.clinicPartner?.clinicPartnerId,
      sleepObservation: state.sleepObservation.trim(),
      feedingRoutineObservation: state.feedingObservation.trim(),
      topQuestion: state.topQuestion.trim(),
      bullets: <String>[
        ...formatted.bullets,
        if (state.healthObservation.trim().isNotEmpty)
          AppLocale.trStatic(
            LocaleKeys.healthColonText,
            'Health: ${state.healthObservation.trim()}',
            namedArgs: <String, String>{'text': state.healthObservation.trim()},
          ),
      ],
      summaryText: buildShareableSummaryText(),
      createdAt: DateTime.now(),
    );

    final ApiResultStatus<PreOpdBriefModel> res = await CarePartnerRepo.instance
        .savePreOpdBrief(draft);
    if (res is Data<PreOpdBriefModel>) {
      changeProps(
        savedBrief: res.data,
        snapshot: CarePartnerRepo.instance.cachedSnapshot,
        saveStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.visitSummarySavedToast,
            'Visit summary saved.',
          ),
        ),
      );
      return res.data;
    } else if (res is Error<PreOpdBriefModel>) {
      changeProps(saveStatus: res);
    }
    return null;
  }

  Future<void> openClinicBooking() async {
    final ClinicPartnerModel? clinic = state.snapshot?.clinicPartner;
    if (clinic == null) {
      return;
    }
    final bool launched = await CarePartnerRepo.instance.launchClinicBooking(
      clinic,
    );
    if (!launched) {
      changeProps(
        saveStatus: ApiResultStatus.error(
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
}
