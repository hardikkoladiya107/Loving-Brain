import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/core/age_utils.dart';
import 'package:loving_brain/core/ai_data_tools.dart';
import 'package:loving_brain/core/emergency_detector.dart';
import 'package:loving_brain/core/energy_bridge_behaviour_calculator.dart';
import 'package:loving_brain/core/energy_bridge_sleep_calculator.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/essential_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/mood_log_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/family_membership_helpers.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/ui/child_essentials/bloc/child_essentials_cubit.dart';
import 'package:loving_brain/ui/programs/bloc/programs_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init();
  });

  group('EmergencyDetector location & Celsius regressions', () {
    test('does not match US states like Indiana as India emergency number', () async {
      await preferences.saveUserModel(
        UserModel(uid: 'u1', location: 'Indianapolis, Indiana, US'),
      );
      expect(EmergencyDetector.getEmergencyPhone(), equals('tel:911'));
      expect(EmergencyDetector.getEmergencyDisplayNumber(), equals('911'));
    });

    test('matches explicit India location word boundary', () async {
      await preferences.saveUserModel(
        UserModel(uid: 'u1', location: 'Bengaluru, India'),
      );
      expect(EmergencyDetector.getEmergencyPhone(), equals('tel:112'));
    });

    test('detects Celsius fever thresholds >= 38 C', () {
      expect(
        EmergencyDetector.isConcerningHealth(
          'High temperature 39.2 C since evening',
        ),
        isTrue,
      );
      expect(
        EmergencyDetector.isConcerningHealth('Temp 38.4°C before bed'),
        isTrue,
      );
      expect(
        EmergencyDetector.isConcerningHealth('Temp 37.0 C normal check'),
        isFalse,
      );
    });
  });

  group('Sleep & Behaviour midnight and recency regressions', () {
    test('normalizes post-midnight evening bedtimes across 24:00 boundary', () {
      final DateTime beforeMidnight = DateTime(2026, 6, 15, 23, 50);
      final DateTime afterMidnight = DateTime(2026, 6, 16, 0, 10);

      expect(
        EnergyBridgeSleepCalculator.normalizedEveningMinutes(beforeMidnight),
        equals(23 * 60 + 50),
      );
      expect(
        EnergyBridgeSleepCalculator.normalizedEveningMinutes(afterMidnight),
        equals(24 * 60 + 10),
      );
      expect(
        EnergyBridgeSleepCalculator.signedCircularDiffMinutes(
          beforeMidnight,
          afterMidnight,
        ),
        equals(20),
      );

      final ChildModel child = ChildModel(
        childName: 'Aria',
        childDob: DateTime(2024, 6, 15),
      );
      final List<SleepLogModel> logs = <SleepLogModel>[
        SleepLogModel(
          id: 's1',
          date: DateTime(2026, 6, 11),
          bedTime: DateTime(2026, 6, 11, 23, 50),
          wakeTime: DateTime(2026, 6, 12, 7, 30),
        ),
        SleepLogModel(
          id: 's2',
          date: DateTime(2026, 6, 12),
          bedTime: DateTime(2026, 6, 13, 0, 10),
          wakeTime: DateTime(2026, 6, 13, 7, 45),
        ),
        SleepLogModel(
          id: 's3',
          date: DateTime(2026, 6, 13),
          bedTime: DateTime(2026, 6, 14, 0, 0),
          wakeTime: DateTime(2026, 6, 14, 7, 30),
        ),
        SleepLogModel(
          id: 's4',
          date: DateTime(2026, 6, 14),
          bedTime: DateTime(2026, 6, 14, 23, 55),
          wakeTime: DateTime(2026, 6, 15, 7, 35),
        ),
        SleepLogModel(
          id: 's5',
          date: DateTime(2026, 6, 15),
          bedTime: DateTime(2026, 6, 16, 0, 5),
          wakeTime: DateTime(2026, 6, 16, 7, 40),
        ),
      ];

      final SleepForecastResult result = EnergyBridgeSleepCalculator.calculate(
        child: child,
        sleepLogs: logs,
        referenceNow: DateTime(2026, 6, 16, 14, 0),
      );

      // Should center near midnight (23:55-00:05), not midday 12:00 PM
      final int estHour = result.bedtimeEstimateDateTime.hour;
      expect(estHour == 23 || estHour == 0, isTrue);
      expect(result.confidenceTier, equals(ConfidenceTier.high));
    });

    test('ignores stale >16h naps and >12h low mood logs in behaviour score', () {
      final DateTime now = DateTime(2026, 6, 16, 15, 0);
      final ChildModel child = ChildModel(
        childName: 'Leo',
        childDob: DateTime(2023, 6, 16),
      );
      final List<SleepLogModel> staleNapOnly = <SleepLogModel>[
        SleepLogModel(
          id: 'old_nap',
          date: DateTime(2026, 6, 14),
          bedTime: DateTime(2026, 6, 14, 13, 0),
          wakeTime: DateTime(2026, 6, 14, 13, 25),
          durationMinutes: 25,
        ),
      ];
      final List<MoodLogModel> staleLowMood = <MoodLogModel>[
        MoodLogModel(
          id: 'old_mood',
          childMood: 'Cranky',
          childMoodIndex: 1,
          parentMood: 'Tired',
          logTime: now.subtract(const Duration(hours: 20)),
        ),
      ];

      final BehaviourForecastResult result =
          EnergyBridgeBehaviourCalculator.calculate(
            childModel: child,
            tantrumLogs: const <TantrumLogModel>[],
            sleepLogs: staleNapOnly,
            moodLogs: staleLowMood,
            healthLogs: const <HealthLogModel>[],
            referenceTime: now,
          );

      expect(result.riskLevel, equals(BehaviourRiskLevel.none));
    });
  });

  group('AgeUtils, AiDataTools, FamilyHelpers, and Cubits regressions', () {
    test('AgeUtils handles calendar months and 9-12 band accurately', () {
      expect(
        AgeUtils.calculateAgeInMonths(
          null,
          '9-12 months',
          referenceDate: DateTime(2026, 6, 16),
        ),
        equals(10),
      );
      expect(
        AgeUtils.calculateAgeInMonths(
          DateTime(2026, 1, 31),
          null,
          referenceDate: DateTime(2026, 3, 1),
        ),
        equals(1),
      );
    });

    test('AiDataTools.sanitizeForJson serializes Timestamp, DateTime, and FieldValue', () {
      final DateTime dt = DateTime.utc(2026, 6, 16, 10, 30);
      final dynamic encoded = AiDataTools.sanitizeForJson(<String, dynamic>{
        'dt': dt,
        'ts': Timestamp.fromDate(dt),
        'fv': FieldValue.serverTimestamp(),
      });
      expect(encoded['dt'], equals(dt.toIso8601String()));
      expect(encoded['ts'], equals(dt.toIso8601String()));
      expect(encoded['fv'], isNull);
    });

    test('FamilyMembershipHelpers.resolvePrimaryParentUid preserves canonical primary parent', () {
      expect(
        FamilyMembershipHelpers.resolvePrimaryParentUid(
          primaryParentUid: 'owner_uid',
          parentReferenceIds: <String>['coparent_uid', 'owner_uid'],
        ),
        equals('owner_uid'),
      );
      expect(
        FamilyMembershipHelpers.resolvePrimaryParentUid(
          primaryParentUid: '',
          parentReferenceIds: <String>['legacy_owner', 'other'],
        ),
        equals('legacy_owner'),
      );
    });

    test('ProgramsCubit checks per-program entitlements instead of blanket bypass', () {
      final ProgramsCubit cubit = ProgramsCubit();
      addTearDown(cubit.close);

      const CarePartnerSnapshot snapshot = CarePartnerSnapshot(
        carePass: CarePassModel(
          familyId: 'fam1',
          status: CarePassStatus.active,
        ),
        entitlements: <String, ProgramEntitlementModel>{
          'sleep_foundations': ProgramEntitlementModel(
            familyId: 'fam1',
            programId: 'sleep_foundations',
            source: 'personal_pass',
            fullAccess: true,
          ),
          'toddler_tantrums': ProgramEntitlementModel(
            familyId: 'fam1',
            programId: 'toddler_tantrums',
            source: 'personal_pass',
            fullAccess: false,
          ),
        },
      );
      cubit.changeProps(snapshot: snapshot);

      expect(cubit.isProgramUnlocked('sleep_foundations'), isTrue);
      expect(cubit.isProgramUnlocked('toddler_tantrums'), isFalse);
      expect(cubit.isProgramUnlocked('ungranted_program'), isFalse);
    });

    test('ChildEssentialsCubit clears previous child allergies/medications on child switch', () async {
      final ChildEssentialsCubit cubit = ChildEssentialsCubit();
      addTearDown(cubit.close);

      await preferences.saveChildModel(
        ChildModel(
          childName: 'Child A',
          essentials: <EssentialNote>[
            EssentialNote(title: 'Allergies', description: 'Peanuts'),
            EssentialNote(title: 'Medications', description: 'Inhaler'),
          ],
        ),
      );
      cubit.init();
      expect(cubit.state.allergies, equals(<String>['Peanuts']));
      expect(cubit.state.medications, equals(<String>['Inhaler']));

      await preferences.saveChildModel(
        ChildModel(
          childName: 'Child B',
          essentials: <EssentialNote>[],
        ),
      );
      cubit.init();
      expect(cubit.state.childName, equals('Child B'));
      expect(cubit.state.allergies, isEmpty);
      expect(cubit.state.medications, isEmpty);
    });
  });
}
