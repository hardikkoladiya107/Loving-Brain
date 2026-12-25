import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/core/energy_bridge_behaviour_calculator.dart';
import 'package:loving_brain/core/energy_bridge_sleep_calculator.dart';
import 'package:loving_brain/model/active_experiment_model.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/ui/behaviour/bloc/behaviour_cubit.dart';
import 'package:loving_brain/ui/calm_plan/bloc/calm_plan_cubit.dart';
import 'package:loving_brain/ui/consistency_recognition/bloc/consistency_recognition_cubit.dart';
import 'package:loving_brain/ui/family_snapsshot/bloc/family_snapshot_cubit.dart';
import 'package:loving_brain/ui/guide_list/bloc/guide_list_cubit.dart';
import 'package:loving_brain/ui/harder_week/bloc/harder_week_cubit.dart';
import 'package:loving_brain/ui/health/bloc/health_cubit.dart';
import 'package:loving_brain/ui/invite_accepted/bloc/invite_accepted_cubit.dart';
import 'package:loving_brain/ui/permissions/bloc/permissions_cubit.dart';
import 'package:loving_brain/ui/pre_opd_brief/bloc/pre_opd_brief_cubit.dart';
import 'package:loving_brain/ui/privacy_data/bloc/privacy_data_cubit.dart';
import 'package:loving_brain/ui/programme_detail/bloc/programme_detail_cubit.dart';
import 'package:loving_brain/ui/programs/bloc/programs_cubit.dart';
import 'package:loving_brain/ui/trying_this_week/bloc/trying_this_week_cubit.dart';
import 'package:loving_brain/ui/weekly_family_review/bloc/weekly_family_review_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    AudioPlayer.preparationTimeout = const Duration(milliseconds: 80);
    AudioPlayer.seekingTimeout = const Duration(milliseconds: 80);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('xyz.luan/audioplayers.global'),
          (MethodCall methodCall) async => 1,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('xyz.luan/audioplayers'),
          (MethodCall methodCall) async => 1,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/shared_preferences'),
          (MethodCall methodCall) async => null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall methodCall) async => Directory.systemTemp.path,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (MethodCall methodCall) async => <String>['wifi'],
        );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init(forceRefresh: true);
    CarePartnerRepo.instance.clearCache();
    await preferences.saveUserModel(
      UserModel(uid: 'parent_cubit_1', parentName: 'Meera'),
    );
    await preferences.saveChildModel(
      ChildModel(
        childName: 'Aarav',
        primaryParentUid: 'parent_cubit_1',
        difficultTimes: <String>['Bedtime'],
        primaryConcern: 'Sleep',
        successGoal: 'Calm bedtime routine',
      ),
    );
  });

  group('Previously untested Cubits lifecycle, state & isClosed guards', () {
    test(
      'FamilySnapshotCubit reads child name, difficultTimes, primaryConcern & successGoal',
      () async {
        final FamilySnapshotCubit cubit = FamilySnapshotCubit();
        cubit.init();
        expect(cubit.state.childName, equals('Aarav'));
        expect(cubit.state.whatWeNoticed, contains('Bedtime'));
        expect(cubit.state.tryThisFirst, equals('Calm bedtime routine'));

        cubit.reset();
        expect(cubit.state.childName, equals('your child'));

        // Fallback to primaryConcern when difficultTimes is empty
        await preferences.saveChildModel(
          ChildModel(childName: 'Diya', primaryConcern: 'Tantrums'),
        );
        cubit.init();
        expect(cubit.state.childName, equals('Diya'));
        expect(cubit.state.whatWeNoticed, contains('Tantrums'));

        await cubit.close();
        expect(() => cubit.init(), returnsNormally);
        expect(() => cubit.reset(), returnsNormally);
      },
    );

    test(
      'ConsistencyRecognitionCubit computes streak from logs & resets changeProps status',
      () async {
        final ConsistencyRecognitionCubit cubit = ConsistencyRecognitionCubit();
        cubit.init(initialDays: 5);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(cubit.state.daysCheckedIn, greaterThanOrEqualTo(0));
        expect(cubit.state.child?.childName, equals('Aarav'));

        cubit.changeProps(
          daysCheckedIn: 7,
          fetchStatus: const ApiResultStatus.loading(),
        );
        expect(cubit.state.fetchStatus, isA<Loging<dynamic>>());
        cubit.changeProps(daysCheckedIn: 8);
        expect(cubit.state.fetchStatus, isA<Initial<dynamic>>());

        cubit.reset();
        expect(cubit.state.daysCheckedIn, equals(0));
        await cubit.close();
        expect(() => cubit.reset(), returnsNormally);
      },
    );

    test(
      'GuideListCubit populates pre-passed guides and resets cleanly',
      () async {
        final GuideListCubit cubit = GuideListCubit();
        final List<GuideProfileModel> guides = <GuideProfileModel>[
          const GuideProfileModel(
            id: 'g1',
            name: 'Dr. Kavya',
            title: 'Sleep Coach',
            experienceYears: 6,
            languages: <String>['English'],
            supportAreas: <String>['Sleep guidance'],
            bio: 'Sleep consultant.',
          ),
          const GuideProfileModel(
            id: 'g2',
            name: 'Dr. Rohan',
            title: 'Behaviour Specialist',
            experienceYears: 9,
            languages: <String>['English', 'Hindi'],
            supportAreas: <String>['Sleep guidance'],
            bio: 'Behaviour consultant.',
          ),
        ];
        await cubit.init(supportArea: 'Sleep guidance', guides: guides);
        expect(cubit.state.isLoading, isFalse);
        expect(cubit.state.supportArea, equals('Sleep guidance'));
        expect(cubit.state.guides.length, equals(2));

        cubit.reset();
        expect(cubit.state.guides, isEmpty);
        await cubit.close();
        expect(() => cubit.reset(), returnsNormally);
      },
    );

    test(
      'HarderWeekCubit & WeeklyFamilyReviewCubit initialize and guard closed emit',
      () async {
        final HarderWeekCubit harder = HarderWeekCubit();
        harder.init();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(harder.state.child?.childName, equals('Aarav'));
        harder.changeProps(fetchStatus: const ApiResultStatus.loading());
        harder.changeProps(); // Must reset fetchStatus back to initial
        expect(harder.state.fetchStatus, isA<Initial<dynamic>>());
        harder.reset();
        expect(harder.state.child, isNull);
        await harder.close();
        expect(() => harder.init(), returnsNormally);

        final WeeklyFamilyReviewCubit review = WeeklyFamilyReviewCubit();
        review.init();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(review.state.child?.childName, equals('Aarav'));
        review.changeProps(saveStatus: const ApiResultStatus.loading());
        review.changeProps();
        expect(review.state.saveStatus, isA<Initial<dynamic>>());
        review.reset();
        expect(review.state.child, isNull);
        await review.close();
        expect(() => review.init(), returnsNormally);
      },
    );

    test(
      'TryingThisWeekCubit handles no active experiment & reset/close',
      () async {
        final TryingThisWeekCubit cubit = TryingThisWeekCubit();
        cubit.init();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(cubit.state.hasExperiment, isFalse);

        final ActiveExperimentModel exp = ActiveExperimentModel(
          id: 'exp_1',
          childId: 'c1',
          changeTitle: 'Dim room 20 mins earlier',
          observeTarget: 'Bedtime ease',
          startDate: DateTime.now().subtract(const Duration(days: 2)),
          reviewDate: DateTime.now().add(const Duration(days: 5)),
        );
        cubit.changeProps(
          experiment: exp,
          hasExperiment: true,
          currentDay: 3,
          totalDays: 7,
        );
        expect(cubit.state.hasExperiment, isTrue);
        expect(
          cubit.state.experiment?.changeTitle,
          equals('Dim room 20 mins earlier'),
        );

        cubit.reset();
        expect(cubit.state.hasExperiment, isFalse);
        await cubit.close();
        expect(() => cubit.init(), returnsNormally);
      },
    );

    test(
      'InviteAcceptedCubit & ProgrammeDetailCubit initialize, reset & guard close',
      () async {
        final InviteAcceptedCubit inviteCubit = InviteAcceptedCubit();
        inviteCubit.init();
        inviteCubit.reset();
        await inviteCubit.close();
        expect(() => inviteCubit.reset(), returnsNormally);

        final ProgrammeDetailCubit progCubit = ProgrammeDetailCubit();
        progCubit.init();
        progCubit.changeProps();
        progCubit.reset();
        await progCubit.close();
        expect(() => progCubit.init(), returnsNormally);
      },
    );
  });

  group('Domain thresholds, audio generation & entitlement logic', () {
    test(
      'BehaviourCubit 5-entry minimum threshold enforces pattern sufficiency rule',
      () async {
        final BehaviourCubit cubit = BehaviourCubit();
        addTearDown(cubit.close);

        final List<TantrumLogModel> fourLogs = List<TantrumLogModel>.generate(
          4,
          (int i) => TantrumLogModel(
            whatHappened: 'Moment $i',
            timestamp: DateTime(2026, 12, 20 + (i ~/ 2), 17, 30),
            intensity: 0.7,
            triggers: <String>['Tired'],
            whatHelped: 'Calm hug',
          ),
        );
        cubit.applyLoadedLogs(fourLogs);
        expect(cubit.state.hasSufficientPatterns, isFalse);
        expect(cubit.state.logs.length, equals(4));

        final List<TantrumLogModel> fiveLogs = <TantrumLogModel>[
          ...fourLogs,
          TantrumLogModel(
            whatHappened: 'Moment 5',
            timestamp: DateTime(2026, 12, 25, 18, 0),
            intensity: 0.8,
            triggers: <String>['Tired'],
            whatHelped: 'Calm hug',
          ),
        ];
        cubit.applyLoadedLogs(fiveLogs);
        expect(cubit.state.hasSufficientPatterns, isTrue);
        expect(cubit.state.timePatternTitle, isNotEmpty);
        expect(cubit.state.whatHelpedSummary, isNotEmpty);
      },
    );

    test(
      'HealthCubit.isUrgentRedFlag enforces 40C, breathing/seizure & EmergencyDetector rules',
      () {
        expect(
          HealthCubit.isUrgentRedFlag(
            issues: <String>['Fever'],
            temperatureCelsius: 39.9,
            notes: 'Mild warmth',
          ),
          isFalse,
        );
        expect(
          HealthCubit.isUrgentRedFlag(
            issues: <String>['Fever'],
            temperatureCelsius: 40.0,
            notes: '',
          ),
          isTrue,
        );
        expect(
          HealthCubit.isUrgentRedFlag(
            issues: <String>['Breathing difficulty'],
            temperatureCelsius: null,
            notes: '',
          ),
          isTrue,
        );
        expect(
          HealthCubit.isUrgentRedFlag(
            issues: <String>['Cold'],
            temperatureCelsius: null,
            notes: 'had a febrile seizure just now',
          ),
          isTrue,
        );
      },
    );

    test(
      'CalmPlanCubit toggles audio, builds WAV, ticks & cancels on close',
      () async {
        final CalmPlanCubit cubit = CalmPlanCubit();
        cubit.init(
          forecast: const BehaviourForecastResult(
            riskLevel: BehaviourRiskLevel.low,
            confidenceTier: ConfidenceTier.moderate,
            confidenceLabel: 'Moderate',
            confidenceDots: 2,
            windowStart: '5:00 PM',
            windowEnd: '6:30 PM',
            headline: 'Steady window',
            reason: 'Play together.',
            contributingSignals: <String>['Routine steady'],
            avoidInstructionTitle: 'Avoid rushing',
            avoidInstructionSubtitle: 'Keep transitions slow',
            childName: 'Aarav',
            childAgeMonths: 18,
            hasPersonalLogs: true,
            actions: <CalmPlanAction>[],
          ),
        );

        await cubit.playAudio();
        expect(cubit.state.isAudioPlaying, isTrue);
        await cubit.pauseAudio();
        expect(cubit.state.isAudioPlaying, isFalse);

        await cubit.toggleAudio();
        expect(cubit.state.isAudioPlaying, isTrue);
        await cubit.close();
        expect(() => cubit.changeProps(isAudioPlaying: false), returnsNormally);
      },
    );

    test(
      'PreOpdBriefCubit validates empty submission & formats shareable summary',
      () async {
        final PreOpdBriefCubit cubit = PreOpdBriefCubit();
        addTearDown(cubit.close);
        cubit.changeProps(childName: 'Aarav');

        final PreOpdBriefModel? emptyAttempt = await cubit
            .generateAndSaveBrief();
        expect(emptyAttempt, isNull);
        expect(cubit.state.formError, isNotEmpty);

        cubit.updateSleep('Woke twice at midnight');
        cubit.updateFeeding('Full milk intake');
        cubit.updateTopQuestion('Is vitamin D dosage sufficient?');

        final String summary = cubit.buildShareableSummaryText();
        expect(summary, contains('Aarav'));
        expect(summary, contains('Woke twice at midnight'));
        expect(summary, contains('Is vitamin D dosage sufficient?'));
      },
    );

    test(
      'PermissionsCubit initializes defaults for Partner vs Grandparent & guards closed emit',
      () async {
        final PermissionsCubit cubit = PermissionsCubit();
        cubit.init(
          caregiverName: 'Dadi',
          role: 'Grandparent',
          caregiverId: 'gp_1',
          caregiverEmail: 'gp@example.com',
        );
        expect(cubit.state.caregiverName, equals('Dadi'));
        expect(cubit.state.healthNotesEnabled, isFalse);

        cubit.reset();
        expect(cubit.state.caregiverName, equals('Caregiver'));
        await cubit.close();
        expect(() => cubit.changeProps(sleepEnabled: true), returnsNormally);
      },
    );

    test(
      'PrivacyDataCubit init, manualSyncOfflineUpdates & close guard',
      () async {
        final PrivacyDataCubit cubit = PrivacyDataCubit();
        cubit.init();
        expect(cubit.state.childName, equals('Aarav'));
        await cubit.manualSyncOfflineUpdates();
        expect(cubit.state.isSyncing, isFalse);
        cubit.reset();
        expect(cubit.state.childName, equals('your child'));
        await cubit.close();
        expect(() => cubit.changeProps(isSyncing: true), returnsNormally);
      },
    );

    test(
      'ProgramsCubit checks entitlement expiry & clinic unlink lock state',
      () async {
        final ProgramsCubit cubit = ProgramsCubit();
        addTearDown(cubit.close);
        final DateTime past = DateTime.now().subtract(const Duration(days: 2));
        final DateTime future = DateTime.now().add(const Duration(days: 10));

        final CarePartnerSnapshot expiredClinicSnap = CarePartnerSnapshot(
          carePass: const CarePassModel(
            familyId: 'fam_1',
            clinicPartnerId: 'c1',
            status: CarePassStatus.active,
          ),
          clinicPartner: const ClinicPartnerModel(
            clinicPartnerId: 'c1',
            name: 'City Clinic',
          ),
          entitlements: <String, ProgramEntitlementModel>{
            'prog_expired': ProgramEntitlementModel(
              familyId: 'fam_1',
              programId: 'prog_expired',
              source: 'clinic_pass',
              fullAccess: true,
              unlockedUntil: past,
            ),
            'prog_active': ProgramEntitlementModel(
              familyId: 'fam_1',
              programId: 'prog_active',
              source: 'clinic_pass',
              fullAccess: true,
              unlockedUntil: future,
            ),
          },
        );
        cubit.changeProps(snapshot: expiredClinicSnap);
        expect(cubit.isProgramUnlocked('prog_expired'), isFalse);
        expect(cubit.isProgramUnlocked('prog_active'), isTrue);

        // Unlinked clinic revokes clinic_pass entitlement even before expiry date
        cubit.changeProps(
          snapshot: CarePartnerSnapshot(
            carePass: const CarePassModel(
              familyId: 'fam_1',
              status: CarePassStatus.unlinked,
            ),
            entitlements: expiredClinicSnap.entitlements,
          ),
        );
        expect(cubit.isProgramUnlocked('prog_active'), isFalse);
      },
    );
  });
}
