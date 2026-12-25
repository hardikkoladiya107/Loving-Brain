import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/location_data_model.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/provider.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/pilot_config_repo.dart';
import 'package:loving_brain/ui/after_reflection/after_reflection_screen.dart';
import 'package:loving_brain/ui/behaviour_pattern/behaviour_pattern_screen.dart';
import 'package:loving_brain/ui/brainy_history/brainy_history_screen.dart';
import 'package:loving_brain/ui/brainy_saved_guidance/brainy_saved_guidance_screen.dart';
import 'package:loving_brain/ui/calm_plan/calm_plan_screen.dart';
import 'package:loving_brain/ui/child_essentials/allergies_screen.dart';
import 'package:loving_brain/ui/child_essentials/child_essentials_screen.dart';
import 'package:loving_brain/ui/child_essentials/medications_screen.dart';
import 'package:loving_brain/ui/choose_support_area/choose_support_area_screen.dart';
import 'package:loving_brain/ui/consistency_recognition/consistency_recognition_screen.dart';
import 'package:loving_brain/ui/enrolled_journey_home/enrolled_journey_home_screen.dart';
import 'package:loving_brain/ui/family_sharing_consent/family_sharing_consent_screen.dart';
import 'package:loving_brain/ui/family_timeline/family_timeline_screen.dart';
import 'package:loving_brain/ui/guide_list/guide_list_screen.dart';
import 'package:loving_brain/ui/guide_profile/guide_profile_screen.dart';
import 'package:loving_brain/ui/harder_week/harder_week_screen.dart';
import 'package:loving_brain/ui/help_safety/help_safety_screen.dart';
import 'package:loving_brain/ui/invite_accepted/invite_accepted_screen.dart';
import 'package:loving_brain/ui/invite_pending/invite_pending_screen.dart';
import 'package:loving_brain/ui/mentorship_landing/mentorship_landing_screen.dart';
import 'package:loving_brain/ui/microphone_permission/microphone_permission_screen.dart';
import 'package:loving_brain/ui/notifications_permission/notifications_permission_screen.dart';
import 'package:loving_brain/ui/post_session_plan/post_session_plan_screen.dart';
import 'package:loving_brain/ui/program_recommendation/program_recommendation_screen.dart';
import 'package:loving_brain/ui/programme_detail/programme_detail_screen.dart';
import 'package:loving_brain/ui/request_session/request_session_screen.dart';
import 'package:loving_brain/ui/shared_child_summary/shared_child_summary_screen.dart';
import 'package:loving_brain/ui/sleep_low_confidence/sleep_low_confidence_screen.dart';
import 'package:loving_brain/ui/states_gallery/states_gallery_screen.dart';
import 'package:loving_brain/ui/trying_this_week/trying_this_week_screen.dart';
import 'package:loving_brain/ui/weekly_family_review/weekly_family_review_screen.dart';
import 'package:loving_brain/ui/widget/action_consent_screen.dart';
import 'package:loving_brain/ui/widget/alert_bottom_sheet.dart';
import 'package:loving_brain/ui/widget/app_otp_field.dart';
import 'package:loving_brain/ui/widget/common_info_card.dart';
import 'package:loving_brain/ui/widget/editable_field_card.dart';
import 'package:loving_brain/ui/widget/info_box.dart';
import 'package:loving_brain/ui/widget/location_picker_sheet.dart';
import 'package:loving_brain/ui/widget/offline_banner.dart';
import 'package:loving_brain/ui/widget/person_card.dart';
import 'package:loving_brain/ui/widget/phase_b_hub_header.dart';
import 'package:loving_brain/ui/widget/setting_tile.dart';
import 'package:loving_brain/ui/widget/skeleton_loader.dart';
import 'package:loving_brain/ui/widget/text_controller_scope.dart';
import 'package:loving_brain/ui/widget/warning_box.dart';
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
          const MethodChannel('com.llfbandit.record/messages'),
          (MethodCall methodCall) async => false,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (MethodCall methodCall) async => true,
        );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init(forceRefresh: true);
    CarePartnerRepo.instance.clearCache();
    PilotConfigRepo.instance.resetToDefaults();
    PilotFeatureFlags.instance.resetToPilotDefaults();
    await preferences.putBool(SharedPreference.isLogin, true);
    await preferences.saveUserModel(
      UserModel(
        uid: 'screen_matrix_user',
        email: 'parent@example.com',
        parentName: 'Meera',
        isOnboardingCompleted: true,
      ),
    );
    await preferences.saveChildModel(
      ChildModel(
        childName: 'Aarav',
        primaryParentUid: 'screen_matrix_user',
        childDob: DateTime.now().subtract(const Duration(days: 540)),
      ),
    );
  });

  tearDown(() async {
    await EasyLoading.dismiss();
  });

  Widget wrapWidget(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (BuildContext context, Widget? _) {
        return MultiBlocProvider(
          providers: blocProvider,
          child: MaterialApp(home: child, builder: EasyLoading.init()),
        );
      },
    );
  }

  group('Shared UI Widgets Matrix (lib/ui/widget/)', () {
    testWidgets(
      'AppOtpField handles digit input, completion callback & error border',
      (WidgetTester tester) async {
        String latest = '';
        String completed = '';
        await tester.pumpWidget(
          wrapWidget(
            Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: AppOtpField(
                  length: 6,
                  hasError: true,
                  autoFocus: false,
                  onChanged: (String v) => latest = v,
                  onCompleted: (String v) => completed = v,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final Finder fields = find.byType(TextField);
        expect(fields, findsNWidgets(6));

        for (int i = 0; i < 6; i++) {
          await tester.enterText(fields.at(i), '${i + 1}');
          await tester.pump();
        }
        expect(latest, equals('123456'));
        expect(completed, equals('123456'));
      },
    );

    testWidgets(
      'AlertBottomSheet.showError, showSafetyConcern, OfflineBanner, Skeleton, WarningBox, InfoBox, PersonCard, SettingTile, CommonInfoCard, EditableFieldCard & TextControllerScope render cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        String editedVal = 'Meera';
        bool tileTapped = false;

        await tester.pumpWidget(
          wrapWidget(
            Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: <Widget>[
                    const PhaseBHubHeader(title: 'Hub Header Test'),
                    const OfflineBanner(isVisible: true),
                    const OfflineBanner(isVisible: false),
                    const CommonInfoCard(
                      chipTitle: 'SLEEP NOTE',
                      title: 'Consistent routine helps',
                      subtitle: 'Try 15 minutes earlier wind-down',
                    ),
                    EditableFieldCard(
                      label: 'Parent name',
                      value: editedVal,
                      onChanged: (String v) => editedVal = v,
                    ),
                    InfoBox.orange(title: 'Tip', body: 'Orange info box body'),
                    InfoBox.white(title: 'Note', body: 'White info box body'),
                    const WarningBox(
                      label: 'MEDICAL NOTE',
                      title: 'Seek care if symptoms worsen',
                      body: 'Contact your pediatrician.',
                    ),
                    PersonCard(
                      avatar: const CircleAvatar(child: Text('A')),
                      name: 'Aarav',
                      subtitle: '18 months',
                      showChevron: true,
                    ),
                    SettingTile(
                      icon: const Icon(Icons.lock),
                      iconBackgroundColor: const Color(0xFFE8EAF6),
                      title: 'Privacy',
                      subtitle: 'Manage exports',
                      onTap: () => tileTapped = true,
                    ),
                    const SkeletonBlock(height: 24, width: 140),
                    TextControllerScope(
                      initialTexts: const <String>['Hello'],
                      builder:
                          (
                            BuildContext ctx,
                            List<TextEditingController> ctrls,
                          ) {
                            return Text(ctrls.first.text);
                          },
                    ),
                    Builder(
                      builder: (BuildContext ctx) {
                        return Column(
                          children: <Widget>[
                            ElevatedButton(
                              onPressed: () => AlertBottomSheet.showError(ctx),
                              child: const Text('Open Error Sheet'),
                            ),
                            ElevatedButton(
                              onPressed: () =>
                                  AlertBottomSheet.showSafetyConcern(ctx),
                              child: const Text('Open Safety Sheet'),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Hub Header Test'), findsOneWidget);
        expect(find.text("You're offline now"), findsOneWidget);
        expect(find.text('Consistent routine helps'), findsOneWidget);
        expect(find.text('Orange info box body'), findsOneWidget);
        expect(find.text('White info box body'), findsOneWidget);
        expect(find.text('Contact your pediatrician.'), findsOneWidget);
        expect(find.text('Aarav'), findsAtLeastNWidgets(1));
        expect(find.text('Hello'), findsOneWidget);

        await tester.ensureVisible(find.text('Privacy'));
        await tester.pump();
        await tester.tap(find.text('Privacy'));
        await tester.pump();
        expect(tileTapped, isTrue);

        // Open AlertBottomSheet.showError
        await tester.ensureVisible(find.text('Open Error Sheet'));
        await tester.tap(find.text('Open Error Sheet'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertBottomSheet), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        // Open AlertBottomSheet.showSafetyConcern
        await tester.ensureVisible(find.text('Open Safety Sheet'));
        await tester.tap(find.text('Open Safety Sheet'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertBottomSheet), findsOneWidget);
      },
    );

    testWidgets(
      'LocationPickerSheet validates empty query and selects a quick city option',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        String selectedCity = '';
        await tester.pumpWidget(
          wrapWidget(
            Scaffold(
              body: LocationPickerSheet(
                onLocationSelected: (LocationDataModel loc) =>
                    selectedCity = loc.formatted,
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(LocationPickerSheet), findsOneWidget);
        // Empty submit shows validation message
        await tester.tap(find.text('Save location'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(selectedCity, isEmpty);

        // Select quick city chip ("Mumbai · ...") and tap Save location
        final Finder mumbaiChip = find.textContaining('Mumbai ·');
        expect(mumbaiChip, findsAtLeastNWidgets(1));
        await tester.ensureVisible(mumbaiChip.first);
        await tester.pump();
        await tester.tap(mumbaiChip.first);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text('Save location'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(selectedCity, contains('Mumbai'));
      },
    );

    testWidgets(
      'ActionConsentScreen & LoadingSkeletonScreen render without overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        bool primaryTapped = false;
        await tester.pumpWidget(
          wrapWidget(
            ActionConsentScreen(
              headerImage: const Icon(Icons.verified_user, size: 64),
              title: 'Consent Title',
              subtitle: 'Clear explanation',
              checklist: const <String>['Point A', 'Point B'],
              footerNote: 'Change anytime.',
              primaryButtonText: 'Continue',
              onPrimaryAction: () => primaryTapped = true,
              secondaryButtonText: 'Not now',
              onSecondaryAction: () {},
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Consent Title'), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(primaryTapped, isTrue);

        await tester.pumpWidget(wrapWidget(const LoadingSkeletonScreen()));
        await tester.pump();
        expect(find.byType(SkeletonBlock), findsWidgets);
      },
    );
  });

  group('Untested Screens Matrix (Pump & Layout Integrity at 390x844)', () {
    final Map<String, Widget> screenMatrix = <String, Widget>{
      'AfterReflectionScreen': const AfterReflectionScreen(),
      'BehaviourPatternScreen': const BehaviourPatternScreen(),
      'BrainyHistoryScreen': const BrainyHistoryScreen(),
      'BrainySavedGuidanceScreen': const BrainySavedGuidanceScreen(),
      'CalmPlanScreen': const CalmPlanScreen(),
      'ChildEssentialsScreen': const ChildEssentialsScreen(),
      'AllergiesScreen': const AllergiesScreen(),
      'MedicationsScreen': const MedicationsScreen(),
      'ChooseSupportAreaScreen': const ChooseSupportAreaScreen(),
      'ConsistencyRecognitionScreen': const ConsistencyRecognitionScreen(
        initialDaysCheckedIn: 4,
      ),
      'EnrolledJourneyHomeScreen': const EnrolledJourneyHomeScreen(),
      'FamilySharingConsentScreen': const FamilySharingConsentScreen(),
      'FamilyTimelineScreen': const FamilyTimelineScreen(),
      'GuideListScreen': GuideListScreen(
        supportArea: 'Sleep guidance',
        guides: const <GuideProfileModel>[
          GuideProfileModel(
            id: 'g1',
            name: 'Dr. Kavya',
            title: 'Sleep Coach',
            experienceYears: 6,
            languages: <String>['English'],
            supportAreas: <String>['Sleep guidance'],
            bio: 'Sleep consultant.',
          ),
        ],
      ),
      'GuideProfileScreen': const GuideProfileScreen(
        guideId: 'g1',
        supportArea: 'Sleep guidance',
      ),
      'HarderWeekScreen': const HarderWeekScreen(),
      'HelpSafetyScreen': const HelpSafetyScreen(),
      'InviteAcceptedScreen': const InviteAcceptedScreen(
        caregiverName: 'Arjun',
        caregiverRole: 'Partner',
      ),
      'InvitePendingScreen': const InvitePendingScreen(
        invitationId: 'inv_1',
        recipientEmail: 'partner@example.com',
        role: 'Partner',
        childName: 'Aarav',
      ),
      'MentorshipLandingScreen': const MentorshipLandingScreen(),
      'MicrophonePermissionScreen': const MicrophonePermissionScreen(),
      'NotificationsPermissionScreen': const NotificationsPermissionScreen(),
      'PostSessionPlanScreen': const PostSessionPlanScreen(),
      'ProgramRecommendationScreen': const ProgramRecommendationScreen(),
      'ProgrammeDetailScreen': const ProgrammeDetailScreen(
        programId: 'foundations_newborn_lactation',
      ),
      'RequestSessionScreen': const RequestSessionScreen(
        guide: GuideProfileModel(
          id: 'g1',
          name: 'Dr. Kavya',
          title: 'Sleep Coach',
          experienceYears: 6,
          languages: <String>['English'],
          supportAreas: <String>['Sleep guidance'],
          bio: 'Sleep consultant.',
        ),
      ),
      'SharedChildSummaryScreen': const SharedChildSummaryScreen(),
      'StatesGalleryScreen': const StatesGalleryScreen(),
      'SleepLowConfidenceScreen': const SleepLowConfidenceScreen(),
      'TryingThisWeekScreen': const TryingThisWeekScreen(),
      'WeeklyFamilyReviewScreen': const WeeklyFamilyReviewScreen(),
    };

    for (final MapEntry<String, Widget> entry in screenMatrix.entries) {
      testWidgets('${entry.key} mounts cleanly with zero layout overflow', (
        WidgetTester tester,
      ) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(wrapWidget(entry.value));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(Scaffold), findsAtLeastNWidgets(1));
        expect(
          tester.takeException(),
          isNull,
          reason: 'Exception in ${entry.key}',
        );
      });
    }
  });
}
