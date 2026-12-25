import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/core/emergency_detector.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/caregiver_permissions_model.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/model/health_log_model.dart';
import 'package:loving_brain/model/mood_log_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/tantrum_log_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/repo/child_repo.dart';
import 'package:loving_brain/repo/co_parent_repo.dart';
import 'package:loving_brain/repo/energy_bridge_repo.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/repo/sleep_log_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (MethodCall methodCall) async => <String>['none'],
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/shared_preferences'),
          (MethodCall methodCall) async => null,
        );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init(forceRefresh: true);
    await OfflineSyncRepo.instance.clearQueue();
  });

  group('SleepLogRepo offline math, year boundaries & validation errors', () {
    test(
      'rejects editSleepLog and deleteSleepLog when id or childId is empty',
      () async {
        final ChildModel childWithoutRef = ChildModel(childName: 'Aarav');
        final SleepLogModel logWithoutId = SleepLogModel(
          id: null,
          date: DateTime(2026, 12, 25),
          bedTime: DateTime(2026, 12, 24, 20, 0),
          wakeTime: DateTime(2026, 12, 25, 6, 30),
        );
        final SleepLogModel logWithId = SleepLogModel(
          id: 'sleep_1',
          date: DateTime(2026, 12, 25),
          bedTime: DateTime(2026, 12, 24, 20, 0),
          wakeTime: DateTime(2026, 12, 25, 6, 30),
        );

        final ApiResultStatus<void> editMissingId = await SleepLogRepo.instance
            .editSleepLog(childWithoutRef, logWithoutId);
        expect(editMissingId, isA<Error<void>>());

        final ApiResultStatus<void> editMissingChild = await SleepLogRepo
            .instance
            .editSleepLog(childWithoutRef, logWithId);
        expect(editMissingChild, isA<Error<void>>());

        final ApiResultStatus<void> deleteMissingChild = await SleepLogRepo
            .instance
            .deleteSleepLog(child: childWithoutRef, sleepLogId: 'sleep_1');
        expect(deleteMissingChild, isA<Error<void>>());
      },
    );

    test(
      'computes weekly sleep hours across year boundary & midnight wrap',
      () async {
        // Dec 31, 2026 is Thursday; Sunday of that week is Dec 27, 2026; Saturday is Jan 2, 2027.
        final List<SleepLogModel> logs = <SleepLogModel>[
          SleepLogModel(
            id: 's1',
            date: DateTime(2026, 12, 31),
            bedTime: DateTime(2026, 12, 31, 21, 0),
            wakeTime: DateTime(
              2026,
              12,
              31,
              6,
              0,
            ), // 9h next day (wake <= bed wrap!)
          ),
          SleepLogModel(
            id: 's2',
            date: DateTime(2027, 1, 2), // Saturday of same Sun..Sat week
            bedTime: DateTime(2027, 1, 2, 13, 0),
            wakeTime: DateTime(2027, 1, 2, 14, 30), // 1.5h nap
          ),
        ];

        final List<WeekRange> weeks = SleepLogRepo.instance
            .getWeeksWithLogsOffline(logs);
        expect(weeks.length, equals(1));
        expect(weeks.first.start, equals(DateTime(2026, 12, 27)));
        expect(weeks.first.end, equals(DateTime(2027, 1, 2)));

        final List<double> hours = SleepLogRepo.instance
            .getWeeklySleepHoursOffline(logs, weeks.first);
        expect(hours.length, equals(7));
        // Index 4 = Thursday (Dec 31) -> 9.0 hours
        expect(hours[4], equals(9.0));
        // Index 6 = Saturday (Jan 2) -> 1.5 hours
        expect(hours[6], equals(1.5));

        final ApiResultStatus<List<WeekRange>> wrappedWeeks = await SleepLogRepo
            .instance
            .getWeeksWithLogsOfflineResult(logs);
        expect(wrappedWeeks, isA<Data<List<WeekRange>>>());

        final ApiResultStatus<List<double>> wrappedHours = await SleepLogRepo
            .instance
            .getWeeklySleepHoursOfflineResult(logs, weeks.first);
        expect(wrappedHours, isA<Data<List<double>>>());
      },
    );
  });

  group('TodayLogRepo interval resolution, caregiver roles & offline queueing', () {
    test(
      'resolveSleepInterval handles pre-midnight and after-midnight times accurately',
      () {
        final DateTime morningNow = DateTime(2026, 12, 25, 8, 0);
        final ResolvedSleepInterval overnight =
            TodayLogRepo.resolveSleepInterval(
              bedTimeText: '09:30 PM',
              wakeTimeText: '06:45 AM',
              now: morningNow,
            );
        expect(overnight.bedTime, equals(DateTime(2026, 12, 24, 21, 30)));
        expect(overnight.wakeTime, equals(DateTime(2026, 12, 25, 6, 45)));

        // Same-day afternoon nap
        final DateTime eveningNow = DateTime(2026, 12, 25, 18, 0);
        final ResolvedSleepInterval nap = TodayLogRepo.resolveSleepInterval(
          bedTimeText: '1:15 PM',
          wakeTimeText: '3:00 PM',
          now: eveningNow,
        );
        expect(nap.bedTime, equals(DateTime(2026, 12, 25, 13, 15)));
        expect(nap.wakeTime, equals(DateTime(2026, 12, 25, 15, 0)));
      },
    );

    test(
      'enforces caregiver permission matrix (primary, partner, grandparent, unlinked)',
      () async {
        final ChildModel sharedChild = ChildModel(
          childName: 'Aarav',
          primaryParentUid: 'primary_uid',
          parentReferenceIds: <String>[
            'primary_uid',
            'partner_uid',
            'grandparent_uid',
          ],
        );
        await preferences.saveChildModel(sharedChild);

        // 1. Primary parent -> full access (including health notes & plans)
        await preferences.saveUserModel(
          UserModel(
            uid: 'primary_uid',
            email: 'primary@example.com',
            parentName: 'Meera',
          ),
        );
        expect(TodayLogRepo.instance.canCurrentCaregiverViewHealth(), isTrue);
        expect(TodayLogRepo.instance.canCurrentCaregiverViewSleep(), isTrue);
        expect(TodayLogRepo.instance.canCurrentCaregiverViewFeeding(), isTrue);
        expect(
          TodayLogRepo.instance.canCurrentCaregiverViewBehaviour(),
          isTrue,
        );

        // 2. Unlinked UID -> health denied even without saved permissions
        await preferences.saveUserModel(
          UserModel(uid: 'stranger_uid', email: 'stranger@example.com'),
        );
        expect(TodayLogRepo.instance.canCurrentCaregiverViewHealth(), isFalse);

        // 3. Linked partner with explicit permissions saved
        await preferences.saveUserModel(
          UserModel(
            uid: 'partner_uid',
            email: 'partner@example.com',
            relationshipToChild: 'Partner',
          ),
        );
        // Without explicit grant, secondary caregiver health stays private by default
        expect(TodayLogRepo.instance.canCurrentCaregiverViewHealth(), isFalse);

        // Grandparent with sleep=true, health=false, feeding=false
        final CaregiverPermissionsModel gpPerms = CaregiverPermissionsModel(
          caregiverEmail: 'gp@example.com',
          role: 'Grandparent',
          name: 'Dadi',
          canViewSleep: true,
          canViewFeeding: false,
          canViewBehaviour: false,
          canViewHealthNotes: false,
          canViewVaccination: true,
          canViewPlans: false,
          canViewChildEssentials: true,
          canViewFamilyNotes: true,
        );
        await preferences.saveCaregiverPermissions(gpPerms.toMap());
        await preferences.saveUserModel(
          UserModel(
            uid: 'grandparent_uid',
            email: 'gp@example.com',
            relationshipToChild: 'Grandparent',
          ),
        );
        expect(TodayLogRepo.instance.canCurrentCaregiverViewSleep(), isTrue);
        expect(TodayLogRepo.instance.canCurrentCaregiverViewFeeding(), isFalse);
        expect(
          TodayLogRepo.instance.canCurrentCaregiverViewBehaviour(),
          isFalse,
        );
        expect(TodayLogRepo.instance.canCurrentCaregiverViewHealth(), isFalse);
        expect(TodayLogRepo.instance.canCurrentCaregiverViewPlans(), isFalse);
        expect(
          TodayLogRepo.instance.canCurrentCaregiverViewChildEssentials(),
          isTrue,
        );
        expect(
          TodayLogRepo.instance.canCurrentCaregiverViewVaccination(),
          isTrue,
        );
      },
    );

    test(
      'validates empty childId & queues sleep/feeding/health/tantrum updates when offline',
      () async {
        await preferences.saveUserModel(
          UserModel(uid: 'u_off', parentName: 'Meera'),
        );

        final ApiResultStatus<String> missingChildSleep = await TodayLogRepo
            .instance
            .addSleepLog(
              childId: '',
              log: SleepLogModel(
                id: null,
                date: DateTime(2026, 12, 25),
                bedTime: DateTime(2026, 12, 24, 21, 0),
                wakeTime: DateTime(2026, 12, 25, 6, 30),
              ),
            );
        expect(missingChildSleep, isA<Error<String>>());

        final ApiResultStatus<String> offlineSleep = await TodayLogRepo.instance
            .addSleepLog(
              childId: 'c_off',
              log: SleepLogModel(
                id: null,
                date: DateTime(2026, 12, 25),
                bedTime: DateTime(2026, 12, 24, 21, 0),
                wakeTime: DateTime(2026, 12, 25, 6, 30),
                caregiverName: 'Meera',
              ),
            );
        expect(offlineSleep, isA<Data<String>>());
        expect((offlineSleep as Data<String>).data, equals('offline_queued'));

        final ApiResultStatus<String> offlineFeed = await TodayLogRepo.instance
            .addFeedingLog(
              childId: 'c_off',
              log: FeedingLogModel(
                type: FeedingType.breastfeed,
                breastSide: BreastSide.left,
                durationMinutes: 18,
                timestamp: DateTime(2026, 12, 25, 9, 0),
              ),
            );
        expect(offlineFeed, isA<Data<String>>());
        expect((offlineFeed as Data<String>).data, equals('offline_queued'));

        final ApiResultStatus<String> emptyFamilyNote = await TodayLogRepo
            .instance
            .addSharedFamilyNote(childId: 'c_off', noteText: '   ');
        expect(emptyFamilyNote, isA<Error<String>>());

        final ApiResultStatus<String> offlineTantrum = await TodayLogRepo
            .instance
            .addTantrumLog(
              childId: 'c_off',
              log: TantrumLogModel(
                whatHappened: 'Cried before nap',
                timestamp: DateTime(2026, 12, 25, 13, 0),
                intensity: 0.6,
                triggers: <String>['Tired'],
                whatHelped: 'Quiet space',
              ),
            );
        expect(offlineTantrum, isA<Data<String>>());

        final ApiResultStatus<String> offlineHealth = await TodayLogRepo
            .instance
            .addHealthLog(
              childId: 'c_off',
              log: HealthLogModel(
                issues: <String>['Cold'],
                notes: 'Runny nose',
                timestamp: DateTime(2026, 12, 25, 10, 0),
              ),
            );
        expect(offlineHealth, isA<Data<String>>());
      },
    );
  });

  group(
    'AuthRepo, ChildRepo, CoParentRepo, EnergyBridgeRepo boundary & fail-safe handling',
    () {
      test(
        'ChildRepo validates missing child id cleanly & catches uninitialized Firebase errors',
        () async {
          final ApiResultStatus<dynamic> addRoutineNoId = await ChildRepo
              .instance
              .addRoutine(id: '', request: <String, dynamic>{'title': 'Bath'});
          expect(addRoutineNoId, isA<Error<dynamic>>());

          // Headless without Firebase app must return ApiResultStatus.error cleanly, never throw
          final ApiResultStatus<dynamic> categoriesRes = await ChildRepo
              .instance
              .getAllRoutineCategories();
          expect(categoriesRes, isA<Error<dynamic>>());
        },
      );

      test(
        'EnergyBridgeRepo returns ApiResultStatus.error gracefully without Firebase app',
        () async {
          final ApiResultStatus<dynamic> startRes = await EnergyBridgeRepo
              .instance
              .startTimer(childId: 'c1', actorUid: 'u1');
          expect(startRes, isA<Error<dynamic>>());

          final ApiResultStatus<dynamic> resetRes = await EnergyBridgeRepo
              .instance
              .resetTimer(childId: 'c1', actorUid: 'u1', reason: 'sleep');
          expect(resetRes, isA<Error<dynamic>>());

          final ApiResultStatus<dynamic> firedRes = await EnergyBridgeRepo
              .instance
              .markFired(childId: 'c1', actorUid: 'u1');
          expect(firedRes, isA<Error<dynamic>>());
        },
      );

      test(
        'CoParentRepo returns ApiResultStatus.error gracefully without Firebase app',
        () async {
          final ApiResultStatus<dynamic> codeRes = await CoParentRepo.instance
              .createPartnerInviteCode(
                role: 'Partner',
                childIds: <String>['c1'],
              );
          expect(codeRes, isA<Error<dynamic>>());

          final ApiResultStatus<dynamic> previewRes = await CoParentRepo
              .instance
              .getInvitationPreview(invitationId: '947DFF');
          expect(previewRes, isA<Error<dynamic>>());

          final List<Map<String, dynamic>> incoming = await CoParentRepo
              .instance
              .getIncomingPendingInvitations();
          expect(incoming, isEmpty);
        },
      );

      test(
        'AuthRepo guards headless calls & never throws unhandled exceptions',
        () async {
          expect(await AuthRepo.instance.currentUserExist(uId: 'u1'), isFalse);
          expect(await AuthRepo.instance.getUserFromUid(uId: 'u1'), isNull);
          expect(
            await AuthRepo.instance.isAccountExistWithEmail(email: 'a@b.com'),
            isFalse,
          );

          final ApiResultStatus<dynamic> otpRes = await AuthRepo.instance
              .sendEmailOtp(email: 'test@example.com');
          expect(otpRes, isA<Error<dynamic>>());

          // Safety smoke check verifying EmergencyDetector catches urgent red flags
          expect(EmergencyDetector.isEmergency('difficulty breathing'), isTrue);
          expect(EmergencyDetector.isEmergency('not waking up'), isTrue);
          expect(EmergencyDetector.isEmergency('fussy before nap'), isFalse);
        },
      );
    },
  );
}
