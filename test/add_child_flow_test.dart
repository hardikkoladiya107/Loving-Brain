import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/ui/add_child/add_child_screen.dart';
import 'package:loving_brain/ui/onboarding/bloc/onboarding_cubit.dart';
import 'package:loving_brain/ui/today_screen/sheets/child_switcher_sheet.dart';
import 'package:loving_brain/ui/widget/app_back_button.dart';
import 'package:loving_brain/ui/widget/app_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/shared_preferences'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'getAll') {
              return <String, Object>{};
            }
            return true;
          },
        );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init();
  });

  group('OnboardingCubit Add-Another-Child State & Validation Tests', () {
    test(
      'beginAddAnotherChild starts on child page with parent location',
      () async {
        final UserModel user = UserModel(
          uid: 'user_123',
          parentName: 'Asha',
          relationshipToChild: 'Mother',
          location: 'Mumbai, India',
        );
        await preferences.saveUserModel(user);

        final OnboardingCubit cubit = OnboardingCubit();
        cubit.beginAddAnotherChild();

        expect(cubit.state.currentPage, equals(1));
        expect(cubit.state.totalPages, equals(1));
        expect(cubit.state.childName, isEmpty);
        expect(cubit.state.childDob, isNull);
        expect(cubit.state.location, contains('Mumbai, India'));

        await cubit.close();
      },
    );

    test(
      'updateChildName, updateChildDob, and selectChildGender update state',
      () async {
        final OnboardingCubit cubit = OnboardingCubit();
        cubit.beginAddAnotherChild();

        cubit.updateChildName('Maya');
        expect(cubit.state.childName, 'Maya');

        final DateTime dob = DateTime(2023, 5, 20);
        cubit.updateChildDob(formattedDate: '20 / 05 / 2023', dob: dob);
        expect(cubit.state.childDob, dob);
        expect(cubit.state.dateOfBirth, '20 / 05 / 2023');

        cubit.selectChildGender('Girl');
        expect(cubit.state.childGender, 'Girl');

        await cubit.close();
      },
    );

    test(
      'validateCurrentPage blocks empty child name or missing DOB',
      () async {
        final OnboardingCubit cubit = OnboardingCubit();
        cubit.beginAddAnotherChild();

        cubit.updateChildName('   ');
        expect(cubit.validateCurrentPage(), isFalse);
        expect(cubit.state.childNameError, isNotEmpty);
        expect(cubit.state.dateOfBirthError, isNotEmpty);

        cubit.updateChildName('Maya');
        cubit.updateChildDob(
          formattedDate: '20 / 05 / 2023',
          dob: DateTime(2023, 5, 20),
        );
        expect(cubit.validateCurrentPage(), isTrue);

        await cubit.close();
      },
    );
  });

  group('AddChildScreen Widget Rendering Tests', () {
    testWidgets(
      'Reuses the onboarding child pages, starting with the little one',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(389, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final OnboardingCubit cubit = OnboardingCubit();

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(389, 844),
            minTextAdapt: true,
            splitScreenMode: true,
            builder: (BuildContext context, Widget? _) {
              return BlocProvider<OnboardingCubit>.value(
                value: cubit,
                child: const MaterialApp(home: AddChildScreen()),
              );
            },
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('About your child'), findsOneWidget);
        expect(find.text("Child’s name"), findsOneWidget);
        expect(find.text('Date of birth'), findsOneWidget);
        expect(find.text('Gender (optional)'), findsOneWidget);
        expect(find.widgetWithText(AppButton, 'Add Child'), findsOneWidget);
        expect(find.text('COMMON ROUTINES & CONCERNS'), findsNothing);
        expect(find.byType(AppBackButton), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
        final Size backSize = tester.getSize(find.byType(AppBackButton));
        expect(backSize.width, closeTo(40.0, 1.0));
        expect(backSize.height, closeTo(40.0, 1.0));
      },
    );

    testWidgets(
      'ChildSwitcherSheet separates + Add another child from Edit active child profile',
      (WidgetTester tester) async {
        final ChildModel activeChild = ChildModel(
          childName: 'Emma',
          childAge: '3 years',
          parentReferenceIds: <String>['uid_1'],
        );
        await preferences.saveChildModel(activeChild);

        tester.view.physicalSize = const Size(389, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(389, 844),
            minTextAdapt: true,
            splitScreenMode: true,
            builder: (BuildContext context, Widget? _) {
              return const MaterialApp(
                home: Scaffold(body: ChildSwitcherSheet()),
              );
            },
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.widgetWithText(AppButton, '+ Add another child'),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(AppButton, 'Edit active child profile'),
          findsOneWidget,
        );
      },
    );
  });
}
