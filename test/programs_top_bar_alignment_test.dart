import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/ui/programs/bloc/programs_cubit.dart';
import 'package:loving_brain/ui/programs/programs_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubProgramsCubit extends ProgramsCubit {
  @override
  Future<void> init({String initialProgramId = ''}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SharedPreference.init(forceRefresh: true);
    CarePartnerRepo.instance.clearCache();
    PilotFeatureFlags.instance.resetToPilotDefaults();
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
    PilotFeatureFlags.instance.resetToPilotDefaults();
  });

  group('ProgramsScreen top bar alignment', () {
    testWidgets(
      'aligns My learning pill flush to the right edge when displayed as tab',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _StubProgramsCubit cubit = _StubProgramsCubit();
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<ProgramsCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(389, 780),
              builder: (_, _) => MaterialApp(
                home: const ProgramsScreen(),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder myLearningButton = find.byKey(
          const ValueKey<String>('programs_my_learning_button'),
        );
        expect(myLearningButton, findsOneWidget);

        final Rect buttonRect = tester.getRect(myLearningButton);
        final Rect cardRect = tester.getRect(
          find
              .ancestor(
                of: find.text('Guided programs (review pending)'),
                matching: find.byType(Container),
              )
              .first,
        );

        expect(buttonRect.right, closeTo(cardRect.right, 1.0));
      },
    );

    testWidgets(
      'aligns My learning pill flush right with back button and long child name',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await preferences.saveChildModel(
          ChildModel(
            childName: 'Aarav Vardhan Sharma',
            primaryParentUid: 'parent_1',
            childDob: DateTime.now().subtract(const Duration(days: 365)),
          ),
        );

        final _StubProgramsCubit cubit = _StubProgramsCubit();
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<ProgramsCubit>.value(
            value: cubit,
            child: ScreenUtilInit(
              designSize: const Size(389, 780),
              builder: (_, _) => MaterialApp(
                home: Builder(
                  builder: (BuildContext context) => Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ProgramsScreen(),
                            ),
                          );
                        },
                        child: const Text('Push Programs'),
                      ),
                    ),
                  ),
                ),
                builder: EasyLoading.init(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Push Programs'));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

        final Finder myLearningButton = find.byKey(
          const ValueKey<String>('programs_my_learning_button'),
        );
        final Rect buttonRect = tester.getRect(myLearningButton);
        final Rect cardRect = tester.getRect(
          find
              .ancestor(
                of: find.text('Guided programs (review pending)'),
                matching: find.byType(Container),
              )
              .first,
        );

        expect(buttonRect.right, closeTo(cardRect.right, 1.0));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
