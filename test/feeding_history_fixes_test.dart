import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/feeding_log_model.dart';
import 'package:loving_brain/model/pending_local_update_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/ui/feeding/bloc/feeding_cubit.dart';
import 'package:loving_brain/ui/feeding/feeding_history_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubFeedingCubit extends FeedingCubit {
  @override
  Future<void> init() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (MethodCall methodCall) async => <String>['none'],
        );
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          null,
        );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init(forceRefresh: true);
    await OfflineSyncRepo.instance.clearQueue();
    await preferences.saveUserModel(
      UserModel(uid: 'parent_1', parentName: 'Meera'),
    );
    await preferences.saveChildModel(
      ChildModel(childName: 'Aarav', primaryParentUid: 'parent_1'),
    );
  });

  tearDown(() async {
    EasyLoading.dismiss();
    await OfflineSyncRepo.instance.clearQueue();
  });

  group('FeedingCubit duplication and offline queue consistency', () {
    test(
      'applyLoadedLogs deduplicates entries with the same id across repeated loads',
      () {
        final DateTime now = DateTime.now();
        final FeedingCubit cubit = FeedingCubit();
        final FeedingLogModel entry = FeedingLogModel(
          id: 'feed_1',
          type: FeedingType.bottle,
          timestamp: now.subtract(const Duration(minutes: 15)),
          milkType: MilkType.formula,
          bottleAmountMl: 120,
          caregiverName: 'Meera',
        );

        cubit.applyLoadedLogs(<FeedingLogModel>[entry, entry]);
        expect(cubit.state.logs.length, equals(1));
        expect(cubit.state.weeklyBottles, equals(1));

        cubit.close();
      },
    );

    test(
      'saveFeedingLog offline + repeated init does not duplicate entries and deleteFeedingLog removes pending item',
      () async {
        final DateTime now = DateTime.now();
        final FeedingCubit cubit = FeedingCubit();
        cubit.changeProps(
          childId: 'local_Aarav',
          childName: 'Aarav',
          selectedHistoryDate: DateTime(now.year, now.month, now.day),
        );

        final bool saved = await cubit.saveFeedingLog(
          FeedingLogModel(
            type: FeedingType.breastfeed,
            timestamp: now.subtract(const Duration(minutes: 10)),
            breastSide: BreastSide.left,
            durationMinutes: 15,
          ),
        );
        expect(saved, isTrue);
        expect(cubit.state.logs.length, equals(1));
        expect(cubit.state.logs.first.id, startsWith('pending_'));

        // Re-running init when offline/no-Firebase must not duplicate the entry.
        await cubit.init();
        expect(cubit.state.logs.length, equals(1));

        // Re-running init a second time still keeps exactly 1 entry.
        await cubit.init();
        expect(cubit.state.logs.length, equals(1));

        // Deleting the pending entry removes it from both state and offline queue.
        final bool deleted = await cubit.deleteFeedingLog(
          cubit.state.logs.first,
        );
        expect(deleted, isTrue);
        expect(cubit.state.logs, isEmpty);
        final List<PendingLocalUpdateModel> remaining = await OfflineSyncRepo
            .instance
            .getPendingUpdates();
        expect(remaining, isEmpty);

        await cubit.close();
      },
    );

    test(
      'OfflineSyncRepo deduplicates queued feeding updates sharing __docId',
      () async {
        final DateTime now = DateTime(2027, 1, 2, 9, 30);
        final FeedingLogModel log = FeedingLogModel(
          type: FeedingType.bottle,
          timestamp: now,
          bottleAmountMl: 90,
        );
        final Map<String, dynamic> payload = <String, dynamic>{
          ...OfflineSyncRepo.sanitizeForJson(log.toMap())
              as Map<String, dynamic>,
          '__docId': 'doc_abc_123',
        };

        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId: 'feeding_1',
            updateType: 'feeding',
            timestamp: now.toIso8601String(),
            payload: payload,
            childId: 'c1',
          ),
        );
        await OfflineSyncRepo.instance.queuePendingUpdate(
          PendingLocalUpdateModel.create(
            clientUpdateId: 'feeding_2',
            updateType: 'feeding',
            timestamp: now.toIso8601String(),
            payload: payload,
            childId: 'c1',
          ),
        );

        final List<PendingLocalUpdateModel> pending = await OfflineSyncRepo
            .instance
            .getPendingUpdates();
        expect(pending.length, equals(1));

        await OfflineSyncRepo.instance.removeQueuedFeedingUpdatesForLog(
          'doc_abc_123',
        );
        expect(await OfflineSyncRepo.instance.getPendingUpdates(), isEmpty);
      },
    );
  });

  group('FeedingHistoryScreen icons, confirmation dialog, and delete flow', () {
    testWidgets(
      'uses edit/delete icons instead of text buttons and deletes entry only after confirmation',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final DateTime now = DateTime.now();
        final _StubFeedingCubit cubit = _StubFeedingCubit()
          ..changeProps(
            childId: 'local_Aarav',
            childName: 'Aarav',
            selectedHistoryDate: DateTime(now.year, now.month, now.day),
          );
        addTearDown(cubit.close);

        await cubit.saveFeedingLog(
          FeedingLogModel(
            type: FeedingType.bottle,
            timestamp: now.subtract(const Duration(minutes: 25)),
            milkType: MilkType.formula,
            bottleAmountMl: 120,
            caregiverName: 'Meera',
          ),
        );

        await tester.pumpWidget(
          BlocProvider<FeedingCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                home: const FeedingHistoryScreen(),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 feed recorded'), findsOneWidget);
        expect(find.text('Bottle'), findsOneWidget);

        // Text buttons "Edit" and "Delete" must not be rendered on the row.
        expect(find.text('Edit'), findsNothing);
        expect(find.text('Delete'), findsNothing);
        expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
        expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);

        // Tapping edit icon opens Edit feeding sheet.
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Edit feeding'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        // Tapping delete icon opens confirmation dialog; Cancel keeps the entry.
        await tester.tap(find.byIcon(Icons.delete_outline_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Delete feeding entry?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('1 feed recorded'), findsOneWidget);
        expect(cubit.state.logs.length, equals(1));

        // Tapping delete icon and confirming deletes the entry cleanly.
        await tester.tap(find.byIcon(Icons.delete_outline_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Delete feeding entry?'), findsOneWidget);
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(cubit.state.logs, isEmpty);
        expect(find.text('0 feeds recorded'), findsOneWidget);
        expect(
          find.text('No feeding updates recorded for this day.'),
          findsOneWidget,
        );
      },
    );
  });
}
