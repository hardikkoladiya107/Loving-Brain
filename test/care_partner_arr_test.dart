import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/content/programs_catalog.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/pre_opd_formatter.dart';
import 'package:loving_brain/core/vaccination_reminder_copy.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/notification_preferences_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/notification_util.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/router/route_paths.dart';
import 'package:loving_brain/ui/care_pass_entry/bloc/care_pass_entry_cubit.dart';
import 'package:loving_brain/ui/care_pass_entry/care_pass_entry_screen.dart';
import 'package:loving_brain/ui/care_pass_entry/widgets/qr_partner_scanner_sheet.dart';
import 'package:loving_brain/ui/care_timeline/bloc/care_timeline_cubit.dart';
import 'package:loving_brain/ui/care_timeline/care_timeline_screen.dart';
import 'package:loving_brain/ui/care_timeline/sheets/dose_confirmation_sheet.dart';
import 'package:loving_brain/ui/care_timeline/sheets/optional_vaccine_sheet.dart';
import 'package:loving_brain/ui/child_profile_v2/bloc/child_profile_v2_cubit.dart';
import 'package:loving_brain/ui/onboarding/bloc/onboarding_cubit.dart';
import 'package:loving_brain/ui/onboarding/widgets/info_chip.dart';
import 'package:loving_brain/ui/programs/bloc/programs_cubit.dart';
import 'package:loving_brain/ui/safety_concern/safety_concern_screen.dart';
import 'package:loving_brain/ui/today_screen/bloc/today_cubit.dart';
import 'package:loving_brain/ui/today_screen/widgets/care_partner_card.dart';

void main() {
  group('Care Partner ARR Layer unit tests', () {
    test('normalizeCode extracts partner code from text and QR URLs', () {
      expect(
        CarePartnerRepo.instance.normalizeCode('  kochi-arun150 '),
        'KOCHI-ARUN150',
      );
      expect(
        CarePartnerRepo.instance.normalizeCode(
          'https://www.lovingbrain.com/care-pass?code=kochi-arun150',
        ),
        'KOCHI-ARUN150',
      );
      expect(
        CarePartnerRepo.instance.normalizeCode(
          'lovingbrain://care-pass/KOCHI-ARUN150',
        ),
        'KOCHI-ARUN150',
      );
    });

    test('PreOpdFormatter creates 3 concise non-diagnostic bullets', () {
      final PreOpdSummaryOutput out = PreOpdFormatter.build(
        childName: 'Nunu',
        sleepObservation: 'Waking around 2 AM',
        feedingRoutineObservation: 'Shorter evening feeds',
        topQuestion: 'Is this normal for 10 weeks?',
      );

      expect(out.bullets.length, 3);
      expect(out.bullets[0], contains('Nunu'));
      expect(out.bullets[1], contains('Shorter evening feeds'));
      expect(out.bullets[2], contains('Is this normal for 10 weeks?'));
      expect(out.summaryText, contains('non-diagnostic'));
    });

    test(
      'CarePassModel handles active, expiringSoon (<=15d), expired, and personalPass',
      () {
        final DateTime now = DateTime(2026, 6, 1);

        final CarePassModel active = CarePassModel(
          familyId: 'u1',
          clinicPartnerId: 'clinic_1',
          passType: CarePassType.clinicSponsored,
          expiresAt: DateTime(2026, 7, 15),
          status: CarePassStatus.active,
        );
        expect(active.effectiveStatus(now: now), CarePassStatus.active);
        expect(active.hasFullProgramAccess(now: now), true);

        final CarePassModel expiringSoon = CarePassModel(
          familyId: 'u1',
          clinicPartnerId: 'clinic_1',
          passType: CarePassType.clinicSponsored,
          expiresAt: DateTime(2026, 6, 10),
          status: CarePassStatus.active,
        );
        expect(
          expiringSoon.effectiveStatus(now: now),
          CarePassStatus.expiringSoon,
        );
        expect(expiringSoon.hasFullProgramAccess(now: now), true);

        final CarePassModel expired = CarePassModel(
          familyId: 'u1',
          clinicPartnerId: 'clinic_1',
          passType: CarePassType.clinicSponsored,
          expiresAt: DateTime(2026, 5, 20),
          status: CarePassStatus.active,
        );
        expect(expired.effectiveStatus(now: now), CarePassStatus.expired);
        expect(expired.hasFullProgramAccess(now: now), false);
        expect(expired.isLinkedToClinic, true);

        final CarePassModel personal = CarePassModel(
          familyId: 'u1',
          clinicPartnerId: 'clinic_1',
          passType: CarePassType.personalPass,
          expiresAt: DateTime(2026, 12, 1),
          status: CarePassStatus.active,
        );
        expect(personal.isLinkedToClinic, true);
        expect(personal.hasFullProgramAccess(now: now), true);
      },
    );

    test('VaccinationReminderCopy avoids guilt and never invents dates', () {
      final ChildCareEventModel dueSoon = ChildCareEventModel(
        childId: 'c1',
        familyId: 'u1',
        careEventId: 'vac_6w',
        careEventType: 'vaccination',
        displayLabel: '6-week routine care & vaccines',
        status: CareEventStatus.dueSoon,
      );
      final String dueTitle = VaccinationReminderCopy.titleForEvent(
        event: dueSoon,
        childName: 'Nunu',
      );
      final String dueSub = VaccinationReminderCopy.subtitleForEvent(
        event: dueSoon,
      );
      expect(dueTitle.toLowerCase(), isNot(contains('missed')));
      expect(dueSub, contains('around this stage'));

      final DateTime confirmed = DateTime(2026, 12, 15);
      final ChildCareEventModel booked = dueSoon.copyWith(
        status: CareEventStatus.booked,
        confirmedDate: confirmed,
      );
      final String bookedTitle = VaccinationReminderCopy.titleForEvent(
        event: booked,
        childName: 'Nunu',
      );
      expect(bookedTitle, contains(DateFormat('d MMM yyyy').format(confirmed)));

      final ChildCareEventModel unknown = dueSoon.copyWith(
        status: CareEventStatus.unknown,
        visitStatus: StageVisitStatus.notYet,
      );
      final String unknownTitle = VaccinationReminderCopy.titleForEvent(
        event: unknown,
        childName: 'Nunu',
      );
      expect(unknownTitle, 'Did you attend this clinic visit?');
      expect(unknownTitle.toLowerCase(), isNot(contains('missed')));
    });

    test(
      'Critical QA test: Visit attended + deferred dose stays partially_complete and visible in Next Up',
      () {
        const RoutineVaccineItemModel vacA = RoutineVaccineItemModel(
          doseId: 'opv_1',
          displayName: 'OPV-1',
        );
        const RoutineVaccineItemModel vacB = RoutineVaccineItemModel(
          doseId: 'pcv_1',
          displayName: 'PCV-1',
        );
        final ChildCareEventModel partialStage = ChildCareEventModel(
          childId: 'c1',
          familyId: 'u1',
          careEventId: '6w',
          stageId: '6w',
          careEventType: 'vaccination',
          displayLabel: '6-Week Vaccination & Check-up',
          items: const <RoutineVaccineItemModel>[vacA, vacB],
          visitStatus: StageVisitStatus.attended,
          visitAttendedAt: DateTime(2026, 6, 15),
          stageStatus: StageCompletionStatus.partiallyComplete,
          status: CareEventStatus.dueSoon,
          doseStatusMap: const <String, VaccineDoseStatus>{
            'opv_1': VaccineDoseStatus.given,
            'pcv_1': VaccineDoseStatus.deferred,
          },
          doseGivenAt: <String, DateTime>{'opv_1': DateTime(2026, 6, 15)},
          deferredDoseIds: const <String>['pcv_1'],
        );

        expect(partialStage.isPartiallyComplete, isTrue);
        expect(partialStage.isFullyDone, isFalse);
        expect(partialStage.givenDoses.length, 1);
        expect(
          partialStage.openDoses.map((RoutineVaccineItemModel e) => e.doseId),
          <String>['pcv_1'],
        );
        expect(partialStage.clinicConfirmedFollowupAt, isNull);

        final CarePartnerSnapshot snap = CarePartnerSnapshot(
          carePass: const CarePassModel(familyId: 'u1'),
          careEvents: <ChildCareEventModel>[partialStage],
        );
        expect(snap.nextUpEvents.length, 1);
        expect(snap.doneEvents, isEmpty);

        final String title = VaccinationReminderCopy.titleForEvent(
          event: partialStage,
          childName: 'Nunu',
        );
        expect(title, 'Visit attended · PCV-1 open');
      },
    );

    test('shouldShowTodayReminder hides distant future stages >14d away', () {
      final DateTime now = DateTime(2026, 6, 15);
      final ChildCareEventModel farFuture = ChildCareEventModel(
        childId: 'c1',
        familyId: 'u1',
        careEventId: '9_12m',
        careEventType: 'vaccination',
        displayLabel: '9-12m',
        recommendedWindowStart: now.add(const Duration(days: 45)),
        dueSoonDaysBefore: 14,
        status: CareEventStatus.upcoming,
      );
      expect(farFuture.shouldShowTodayReminder(now: now), isFalse);

      final ChildCareEventModel nearFuture = ChildCareEventModel(
        childId: 'c1',
        familyId: 'u1',
        careEventId: '6w',
        careEventType: 'vaccination',
        displayLabel: '6w',
        recommendedWindowStart: now.add(const Duration(days: 10)),
        dueSoonDaysBefore: 14,
        status: CareEventStatus.upcoming,
      );
      expect(nearFuture.shouldShowTodayReminder(now: now), isTrue);
    });

    test(
      'ProgramsCatalog provides Foundations (3 free) and Growth (2 free)',
      () {
        final ProgramCatalogItem? foundations = ProgramsCatalog.byId(
          ProgramsCatalog.foundationsProgramId,
        );
        final ProgramCatalogItem? growth = ProgramsCatalog.byId(
          ProgramsCatalog.growthProgramId,
        );
        expect(foundations, isNotNull);
        expect(growth, isNotNull);
        expect(foundations!.modules.where((m) => m.isFreePreview).length, 3);
        expect(growth!.modules.where((m) => m.isFreePreview).length, 2);
      },
    );

    test(
      'ChildModel & UserModel serialize EDD and Care Partner fields cleanly',
      () {
        final DateTime edd = DateTime(2027, 2, 14);
        final ChildModel child = ChildModel(
          childName: 'Baby',
          expectedDueDate: edd,
          scheduleRegion: 'IN_IAP',
        );
        expect(child.isExpectedDueDateOnly, true);
        expect(child.effectiveDobOrEdd, edd);

        final Map<String, dynamic> childJson = child.toJson(forConvert: true);
        final ChildModel restoredChild = ChildModel.fromJson(childJson);
        expect(restoredChild.expectedDueDate?.year, 2027);
        expect(restoredChild.scheduleRegion, 'IN_IAP');

        final UserModel user = UserModel(
          uid: 'u1',
          clinicPartnerId: 'clinic_kochi_arun',
          carePassStatus: 'active',
          carePassType: 'clinic_sponsored',
          carePassExpiresAt: DateTime(2026, 12, 31),
        );
        final UserModel restoredUser = UserModel.fromJson(
          user.toJson(forConvert: true),
          fromConvert: true,
        );
        expect(restoredUser.clinicPartnerId, 'clinic_kochi_arun');
        expect(restoredUser.carePassStatus, 'active');
        expect(restoredUser.carePassType, 'clinic_sponsored');
      },
    );

    test(
      'OnboardingCubit validates newborns born today and EDD boundaries',
      () {
        final OnboardingCubit cubit = OnboardingCubit();
        cubit.onPageChanged(3);
        cubit.updateChildName('Nunu');
        cubit.selectChildGender('Boy');

        // Newborn born today should be accepted in DOB mode
        final DateTime today = DateTime.now();
        cubit.setExpectedDueDateMode(false);
        cubit.updateChildDob(
          formattedDate: DateFormat('d MMMM yyyy').format(today),
          dob: DateTime(today.year, today.month, today.day),
        );
        expect(cubit.validateCurrentPage(), true);

        // Future DOB rejected in DOB mode
        cubit.updateChildDob(
          formattedDate: 'future',
          dob: today.add(const Duration(days: 5)),
        );
        expect(cubit.validateCurrentPage(), false);

        // Future EDD accepted in EDD mode
        cubit.setExpectedDueDateMode(true);
        cubit.updateChildDob(
          formattedDate: '15 February 2027',
          dob: today.add(const Duration(days: 60)),
        );
        expect(cubit.validateCurrentPage(), true);
        cubit.close();
      },
    );

    test(
      'NotificationPreferencesModel & NotificationUtil route ARR notifications',
      () {
        final NotificationPreferencesModel prefs =
            NotificationPreferencesModel.defaultPreferences();
        expect(prefs.isNotificationAllowed(type: 'care_partner'), true);
        expect(prefs.isNotificationAllowed(type: 'vaccination_due'), true);
        expect(prefs.isNotificationAllowed(type: 'pass_expiring'), true);
        expect(prefs.isNotificationAllowed(type: 'prepare_for_visit'), true);
        expect(prefs.isNotificationAllowed(type: 'mentor_booking'), true);

        final NotificationPreferencesModel mutedCare = prefs.copyWith(
          carePartnerReminders: false,
        );
        expect(mutedCare.isNotificationAllowed(type: 'vaccination_due'), false);

        expect(
          NotificationUtil.resolveRouteForPayload('vaccination_due'),
          RoutePaths.careTimeline,
        );
        expect(
          NotificationUtil.resolveRouteForPayload('prepare_for_visit'),
          RoutePaths.preOpdBrief,
        );
        expect(
          NotificationUtil.resolveRouteForPayload('mentor_booking'),
          RoutePaths.myExperts,
        );
      },
    );

    test(
      'ClinicPartnerModel normalizes URLs & ProgramsCubit enforces unlink lock',
      () {
        const ClinicPartnerModel waClinic = ClinicPartnerModel(
          clinicPartnerId: 'c1',
          name: 'Clinic',
          bookingUrl: 'wa.me/919847000150',
        );
        expect(waClinic.effectiveBookingUrl, 'https://wa.me/919847000150');
        expect(waClinic.isWhatsAppRoute, true);

        final ProgramsCubit pCubit = ProgramsCubit();
        pCubit.changeProps(
          snapshot: CarePartnerSnapshot(
            carePass: const CarePassModel(
              familyId: 'u1',
              status: CarePassStatus.unlinked,
            ),
            entitlements: <String, ProgramEntitlementModel>{
              ProgramsCatalog.foundationsProgramId: ProgramEntitlementModel(
                familyId: 'u1',
                programId: ProgramsCatalog.foundationsProgramId,
                source: 'clinic_pass',
                fullAccess: true,
                unlockedUntil: DateTime.now().add(const Duration(days: 30)),
              ),
            },
          ),
        );
        expect(
          pCubit.isProgramUnlocked(ProgramsCatalog.foundationsProgramId),
          false,
        );
        pCubit.close();
      },
    );

    test('ChildProfileV2Cubit switches cleanly between EDD and DOB modes', () {
      final ChildProfileV2Cubit cubit = ChildProfileV2Cubit();
      cubit.setExpectedDueDateMode(true);
      expect(cubit.state.isExpectedDueDate, true);
      cubit.setExpectedDueDateMode(false);
      expect(cubit.state.isExpectedDueDate, false);
      cubit.close();
    });
  });

  group('CarePartnerCard widget tests', () {
    testWidgets('shows linked clinic, expiring pass actions, and booking CTA', (
      WidgetTester tester,
    ) async {
      final TodayCubit todayCubit = TodayCubit();
      todayCubit.changeProps(
        childName: 'Nunu',
        carePartnerSnapshot: CarePartnerSnapshot(
          carePass: CarePassModel(
            familyId: 'u1',
            clinicPartnerId: 'clinic_kochi_arun',
            passType: CarePassType.clinicSponsored,
            expiresAt: DateTime.now().add(const Duration(days: 7)),
            status: CarePassStatus.active,
          ),
          clinicPartner: const ClinicPartnerModel(
            clinicPartnerId: 'clinic_kochi_arun',
            name: "Dr. Arun's Child Care Clinic",
            location: 'Kochi',
            bookingUrl: 'https://wa.me/919847000150',
          ),
          careEvents: const <ChildCareEventModel>[
            ChildCareEventModel(
              childId: 'c1',
              familyId: 'u1',
              careEventId: 'vac_6w',
              careEventType: 'vaccination',
              displayLabel: '6-week routine care & vaccines',
              status: CareEventStatus.dueSoon,
            ),
          ],
          preOpdBriefs: <PreOpdBriefModel>[
            PreOpdBriefModel(
              briefId: 'b1',
              familyId: 'u1',
              childId: 'c1',
              sleepObservation: 'Waking at 3am',
              feedingRoutineObservation: 'Steady feeds',
              topQuestion: 'Check 6w schedule',
              bullets: const <String>['Sleep', 'Feeding', 'Question'],
              summaryText: 'Summary',
              createdAt: DateTime(2026, 6, 1),
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(389, 780),
          builder: (_, _) => MaterialApp(
            home: BlocProvider<TodayCubit>.value(
              value: todayCubit,
              child: const Scaffold(
                body: SingleChildScrollView(child: CarePartnerCard()),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text("Dr. Arun's Child Care Clinic"), findsOneWidget);
      expect(find.text('Pass Expiring Soon'), findsOneWidget);
      expect(
        find.text('Ready for your visit · Pre-OPD summary'),
        findsOneWidget,
      );
      expect(find.text('Book Next OPD / Vaccination'), findsOneWidget);
      expect(find.text('Renew via clinic'), findsOneWidget);
      expect(find.text('Personal Pass'), findsOneWidget);
      await todayCubit.close();
    });

    testWidgets(
      'hides due-soon banner when no next visit exists even if clinic linked',
      (WidgetTester tester) async {
        final TodayCubit todayCubit = TodayCubit();
        todayCubit.changeProps(
          childName: 'Nunu',
          carePartnerSnapshot: CarePartnerSnapshot(
            carePass: CarePassModel(
              familyId: 'u1',
              clinicPartnerId: 'clinic_kochi_arun',
              passType: CarePassType.clinicSponsored,
              expiresAt: DateTime.now().subtract(const Duration(days: 5)),
              status: CarePassStatus.active,
            ),
            clinicPartner: const ClinicPartnerModel(
              clinicPartnerId: 'clinic_kochi_arun',
              name: "Dr. Arun's Child Care Clinic",
              location: 'Kochi',
              bookingUrl: 'https://wa.me/919847000150',
            ),
          ),
        );

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(389, 780),
            builder: (_, _) => MaterialApp(
              home: BlocProvider<TodayCubit>.value(
                value: todayCubit,
                child: const Scaffold(
                  body: SingleChildScrollView(child: CarePartnerCard()),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text("Dr. Arun's Child Care Clinic"), findsOneWidget);
        expect(find.text('Sponsored Pass Expired'), findsOneWidget);
        expect(find.textContaining('expired on'), findsOneWidget);
        expect(find.textContaining('due soon'), findsNothing);
        expect(find.text('Book Next OPD / Vaccination'), findsOneWidget);
        await todayCubit.close();
      },
    );

    testWidgets('shows Direct Parent reminder without clinic branding', (
      WidgetTester tester,
    ) async {
      final TodayCubit todayCubit = TodayCubit();
      todayCubit.changeProps(
        childName: 'Nunu',
        carePartnerSnapshot: const CarePartnerSnapshot(
          carePass: CarePassModel(
            familyId: 'u1',
            passType: CarePassType.directFree,
            status: CarePassStatus.directFree,
          ),
          careEvents: <ChildCareEventModel>[
            ChildCareEventModel(
              childId: 'c1',
              familyId: 'u1',
              careEventId: 'vac_6w',
              careEventType: 'vaccination',
              displayLabel: '6-week routine care & vaccines',
              status: CareEventStatus.upcoming,
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(389, 780),
          builder: (_, _) => MaterialApp(
            home: BlocProvider<TodayCubit>.value(
              value: todayCubit,
              child: const Scaffold(
                body: SingleChildScrollView(child: CarePartnerCard()),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('Routine care is coming up around this stage'),
        findsOneWidget,
      );
      expect(find.text('Link a Clinic Care Pass'), findsOneWidget);
      expect(find.text('Enter Clinic Code'), findsOneWidget);
      expect(find.text('Personal Pass'), findsOneWidget);
      expect(find.text('Book Next OPD / Vaccination'), findsNothing);
      await todayCubit.close();
    });

    testWidgets(
      'State 5 after expected visit renders Yes / Not yet / Reschedule cleanly',
      (WidgetTester tester) async {
        final TodayCubit todayCubit = TodayCubit();
        todayCubit.changeProps(
          childName: 'Nunu',
          carePartnerSnapshot: const CarePartnerSnapshot(
            carePass: CarePassModel(
              familyId: 'u1',
              passType: CarePassType.directFree,
              status: CarePassStatus.directFree,
            ),
            careEvents: <ChildCareEventModel>[
              ChildCareEventModel(
                childId: 'c1',
                familyId: 'u1',
                careEventId: 'vac_6w',
                careEventType: 'vaccination',
                displayLabel: '6-week routine care & vaccines',
                status: CareEventStatus.unknown,
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(389, 780),
            builder: (_, _) => MaterialApp(
              home: BlocProvider<TodayCubit>.value(
                value: todayCubit,
                child: const Scaffold(
                  body: SingleChildScrollView(child: CarePartnerCard()),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Did you attend this clinic visit?'), findsOneWidget);
        expect(find.text('Visit attended'), findsOneWidget);
        expect(find.text('Not yet'), findsOneWidget);
        expect(find.text('Reschedule'), findsOneWidget);
        await todayCubit.close();
      },
    );

    testWidgets(
      'DoseConfirmationSheet lists stage vaccines without auto-marking them given and lets parent mark Given vs Deferred',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(389, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final ChildCareEventModel stage6w = ChildCareEventModel(
          childId: 'c1',
          familyId: 'u1',
          careEventId: '6w',
          stageId: '6w',
          careEventType: 'vaccination',
          displayLabel: '6-Week Vaccination & Check-up',
          visitStatus: StageVisitStatus.attended,
          visitAttendedAt: DateTime(2026, 6, 15),
          items: const <RoutineVaccineItemModel>[
            RoutineVaccineItemModel(
              doseId: 'opv_1',
              displayName: 'OPV-1',
              timingRule: '6 weeks',
            ),
            RoutineVaccineItemModel(
              doseId: 'pcv_1',
              displayName: 'PCV-1',
              timingRule: '6 weeks',
            ),
          ],
        );

        DoseConfirmationResult? capturedResult;
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(389, 844),
            builder: (_, _) => MaterialApp(
              home: Builder(
                builder: (BuildContext context) {
                  return Scaffold(
                    body: TextButton(
                      onPressed: () async {
                        capturedResult = await showDoseConfirmationSheet(
                          context,
                          event: stage6w,
                        );
                      },
                      child: const Text('Open doses'),
                    ),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open doses'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('What was given today?'), findsOneWidget);
        expect(find.text('OPV-1'), findsOneWidget);
        expect(find.text('PCV-1'), findsOneWidget);

        // Tap Given for first dose (OPV-1) and Deferred for second dose (PCV-1)
        await tester.tap(find.text('Given').first);
        await tester.pump();
        await tester.tap(find.text('Deferred').at(1));
        await tester.pump();

        expect(
          find.text('Open / deferred doses stay visible in Next Up'),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('save_visit_doses_button')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(capturedResult, isNotNull);
        expect(capturedResult!.doseStatusMap['opv_1'], VaccineDoseStatus.given);
        expect(
          capturedResult!.doseStatusMap['pcv_1'],
          VaccineDoseStatus.deferred,
        );
        expect(capturedResult!.clinicConfirmedFollowupAt, isNull);
      },
    );

    testWidgets(
      'CareTimelineScreen renders NEXT UP, DONE, and OPTIONAL sections cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(389, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _StubCareTimelineCubit stubCubit = _StubCareTimelineCubit();
        addTearDown(stubCubit.close);

        stubCubit.changeProps(
          childId: 'c1',
          childName: 'Nunu',
          snapshot: CarePartnerSnapshot(
            carePass: const CarePassModel(familyId: 'u1'),
            careEvents: <ChildCareEventModel>[
              ChildCareEventModel(
                childId: 'c1',
                familyId: 'u1',
                careEventId: '6w',
                stageId: '6w',
                careEventType: 'vaccination',
                displayLabel: '6-Week Vaccination & Check-up',
                visitStatus: StageVisitStatus.attended,
                visitAttendedAt: DateTime(2026, 6, 15),
                stageStatus: StageCompletionStatus.partiallyComplete,
                status: CareEventStatus.dueSoon,
                items: const <RoutineVaccineItemModel>[
                  RoutineVaccineItemModel(
                    doseId: 'opv_1',
                    displayName: 'OPV-1',
                  ),
                  RoutineVaccineItemModel(
                    doseId: 'pcv_1',
                    displayName: 'PCV-1',
                  ),
                ],
                doseStatusMap: const <String, VaccineDoseStatus>{
                  'opv_1': VaccineDoseStatus.given,
                  'pcv_1': VaccineDoseStatus.deferred,
                },
                deferredDoseIds: const <String>['pcv_1'],
              ),
              ChildCareEventModel(
                childId: 'c1',
                familyId: 'u1',
                careEventId: 'birth',
                stageId: 'birth',
                careEventType: 'vaccination',
                displayLabel: 'Birth Vaccination & Newborn Check',
                visitStatus: StageVisitStatus.attended,
                stageStatus: StageCompletionStatus.complete,
                status: CareEventStatus.completed,
                items: const <RoutineVaccineItemModel>[
                  RoutineVaccineItemModel(doseId: 'bcg', displayName: 'BCG'),
                ],
                doseStatusMap: const <String, VaccineDoseStatus>{
                  'bcg': VaccineDoseStatus.given,
                },
              ),
            ],
            optionalVaccines: const <OptionalChildVaccineModel>[
              OptionalChildVaccineModel(
                optionalVaccineId: 'opt_1',
                childId: 'c1',
                familyId: 'u1',
                vaccineName: 'Influenza (Flu)',
                doctorNote: 'Ask pediatrician at 6-month check-in',
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(389, 844),
            builder: (_, _) => MaterialApp(
              builder: EasyLoading.init(),
              home: BlocProvider<CareTimelineCubit>.value(
                value: stubCubit,
                child: const CareTimelineScreen(),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.scrollUntilVisible(find.text('NEXT UP'), 250);
        expect(find.text('NEXT UP'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Visit attended · PCV-1 open'),
          250,
        );
        expect(find.text('Visit attended · PCV-1 open'), findsOneWidget);
        expect(find.text('PCV-1 · Deferred'), findsOneWidget);

        await tester.scrollUntilVisible(find.text('DONE'), 250);
        expect(find.text('DONE'), findsOneWidget);
        expect(find.text('Birth Vaccination & Newborn Check'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('OPTIONAL / ASK YOUR PEDIATRICIAN'),
          250,
        );
        expect(find.text('OPTIONAL / ASK YOUR PEDIATRICIAN'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Add to Pre-OPD question'),
          250,
        );
        expect(find.text('Influenza (Flu)'), findsOneWidget);
        expect(find.text('Add to Pre-OPD question'), findsOneWidget);

        final Text visitChipText = tester.widget<Text>(
          find.text('VISIT ATTENDED · OPEN DOSES'),
        );
        expect(visitChipText.textAlign, equals(TextAlign.start));

        final Finder optionalChipFinder = find.descendant(
          of: find.byType(InfoChip),
          matching: find.text('Optional · Discuss with your pediatrician'),
        );
        final Text optionalChipText = tester.widget<Text>(optionalChipFinder);
        expect(optionalChipText.textAlign, equals(TextAlign.start));
      },
    );

    testWidgets(
      'InfoChip left-aligns multi-line badge text across Care Timeline and Care Partner cards',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(320, 844),
            builder: (_, _) => const MaterialApp(
              home: Scaffold(
                body: Padding(
                  padding: EdgeInsets.all(20),
                  child: InfoChip(chipTitle: 'VISIT ATTENDED · OPEN DOSES'),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final Text chipText = tester.widget<Text>(
          find.text('VISIT ATTENDED · OPEN DOSES'),
        );
        expect(chipText.textAlign, equals(TextAlign.start));
        expect(chipText.style?.fontSize, equals(10.sp));
        expect(chipText.textWidthBasis, equals(TextWidthBasis.longestLine));

        final Icon chipIcon = tester.widget<Icon>(
          find.descendant(
            of: find.byType(InfoChip),
            matching: find.byIcon(Icons.info),
          ),
        );
        expect(chipIcon.size, equals(12.sp));
      },
    );

    testWidgets('OptionalVaccineSheet keeps Remind me OFF by default', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(389, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      OptionalVaccineDraft? draft;
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(389, 844),
          builder: (_, _) => MaterialApp(
            home: Builder(
              builder: (BuildContext context) {
                return Scaffold(
                  body: TextButton(
                    onPressed: () async {
                      draft = await showOptionalVaccineSheet(context);
                    },
                    child: const Text('Add optional'),
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Add optional'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Remind me (OFF by default)'), findsOneWidget);
      await tester.tap(find.text('Influenza (Flu)'));
      await tester.pump();
      final Finder saveBtn = find.byKey(
        const ValueKey<String>('save_optional_vaccine_button'),
      );
      await tester.ensureVisible(saveBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(draft, isNotNull);
      expect(draft!.vaccineName, 'Influenza (Flu)');
      expect(draft!.remindMe, isFalse);
      expect(draft!.reminderDate, isNull);
    });

    testWidgets('SafetyConcernScreen acute emergency never shows partner CTA', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(389, 780),
          builder: (_, _) => const MaterialApp(
            home: SafetyConcernScreen(mode: SafetyConcernMode.acute),
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('Call emergency services'), findsOneWidget);
      expect(find.text('Read safety information'), findsOneWidget);
      expect(find.textContaining('Book Next OPD'), findsNothing);
    });

    testWidgets(
      'QrPartnerScannerSheet renders close button and dismisses when tapped',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(389, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(389, 844),
            builder: (_, _) => MaterialApp(
              home: Builder(
                builder: (BuildContext context) {
                  return Scaffold(
                    body: TextButton(
                      onPressed: () {
                        showModalBottomSheet<String>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => const QrPartnerScannerSheet(),
                        );
                      },
                      child: const Text('Open scanner'),
                    ),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open scanner'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Scan clinic Care Pass QR'), findsOneWidget);
        final Finder closeFinder = find.byKey(
          const ValueKey<String>('qr_scanner_close_button'),
        );
        expect(closeFinder, findsOneWidget);

        await tester.tap(closeFinder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Scan clinic Care Pass QR'), findsNothing);
      },
    );

    testWidgets(
      'CarePassEntryScreen displays Scan QR and Activate Care Pass without ellipsis on narrow screens',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final CarePassEntryCubit cubit = CarePassEntryCubit();
        addTearDown(cubit.close);

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(360, 780),
            builder: (_, _) => MaterialApp(
              home: BlocProvider<CarePassEntryCubit>.value(
                value: cubit,
                child: const CarePassEntryScreen(),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Scan QR'), findsOneWidget);
        expect(find.text('Activate Care Pass'), findsOneWidget);
        expect(find.text('Done'), findsNothing);
        expect(find.byIcon(Icons.qr_code_scanner_rounded), findsOneWidget);

        final RenderParagraph scanParagraph = tester
            .renderObject<RenderParagraph>(find.text('Scan QR'));
        final RenderParagraph activateParagraph = tester
            .renderObject<RenderParagraph>(find.text('Activate Care Pass'));
        expect(scanParagraph.didExceedMaxLines, isFalse);
        expect(activateParagraph.didExceedMaxLines, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CarePassEntryScreen hides linking card and Done button when linked, and pops on unlink',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final _StubCarePassEntryCubit cubit = _StubCarePassEntryCubit(
          CarePartnerSnapshot(
            clinicPartner: const ClinicPartnerModel(
              clinicPartnerId: 'clinic_1',
              name: "Dr. Arun's Child Care Clinic",
              doctorName: 'Dr. Arun',
              location: 'Panampilly Nagar, Kochi',
              bookingUrl: 'https://clinic.test/book',
              whatsappUrl: '',
              phone: '+919847000150',
              scheduleRegion: 'IN_IAP',
              contractActive: true,
              active: true,
            ),
            carePass: CarePassModel(
              familyId: 'u1',
              clinicPartnerId: 'clinic_1',
              partnerCode: 'KOCHI-ARUN150',
              passType: CarePassType.clinicSponsored,
              payerType: 'clinic_sponsor',
              clinicSponsorName: "Dr. Arun's Child Care Clinic",
              sponsoredDurationDays: 180,
              expiresAt: DateTime.now().add(const Duration(days: 120)),
              status: CarePassStatus.active,
            ),
          ),
        );
        addTearDown(cubit.close);

        final GoRouter router = GoRouter(
          initialLocation: '/home',
          routes: <RouteBase>[
            GoRoute(
              path: '/home',
              builder: (BuildContext context, GoRouterState state) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => context.push('/care-pass'),
                      child: const Text('Open Pass'),
                    ),
                  ),
                );
              },
            ),
            GoRoute(
              path: '/care-pass',
              builder: (BuildContext context, GoRouterState state) {
                return BlocProvider<CarePassEntryCubit>.value(
                  value: cubit,
                  child: const CarePassEntryScreen(),
                );
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) => MaterialApp.router(
              routerConfig: router,
              builder: EasyLoading.init(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Pass'));
        await tester.pumpAndSettle();

        expect(find.text("Dr. Arun's Child Care Clinic"), findsOneWidget);
        expect(find.text('Open Care Timeline'), findsOneWidget);
        expect(find.text('Unlink clinic'), findsOneWidget);
        expect(find.text('Clinic or Hospital Partner Code'), findsNothing);
        expect(find.text('Scan QR'), findsNothing);
        expect(find.text('Activate Care Pass'), findsNothing);
        expect(find.text('Done'), findsNothing);

        await tester.tap(find.text('Unlink clinic'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Yes, unlink clinic'));
        await tester.pumpAndSettle();

        expect(find.byType(CarePassEntryScreen), findsNothing);
        expect(find.text('Open Pass'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'NotificationUtil routes Care Partner, post-visit, and optional vaccine payloads directly',
      () {
        expect(
          NotificationUtil.resolveRouteForPayload('vaccination_due'),
          RoutePaths.careTimeline,
        );
        expect(
          NotificationUtil.resolveRouteForPayload('post_visit_check'),
          RoutePaths.careTimeline,
        );
        expect(
          NotificationUtil.resolveRouteForPayload('optional_vaccine_reminder'),
          RoutePaths.careTimeline,
        );
        expect(
          NotificationUtil.resolveRouteForPayload('upcoming_clinic_visit'),
          RoutePaths.careTimeline,
        );
        expect(
          NotificationUtil.resolveRouteForPayload('prepare_for_visit'),
          RoutePaths.preOpdBrief,
        );
      },
    );

    test(
      'CarePartnerAnalytics.logEvent records synchronously without blocking caller',
      () async {
        final CarePartnerAnalytics analytics = CarePartnerAnalytics.instance;
        final int before = analytics.recordedEventNames.length;
        await analytics.logEvent(CarePartnerAnalytics.carePartnerCardViewed);
        expect(analytics.recordedEventNames.length, before + 1);
        expect(
          analytics.recordedEventNames.last,
          CarePartnerAnalytics.carePartnerCardViewed,
        );
      },
    );
  });
}

class _StubCareTimelineCubit extends CareTimelineCubit {
  @override
  Future<void> init({bool syncSchedule = true}) async {}
}

class _StubCarePassEntryCubit extends CarePassEntryCubit {
  _StubCarePassEntryCubit(this._initialSnapshot);

  final CarePartnerSnapshot _initialSnapshot;

  @override
  Future<void> init({
    bool fromOnboarding = false,
    String initialCode = '',
  }) async {
    changeProps(fromOnboarding: fromOnboarding, snapshot: _initialSnapshot);
  }

  @override
  Future<void> unlinkClinic() async {
    changeProps(
      isActivatedBannerVisible: false,
      clearActivatedClinic: true,
      snapshot: const CarePartnerSnapshot(
        carePass: CarePassModel(
          familyId: 'u1',
          passType: CarePassType.directFree,
          status: CarePassStatus.unlinked,
        ),
      ),
      unlinkStatus: const ApiResultStatus.data(
        data: 'Clinic link removed. Your family history remains intact.',
      ),
    );
  }
}
