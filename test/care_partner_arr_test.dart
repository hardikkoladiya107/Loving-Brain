import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/content/programs_catalog.dart';
import 'package:loving_brain/core/pre_opd_formatter.dart';
import 'package:loving_brain/core/vaccination_reminder_copy.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/notification_preferences_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/ui/onboarding/bloc/onboarding_cubit.dart';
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
      );
      final String unknownTitle = VaccinationReminderCopy.titleForEvent(
        event: unknown,
        childName: 'Nunu',
      );
      expect(unknownTitle, 'Did you complete this visit?');
      expect(unknownTitle.toLowerCase(), isNot(contains('missed')));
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

    test('OnboardingCubit validates Expected Due Date mode accurately', () {
      final OnboardingCubit cubit = OnboardingCubit();
      cubit.onPageChanged(3);
      cubit.updateChildName('Nunu');
      cubit.selectChildGender('Boy');
      cubit.setExpectedDueDateMode(true);
      cubit.updateChildDob(
        formattedDate: '15 February 2027',
        dob: DateTime.now().add(const Duration(days: 60)),
      );
      expect(cubit.validateCurrentPage(), true);
      cubit.close();
    });

    test('NotificationPreferencesModel allows Care Partner reminder types', () {
      final NotificationPreferencesModel prefs =
          NotificationPreferencesModel.defaultPreferences();
      expect(prefs.isNotificationAllowed(type: 'care_partner'), true);
      expect(prefs.isNotificationAllowed(type: 'vaccination_due'), true);
      expect(prefs.isNotificationAllowed(type: 'pass_expiring'), true);
      expect(prefs.isNotificationAllowed(type: 'mentor_booking'), false);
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
  });
}
