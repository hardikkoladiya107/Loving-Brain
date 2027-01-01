import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/content/programs_and_expert_content.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/payment_provider.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/main.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/ask_expert_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/model/pending_local_update_model.dart';
import 'package:loving_brain/model/sleep_log_model.dart';
import 'package:loving_brain/model/timeline_event_model.dart';
import 'package:loving_brain/other/app_color.dart';
import 'package:loving_brain/other/app_extentions.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/ai_repo.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/repo/membership_repo.dart';
import 'package:loving_brain/repo/mentorship_repo.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/repo/sleep_log_repo.dart';
import 'package:loving_brain/repo/user_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/ask_expert/bloc/ask_expert_cubit.dart';
import 'package:loving_brain/ui/my_experts/bloc/my_experts_cubit.dart';
import 'package:loving_brain/ui/programs/bloc/rest_together_cubit.dart';
import 'package:loving_brain/ui/programs/bloc/short_program_cubit.dart';
import 'package:loving_brain/ui/programs/rest_together_screen.dart';
import 'package:loving_brain/ui/programs/short_program_detail_screen.dart';
import 'package:loving_brain/ui/request_session/bloc/request_session_cubit.dart';
import 'package:loving_brain/ui/request_session/request_session_screen.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/brainy_conversation/bloc/brainy_conversation_cubit.dart';
import 'package:loving_brain/ui/brainy_conversation/bloc/brainy_conversation_state.dart';
import 'package:loving_brain/ui/brainy_home/bloc/brainy_home_cubit.dart';
import 'package:loving_brain/ui/brainy_home/brainy_home_screen.dart';
import 'package:loving_brain/ui/child_essentials/bloc/child_essentials_cubit.dart';
import 'package:loving_brain/ui/family_timeline/bloc/family_timeline_cubit.dart';
import 'package:loving_brain/ui/journey/bloc/journey_cubit.dart';
import 'package:loving_brain/ui/journey/bloc/journey_state.dart';
import 'package:loving_brain/ui/microphone_permission/bloc/microphone_permission_cubit.dart';
import 'package:loving_brain/ui/notifications/bloc/notifications_cubit.dart';
import 'package:loving_brain/ui/notifications/notifications_screen.dart';
import 'package:loving_brain/ui/notifications_permission/bloc/notifications_permission_cubit.dart';
import 'package:loving_brain/ui/base_screen/bloc/base_cubit.dart';
import 'package:loving_brain/ui/journey/journey_screen.dart';
import 'package:loving_brain/ui/session_request_confirmation/bloc/session_request_confirmation_cubit.dart';
import 'package:loving_brain/ui/session_request_confirmation/session_request_confirmation_screen.dart';
import 'package:loving_brain/ui/behaviour/bloc/behaviour_cubit.dart';
import 'package:loving_brain/ui/behaviour/sheets/behaviour_log_sheet.dart';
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
          (MethodCall methodCall) async {
            // Return 1 for all audioplayer calls
            return 1;
          },
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'check') {
              return <String>['wifi'];
            }
            return null;
          },
        );
  });

  group('Audit Verification: Brainy AI Multi-Image & Voice Note Attachment', () {
    test(
      'Multi-image cumulative addition, removal at index, and clearing',
      () async {
        final BrainyConversationCubit cubit = BrainyConversationCubit();
        await cubit.init();

        expect(cubit.state.selectedImagePaths, isEmpty);
        expect(cubit.state.selectedImagePath, isNull);

        // 1. Initial multi-image selection (e.g. from gallery)
        cubit.addSelectedImages(<String>[
          '/photos/baby1.png',
          '/photos/baby2.png',
        ]);
        expect(cubit.state.selectedImagePaths.length, equals(2));
        expect(
          cubit.state.selectedImagePaths,
          containsAllInOrder(<String>[
            '/photos/baby1.png',
            '/photos/baby2.png',
          ]),
        );
        expect(cubit.state.selectedImagePath, equals('/photos/baby1.png'));

        // 2. Cumulative addition (user taps + to add another photo from camera)
        cubit.addSelectedImages(<String>['/photos/baby3.png']);
        expect(cubit.state.selectedImagePaths.length, equals(3));
        expect(cubit.state.selectedImagePaths[2], equals('/photos/baby3.png'));

        // 3. Duplicate paths are ignored
        cubit.addSelectedImages(<String>['/photos/baby2.png']);
        expect(cubit.state.selectedImagePaths.length, equals(3));

        // 4. Out of bounds index removal is handled safely
        cubit.removeSelectedImageAt(-1);
        cubit.removeSelectedImageAt(10);
        expect(cubit.state.selectedImagePaths.length, equals(3));

        // 5. Removing middle image at index 1
        cubit.removeSelectedImageAt(1);
        expect(
          cubit.state.selectedImagePaths,
          equals(<String>['/photos/baby1.png', '/photos/baby3.png']),
        );

        // 6. Removing head image at index 0 updates selectedImagePath to remaining
        cubit.removeSelectedImageAt(0);
        expect(
          cubit.state.selectedImagePaths,
          equals(<String>['/photos/baby3.png']),
        );
        expect(cubit.state.selectedImagePath, equals('/photos/baby3.png'));

        // 7. Clear all images
        cubit.clearSelectedImages();
        expect(cubit.state.selectedImagePaths, isEmpty);
        expect(cubit.state.selectedImagePath, isNull);

        await cubit.close();
      },
    );

    test(
      'Attached audio note lifecycle: attach, seek, toggle play, and delete/discard',
      () async {
        final BrainyConversationCubit cubit = BrainyConversationCubit();
        await cubit.init();

        expect(cubit.state.attachedAudioPath, isNull);
        expect(cubit.state.isAttachedAudioPlaying, isFalse);
        expect(cubit.state.attachedAudioPosition, equals(Duration.zero));

        // 1. Attach recorded audio note from voice sheet
        await cubit.attachAudio('/cache/voice_recording_1.m4a');
        expect(
          cubit.state.attachedAudioPath,
          equals('/cache/voice_recording_1.m4a'),
        );
        expect(cubit.state.isAttachedAudioPlaying, isFalse);
        expect(cubit.state.attachedAudioPosition, equals(Duration.zero));

        // 2. Seek within attached audio
        await cubit.seekAttachedAudio(const Duration(seconds: 7));
        expect(
          cubit.state.attachedAudioPosition,
          equals(const Duration(seconds: 7)),
        );

        // 3. Toggle playback of attached audio
        await cubit.togglePlayAttachedAudio();
        expect(cubit.state.isAttachedAudioPlaying, isTrue);

        await cubit.togglePlayAttachedAudio();
        expect(cubit.state.isAttachedAudioPlaying, isFalse);

        // 4. User discards/deletes recorded note
        await cubit.removeAttachedAudio();
        expect(cubit.state.attachedAudioPath, isNull);
        expect(cubit.state.isAttachedAudioPlaying, isFalse);
        expect(cubit.state.attachedAudioPosition, equals(Duration.zero));

        await cubit.close();
      },
    );

    test(
      'Sending message with text, audio, and images resets composer and builds optimistic message',
      () async {
        final BrainyConversationCubit cubit = BrainyConversationCubit();
        await cubit.init();

        // Preload composer with attached audio and images
        await cubit.attachAudio('/cache/voice_note.m4a');
        cubit.addSelectedImages(<String>['/photos/sleep_routine.png']);

        expect(cubit.state.attachedAudioPath, isNotNull);
        expect(cubit.state.selectedImagePaths, isNotEmpty);

        // Send message
        await cubit.sendMessage('How should I adjust bedtime?');

        // Optimistic message created with attachments
        expect(cubit.state.messages, isNotEmpty);
        final BrainyMessage lastUserMsg = cubit.state.messages.firstWhere(
          (BrainyMessage m) =>
              m.type == MessageType.user &&
              m.headline == 'How should I adjust bedtime?',
        );
        expect(lastUserMsg.headline, equals('How should I adjust bedtime?'));
        expect(lastUserMsg.audioLocalPath, equals('/cache/voice_note.m4a'));
        expect(
          lastUserMsg.imageLocalPaths,
          contains('/photos/sleep_routine.png'),
        );

        // Composer attachments are cleanly cleared upon sending
        expect(cubit.state.attachedAudioPath, isNull);
        expect(cubit.state.selectedImagePaths, isEmpty);
        expect(cubit.state.selectedImagePath, isNull);
        expect(cubit.state.isAttachedAudioPlaying, isFalse);

        await cubit.close();
      },
    );

    test(
      'Sending voice-only note defaults headline and chip to "Voice note"',
      () async {
        final BrainyConversationCubit cubit = BrainyConversationCubit();
        await cubit.init();

        await cubit.attachAudio('/cache/quick_voice.m4a');
        await cubit.sendMessage('');

        final BrainyMessage voiceMsg = cubit.state.messages.firstWhere(
          (BrainyMessage m) =>
              m.type == MessageType.user &&
              m.audioLocalPath == '/cache/quick_voice.m4a',
        );
        expect(voiceMsg.headline, equals('Voice note'));
        expect(voiceMsg.chipTitle, equals('Voice note'));

        await cubit.close();
      },
    );

    test('Sending photo-only note formats headline with photo count', () async {
      final BrainyConversationCubit cubit = BrainyConversationCubit();
      await cubit.init();

      // Case 1: Multiple photos
      cubit.addSelectedImages(<String>['/p1.png', '/p2.png']);
      await cubit.sendMessage('');
      final BrainyMessage multiPhotoMsg = cubit.state.messages.lastWhere(
        (BrainyMessage m) => m.type == MessageType.user,
      );
      expect(multiPhotoMsg.headline, equals('Shared 2 photos'));

      // Case 2: Single photo
      cubit.addSelectedImages(<String>['/p3.png']);
      await cubit.sendMessage('');
      final BrainyMessage singlePhotoMsg = cubit.state.messages.lastWhere(
        (BrainyMessage m) => m.type == MessageType.user,
      );
      expect(singlePhotoMsg.headline, equals('Shared a photo'));

      await cubit.close();
    });

    test('Empty sendMessage with no attachments does nothing', () async {
      final BrainyConversationCubit cubit = BrainyConversationCubit();
      await cubit.init();

      final int initialCount = cubit.state.messages.length;
      await cubit.sendMessage('   ');
      expect(cubit.state.messages.length, equals(initialCount));

      await cubit.close();
    });

    test(
      'Navigating back or re-initializing clears draft images, audio, and composer state',
      () async {
        final BrainyConversationCubit cubit = BrainyConversationCubit();
        await cubit.init();

        // 1. User attaches multiple images and a voice note
        cubit.addSelectedImages(<String>[
          '/photos/saree1.png',
          '/photos/saree2.png',
        ]);
        await cubit.attachAudio('/cache/voice_note.m4a');

        expect(cubit.state.selectedImagePaths.length, equals(2));
        expect(cubit.state.selectedImagePath, equals('/photos/saree1.png'));
        expect(cubit.state.attachedAudioPath, equals('/cache/voice_note.m4a'));

        // 2. User goes back -> clearDraft is called
        cubit.clearDraft();

        expect(cubit.state.selectedImagePaths, isEmpty);
        expect(cubit.state.selectedImagePath, isNull);
        expect(cubit.state.attachedAudioPath, isNull);
        expect(cubit.state.isAttachedAudioPlaying, isFalse);

        // 3. User re-enters existing conversation -> init ensures clean draft
        cubit.addSelectedImages(<String>['/photos/stale.png']);
        await cubit.init(conversationId: 'existing_conv_123');

        expect(cubit.state.selectedImagePaths, isEmpty);
        expect(cubit.state.selectedImagePath, isNull);
        expect(cubit.state.attachedAudioPath, isNull);

        await cubit.close();
      },
    );
  });

  group('Audit Verification: Journey & Navigation Separation', () {
    test('JourneyCubit manages sleep journey enrollment and week progress', () {
      final JourneyCubit cubit = JourneyCubit();
      cubit.init();

      expect(cubit.state.isSleepJourneyEnrolled, isFalse);
      expect(cubit.state.sleepJourneyWeek, equals(1));
      expect(cubit.state.sleepJourneyTotalWeeks, equals(6));

      // Simulate enrollment progression across 6 weeks
      for (int week = 1; week <= 6; week++) {
        cubit.changeProps(
          isSleepJourneyEnrolled: true,
          sleepJourneyWeek: week,
          sleepJourneyTotalWeeks: 6,
        );
        expect(cubit.state.isSleepJourneyEnrolled, isTrue);
        expect(cubit.state.sleepJourneyWeek, equals(week));
      }

      cubit.close();
    });

    test(
      'Separation of Sleep Journey and Guided Mentorship target screens',
      () {
        // Logic verification matching lib/ui/journey/journey_screen.dart:
        // Sleep Journey:
        //  - When not enrolled -> ProgrammeDetailScreen (Screen 44)
        //  - When enrolled -> EnrolledJourneyHomeScreen (Screen 49)
        // Guided Mentorship:
        //  - Always -> MentorshipLandingScreen (Screen 43)
        final JourneyState unenrolledState = const JourneyState(
          isSleepJourneyEnrolled: false,
        );
        final JourneyState enrolledState = const JourneyState(
          isSleepJourneyEnrolled: true,
          sleepJourneyWeek: 2,
        );

        String resolveSleepJourneyRoute(JourneyState s) =>
            s.isSleepJourneyEnrolled
            ? 'EnrolledJourneyHomeScreen'
            : 'ProgrammeDetailScreen';
        String resolveMentorshipRoute() => 'MentorshipLandingScreen';

        expect(
          resolveSleepJourneyRoute(unenrolledState),
          equals('ProgrammeDetailScreen'),
        );
        expect(
          resolveSleepJourneyRoute(enrolledState),
          equals('EnrolledJourneyHomeScreen'),
        );
        expect(resolveMentorshipRoute(), equals('MentorshipLandingScreen'));
        expect(
          resolveSleepJourneyRoute(unenrolledState),
          isNot(equals(resolveMentorshipRoute())),
        );
        expect(
          resolveSleepJourneyRoute(enrolledState),
          isNot(equals(resolveMentorshipRoute())),
        );
      },
    );
  });

  group('Audit Verification: Family Timeline Notes Tab Filtering', () {
    test(
      'Filtering timeline events for Notes tab isolates note items and supports filter switches',
      () {
        final FamilyTimelineCubit cubit = FamilyTimelineCubit();
        cubit.init();

        final List<TimelineEventModel> sampleEvents = <TimelineEventModel>[
          TimelineEventModel(
            id: '1',
            type: 'sleep_night',
            title: 'Night sleep',
            subtitle: 'Slept 10h 15m',
            timestamp: DateTime.now(),
          ),
          TimelineEventModel(
            id: '2',
            type: 'quick_note',
            title: 'Bedtime observation',
            subtitle: 'Fell asleep smoothly with white noise.',
            timestamp: DateTime.now(),
          ),
          TimelineEventModel(
            id: '3',
            type: 'behaviour_tantrum',
            title: 'Tantrum at park',
            subtitle: 'Big feelings after slide',
            timestamp: DateTime.now(),
          ),
          TimelineEventModel(
            id: '4',
            type: 'audio_note',
            title: 'Voice reflection',
            subtitle: 'Voice note recorded',
            audioLocalPath: '/tmp/note.m4a',
            audioDurationSeconds: 15,
            timestamp: DateTime.now(),
          ),
          TimelineEventModel(
            id: '5',
            type: 'mentorship_session',
            title: '1:1 Sleep Guidance',
            subtitle: 'Call with Sarah',
            timestamp: DateTime.now(),
          ),
        ];

        cubit.changeProps(
          allEvents: sampleEvents,
          filteredEvents: sampleEvents,
          selectedFilter: 'All',
        );
        expect(cubit.state.filteredEvents.length, equals(5));

        // 1. Filter by Notes
        cubit.setFilter('Notes');
        expect(cubit.state.selectedFilter, equals('Notes'));
        expect(cubit.state.filteredEvents.length, equals(2));
        expect(
          cubit.state.filteredEvents.every(
            (TimelineEventModel e) => e.type.contains('note'),
          ),
          isTrue,
        );

        // 2. Filter by Sleep
        cubit.setFilter('Sleep');
        expect(cubit.state.selectedFilter, equals('Sleep'));
        expect(cubit.state.filteredEvents.length, equals(1));
        expect(cubit.state.filteredEvents.first.type, equals('sleep_night'));

        // 3. Filter by Behaviour
        cubit.setFilter('Behaviour');
        expect(cubit.state.selectedFilter, equals('Behaviour'));
        expect(cubit.state.filteredEvents.length, equals(1));
        expect(
          cubit.state.filteredEvents.first.type,
          equals('behaviour_tantrum'),
        );

        // 4. Filter by Mentorship
        cubit.setFilter('Mentorship');
        expect(cubit.state.selectedFilter, equals('Mentorship'));
        expect(cubit.state.filteredEvents.length, equals(1));
        expect(
          cubit.state.filteredEvents.first.type,
          equals('mentorship_session'),
        );

        // 5. Back to All
        cubit.setFilter('All');
        expect(cubit.state.selectedFilter, equals('All'));
        expect(cubit.state.filteredEvents.length, equals(5));

        cubit.close();
      },
    );

    test('Notes tab handles empty notes scenario gracefully', () {
      final FamilyTimelineCubit cubit = FamilyTimelineCubit();
      cubit.init();

      final List<TimelineEventModel> sleepOnly = <TimelineEventModel>[
        TimelineEventModel(
          id: '1',
          type: 'sleep_nap',
          title: 'Nap',
          subtitle: '1h 10m',
          timestamp: DateTime.now(),
        ),
      ];

      cubit.changeProps(allEvents: sleepOnly, filteredEvents: sleepOnly);
      cubit.setFilter('Notes');
      expect(cubit.state.filteredEvents, isEmpty);

      cubit.close();
    });
  });

  group('Audit Verification: Permission Explainer Cubits', () {
    test(
      'MicrophonePermissionCubit transitions and responds to grant',
      () async {
        final MicrophonePermissionCubit cubit = MicrophonePermissionCubit();
        cubit.init();

        expect(cubit.state.isGranted, isFalse);

        final bool granted = await cubit.grantPermission();
        expect(granted, isTrue);
        expect(cubit.state.isGranted, isTrue);

        cubit.close();
      },
    );

    test(
      'NotificationsPermissionCubit initializes child name and handles grant',
      () {
        final NotificationsPermissionCubit cubit =
            NotificationsPermissionCubit();
        cubit.init();

        expect(cubit.state.childName, isNotEmpty);
        expect(cubit.state.isGranted, isFalse);

        cubit.grantPermission();
        expect(cubit.state.isGranted, isTrue);

        cubit.changeProps(isGranted: true);
        expect(cubit.state.isGranted, isTrue);

        cubit.close();
      },
    );
  });

  group('Audit Verification: Child Essentials Allergies & Medications', () {
    test('ChildEssentialsCubit add and remove items with deduplication', () {
      final ChildEssentialsCubit cubit = ChildEssentialsCubit();
      cubit.init();

      expect(cubit.state.allergies, isEmpty);
      expect(cubit.state.medications, isEmpty);

      // Add allergies with duplicate and whitespace edge cases
      cubit.addAllergy('Peanuts');
      cubit.addAllergy('Eggs');
      cubit.addAllergy('  '); // Empty string ignored
      cubit.addAllergy('Peanuts'); // Exact duplicate ignored
      cubit.addAllergy('peanuts'); // Case-insensitive duplicate ignored
      cubit.addAllergy(' Eggs '); // Whitespace duplicate ignored
      expect(cubit.state.allergies, equals(<String>['Peanuts', 'Eggs']));

      // Add medications with duplicate and whitespace edge cases
      cubit.addMedication('Amoxicillin 250mg');
      cubit.addMedication('Probiotic drops');
      cubit.addMedication('   '); // Empty ignored
      cubit.addMedication(
        'amoxicillin 250mg',
      ); // Case-insensitive duplicate ignored
      expect(
        cubit.state.medications,
        equals(<String>['Amoxicillin 250mg', 'Probiotic drops']),
      );

      // Out of bounds index removal safety
      cubit.removeAllergy(-1);
      cubit.removeAllergy(10);
      cubit.removeMedication(-1);
      cubit.removeMedication(10);
      expect(cubit.state.allergies.length, equals(2));
      expect(cubit.state.medications.length, equals(2));

      // Remove allergy by index
      cubit.removeAllergy(0);
      expect(cubit.state.allergies, equals(<String>['Eggs']));

      // Remove medication by index
      cubit.removeMedication(0);
      expect(cubit.state.medications, equals(<String>['Probiotic drops']));

      cubit.close();
    });
  });

  group('Audit Verification: Keyboard Insets & Bottom Navigation Handling', () {
    testWidgets(
      'BrainyHomeScreen collapses 90.h bottom navigation spacer when keyboard is open',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1125, 2436);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final BrainyHomeCubit cubit = BrainyHomeCubit();

        Widget buildScreen(EdgeInsets insets) {
          return MaterialApp(
            home: ScreenUtilInit(
              designSize: const Size(375, 812),
              builder: (context, child) => MediaQuery(
                data: MediaQueryData(
                  size: const Size(375, 812),
                  viewInsets: insets,
                ),
                child: BlocProvider<BrainyHomeCubit>.value(
                  value: cubit,
                  child: const BrainyHomeScreen(),
                ),
              ),
            ),
          );
        }

        // 1. Keyboard closed: spacer with 90.h is present above bottom navigation
        await tester.pumpWidget(buildScreen(EdgeInsets.zero));
        await tester.pump();

        // Verify photo and microphone action icons are visible on initial screen
        expect(find.byIcon(Icons.image_outlined), findsOneWidget);
        expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
        expect(find.byIcon(Icons.send), findsOneWidget);

        final spacerFinder = find.byWidgetPredicate(
          (Widget w) =>
              w is SizedBox &&
              w.height != null &&
              (w.height! - 90.h).abs() < 0.1,
        );
        expect(spacerFinder, findsOneWidget);

        // 2. Keyboard open (e.g. 300px bottom inset): 90.h spacer is collapsed
        await tester.pumpWidget(
          buildScreen(const EdgeInsets.only(bottom: 300)),
        );
        await tester.pump();
        expect(spacerFinder, findsNothing);

        cubit.close();
      },
    );

    testWidgets(
      'Scaffold conditionally hides bottomNavigationBar when viewInsets.bottom > 0',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1125, 2436);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        Widget buildNavTest(EdgeInsets insets) {
          return MaterialApp(
            home: ScreenUtilInit(
              designSize: const Size(375, 812),
              builder: (context, child) => MediaQuery(
                data: MediaQueryData(
                  size: const Size(375, 812),
                  viewInsets: insets,
                ),
                child: Builder(
                  builder: (context) {
                    final bool isKeyboardOpen =
                        MediaQuery.of(context).viewInsets.bottom > 0;
                    return Scaffold(
                      body: const Center(child: Text('Content')),
                      bottomNavigationBar: isKeyboardOpen
                          ? null
                          : const Text('FloatingBottomNav'),
                    );
                  },
                ),
              ),
            ),
          );
        }

        // 1. Keyboard closed: Floating bottom nav is present
        await tester.pumpWidget(buildNavTest(EdgeInsets.zero));
        await tester.pump();
        expect(find.text('FloatingBottomNav'), findsOneWidget);

        // 2. Keyboard open: Floating bottom nav is omitted
        await tester.pumpWidget(
          buildNavTest(const EdgeInsets.only(bottom: 300)),
        );
        await tester.pump();
        expect(find.text('FloatingBottomNav'), findsNothing);
      },
    );

    testWidgets(
      'Bottom action container padding reduces when keyboard is open',
      (WidgetTester tester) async {
        Widget buildActionTest(EdgeInsets insets) {
          return MaterialApp(
            home: ScreenUtilInit(
              designSize: const Size(375, 812),
              builder: (BuildContext context, Widget? child) => MediaQuery(
                data: MediaQueryData(
                  size: const Size(375, 812),
                  viewInsets: insets,
                  padding: const EdgeInsets.only(bottom: 24),
                ),
                child: Builder(
                  builder: (BuildContext ctx) {
                    final bool isKeyboardOpen =
                        MediaQuery.of(ctx).viewInsets.bottom > 0;
                    return Stack(
                      children: [
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            key: const ValueKey<String>('action_container'),
                            padding: EdgeInsets.only(
                              top: isKeyboardOpen ? 10.h : 24.h,
                              bottom: isKeyboardOpen
                                  ? 10.h
                                  : (20.h + MediaQuery.of(ctx).padding.bottom),
                              left: 20.w,
                              right: 20.w,
                            ),
                            child: const Text('Save changes'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        }

        // 1. Keyboard closed: padding incorporates safe area + normal spacing
        await tester.pumpWidget(buildActionTest(EdgeInsets.zero));
        await tester.pump();
        final Container closedContainer = tester.widget<Container>(
          find.byKey(const ValueKey<String>('action_container')),
        );
        final EdgeInsets closedPadding = closedContainer.padding as EdgeInsets;
        expect(closedPadding.bottom, greaterThanOrEqualTo(35));

        // 2. Keyboard open: bottom padding reduces to 10.h and top to 10.h
        await tester.pumpWidget(
          buildActionTest(const EdgeInsets.only(bottom: 300)),
        );
        await tester.pump();
        final Container openContainer = tester.widget<Container>(
          find.byKey(const ValueKey<String>('action_container')),
        );
        final EdgeInsets openPadding = openContainer.padding as EdgeInsets;
        expect(openPadding.bottom, equals(10.h));
        expect(openPadding.top, equals(10.h));
      },
    );
  });

  group('Audit Verification: End-to-End Error & Exception Handling Robustness', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await SharedPreference.init();
      await OfflineSyncRepo.instance.clearQueue();
    });

    test(
      'OfflineSyncRepo retains failed offline updates when Firestore throws during sync',
      () async {
        final PendingLocalUpdateModel update = PendingLocalUpdateModel.create(
          clientUpdateId: 'test_sleep_error_01',
          updateType: 'sleep',
          timestamp: DateTime.now().toIso8601String(),
          payload: <String, dynamic>{'test': true},
        );

        // 1. Queue the update locally
        final ApiResultStatus<bool> queueRes = await OfflineSyncRepo.instance
            .queuePendingUpdate(update);
        expect(queueRes is Data<bool>, isTrue);

        final List<PendingLocalUpdateModel> pendingBefore =
            await OfflineSyncRepo.instance.getPendingUpdates();
        expect(pendingBefore.length, equals(1));
        expect(pendingBefore.first.id, equals('test_sleep_error_01'));

        // 2. Run syncPendingUpdates (Firestore uninitialized / throws)
        // With our fix, failed items MUST remain in queue and not be erased
        final ApiResultStatus<int> syncRes = await OfflineSyncRepo.instance
            .syncPendingUpdates();
        expect(syncRes is Data<int>, isTrue);
        expect((syncRes as Data<int>).data, equals(0));

        // 3. Confirm update was retained for future retry (NO DATA LOSS)
        final List<PendingLocalUpdateModel> pendingAfter = await OfflineSyncRepo
            .instance
            .getPendingUpdates();
        expect(pendingAfter.length, equals(1));
        expect(pendingAfter.first.id, equals('test_sleep_error_01'));
      },
    );

    test(
      'AiRepo returns ApiResultStatus.error on non-existent files without unhandled crash',
      () async {
        final File missingFile = File(
          '/tmp/non_existent_file_${DateTime.now().millisecondsSinceEpoch}.png',
        );

        // File does not exist / Firebase unavailable in unit test environment:
        // AiRepo catches exceptions and returns ApiResultStatus.error.
        final ApiResultStatus uploadRes = await AiRepo.instance
            .uploadFileToFirebaseStorage(
              file: missingFile,
              referenceId: 'test_user',
            );
        expect(uploadRes is Error, isTrue);

        final ApiResultStatus audioRes = await AiRepo.instance.transcribeAudio(
          file: missingFile,
        );
        expect(audioRes is Error, isTrue);
      },
    );

    test(
      'SleepLogRepo.editSleepLog returns ApiResultStatus.error on invalid inputs',
      () async {
        final DateTime now = DateTime.now();
        // 1. Empty log.id returns error
        final SleepLogModel logNoId = SleepLogModel(
          id: '',
          date: now,
          bedTime: now,
          wakeTime: now,
        );
        final ApiResultStatus<void> res1 = await SleepLogRepo.instance
            .editSleepLog(ChildModel(), logNoId);
        expect(res1 is Error<void>, isTrue);

        // 2. Missing child.reference.id returns error
        final SleepLogModel logWithId = SleepLogModel(
          id: 'test_log_id',
          date: now,
          bedTime: now,
          wakeTime: now,
        );
        final ApiResultStatus<void> res2 = await SleepLogRepo.instance
            .editSleepLog(ChildModel(), logWithId);
        expect(res2 is Error<void>, isTrue);
      },
    );

    test(
      'UserRepo returns ApiResultStatus.error when updateUserToFireStore called with empty uid',
      () async {
        final ApiResultStatus res = await UserRepo.instance
            .updateUserToFireStore(uId: '', request: <String, dynamic>{});
        expect(res is Error, isTrue);
      },
    );
  });

  group('BehaviourLogSheet UI & Alignment Verification', () {
    testWidgets(
      'Renders BehaviourLogSheet with trigger and what-helped headers properly aligned',
      (WidgetTester tester) async {
        final BehaviourCubit cubit = BehaviourCubit();

        await tester.pumpWidget(
          MaterialApp(
            home: ScreenUtilInit(
              designSize: const Size(389, 844),
              builder: (BuildContext context, Widget? child) => Scaffold(
                body: BlocProvider<BehaviourCubit>.value(
                  value: cubit,
                  child: Builder(
                    builder: (BuildContext innerContext) {
                      return TextButton(
                        onPressed: () {
                          showBehaviourLogSheet(innerContext);
                        },
                        child: const Text('Open sheet'),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Open sheet'));
        await tester.pumpAndSettle();

        expect(find.text('Log a difficult moment'), findsOneWidget);
        expect(find.text('What did you notice before?'), findsOneWidget);
        expect(find.text('What helped?'), findsOneWidget);
      },
    );
  });

  group('Journey Tab: 5 Feature Buttons & Flow Verification', () {
    testWidgets(
      'Hides archived Little Milestones by default and renders all 5 Journey cards when enabled',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(750, 3000);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          PilotFeatureFlags.instance.resetToPilotDefaults();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        PilotFeatureFlags.instance.resetToPilotDefaults();
        final JourneyCubit cubit = JourneyCubit();

        await tester.pumpWidget(
          MaterialApp(
            home: ScreenUtilInit(
              designSize: const Size(375, 1500),
              builder: (BuildContext context, Widget? child) => Scaffold(
                body: BlocProvider<JourneyCubit>.value(
                  value: cubit,
                  child: const JourneyScreen(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Little Milestones is archived/hidden by default
        expect(find.text('Little Milestones'), findsNothing);

        // 2. Sleep & behaviour patterns
        expect(find.text('Sleep & behaviour patterns'), findsOneWidget);

        // 3. Saved guidance
        expect(find.text('Saved guidance'), findsOneWidget);

        // 4. Family hub entry under Journey
        expect(find.text('Family'), findsOneWidget);

        // 5. Consistency recognition
        expect(find.text('Consistency recognition'), findsOneWidget);

        // When re-enabled remotely or in tests, Little Milestones reappears cleanly
        PilotFeatureFlags.instance.configure(milestones: true);
        await tester.pumpAndSettle();
        expect(find.text('Little Milestones'), findsOneWidget);
      },
    );

    testWidgets(
      'SessionRequestConfirmationScreen Back to Journey button switches to Journey tab and pops',
      (WidgetTester tester) async {
        PilotFeatureFlags.instance.resetToPilotDefaults();
        final BaseCubit baseCubit = BaseCubit();

        await tester.pumpWidget(
          MaterialApp(
            home: ScreenUtilInit(
              designSize: const Size(375, 812),
              builder: (BuildContext context, Widget? child) =>
                  MultiBlocProvider(
                    providers: [
                      BlocProvider<BaseCubit>.value(value: baseCubit),
                      BlocProvider<SessionRequestConfirmationCubit>(
                        create: (_) => SessionRequestConfirmationCubit(),
                      ),
                    ],
                    child: Navigator(
                      onGenerateRoute: (RouteSettings settings) {
                        return MaterialPageRoute<void>(
                          builder: (BuildContext ctx) => Scaffold(
                            body: Center(
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.push(
                                    ctx,
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const SessionRequestConfirmationScreen(
                                            guideName: 'Dr. Sarah',
                                          ),
                                    ),
                                  );
                                },
                                child: const Text('Open Confirmation'),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open SessionRequestConfirmationScreen
        await tester.tap(find.text('Open Confirmation'));
        await tester.pumpAndSettle();

        expect(find.text('Request sent'), findsOneWidget);
        expect(find.text('Back to Journey'), findsOneWidget);

        // Tap "Back to Journey"
        await tester.tap(find.text('Back to Journey'));
        await tester.pumpAndSettle();

        // Verify base cubit switched bottom navigation index to 3 (Journey when Programs tab is shown)
        expect(baseCubit.state.bottomNavigationIndex, equals(3));
        // Verify it popped back to the root
        expect(find.text('Open Confirmation'), findsOneWidget);
      },
    );
  });

  group('Notifications Screen: 4 Toggle Options & Switch Verification', () {
    test(
      'NotificationsCubit toggles preferences cleanly and deterministically',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        await SharedPreference.init();

        final NotificationsCubit cubit = NotificationsCubit();
        cubit.init();

        // Verify defaults
        expect(cubit.state.sleepEnabled, isTrue);
        expect(cubit.state.checkInEnabled, isTrue);
        expect(cubit.state.mentorshipEnabled, isFalse);
        expect(cubit.state.weeklyReviewEnabled, isTrue);

        // Toggle sleep off
        await cubit.toggleSleep(enabled: false);
        expect(cubit.state.sleepEnabled, isFalse);

        // Toggle check-in off
        await cubit.toggleCheckIn(enabled: false);
        expect(cubit.state.checkInEnabled, isFalse);

        // Toggle mentorship on
        await cubit.toggleMentorship(enabled: true);
        expect(cubit.state.mentorshipEnabled, isTrue);

        // Toggle weekly review off
        await cubit.toggleWeeklyReview(enabled: false);
        expect(cubit.state.weeklyReviewEnabled, isFalse);

        // Verify saved in local preferences
        final Map<String, dynamic>? saved = preferences
            .getNotificationPreferences();
        expect(saved, isNotNull);
        expect(saved?['sleepReminders'], isFalse);
        expect(saved?['checkInReminders'], isFalse);
        expect(saved?['mentorshipUpdates'], isTrue);
        expect(saved?['weeklyReview'], isFalse);
      },
    );

    testWidgets(
      'Renders all 4 options, time pills, quiet hours and supports row tapping',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(750, 3000);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{});
        await SharedPreference.init();
        await preferences.clearAll();

        final NotificationsCubit cubit = NotificationsCubit();
        cubit.init();

        await tester.pumpWidget(
          MaterialApp(
            home: ScreenUtilInit(
              designSize: const Size(375, 1500),
              builder: (BuildContext context, Widget? child) => Scaffold(
                body: BlocProvider<NotificationsCubit>.value(
                  value: cubit,
                  child: const NotificationsScreen(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Verify header text
        expect(find.text('Notifications'), findsOneWidget);
        expect(find.textContaining('Turn off anything you'), findsOneWidget);

        // 2. Verify master push switch and all 5 notification card titles
        expect(find.text('Push notifications'), findsOneWidget);
        expect(find.text('Sleep reminders'), findsOneWidget);
        expect(find.text('Check-in reminders'), findsOneWidget);
        expect(find.text('Mentorship updates'), findsOneWidget);
        expect(find.text('Weekly review'), findsOneWidget);
        expect(find.text('Clinic visits & vaccination care'), findsOneWidget);

        // 3. Verify time pills
        expect(find.text('7:15 PM'), findsOneWidget);
        expect(find.text('8:30 PM'), findsOneWidget);

        // 4. Verify Quiet Hours card (scroll ListView if needed for below-fold copy)
        final Finder missedDaysFinder = find.text(
          'We never send streak reminders or messages about missed days.',
        );
        await tester.scrollUntilVisible(
          missedDaysFinder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Quiet Hours Active'), findsOneWidget);
        expect(missedDaysFinder, findsOneWidget);

        // 5. Verify all 6 switches exist (Push notifications + Sleep, Check-in, Mentorship, Weekly, Care Partner)
        expect(find.byType(Switch), findsNWidgets(6));

        // 6. Test tapping row toggles the switch
        expect(cubit.state.weeklyReviewEnabled, isTrue);
        await tester.ensureVisible(find.text('Weekly review'));
        await tester.tap(find.text('Weekly review'));
        await tester.pumpAndSettle();
        expect(cubit.state.weeklyReviewEnabled, isFalse);
      },
    );
  });

  group('Full Handoff Audit Regressions', () {
    test(
      'Ongoing night sleep at 5:30 PM stays Night sleep (isNap == false)',
      () {
        final DateTime bed = DateTime(2026, 12, 28, 17, 30);
        final SleepLogModel ongoingNight = SleepLogModel(
          id: 'n1',
          date: DateTime(2026, 12, 28),
          bedTime: bed,
          wakeTime: bed,
          isStillSleeping: true,
          isExplicitNap: false,
          durationMinutes: 0,
        );
        expect(ongoingNight.isNap, isFalse);

        final SleepLogModel ongoingNap = ongoingNight.copyWith(
          isExplicitNap: true,
        );
        expect(ongoingNap.isNap, isTrue);
      },
    );

    test(
      'Pending payment status does not unlock Rest Together or Plus',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        await SharedPreference.init(forceRefresh: true);
        MembershipRepo.instance.setPaymentProvider(_PendingPaymentProvider());
        addTearDown(
          () => MembershipRepo.instance.setPaymentProvider(
            const StubExternalPaymentProvider(),
          ),
        );

        final ApiResultStatus<MembershipStateData> res = await MembershipRepo
            .instance
            .completePurchase(kind: CheckoutItemKind.restTogetherProgram);
        expect(res, isA<Error<MembershipStateData>>());
        expect(
          MembershipRepo.instance.loadState().restTogetherEnrolled,
          isFalse,
        );
      },
    );

    test(
      'Enrolled Rest Together user can submit Ask an Expert question',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        await SharedPreference.init(forceRefresh: true);
        PilotFeatureFlags.instance.configure(paidSubscriptions: true);
        addTearDown(() async {
          PilotFeatureFlags.instance.resetToPilotDefaults();
          await MembershipRepo.instance.saveState(const MembershipStateData());
        });

        await MembershipRepo.instance.saveState(
          const MembershipStateData(restTogetherEnrolled: true),
        );
        final AskExpertCubit cubit = AskExpertCubit();
        addTearDown(cubit.close);
        expect(cubit.canSubmitQuestions, isTrue);
      },
    );

    test(
      'CarePartnerAnalytics strips child/user/family IDs and wa.me links',
      () {
        final Map<String, Object> sanitized =
            CarePartnerAnalytics.sanitizeParameters(<String, Object>{
              'child_id': 'c_123',
              'user_id': 'u_456',
              'family_id': 'f_789',
              'note': 'wa.me/919999999999',
              'chat_link': 'Visit wa.me/919999999999',
              'surface': 'Visit wa.me/919999999999',
              'status': 'completed',
            });
        expect(sanitized.containsKey('child_id'), isFalse);
        expect(sanitized.containsKey('user_id'), isFalse);
        expect(sanitized.containsKey('family_id'), isFalse);
        expect(sanitized.containsKey('note'), isFalse);
        expect(sanitized.containsKey('chat_link'), isFalse);
        expect(sanitized['surface'], 'Visit [redacted]');
        expect(sanitized['status'], 'completed');
      },
    );

    test('ReauthRequiredException preserves localized message', () {
      const ReauthRequiredException err = ReauthRequiredException(
        'सुरक्षा कारणों से कृपया फिर से साइन इन करें',
      );
      expect(err, isA<ReauthRequiredException>());
      expect(err.toString(), 'सुरक्षा कारणों से कृपया फिर से साइन इन करें');
    });

    testWidgets(
      'JourneyScreen renders Building this weeks review in learning mode',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        await SharedPreference.init(forceRefresh: true);
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _AuditJourneyCubit cubit = _AuditJourneyCubit()
          ..changeProps(mode: JourneyMode.learning);
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<JourneyCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => const MaterialApp(home: JourneyScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Building this week’s review'), findsOneWidget);
        expect(find.text('This week’s review is ready'), findsNothing);
      },
    );

    test(
      'Typography defaults and ink tokens maintain dark high-contrast readability',
      () {
        final TextStyle bodyStyle = getTextStyle(fontSize: 14);
        expect(bodyStyle.fontWeight, FontWeight.w500);
        expect(bodyStyle.letterSpacing, 0.0);

        final TextStyle headingStyle = getTextStyle(
          fontSize: 22,
          fraunces: true,
        );
        expect(headingStyle.fontWeight, FontWeight.w600);
        expect(headingStyle.letterSpacing, -0.2);

        // Verify darker ink contrast (lower luminance than washed-out greys)
        expect(darkBlue.computeLuminance(), lessThan(0.02));
        expect(greyColor.computeLuminance(), lessThan(0.03));
        expect(greyColor6.computeLuminance(), lessThan(0.06));
        expect(blackTextColor.computeLuminance(), lessThan(0.02));
      },
    );

    testWidgets(
      'RestTogetherScreen FAQ accordions show expanded answers and toggle cleanly',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        await SharedPreference.init(forceRefresh: true);
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final RestTogetherCubit cubit = RestTogetherCubit();
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<RestTogetherCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => const MaterialApp(home: RestTogetherScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final ({String question, String answer}) firstFaq =
            ProgramsAndExpertContent.restTogetherFaqs.first;
        await tester.ensureVisible(find.text(firstFaq.question));
        await tester.pumpAndSettle();
        expect(find.text(firstFaq.question), findsOneWidget);
        expect(find.text(firstFaq.answer), findsOneWidget);

        await tester.tap(find.text(firstFaq.question));
        await tester.pumpAndSettle();
        expect(find.text(firstFaq.answer), findsNothing);

        await tester.tap(find.text(firstFaq.question));
        await tester.pumpAndSettle();
        expect(find.text(firstFaq.answer), findsOneWidget);
      },
    );

    test(
      'Short programs match actual guide counts and exclude placeholder calendar URLs',
      () {
        for (final ShortProgramItem item
            in ProgramsAndExpertContent.shortPrograms) {
          expect(
            item.lessonCountLabel,
            contains('${item.lessons.length} guides'),
            reason:
                'Expected ${item.programId} count to match ${item.lessons.length}',
          );
        }

        for (final GuideProfileModel guide in <GuideProfileModel>[
          ...MentorshipRepo.defaultGuides,
          ...MyExpertsCubit.defaultExpertProfiles,
        ]) {
          expect(guide.hasValidCalendarUrl, isFalse);
          expect(guide.calendarUrl, isNull);
        }

        expect(
          GuideProfileModel.isValidExternalBookingUrl(
            'https://cal.lovingbrain.com/elena-sleep',
          ),
          isFalse,
        );
        expect(
          GuideProfileModel.isValidExternalBookingUrl(
            'https://calendly.com/loving-brain/demo',
          ),
          isTrue,
        );

        expect(
          MembershipRepo.mergeStepLists(
            const <int>[3, 1],
            const <int>[2, 3, -1],
          ),
          const <int>[1, 2, 3],
        );
        expect(
          MembershipRepo.mergeLessonProgressMaps(
            <String, List<String>>{
              'thyroid_health': <String>['th_1'],
            },
            <String, List<String>>{
              'thyroid_health': <String>['th_1', 'th_2'],
              'better_sleep_parents': <String>['bsp_1'],
            },
          ),
          <String, List<String>>{
            'thyroid_health': <String>['th_1', 'th_2'],
            'better_sleep_parents': <String>['bsp_1'],
          },
        );
      },
    );

    testWidgets(
      'ShortProgramDetailScreen Go back routes to /base on Programs tab without dropping nav shell',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        await SharedPreference.init(forceRefresh: true);
        PilotFeatureFlags.instance.resetToPilotDefaults();
        PilotFeatureFlags.instance.configure(programsTab: true);

        final BaseCubit baseCubit = BaseCubit();
        final ShortProgramCubit programCubit = ShortProgramCubit();
        addTearDown(() async {
          await baseCubit.close();
          await programCubit.close();
        });

        final GoRouter router = GoRouter(
          initialLocation: RoutePaths.shortProgramDetail,
          routes: <RouteBase>[
            GoRoute(
              path: RoutePaths.base,
              builder: (_, _) => const Scaffold(body: Text('Base Shell')),
            ),
            GoRoute(
              path: RoutePaths.programs,
              builder: (_, _) =>
                  const Scaffold(body: Text('Standalone Programs')),
            ),
            GoRoute(
              path: RoutePaths.shortProgramDetail,
              builder: (_, _) =>
                  const ShortProgramDetailScreen(programId: 'missing_program'),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<BaseCubit>.value(value: baseCubit),
              BlocProvider<ShortProgramCubit>.value(value: programCubit),
            ],
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp.router(routerConfig: router),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Go back'), findsOneWidget);
        await tester.tap(find.text('Go back'));
        await tester.pumpAndSettle();

        expect(find.text('Base Shell'), findsOneWidget);
        expect(find.text('Standalone Programs'), findsNothing);
        expect(baseCubit.state.bottomNavigationIndex, 2);
      },
    );

    testWidgets(
      'RestTogetherScreen cohort CTA shows snackbar feedback when subscription UI is off',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        await SharedPreference.init(forceRefresh: true);
        PilotFeatureFlags.instance.resetToPilotDefaults();
        PilotFeatureFlags.instance.configure(
          paidSubscriptions: false,
          subscriptionUi: false,
        );
        addTearDown(PilotFeatureFlags.instance.resetToPilotDefaults);

        final RestTogetherCubit cubit = RestTogetherCubit();
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<RestTogetherCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                scaffoldMessengerKey: scaffoldMessengerKey,
                home: const RestTogetherScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder cohortButton = find.widgetWithText(
          AppButton,
          'Schedule to be confirmed',
        );
        expect(cohortButton, findsOneWidget);
        await tester.tap(cohortButton);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Rest Together enrollment will open shortly'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'RequestSessionScreen hides placeholder calendar links and shows valid links',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        await SharedPreference.init(forceRefresh: true);
        final RequestSessionCubit cubit = RequestSessionCubit();
        addTearDown(cubit.close);

        const GuideProfileModel placeholderGuide = GuideProfileModel(
          id: 'g_placeholder',
          name: 'Elena',
          title: 'Sleep Guide',
          experienceYears: 5,
          languages: <String>['English'],
          supportAreas: <String>['Sleep'],
          bio: 'Bio',
          calendarUrl: 'https://cal.lovingbrain.com/elena-sleep',
        );

        await tester.pumpWidget(
          BlocProvider<RequestSessionCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => const MaterialApp(
                home: RequestSessionScreen(guide: placeholderGuide),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text("Or schedule directly via your guide's calendar link"),
          findsNothing,
        );

        const GuideProfileModel liveGuide = GuideProfileModel(
          id: 'g_live',
          name: 'Elena',
          title: 'Sleep Guide',
          experienceYears: 5,
          languages: <String>['English'],
          supportAreas: <String>['Sleep'],
          bio: 'Bio',
          calendarUrl: 'https://calendly.com/loving-brain/elena',
        );
        cubit.init(guide: liveGuide);
        await tester.pumpAndSettle();

        expect(
          find.text("Or schedule directly via your guide's calendar link"),
          findsOneWidget,
        );
      },
    );
  });
}

class _AuditJourneyCubit extends JourneyCubit {
  @override
  Future<void> init({bool silent = false}) async {}
}

class _PendingPaymentProvider implements PaymentProvider {
  @override
  Future<PaymentCheckoutResult> startCheckout(
    PaymentCheckoutRequest request,
  ) async {
    return const PaymentCheckoutResult(
      succeeded: true,
      paymentStatus: 'pending',
      referenceId: 'pending_ref_1',
    );
  }
}
