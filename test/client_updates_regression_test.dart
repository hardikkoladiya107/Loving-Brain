import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/co_parent_invitation_helpers.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/ai_repo.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/brainy_ai/bloc/brainy_voice_cubit.dart';
import 'package:loving_brain/ui/brainy_ai/sheets/brainy_voice_sheet.dart';
import 'package:loving_brain/ui/brainy_conversation/bloc/brainy_conversation_cubit.dart';
import 'package:loving_brain/ui/brainy_conversation/bloc/brainy_conversation_state.dart';
import 'package:loving_brain/ui/brainy_conversation/brainy_conversation_screen.dart';
import 'package:loving_brain/ui/brainy_home/bloc/brainy_home_cubit.dart';
import 'package:loving_brain/ui/brainy_home/brainy_home_screen.dart';
import 'package:loving_brain/ui/family_menu/bloc/family_menu_cubit.dart';
import 'package:loving_brain/ui/family_menu/family_menu_screen.dart';
import 'package:loving_brain/ui/family_sharing_consent/bloc/family_sharing_consent_cubit.dart';
import 'package:loving_brain/ui/family_sharing_consent/family_sharing_consent_screen.dart';
import 'package:loving_brain/ui/invite_caregiver/bloc/invite_caregiver_cubit.dart';
import 'package:loving_brain/ui/invite_caregiver/invite_caregiver_screen.dart';
import 'package:loving_brain/ui/invite_caregiver/sheets/invite_method_chooser_sheet.dart';
import 'package:loving_brain/ui/widget/app_check_tile.dart';
import 'package:loving_brain/ui/invite_respond/bloc/invite_respond_cubit.dart';
import 'package:loving_brain/ui/invite_respond/invite_respond_screen.dart';
import 'package:loving_brain/ui/membership/bloc/membership_cubit.dart';
import 'package:loving_brain/ui/membership/membership_screen.dart';
import 'package:loving_brain/ui/onboarding/bloc/onboarding_cubit.dart';
import 'package:loving_brain/ui/parent_profile_v2/bloc/parent_profile_v2_cubit.dart';
import 'package:loving_brain/ui/parent_profile_v2/parent_profile_screen.dart';
import 'package:loving_brain/ui/programs/bloc/short_program_cubit.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/today_screen.dart';
import 'package:loving_brain/ui/today_screen/widgets/doctor_intro_video_card.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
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
    PilotConfigRepo.instance.resetToDefaults();
    PilotFeatureFlags.instance.resetToPilotDefaults();
    CarePartnerAnalytics.instance.clearRecordedForTest();
    await preferences.saveUserModel(
      UserModel(
        uid: 'parent_test_1',
        email: 'parent@example.com',
        parentName: 'Aswin',
      ),
    );
  });

  group('6-char Partner Share Code Co-Parenting', () {
    test('normalizeInviteCodeOrId normalizes short codes and invite URLs', () {
      expect(
        CoParentInvitationHelpers.normalizeInviteCodeOrId(' 947-dff '),
        equals('947DFF'),
      );
      expect(
        CoParentInvitationHelpers.normalizeInviteCodeOrId(
          'https://www.lovingbrain.com/invite/947dff',
        ),
        equals('947DFF'),
      );
      expect(
        CoParentInvitationHelpers.normalizeInviteCodeOrId(
          'https://lovingbrain.com/invite/inv_abc123',
        ),
        equals('inv_abc123'),
      );
    });

    testWidgets(
      'InviteMethodChooserSheet presents 6-char code and email/phone options and returns user selection',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        InviteMethodSelection? selected;
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) => MaterialApp(
              builder: EasyLoading.init(),
              home: Builder(
                builder: (BuildContext context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        selected = await showInviteMethodChooserSheet(
                          context,
                          showEnterPartnerCodeLink: true,
                        );
                      },
                      child: const Text('Open chooser'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open chooser'));
        await tester.pumpAndSettle();

        expect(find.text('How would you like to invite?'), findsOneWidget);
        expect(find.text('Share a 6-character code'), findsOneWidget);
        expect(find.text('Invite by email or phone'), findsOneWidget);
        expect(
          find.text("Already have a partner's code? Enter code"),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Share a 6-character code'));
        await tester.pumpAndSettle();
        expect(selected, equals(InviteMethodSelection.code));

        await tester.tap(find.text('Open chooser'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Invite by email or phone'));
        await tester.pumpAndSettle();
        expect(selected, equals(InviteMethodSelection.direct));
      },
    );

    testWidgets(
      'Dedicated Code & Direct invite screens both render Role and What can they access AppCheckTiles without overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final _StubInviteCaregiverCubit codeCubit = _StubInviteCaregiverCubit()
          ..selectRole('Partner');
        addTearDown(codeCubit.close);

        await tester.pumpWidget(
          BlocProvider<InviteCaregiverCubit>.value(
            value: codeCubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: const InviteCaregiverScreen(
                  mode: InviteCaregiverMode.code,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Invite by code'), findsOneWidget);
        expect(find.text('Parenting is a team sport'), findsOneWidget);
        expect(find.text('Share invite'), findsOneWidget);
        expect(find.text('What can they access?'), findsOneWidget);
        expect(find.byType(AppCheckTile), findsNWidgets(8));
        expect(find.text("I have my partner's code"), findsNothing);
        expect(find.text('Phone number or email'), findsNothing);
        // Health updates is OFF by default for Partner (never full access).
        expect(codeCubit.state.allowHealth, isFalse);
        expect(codeCubit.state.allowSleep, isTrue);

        // Switching to Grandparent applies restricted defaults right on Code Invite screen.
        await tester.ensureVisible(find.text('Grandparent'));
        await tester.tap(find.text('Grandparent'));
        await tester.pumpAndSettle();
        expect(codeCubit.state.selectedRole, equals('Grandparent'));
        expect(codeCubit.state.allowSleep, isTrue);
        expect(codeCubit.state.allowFeeding, isFalse);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        final _StubInviteCaregiverCubit directCubit =
            _StubInviteCaregiverCubit()..selectRole('Partner');
        addTearDown(directCubit.close);

        await tester.pumpWidget(
          BlocProvider<InviteCaregiverCubit>.value(
            value: directCubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: const InviteCaregiverScreen(
                  mode: InviteCaregiverMode.direct,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Invite by email or phone'), findsOneWidget);
        expect(find.text('Send a personal invite'), findsOneWidget);
        expect(find.text('Phone number or email'), findsOneWidget);
        expect(find.text('What can they access?'), findsOneWidget);
        expect(find.byType(AppCheckTile), findsNWidgets(8));
        expect(find.text('Parenting is a team sport'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'InviteCaregiverScreen renders 6-char spaced code Copy pill, retry error state, and non-primary notice cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final _StubInviteCaregiverCubit cubit = _StubInviteCaregiverCubit()
          ..changeProps(
            childName: 'Mia',
            partnerInviteCode: '947DFF',
            isPrimaryParent: true,
          );
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<InviteCaregiverCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: const InviteCaregiverScreen(
                  mode: InviteCaregiverMode.code,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('9 4 7 D F F'), findsOneWidget);
        expect(find.text('Copy'), findsOneWidget);
        expect(find.text('Generate new code'), findsOneWidget);
        expect(
          cubit.buildShareMessage(),
          contains('https://www.lovingbrain.com/invite/947DFF'),
        );
        expect(cubit.buildShareMessage(), contains('947DFF'));

        cubit.changeProps(
          partnerInviteCode: '',
          codeError: 'Partner code service is temporarily unavailable.',
          isPrimaryParent: true,
        );
        await tester.pumpAndSettle();
        expect(find.text('Retry'), findsOneWidget);
        expect(
          find.text('Partner code service is temporarily unavailable.'),
          findsOneWidget,
        );
        expect(find.text('Invite by email or phone instead'), findsOneWidget);

        cubit.changeProps(
          isPrimaryParent: false,
          codeError:
              'Only the primary parent can share an invite code for Mia.',
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Only the primary parent can share an invite code for Mia.',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'FamilyMenuScreen Invite a caregiver flow opens bottom sheet chooser (after consent if needed) and routes to dedicated screens cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        SharedPreferences.setMockInitialValues(<String, Object>{
          SharedPreference.isLogin: true,
          SharedPreference.isFamilyConsentGranted: true,
          SharedPreference.user: json.encode(
            UserModel(
              uid: 'parent_1',
              email: 'parent@example.com',
            ).toJson(forConvert: true),
          ),
        });
        await SharedPreference.init(forceRefresh: true);

        final _StubInviteCaregiverCubit stubInviteCubit =
            _StubInviteCaregiverCubit();
        addTearDown(stubInviteCubit.close);

        final GoRouter router = GoRouter(
          initialLocation: RoutePaths.familyMenu,
          routes: <RouteBase>[
            GoRoute(
              path: RoutePaths.familyMenu,
              builder: (_, _) => const FamilyMenuScreen(),
            ),
            GoRoute(
              path: RoutePaths.familySharingConsent,
              builder: (_, GoRouterState state) {
                final dynamic extra = state.extra;
                final bool returnResult =
                    extra is Map<String, dynamic> &&
                    extra['returnResultOnContinue'] == true;
                return FamilySharingConsentScreen(
                  returnResultOnContinue: returnResult,
                );
              },
            ),
            GoRoute(
              path: RoutePaths.inviteCaregiverCode,
              builder: (_, _) =>
                  const InviteCaregiverScreen(mode: InviteCaregiverMode.code),
            ),
            GoRoute(
              path: RoutePaths.inviteCaregiverDirect,
              builder: (_, _) =>
                  const InviteCaregiverScreen(mode: InviteCaregiverMode.direct),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<FamilyMenuCubit>(create: (_) => FamilyMenuCubit()),
              BlocProvider<FamilySharingConsentCubit>(
                create: (_) => FamilySharingConsentCubit(),
              ),
              BlocProvider<InviteCaregiverCubit>.value(value: stubInviteCubit),
            ],
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp.router(
                routerConfig: router,
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Scenario 1: Consent already granted -> directly shows Bottom Sheet on Manage family
        expect(find.text('Manage family'), findsOneWidget);
        await tester.tap(find.text('Invite a caregiver'));
        await tester.pumpAndSettle();

        expect(find.text('How would you like to invite?'), findsOneWidget);
        expect(find.text('Share a 6-character code'), findsOneWidget);
        expect(find.text('Invite by email or phone'), findsOneWidget);
        expect(
          find.text("Already have a partner's code? Enter code"),
          findsNothing,
        );

        await tester.tap(find.text('Share a 6-character code'));
        await tester.pumpAndSettle();
        expect(find.text('Invite by code'), findsOneWidget);
        expect(find.text('What can they access?'), findsOneWidget);

        // Scenario 2: Fresh consent false -> Continue pops to Manage family -> shows Chooser -> Direct Invite
        await preferences.putBool(
          SharedPreference.isFamilyConsentGranted,
          false,
        );
        router.go(RoutePaths.familyMenu);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Invite a caregiver'));
        await tester.pumpAndSettle();
        expect(find.text('Before you invite someone'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('How would you like to invite?'), findsOneWidget);

        await tester.tap(find.text('Invite by email or phone'));
        await tester.pumpAndSettle();
        expect(find.text('Invite by email or phone'), findsOneWidget);
        expect(find.text('Send a personal invite'), findsOneWidget);
        expect(find.text('What can they access?'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'InviteCaregiverScreen Direct mode blocks non-primary parent with direct invite message',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final _StubInviteCaregiverCubit cubit = _StubInviteCaregiverCubit()
          ..changeProps(
            childName: 'Mia',
            isPrimaryParent: false,
            codeError:
                'Only the primary parent can share an invite code for Mia.',
          );
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<InviteCaregiverCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: const InviteCaregiverScreen(
                  mode: InviteCaregiverMode.direct,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Only the primary parent can invite caregivers for Mia.'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Only the primary parent can share an invite code for Mia.',
          ),
          findsNothing,
        );
        expect(await cubit.sendInvite(), isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'InviteRespondScreen displays error recovery actions cleanly on invalid partner code',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final _StubInviteRespondCubit respondCubit = _StubInviteRespondCubit()
          ..changeProps(
            invitationId: 'XYZ999',
            isLoadingPreview: false,
            previewError: 'This invitation link is invalid or has expired.',
          );
        addTearDown(respondCubit.close);

        await tester.pumpWidget(
          BlocProvider<InviteRespondCubit>.value(
            value: respondCubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: const InviteRespondScreen(invitationId: 'XYZ999'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Unable to load invite'), findsOneWidget);
        expect(find.text('Try another code'), findsOneWidget);
        expect(find.text('Go back'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'OnboardingCubit.refreshLinkedChildState skips child step once partner invite attaches child',
      () async {
        final OnboardingCubit cubit = OnboardingCubit();
        cubit.init();
        expect(cubit.skipChildSetup, isFalse);
        expect(cubit.state.totalPages, equals(2));

        // When no child is attached yet, calling refreshLinkedChildState keeps 2 pages.
        cubit.refreshLinkedChildState(
          userOverride: UserModel(
            uid: 'partner_uid_2',
            email: 'partner2@example.com',
            isOnboardingCompleted: false,
          ),
        );
        expect(cubit.skipChildSetup, isFalse);
        expect(cubit.state.totalPages, equals(2));

        // Advance to page 1 (About your child) and simulate accepting a partner invite.
        cubit.changeProps(currentPage: 1);
        cubit.refreshLinkedChildState(hasLinkedChildOverride: true);
        expect(cubit.skipChildSetup, isTrue);
        expect(cubit.state.totalPages, equals(1));
        expect(cubit.state.currentPage, equals(0));

        await cubit.close();
      },
    );
  });

  group('Subscription UI Preview & Unlocked Features', () {
    test(
      'ShortProgramCubit keeps full lessons unlocked when billing flag is off',
      () {
        expect(PilotFeatureFlags.instance.enablePaidSubscriptions, isFalse);
        final ShortProgramCubit cubit = ShortProgramCubit();
        cubit.init('thyroid_health');
        expect(cubit.state.hasFullAccess, isTrue);
        cubit.close();
      },
    );

    testWidgets(
      'Profile and Membership show subscription UI without activating billing',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ParentProfileV2Cubit>(
                create: (_) => ParentProfileV2Cubit(),
              ),
              BlocProvider<MembershipCubit>(create: (_) => MembershipCubit()),
            ],
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: const ParentProfileScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Unlock LovingBrain Plus'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Unlock LovingBrain Plus'), findsOneWidget);
        expect(find.text('Coming soon'), findsOneWidget);
        expect(find.text('Explore LovingBrain Plus benefits'), findsOneWidget);
        // Never show a second redundant "Your membership" row pointing to the
        // same page alongside the "Unlock LovingBrain Plus" banner.
        expect(find.text('Your membership'), findsNothing);
        await tester.scrollUntilVisible(
          find.text('Invite Partner'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Invite Partner'), findsOneWidget);

        // When paid subscriptions are live AND the user is an active Plus
        // subscriber, swap the upsell banner for the "Your membership" tile.
        addTearDown(() async {
          PilotFeatureFlags.instance.configure(paidSubscriptions: false);
          await MembershipRepo.instance.saveState(const MembershipStateData());
        });
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        PilotFeatureFlags.instance.configure(paidSubscriptions: true);
        await MembershipRepo.instance.saveState(
          MembershipStateData(
            tier: SubscriptionTier.lovingBrainPlus,
            nextRenewalAt: DateTime.now().add(const Duration(days: 20)),
          ),
        );
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ParentProfileV2Cubit>(
                create: (_) => ParentProfileV2Cubit(),
              ),
              BlocProvider<MembershipCubit>(create: (_) => MembershipCubit()),
            ],
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: const ParentProfileScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Your membership'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Your membership'), findsOneWidget);
        expect(find.text('Unlock LovingBrain Plus'), findsNothing);
        PilotFeatureFlags.instance.configure(paidSubscriptions: false);
        await MembershipRepo.instance.saveState(const MembershipStateData());

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        await tester.pumpWidget(
          BlocProvider<MembershipCubit>(
            create: (_) => MembershipCubit(),
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: const MembershipScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('LovingBrain Plus'), findsOneWidget);
        expect(
          find.textContaining('Billing is not active yet'),
          findsOneWidget,
        );
      },
    );
  });

  group('Today Screen Rest Together & Doctor Intro Video', () {
    testWidgets(
      'TodayScreen shows Rest Together & Doctor Intro video for both Normal and Care Pass users and respects doctorIntroEnabled',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final _StubTodayCubit normalCubit = _StubTodayCubit()
          ..changeProps(
            activeChildId: 'c1',
            childName: 'Manomi',
            parentName: 'Aswin',
            hasSleepLogs: true,
            showSupportOffer: true,
            sleepForecastStart: '7:45 PM',
            sleepForecastEnd: '8:15 PM',
            bedtimeEstimate: '8:00 PM',
            carePartnerSnapshot: const CarePartnerSnapshot(
              carePass: CarePassModel(
                familyId: 'fam_1',
                passType: CarePassType.directFree,
                status: CarePassStatus.directFree,
              ),
            ),
          );
        addTearDown(normalCubit.close);

        await tester.pumpWidget(
          BlocProvider<TodayCubit>.value(
            value: normalCubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: const TodayScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Rest Together'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Rest Together'), findsOneWidget);
        expect(find.text('₹5,499'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('A welcome from our doctor'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('A welcome from our doctor'), findsOneWidget);
        expect(find.text('0:10'), findsOneWidget);
        expect(
          PilotConfigRepo.instance.activeConfig.doctorIntroVideoUrl,
          contains('lovingbrain_doctor_welcome.mp4'),
        );

        await tester.tap(find.text('Not now'));
        await tester.pumpAndSettle();
        expect(find.text('Rest Together'), findsNothing);
        expect(find.text('A welcome from our doctor'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        // Care Pass user also sees both Rest Together and Doctor Intro
        final _StubTodayCubit carePassCubit = _StubTodayCubit()
          ..changeProps(
            activeChildId: 'c2',
            childName: 'Manomi',
            parentName: 'Aswin',
            hasSleepLogs: true,
            showSupportOffer: true,
            sleepForecastStart: '7:45 PM',
            sleepForecastEnd: '8:15 PM',
            bedtimeEstimate: '8:00 PM',
            carePartnerSnapshot: CarePartnerSnapshot(
              clinicPartner: const ClinicPartnerModel(
                clinicPartnerId: 'clinic_1',
                name: "Dr. Arun's Child Care Clinic",
                location: 'Kakkanad, Kochi',
              ),
              carePass: CarePassModel(
                familyId: 'fam_2',
                passType: CarePassType.clinicSponsored,
                status: CarePassStatus.active,
                expiresAt: DateTime.now().add(const Duration(days: 60)),
              ),
            ),
          );
        addTearDown(carePassCubit.close);

        await tester.pumpWidget(
          BlocProvider<TodayCubit>.value(
            value: carePassCubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: const TodayScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('A welcome from our doctor'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Rest Together'), findsOneWidget);
        expect(find.text('A welcome from our doctor'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        // Disabled doctorIntroEnabled hides DoctorIntroVideoCard cleanly
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) => const MaterialApp(
              home: Scaffold(
                body: DoctorIntroVideoCard(
                  configOverride: MembershipConfig(doctorIntroEnabled: false),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('A welcome from our doctor'), findsNothing);
      },
    );
  });

  group('Brainy AI Voice Input & Voice Output', () {
    test(
      'BrainyVoiceCubit edits transcript and persists autoSpeak toggle',
      () async {
        final BrainyVoiceCubit cubit = BrainyVoiceCubit();
        expect(cubit.state.autoSpeakReply, isTrue);

        cubit.setPreviewText('How do I settle overtired naps?');
        expect(
          cubit.state.previewText,
          equals('How do I settle overtired naps?'),
        );

        cubit.toggleAutoSpeakReply();
        expect(cubit.state.autoSpeakReply, isFalse);
        expect(
          preferences.getBool(SharedPreference.brainyVoiceOutputAutoSpeak),
          isFalse,
        );

        await cubit.close();
      },
    );

    test(
      'BrainyConversationCubit synthesizes, plays, toggles and stops voice output',
      () async {
        final Directory tempDir = Directory.systemTemp.createTempSync(
          'brainy_tts_',
        );
        addTearDown(() => tempDir.deleteSync(recursive: true));
        final File fakeAudio = File('${tempDir.path}/sample.mp3')
          ..writeAsBytesSync(<int>[1, 2, 3]);

        final BrainyConversationCubit cubit = BrainyConversationCubit();
        final List<String> spokenTexts = <String>[];
        int playCalls = 0;

        cubit.speechSynthesizerOverride = ({required String text}) async {
          spokenTexts.add(text);
          return ApiResultStatus<File>.data(data: fakeAudio);
        };
        cubit.speechPlaybackOverride = (File file) async {
          playCalls += 1;
        };

        await cubit.init(autoSpeak: true);
        expect(cubit.state.voiceOutputEnabled, isTrue);

        final BrainyMessage msg = BrainyMessage(
          id: 'ai_1',
          type: MessageType.aiInfo,
          chipTitle: 'What may be happening',
          headline: 'Overtiredness builds quickly late afternoon',
          subtext: 'Offer a calm dimly lit wind-down 20 minutes early.',
        );

        await cubit.speakMessage(msg);
        expect(spokenTexts.length, equals(1));
        expect(
          spokenTexts.first,
          equals(
            'Overtiredness builds quickly late afternoon. Offer a calm dimly lit wind-down 20 minutes early.',
          ),
        );
        expect(playCalls, equals(1));
        expect(cubit.state.isSpeakingResponse, isTrue);
        expect(cubit.state.speakingMessageId, equals('ai_1'));

        // Tapping again on same message stops speaking
        await cubit.speakMessage(msg);
        expect(cubit.state.isSpeakingResponse, isFalse);
        expect(cubit.state.speakingMessageId, isNull);

        await cubit.toggleVoiceOutput();
        expect(cubit.state.voiceOutputEnabled, isFalse);

        await cubit.close();
      },
    );

    testWidgets(
      'BrainyHomeScreen and BrainyConversationScreen render voice input and output controls cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          BlocProvider<BrainyHomeCubit>(
            create: (_) => BrainyHomeCubit(),
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: const BrainyHomeScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ask by voice'), findsOneWidget);
        expect(find.textContaining('Voice replies:'), findsOneWidget);
        expect(find.text('Ask Brainy...'), findsOneWidget);
        expect(find.text('How to handle evening meltdowns?'), findsOneWidget);
        final Rect thirdCardRect = tester.getRect(
          find.text('How to handle evening meltdowns?'),
        );
        final Rect askVoiceRect = tester.getRect(find.text('Ask by voice'));
        expect(
          thirdCardRect.bottom,
          lessThanOrEqualTo(askVoiceRect.top),
          reason:
              'All 3 suggested cards must stay completely visible above the composer without overlapping Ask by voice',
        );
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        final BrainyConversationCubit convCubit = BrainyConversationCubit();
        convCubit.changeProps(
          voiceOutputEnabled: true,
          messages: <BrainyMessage>[
            BrainyMessage(
              id: 'u1',
              type: MessageType.user,
              chipTitle: 'You asked',
              headline: 'Why is bedtime harder lately?',
            ),
            BrainyMessage(
              id: 'a1',
              type: MessageType.aiInfo,
              chipTitle: 'What may be happening',
              headline: 'Evening wind-down shifted slightly',
              subtext: 'Try a steady 15-minute bedtime cue tonight.',
            ),
          ],
        );

        await tester.pumpWidget(
          BlocProvider<BrainyConversationCubit>.value(
            value: convCubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: const BrainyConversationScreen(autoSpeak: true),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Voice: On'), findsOneWidget);
        expect(find.text('Listen'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        unawaited(convCubit.close());
      },
    );

    test(
      'BrainyHomeCubit serves tailored questions for all visible topics and guards photo/typing edges',
      () async {
        final BrainyHomeCubit homeCubit = BrainyHomeCubit();
        await homeCubit.init();

        for (final String topic in <String>[
          'Sleep',
          'Behaviour',
          'Mood',
          'Health',
          'General',
        ]) {
          homeCubit.setTopic(topic);
          expect(homeCubit.state.selectedTopic, equals(topic));
          expect(homeCubit.state.suggestedQuestions.length, equals(3));
          if (topic == 'Mood') {
            expect(homeCubit.state.suggestedQuestions.first, contains('fussy'));
          } else if (topic == 'Health') {
            expect(
              homeCubit.state.suggestedQuestions.first,
              contains('unwell'),
            );
          } else if (topic == 'General') {
            expect(
              homeCubit.state.suggestedQuestions.first,
              contains('rhythm'),
            );
          }
        }
        await homeCubit.close();

        final BrainyConversationCubit photoCubit = BrainyConversationCubit();
        await photoCubit.init(hasInitialAttachments: true);
        expect(photoCubit.state.messages.length, equals(1));
        expect(
          photoCubit.state.messages.first.headline,
          equals('Ask Brainy about your photo'),
        );

        // Concurrent send while isTyping is true is ignored cleanly.
        photoCubit.changeProps(isTyping: true);
        final int beforeCount = photoCubit.state.messages.length;
        await photoCubit.sendMessage('Duplicate rapid tap');
        expect(photoCubit.state.messages.length, equals(beforeCount));
        await photoCubit.close();
      },
    );

    test(
      'AiRepo.createResponse fails cleanly instead of sending Voice note placeholder when transcription fails',
      () async {
        final File missingAudio = File(
          '/tmp/missing_voice_${DateTime.now().millisecondsSinceEpoch}.m4a',
        );
        final ApiResultStatus res = await AiRepo.instance.createResponse(
          conversationId: 'conv_voice_fail',
          messageText: 'Voice note',
          audioFile: missingAudio,
          forceTranscribeAudio: true,
        );
        expect(res, isA<Error<dynamic>>());
      },
    );

    test(
      'BrainyConversationCubit clearDraft(sessionToken) only clears matching active session',
      () async {
        final BrainyConversationCubit cubit = BrainyConversationCubit();
        final int oldToken = cubit.reserveSessionToken();
        final int newToken = cubit.reserveSessionToken();
        cubit.addSelectedImages(<String>['/tmp/sample.jpg']);
        expect(cubit.state.selectedImagePaths, isNotEmpty);

        // Stale route disposal must not wipe the newer session's draft.
        cubit.clearDraft(sessionToken: oldToken);
        expect(cubit.state.selectedImagePaths, isNotEmpty);

        cubit.clearDraft(sessionToken: newToken);
        expect(cubit.state.selectedImagePaths, isEmpty);
        await cubit.close();
      },
    );

    testWidgets(
      'BrainyVoiceSheet shows Try again on mic failure and requires text when transcription fails',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final _StubBrainyVoiceCubit voiceCubit = _StubBrainyVoiceCubit();
        voiceCubit.changeProps(
          recordingFailed: true,
          errorMessage: 'Microphone permission needed',
        );

        String? sentText;
        bool? sentAutoSpeak;

        await tester.pumpWidget(
          BlocProvider<BrainyVoiceCubit>.value(
            value: voiceCubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                builder: EasyLoading.init(),
                home: Scaffold(
                  body: BrainyVoiceSheet(
                    topic: 'Sleep',
                    initialAutoSpeak: true,
                    onSendVoiceQuestion:
                        (
                          File? file,
                          String transcriptText,
                          Duration duration,
                          bool autoSpeakReply,
                        ) {
                          sentText = transcriptText;
                          sentAutoSpeak = autoSpeakReply;
                        },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Microphone unavailable'), findsOneWidget);
        expect(find.widgetWithText(AppButton, 'Try again'), findsOneWidget);

        // Transition to failed transcription awaiting review
        final Directory tempDir = Directory.systemTemp.createTempSync(
          'brainy_sheet_test_',
        );
        addTearDown(() => tempDir.deleteSync(recursive: true));
        final File fakeAudio = File('${tempDir.path}/clip.m4a')
          ..writeAsBytesSync(<int>[1, 2, 3, 4]);

        voiceCubit.changeProps(
          recordingFailed: false,
          isRecording: false,
          isProcessing: false,
          awaitingConfirm: true,
          transcriptionFailed: true,
          recordedFile: fakeAudio,
          previewText: '',
          errorMessage: 'Voice service is temporarily unavailable.',
        );
        await tester.pump();

        expect(find.text('Could not transcribe audio'), findsOneWidget);
        expect(find.widgetWithText(AppButton, 'Record again'), findsOneWidget);
        final AppButton disabledAskBtn = tester.widget<AppButton>(
          find.widgetWithText(AppButton, 'Ask Brainy'),
        );
        expect(disabledAskBtn.onTap, isNull);

        // Typing question updates state and enables Ask Brainy
        await tester.enterText(
          find.byType(TextField),
          'Why is he waking at 5 AM?',
        );
        await tester.pump();

        expect(find.text('Ready to ask Brainy'), findsOneWidget);
        final AppButton enabledAskBtn = tester.widget<AppButton>(
          find.widgetWithText(AppButton, 'Ask Brainy'),
        );
        expect(enabledAskBtn.onTap, isNotNull);
        enabledAskBtn.onTap!();
        await tester.pump();

        expect(sentText, equals('Why is he waking at 5 AM?'));
        expect(sentAutoSpeak, isTrue);

        await voiceCubit.close();
      },
    );
  });
}

class _StubBrainyVoiceCubit extends BrainyVoiceCubit {
  @override
  Future<void> init({String? topic, bool? initialAutoSpeak}) async {}
}

class _StubTodayCubit extends TodayCubit {
  @override
  Future<void> init({bool forceRefresh = false}) async {}
}

class _StubInviteCaregiverCubit extends InviteCaregiverCubit {
  @override
  void init({bool loadPartnerCode = true}) {}

  @override
  Future<String> loadOrCreatePartnerCode({
    bool forceNew = false,
    bool silentSync = false,
  }) async {
    return state.partnerInviteCode;
  }
}

class _StubInviteRespondCubit extends InviteRespondCubit {
  @override
  void init({required String invitationId}) {}

  @override
  Future<void> loadPreview() async {}
}
