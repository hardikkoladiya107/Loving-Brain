import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/ui/auth/otp/bloc/otp_cubit.dart';
import 'package:loving_brain/ui/auth/otp/otp_screen.dart';
import 'package:loving_brain/ui/care_timeline/bloc/care_timeline_cubit.dart';
import 'package:loving_brain/ui/care_timeline/care_timeline_screen.dart';
import 'package:loving_brain/ui/journey/bloc/journey_cubit.dart';
import 'package:loving_brain/ui/journey/bloc/journey_state.dart';
import 'package:loving_brain/ui/journey/journey_screen.dart';
import 'package:loving_brain/ui/mentorship_unavailable/bloc/mentorship_unavailable_cubit.dart';
import 'package:loving_brain/ui/mentorship_unavailable/mentorship_unavailable_screen.dart';
import 'package:loving_brain/ui/parent_success_guide/bloc/parent_success_guide_cubit.dart';
import 'package:loving_brain/ui/parent_success_guide/parent_success_guide_screen.dart';
import 'package:loving_brain/ui/privacy_data/bloc/privacy_data_cubit.dart';
import 'package:loving_brain/ui/privacy_data/privacy_data_screen.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:loving_brain/ui/widget/app_loading_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestOtpCubit extends OtpCubit {
  int verifyCalls = 0;

  @override
  Future<void> verifyOtp({VoidCallback? onSuccess}) async {
    if (state.isSubmitting) return;
    verifyCalls += 1;
    changeProps(
      verifyStatus: const ApiResultStatus.loading(),
      isSubmitting: true,
    );
  }
}

class _TestMentorshipUnavailableCubit extends MentorshipUnavailableCubit {
  @override
  void init() {}
}

class _TestParentSuccessGuideCubit extends ParentSuccessGuideCubit {
  @override
  Future<void> init({String? guideId}) async {}
}

class _TestPrivacyDataCubit extends PrivacyDataCubit {
  @override
  Future<void> init() async {}
}

class _TestJourneyCubit extends JourneyCubit {
  int initCalls = 0;
  int refreshCalls = 0;

  @override
  void init() {
    initCalls += 1;
    changeProps(fetchStatus: const ApiResultStatus.loading());
  }

  @override
  Future<void> refresh() async {
    refreshCalls += 1;
    changeProps(savedGuidanceCount: 3);
  }
}

class _TestCareTimelineCubit extends CareTimelineCubit {
  @override
  Future<void> init({bool syncSchedule = true}) async {
    changeProps(loadStatus: const ApiResultStatus.loading());
  }
}

Widget _wrapWithEasyLoading(Widget child) {
  return ScreenUtilInit(
    designSize: const Size(389, 844),
    minTextAdapt: true,
    splitScreenMode: true,
    builder: (BuildContext context, Widget? _) {
      return MaterialApp(builder: EasyLoading.init(), home: child);
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() {});

  group('Single Loader Per Screen Verification', () {
    testWidgets(
      'OtpScreen shows only button loader during verifyStatus loading (no EasyLoading overlay)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(389, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _TestOtpCubit cubit = _TestOtpCubit();

        await tester.pumpWidget(
          BlocProvider<OtpCubit>.value(
            value: cubit,
            child: _wrapWithEasyLoading(
              const OtpScreen(
                destination: 'parent@example.com',
                isPhoneAuth: false,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        cubit.onOtpChanged('123456');
        await cubit.verifyOtp();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(cubit.verifyCalls, 1);
        expect(EasyLoading.isShow, isFalse);

        final AppButton continueBtn = tester.widget<AppButton>(
          find.byType(AppButton),
        );
        expect(continueBtn.isLoading, isTrue);
        expect(find.byType(SpinKitThreeBounce), findsOneWidget);

        // Guard prevents duplicate verification submission while already submitting.
        await cubit.verifyOtp();
        expect(cubit.verifyCalls, 1);

        // Resend link has no button loader, so screen EasyLoading must show.
        cubit.changeProps(
          isSubmitting: false,
          resendStatus: const ApiResultStatus.loading(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(EasyLoading.isShow, isTrue);
        final AppButton afterVerifyBtn = tester.widget<AppButton>(
          find.byType(AppButton),
        );
        expect(afterVerifyBtn.isLoading, isFalse);

        unawaited(EasyLoading.dismiss(animation: false));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await cubit.close();
      },
    );

    testWidgets(
      'MentorshipUnavailableScreen renders button loading when joining waitlist',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(389, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _TestMentorshipUnavailableCubit cubit =
            _TestMentorshipUnavailableCubit();
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<MentorshipUnavailableCubit>.value(
            value: cubit,
            child: _wrapWithEasyLoading(const MentorshipUnavailableScreen()),
          ),
        );
        await tester.pump();

        cubit.changeProps(
          isLoading: true,
          waitlistStatus: const ApiResultStatus.loading(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(EasyLoading.isShow, isFalse);
        expect(find.byType(SpinKitThreeBounce), findsOneWidget);
      },
    );

    testWidgets(
      'ParentSuccessGuideScreen shows AppLoadingIndicator while loading before empty state',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(389, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _TestParentSuccessGuideCubit cubit =
            _TestParentSuccessGuideCubit();
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<ParentSuccessGuideCubit>.value(
            value: cubit,
            child: _wrapWithEasyLoading(const ParentSuccessGuideScreen()),
          ),
        );
        await tester.pump();

        cubit.changeProps(isLoading: true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(AppLoadingIndicator), findsOneWidget);
        expect(find.text('This guide is no longer available.'), findsNothing);

        cubit.changeProps(isLoading: false);
        await tester.pump();

        expect(find.byType(AppLoadingIndicator), findsNothing);
        expect(find.text('This guide is no longer available.'), findsOneWidget);
      },
    );

    test(
      'OtpCubit verifyOtp, resendOtp, and switchToAlternativeOtp return early while isSubmitting is true',
      () async {
        final OtpCubit cubit = OtpCubit();
        cubit.init(
          destination: 'parent@example.com',
          isPhoneAuth: false,
          linkedPhone: '+919999999999',
        );
        cubit.onOtpChanged('123456');
        cubit.changeProps(isSubmitting: true, canResend: true);

        await cubit.verifyOtp();
        await cubit.resendOtp();
        await cubit.switchToAlternativeOtp();

        expect(
          cubit.state.verifyStatus,
          const ApiResultStatus<dynamic>.initial(),
        );
        expect(
          cubit.state.resendStatus,
          const ApiResultStatus<dynamic>.initial(),
        );
        expect(cubit.state.isSubmitting, isTrue);
        await cubit.close();
      },
    );

    testWidgets(
      'PrivacyDataScreen keeps EasyLoading visible during exportStatus loading even when importStatus is initial',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(389, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _TestPrivacyDataCubit cubit = _TestPrivacyDataCubit();
        cubit.changeProps(childName: 'Aarav');
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<PrivacyDataCubit>.value(
            value: cubit,
            child: _wrapWithEasyLoading(const PrivacyDataScreen()),
          ),
        );
        await tester.pump();

        cubit.changeProps(
          isExporting: true,
          exportStatus: const ApiResultStatus.loading(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(EasyLoading.isShow, isTrue);

        cubit.changeProps(
          isExporting: false,
          exportStatus: const ApiResultStatus.initial(),
        );
        for (int i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }

        expect(EasyLoading.isShow, isFalse);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'JourneyScreen does not show EasyLoading modal on init or refresh return',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(389, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _TestJourneyCubit cubit = _TestJourneyCubit();
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<JourneyCubit>.value(
            value: cubit,
            child: _wrapWithEasyLoading(const JourneyScreen()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(cubit.initCalls, 1);
        expect(EasyLoading.isShow, isFalse);

        await cubit.refresh();
        await tester.pump();
        expect(cubit.refreshCalls, 1);
        expect(cubit.state.savedGuidanceCount, 3);
        expect(EasyLoading.isShow, isFalse);
      },
    );

    test(
      'JourneyCubit.refresh preserves existing state and never emits loading status',
      () async {
        final JourneyCubit cubit = JourneyCubit();
        cubit.changeProps(
          mode: JourneyMode.trying,
          savedGuidanceCount: 4,
          isSleepJourneyEnrolled: true,
        );

        final List<ApiResultStatus<dynamic>> statuses =
            <ApiResultStatus<dynamic>>[];
        final StreamSubscription<JourneyState> sub = cubit.stream.listen((
          JourneyState s,
        ) {
          statuses.add(s.fetchStatus);
        });

        await cubit.refresh();

        expect(
          statuses.any((ApiResultStatus<dynamic> s) => s is Loging),
          isFalse,
        );
        expect(cubit.state.fetchStatus, isA<Initial<dynamic>>());

        await sub.cancel();
        await cubit.close();
      },
    );

    testWidgets(
      'CareTimelineScreen uses AppLoadingIndicator instead of CircularProgressIndicator when snapshot is null',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(389, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _TestCareTimelineCubit cubit = _TestCareTimelineCubit();
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<CareTimelineCubit>.value(
            value: cubit,
            child: _wrapWithEasyLoading(const CareTimelineScreen()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(EasyLoading.isShow, isFalse);
        expect(find.byType(AppLoadingIndicator), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      },
    );
  });
}
