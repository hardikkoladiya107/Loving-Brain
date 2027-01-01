import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/emergency_detector.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/quick_note_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/ask_expert_repo.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';
import 'package:loving_brain/ui/ask_expert/ask_expert_screen.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_cubit.dart';
import 'package:loving_brain/ui/brainy_conversation/bloc/brainy_conversation_cubit.dart';
import 'package:loving_brain/ui/brainy_conversation/bloc/brainy_conversation_state.dart';
import 'package:loving_brain/ui/brainy_conversation/brainy_conversation_screen.dart';
import 'package:loving_brain/ui/care_timeline/bloc/care_timeline_cubit.dart';
import 'package:loving_brain/ui/care_timeline/vaccination_screen.dart';
import 'package:loving_brain/ui/membership/bloc/membership_cubit.dart';
import 'package:loving_brain/ui/membership/payment_success_screen.dart';
import 'package:loving_brain/ui/my_experts/bloc/my_experts_cubit.dart';
import 'package:loving_brain/ui/my_experts/my_experts_screen.dart';
import 'package:loving_brain/ui/parent_profile_v2/sheets/pilot_feedback_sheet.dart';
import 'package:loving_brain/ui/programs/bloc/short_program_cubit.dart';
import 'package:loving_brain/ui/programs/short_program_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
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
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init(forceRefresh: true);
    CarePartnerRepo.instance.clearCache();
    PilotConfigRepo.instance.resetToDefaults();
    CarePartnerAnalytics.instance.clearRecordedForTest();
    await preferences.saveUserModel(
      UserModel(
        uid: 'parent_1',
        email: 'parent@example.com',
        parentName: 'Meera',
      ),
    );
    await preferences.saveChildModel(
      ChildModel(
        childName: 'Aarav',
        primaryParentUid: 'parent_1',
        childDob: DateTime.now().subtract(const Duration(days: 365)),
      ),
    );
  });

  tearDown(() {
    EasyLoading.dismiss();
    PilotConfigRepo.instance.resetToDefaults();
    CarePartnerAnalytics.instance.clearRecordedForTest();
  });

  Widget wrapWidget(
    Widget home, {
    CareTimelineCubit? careTimelineCubit,
    BrainyConversationCubit? brainyConversationCubit,
  }) {
    return MultiBlocProvider(
      providers: <BlocProvider<StateStreamableSource<Object?>>>[
        BlocProvider<ShortProgramCubit>(
          create: (BuildContext context) => ShortProgramCubit(),
        ),
        BlocProvider<AskExpertCubit>(
          create: (BuildContext context) => AskExpertCubit(),
        ),
        BlocProvider<MembershipCubit>(
          create: (BuildContext context) => MembershipCubit(),
        ),
        BlocProvider<MyExpertsCubit>(
          create: (BuildContext context) => MyExpertsCubit(),
        ),
        if (careTimelineCubit != null)
          BlocProvider<CareTimelineCubit>.value(value: careTimelineCubit)
        else
          BlocProvider<CareTimelineCubit>(
            create: (BuildContext context) => CareTimelineCubit(),
          ),
        if (brainyConversationCubit != null)
          BlocProvider<BrainyConversationCubit>.value(
            value: brainyConversationCubit,
          )
        else
          BlocProvider<BrainyConversationCubit>(
            create: (BuildContext context) => BrainyConversationCubit(),
          ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(430, 932),
        minTextAdapt: true,
        builder: (BuildContext context, Widget? child) {
          return MaterialApp(home: home, builder: EasyLoading.init());
        },
      ),
    );
  }

  group('Phase D Entitlement Matrix & Remote Config', () {
    test(
      'Care Pass unlocks Vaccination tracking & limited Brainy AI without auto-unlocking Plus Short programs',
      () {
        const CarePartnerSnapshot carePassSnap = CarePartnerSnapshot(
          carePass: CarePassModel(
            familyId: 'fam_1',
            clinicPartnerId: 'clinic_1',
            passType: CarePassType.clinicSponsored,
            clinicSponsorName: 'Care First Clinic',
            status: CarePassStatus.active,
          ),
        );

        expect(
          MembershipRepo.instance.hasVaccinationTrackingAccess(carePassSnap),
          isTrue,
        );
        expect(MembershipRepo.instance.hasPlusContentAccess(), isFalse);
        expect(MembershipRepo.instance.dailyBrainyLimitFor(carePassSnap), 10);
        expect(MembershipRepo.instance.dailyBrainyLimitFor(null), 5);
      },
    );

    test(
      'LovingBrain Plus unlocks Vaccination tracking, Short programs, and extended Brainy AI quota',
      () async {
        await MembershipRepo.instance.completePurchase(
          kind: CheckoutItemKind.plusSubscription,
        );
        expect(
          MembershipRepo.instance.hasVaccinationTrackingAccess(null),
          isTrue,
        );
        expect(MembershipRepo.instance.hasPlusContentAccess(), isTrue);
        expect(MembershipRepo.instance.dailyBrainyLimitFor(null), 40);
      },
    );

    test(
      'PilotConfigRepo applies and persists remote flags, pricing, and limits',
      () {
        PilotConfigRepo.instance.applyConfigMap(<String, dynamic>{
          'enableProgramsTab': true,
          'enablePaidSubscriptions': true,
          'plusMonthlyPriceInr': 599,
          'restTogetherPriceInr': 5999,
          'monthlyQuestionAllowance': 4,
          'brainyDailyLimitFree': 7,
          'cohortStatusLabel': 'Cohort opens March 2027',
        });

        expect(PilotFeatureFlags.instance.enableProgramsTab, isTrue);
        expect(PilotFeatureFlags.instance.enablePaidSubscriptions, isTrue);
        expect(PilotConfigRepo.instance.activeConfig.plusMonthlyPriceInr, 599);
        expect(
          PilotConfigRepo.instance.activeConfig.monthlyQuestionAllowance,
          4,
        );
        expect(PilotConfigRepo.instance.activeConfig.brainyDailyLimitFree, 7);

        PilotFeatureFlags.instance.resetToPilotDefaults();
        PilotConfigRepo.instance.loadCached();
        expect(PilotFeatureFlags.instance.enableProgramsTab, isTrue);
      },
    );

    test(
      'PilotConfigRepo ignores stale v1 cached enableProgramsTab=false',
      () async {
        await preferences.putString(
          'lb_pilot_remote_config_v1',
          '{"enableProgramsTab": false}',
        );
        PilotFeatureFlags.instance.resetToPilotDefaults();
        PilotConfigRepo.instance.loadCached();
        expect(PilotFeatureFlags.instance.enableProgramsTab, isTrue);
      },
    );

    testWidgets(
      'ShortProgramDetailScreen requires Plus (not Care Pass alone) for full lessons',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        PilotFeatureFlags.instance.configure(paidSubscriptions: true);

        await tester.pumpWidget(
          wrapWidget(
            const ShortProgramDetailScreen(programId: 'thyroid_health'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Full guides are included with LovingBrain Plus'),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'VaccinationScreen surfaces honest Plus explanation only for free non-CarePass users when flag enabled',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        PilotFeatureFlags.instance.configure(paidSubscriptions: true);
        final _StubCareTimelineCubit freeCubit = _StubCareTimelineCubit()
          ..changeProps(
            childName: 'Aarav',
            snapshot: const CarePartnerSnapshot(
              carePass: CarePassModel(
                familyId: 'fam_1',
                passType: CarePassType.directFree,
                status: CarePassStatus.directFree,
              ),
            ),
          );
        addTearDown(freeCubit.close);

        await tester.pumpWidget(
          wrapWidget(const VaccinationScreen(), careTimelineCubit: freeCubit),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.textContaining('never covers vaccine doses'),
          250,
        );
        expect(
          find.textContaining('never covers vaccine doses'),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  });

  group('Phase D Privacy-Safe Pilot Telemetry & Multilingual Safety', () {
    test(
      'CarePartnerAnalytics strips sensitive keys/text and logs metadata-only safety incidents',
      () async {
        final Map<String, Object> scrubbed =
            CarePartnerAnalytics.sanitizeParameters(<String, Object>{
              'visit_source': 'clinic_confirmed',
              'within_24h': true,
              'symptom': 'high fever',
              'message': 'private baby note',
              'temperature': 102.5,
              'child_name': 'Aarav',
              'email': 'test@example.com',
              'long_text': 'a' * 80,
            });
        expect(scrubbed, <String, Object>{
          'visit_source': 'clinic_confirmed',
          'within_24h': true,
        });

        await CarePartnerAnalytics.instance.markAccountActivated(
          entrySource: 'clinic_invite',
        );
        await CarePartnerAnalytics.instance
            .trackFirstMeaningfulActionIfEligible(actionType: 'sleep_logged');
        await CarePartnerAnalytics.instance
            .trackFirstMeaningfulActionIfEligible(
              actionType: 'should_not_duplicate',
            );
        await CarePartnerAnalytics.instance.trackFollowUpVisitCompleted(
          source: 'clinic_confirmed',
        );
        await CarePartnerAnalytics.instance.logSafetyOrPrivacyIncident(
          category: 'ask_expert_red_flag_blocked',
          surface: 'ask_expert',
        );
        await CarePartnerAnalytics.instance.submitParentSatisfaction(rating: 5);

        expect(
          CarePartnerAnalytics.instance.recordedEventNames
              .where(
                (String e) =>
                    e == CarePartnerAnalytics.firstMeaningfulAction24h,
              )
              .length,
          1,
        );
        expect(
          CarePartnerAnalytics.instance.recordedIncidents.single['category'],
          'ask_expert_red_flag_blocked',
        );
        expect(
          CarePartnerAnalytics.instance.loadLocalSatisfactionStats().average,
          5.0,
        );
      },
    );

    test(
      'EmergencyDetector catches EN/ML/HI/TA acute red flags and Brainy keeps safety bypass active even at daily quota limit',
      () async {
        expect(
          EmergencyDetector.isEmergency('കുഞ്ഞിന് ശ്വാസതടസ്സം ഉണ്ട്'),
          isTrue,
        );
        expect(
          EmergencyDetector.isEmergency('बच्चे को सांस लेने में दिक्कत'),
          isTrue,
        );
        expect(
          EmergencyDetector.isEmergency('குழந்தைக்கு மூச்சு திணறல்'),
          isTrue,
        );
        expect(
          EmergencyDetector.isEmergency('Blue shoes for bedtime routine'),
          isFalse,
        );

        // Exhaust daily free limit (5)
        for (int i = 0; i < 5; i++) {
          await MembershipRepo.instance.recordBrainyMessageUsed();
        }
        expect(MembershipRepo.instance.remainingBrainyMessagesToday(null), 0);

        final BrainyConversationCubit cubit = BrainyConversationCubit();
        cubit.changeProps(conversationId: 'conv_test');

        // Normal non-emergency prompt hits daily limit cleanly
        await cubit.sendMessage('Why does my toddler resist naps?');
        expect(cubit.state.messages.last.chipTitle, 'Daily limit reached');

        // Emergency red-flag STILL triggers immediate safety alert!
        await cubit.sendMessage('baby stopped breathing');
        expect(cubit.state.messages.last.type, MessageType.safetyAlert);
        await cubit.close();
      },
    );
  });

  group('Phase D Coming-Soon Guard, Supported Languages, Receipt & Feedback UI', () {
    testWidgets(
      'MyExpertsScreen shows Coming soon lock without booking when enableOneOnOneExperts is false',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(wrapWidget(const MyExpertsScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Coming soon'), findsOneWidget);
        expect(find.text('1:1 specialist consultations'), findsOneWidget);
        expect(find.textContaining('Book & Pay'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    test('MembershipRepo.clearSessionCache notifies listeners cleanly', () {
      int notifications = 0;
      void listener() => notifications += 1;
      MembershipRepo.instance.changes.addListener(listener);
      addTearDown(
        () => MembershipRepo.instance.changes.removeListener(listener),
      );

      MembershipRepo.instance.clearSessionCache();
      expect(notifications, equals(1));
    });

    testWidgets(
      'AskExpertScreen advertises supported reply languages honestly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(wrapWidget(const AskExpertScreen()));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Mentor replies supported in: English, Malayalam, Hindi, Tamil',
          ),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'PaymentSuccessScreen opens View receipt sheet and PilotFeedbackSheet submits 1-5 rating',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await MembershipRepo.instance.completePurchase(
          kind: CheckoutItemKind.plusSubscription,
        );

        await tester.pumpWidget(
          wrapWidget(
            const PaymentSuccessScreen(
              itemKind: CheckoutItemKind.plusSubscription,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('View receipt'));
        await tester.pumpAndSettle();
        expect(find.text('Payment receipt'), findsOneWidget);
        expect(find.text('₹499'), findsOneWidget);

        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          wrapWidget(
            Builder(
              builder: (BuildContext context) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => showPilotFeedbackSheet(context),
                      child: const Text('Open feedback'),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open feedback'));
        await tester.pumpAndSettle();
        expect(find.text('PILOT FEEDBACK'), findsOneWidget);
        expect(find.text('Tap a star from 1 to 5'), findsOneWidget);
        await tester.tap(find.text('5'));
        await tester.pumpAndSettle();
        expect(find.text('Very helpful'), findsNWidgets(2));
        await tester.tap(find.text('Submit rating'));
        await tester.pumpAndSettle();

        expect(
          CarePartnerAnalytics.instance.loadLocalSatisfactionStats().count,
          1,
        );
        expect(
          CarePartnerAnalytics.instance.loadLocalSatisfactionStats().average,
          5.0,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    test(
      'TodayLogRepo.getSharedFamilyNotes falls back cleanly when composite index is missing',
      () async {
        final DateTime now = DateTime.now();
        final _StubQuerySnapshot fallbackSnap = _StubQuerySnapshot(
          <QueryDocumentSnapshot<Map<String, dynamic>>>[
            _StubQueryDocSnapshot('q_private', <String, dynamic>{
              'note': 'Private bedtime note',
              'isSharedFamilyNote': false,
              'timestamp': Timestamp.fromDate(now),
            }),
            _StubQueryDocSnapshot('q_shared', <String, dynamic>{
              'note': 'Shared handover update',
              'isSharedFamilyNote': true,
              'authorName': 'Meera',
              'timestamp': Timestamp.fromDate(now),
            }),
          ],
        );

        final _StubCollectionRef quickNotesCol = _StubCollectionRef(
          whereQueryFactory: () => _StubQuery(
            onGet: () => throw FirebaseException(
              plugin: 'cloud_firestore',
              code: 'failed-precondition',
              message: 'The query requires an index.',
            ),
          ),
          fallbackQueryFactory: () =>
              _StubQuery(onGet: () async => fallbackSnap),
        );

        final _StubFirestore db = _StubFirestore(
          collections: <String, _StubCollectionRef>{
            'children': _StubCollectionRef(
              docs: <String, _StubDocRef>{
                'child_1': _StubDocRef(
                  id: 'child_1',
                  subcollections: <String, _StubCollectionRef>{
                    'quick_notes': quickNotesCol,
                  },
                ),
              },
            ),
          },
        );

        final ApiResultStatus<List<QuickNoteModel>> result = await TodayLogRepo
            .instance
            .getSharedFamilyNotes('child_1', firestore: db);

        expect(result, isA<Data<List<QuickNoteModel>>>());
        final List<QuickNoteModel> notes =
            (result as Data<List<QuickNoteModel>>).data;
        expect(notes.length, 1);
        expect(notes.first.id, 'q_shared');
        expect(notes.first.note, 'Shared handover update');
      },
    );

    test(
      'OfflineSyncRepo.syncQueuedExpertQuestion handles existing doc permission-denied vs missing doc failure',
      () async {
        final _StubDocRef alreadyExistsDoc = _StubDocRef(
          id: 'q_existing',
          existsOnGet: true,
          onSet: (Map<String, dynamic> _, SetOptions? __) =>
              throw FirebaseException(
                plugin: 'cloud_firestore',
                code: 'permission-denied',
                message: 'Missing or insufficient permissions.',
              ),
        );
        final _StubDocRef invalidCreateDoc = _StubDocRef(
          id: 'q_invalid',
          existsOnGet: false,
          onSet: (Map<String, dynamic> _, SetOptions? __) =>
              throw FirebaseException(
                plugin: 'cloud_firestore',
                code: 'permission-denied',
                message: 'Missing or insufficient permissions.',
              ),
        );

        final _StubFirestore db = _StubFirestore(
          collections: <String, _StubCollectionRef>{
            'expert_questions': _StubCollectionRef(
              docs: <String, _StubDocRef>{
                'q_existing': alreadyExistsDoc,
                'q_invalid': invalidCreateDoc,
              },
            ),
          },
        );

        await OfflineSyncRepo.instance.syncQueuedExpertQuestion(
          questionId: 'q_existing',
          payload: <String, dynamic>{'questionText': 'Already created'},
          firestore: db,
        );

        await expectLater(
          OfflineSyncRepo.instance.syncQueuedExpertQuestion(
            questionId: 'q_invalid',
            payload: <String, dynamic>{'questionText': 'Invalid'},
            firestore: db,
          ),
          throwsA(isA<FirebaseException>()),
        );
      },
    );

    test(
      'AskExpertRepo.syncQuestionsFromRemote syncs cleared answerSummary and reviewer edits',
      () async {
        final DateTime submittedAt = DateTime(2026, 12, 10, 9);
        final List<ExpertQuestionItem> seed = <ExpertQuestionItem>[
          ExpertQuestionItem(
            questionId: 'q_edit',
            topicLabel: 'Sleep',
            questionText: 'Why does bedtime keep drifting later?',
            submittedAt: submittedAt,
            status: ExpertQuestionStatus.reviewed,
            expectedReplyWindow: 'within 1 working day*',
            answerSummary: 'Old draft answer',
            reviewedBy: 'Initial reviewer',
          ),
        ];
        await preferences.putString(
          'ask_expert_my_questions_v1_parent_1',
          jsonEncode(seed.map((ExpertQuestionItem e) => e.toMap()).toList()),
        );

        final _StubQuerySnapshot remoteSnap = _StubQuerySnapshot(
          <QueryDocumentSnapshot<Map<String, dynamic>>>[
            _StubQueryDocSnapshot('q_edit', <String, dynamic>{
              'questionId': 'q_edit',
              'topicLabel': 'Sleep',
              'questionText': 'Why does bedtime keep drifting later?',
              'submittedAt': submittedAt.toIso8601String(),
              'status': 'reviewed',
              'expectedReplyWindow': 'within 1 working day*',
              'answerSummary': '',
              'reviewedBy': 'Dr. Ananya',
              'uid': 'parent_1',
            }),
          ],
        );

        final _StubFirestore db = _StubFirestore(
          collections: <String, _StubCollectionRef>{
            'users': _StubCollectionRef(
              docs: <String, _StubDocRef>{
                'parent_1': _StubDocRef(id: 'parent_1', existsOnGet: false),
              },
            ),
            'expert_questions': _StubCollectionRef(
              whereQueryFactory: () =>
                  _StubQuery(onGet: () async => remoteSnap),
            ),
          },
        );

        final List<ExpertQuestionItem> synced = await AskExpertRepo.instance
            .syncQuestionsFromRemote(firestore: db, uidOverride: 'parent_1');

        expect(synced.length, 1);
        expect(synced.first.answerSummary, isEmpty);
        expect(synced.first.reviewedBy, 'Dr. Ananya');
      },
    );

    testWidgets(
      'BrainyConversationScreen renders fallback cleanly when local image files do not exist',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final _StubBrainyConversationCubit cubit =
            _StubBrainyConversationCubit();
        cubit.changeProps(
          selectedImagePaths: <String>['/non/existent/draft_photo.jpg'],
          messages: <BrainyMessage>[
            BrainyMessage(
              id: 'msg_1',
              type: MessageType.user,
              chipTitle: 'You asked',
              headline: 'Check this rash photo',
              imageLocalPaths: <String>['/non/existent/chat_photo.jpg'],
            ),
          ],
          isTyping: false,
        );

        await tester.pumpWidget(
          wrapWidget(
            const BrainyConversationScreen(),
            brainyConversationCubit: cubit,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.broken_image_outlined), findsNWidgets(2));
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await cubit.close();
      },
    );
  });
}

class _StubBrainyConversationCubit extends BrainyConversationCubit {
  @override
  Future<void> init({
    String? conversationId,
    String? initialChat,
    File? initialAudioFile,
    String? topic,
    String? attachedContext,
    bool? autoSpeak,
    bool hasInitialAttachments = false,
  }) async {}
}

class _StubFirestore implements FirebaseFirestore {
  _StubFirestore({Map<String, _StubCollectionRef>? collections})
    : _collections = collections ?? <String, _StubCollectionRef>{};

  final Map<String, _StubCollectionRef> _collections;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _collections[collectionPath] ?? _StubCollectionRef();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubCollectionRef implements CollectionReference<Map<String, dynamic>> {
  _StubCollectionRef({
    Map<String, _StubDocRef>? docs,
    this.whereQueryFactory,
    this.fallbackQueryFactory,
  }) : _docs = docs ?? <String, _StubDocRef>{};

  final Map<String, _StubDocRef> _docs;
  final _StubQuery Function()? whereQueryFactory;
  final _StubQuery Function()? fallbackQueryFactory;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    if (path != null && _docs.containsKey(path)) {
      return _docs[path]!;
    }
    return _StubDocRef(id: path ?? 'generated');
  }

  @override
  Query<Map<String, dynamic>> orderBy(Object field, {bool descending = false}) {
    if (fallbackQueryFactory != null) {
      return fallbackQueryFactory!();
    }
    return _StubQuery();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #where && whereQueryFactory != null) {
      return whereQueryFactory!();
    }
    return super.noSuchMethod(invocation);
  }
}

class _StubQuery implements Query<Map<String, dynamic>> {
  _StubQuery({this.onGet});

  final Future<QuerySnapshot<Map<String, dynamic>>> Function()? onGet;

  @override
  Query<Map<String, dynamic>> orderBy(Object field, {bool descending = false}) {
    return this;
  }

  @override
  Query<Map<String, dynamic>> limit(int limit) {
    return this;
  }

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) async {
    if (onGet != null) {
      return onGet!();
    }
    return _StubQuerySnapshot(<QueryDocumentSnapshot<Map<String, dynamic>>>[]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #where) {
      return this;
    }
    return super.noSuchMethod(invocation);
  }
}

class _StubDocRef implements DocumentReference<Map<String, dynamic>> {
  _StubDocRef({
    required this.id,
    this.existsOnGet = false,
    Map<String, _StubCollectionRef>? subcollections,
    this.onSet,
  }) : _subcollections = subcollections ?? <String, _StubCollectionRef>{};

  @override
  final String id;
  final bool existsOnGet;
  final Map<String, _StubCollectionRef> _subcollections;
  final Future<void> Function(Map<String, dynamic> data, SetOptions? options)?
  onSet;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _subcollections[collectionPath] ?? _StubCollectionRef();
  }

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    return _StubDocSnapshot(id: id, exists: existsOnGet);
  }

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    if (onSet != null) {
      await onSet!(data, options);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubQuerySnapshot implements QuerySnapshot<Map<String, dynamic>> {
  _StubQuerySnapshot(this.docs);

  @override
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubQueryDocSnapshot
    implements QueryDocumentSnapshot<Map<String, dynamic>> {
  _StubQueryDocSnapshot(this.id, this._data);

  @override
  final String id;
  final Map<String, dynamic> _data;

  @override
  bool get exists => true;

  @override
  DocumentReference<Map<String, dynamic>> get reference => _StubDocRef(id: id);

  @override
  Map<String, dynamic> data() => _data;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubDocSnapshot implements DocumentSnapshot<Map<String, dynamic>> {
  _StubDocSnapshot({required this.id, required this.exists, this._data});

  @override
  final String id;
  @override
  final bool exists;
  final Map<String, dynamic>? _data;

  @override
  Map<String, dynamic>? data() => _data;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubCareTimelineCubit extends CareTimelineCubit {
  @override
  Future<void> init({bool syncSchedule = true}) async {}
}
