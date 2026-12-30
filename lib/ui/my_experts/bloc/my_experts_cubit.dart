import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/mentorship_repo.dart';

import 'my_experts_state.dart';

class MyExpertsCubit extends Cubit<MyExpertsState> {
  MyExpertsCubit() : super(const MyExpertsState());

  static const List<String> categories = <String>[
    'All',
    'Lactation',
    'Sleep & Routine',
    'Parent Coach',
  ];

  static const List<GuideProfileModel>
  defaultExpertProfiles = <GuideProfileModel>[
    GuideProfileModel(
      id: 'expert_lactation_ananya',
      name: 'Ananya Menon',
      title: 'Certified Lactation & Newborn Feeding Specialist',
      experienceYears: 9,
      languages: <String>['English', 'Malayalam', 'Hindi'],
      supportAreas: <String>['Lactation'],
      sessionDurationMinutes: 45,
      priceAmount: 999,
      currency: 'INR',
      rating: 4.96,
      bio:
          'Supports latch comfort, milk supply rhythm, and gentle newborn feeding transitions without replacing medical care.',
    ),
    GuideProfileModel(
      id: 'expert_sleep_elena',
      name: 'Elena Rostova',
      title: 'Pediatric Sleep & Routine Specialist',
      experienceYears: 8,
      languages: <String>['English', 'Hindi'],
      supportAreas: <String>['Sleep & Routine', 'Sleep'],
      sessionDurationMinutes: 45,
      priceAmount: 1199,
      currency: 'INR',
      rating: 4.95,
      bio:
          'Gentle, developmentally-attuned settling routines and predictable nap & bedtime plans.',
    ),
    GuideProfileModel(
      id: 'expert_coach_priya',
      name: 'Priya Sharma',
      title: 'Certified Parent Coach & Co-Regulation Mentor',
      experienceYears: 7,
      languages: <String>['English', 'Hindi'],
      supportAreas: <String>['Parent Coach', 'Co-parenting', 'Behaviour'],
      sessionDurationMinutes: 45,
      priceAmount: 1099,
      currency: 'INR',
      rating: 4.98,
      bio:
          'Guides parents through tantrums, daily transitions, and calmer caregiver alignment.',
    ),
  ];

  Future<void> init({String initialCategory = 'All'}) async {
    final String? childId = preferences.getChildModel()?.reference?.id;
    final List<GuideProfileModel>? cachedGuides = MentorshipRepo
        .instance
        .cachedGuides
        ?.where((GuideProfileModel g) => g.isAvailable && g.isActive)
        .toList();
    final CarePartnerSnapshot? cachedCare = CarePartnerRepo.instance
        .cachedSnapshotFor(childId: childId);

    changeProps(
      selectedCategory: initialCategory,
      specialists: cachedGuides != null && cachedGuides.isNotEmpty
          ? cachedGuides
          : state.specialists
                .where((GuideProfileModel g) => g.isAvailable && g.isActive)
                .toList(),
      bookings: cachedCare?.expertBookings ?? state.bookings,
      loadStatus: const ApiResultStatus.loading(),
    );

    ApiResultStatus<List<GuideProfileModel>>? guidesRes;
    ApiResultStatus<CarePartnerSnapshot>? snapRes;

    await Future.wait<void>(<Future<void>>[
      MentorshipRepo.instance.getGuideProfiles().then((
        ApiResultStatus<List<GuideProfileModel>> res,
      ) {
        guidesRes = res;
      }),
      CarePartnerRepo.instance
          .loadSnapshot(childId: childId, syncCareSchedule: false)
          .then((ApiResultStatus<CarePartnerSnapshot> res) {
            snapRes = res;
          }),
    ]);

    final List<GuideProfileModel> merged =
        (guidesRes is Data<List<GuideProfileModel>> &&
                    (guidesRes as Data<List<GuideProfileModel>>).data.isNotEmpty
                ? List<GuideProfileModel>.from(
                    (guidesRes as Data<List<GuideProfileModel>>).data,
                  )
                : List<GuideProfileModel>.from(defaultExpertProfiles))
            .where((GuideProfileModel g) => g.isAvailable && g.isActive)
            .toList();

    final List<ExpertBookingModel> bookings =
        snapRes is Data<CarePartnerSnapshot>
        ? (snapRes as Data<CarePartnerSnapshot>).data.expertBookings
        : (CarePartnerRepo.instance.cachedSnapshot?.expertBookings ??
              <ExpertBookingModel>[]);

    changeProps(
      specialists: merged,
      bookings: bookings,
      loadStatus: const ApiResultStatus.data(data: true),
    );
  }

  bool _actionInFlight = false;

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const MyExpertsState());
  }

  void changeProps({
    String? selectedCategory,
    List<GuideProfileModel>? specialists,
    List<ExpertBookingModel>? bookings,
    ApiResultStatus? loadStatus,
    ApiResultStatus? bookingStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        selectedCategory: selectedCategory ?? state.selectedCategory,
        specialists: specialists ?? state.specialists,
        bookings: bookings ?? state.bookings,
        loadStatus: loadStatus ?? const ApiResultStatus.initial(),
        bookingStatus: bookingStatus ?? const ApiResultStatus.initial(),
      ),
    );
  }

  void selectCategory(String category) {
    changeProps(selectedCategory: category);
  }

  List<GuideProfileModel> filteredSpecialists() {
    final List<GuideProfileModel> available = state.specialists
        .where((GuideProfileModel g) => g.isAvailable && g.isActive)
        .toList();
    if (state.selectedCategory == 'All') {
      return available;
    }
    final String catLower = state.selectedCategory.toLowerCase();
    return available.where((GuideProfileModel g) {
      return g.supportAreas.any((String a) {
        final String lower = a.toLowerCase();
        if (catLower == 'sleep & routine') {
          return lower.contains('sleep') || lower.contains('routine');
        }
        if (catLower == 'parent coach') {
          return lower.contains('coach') ||
              lower.contains('parent') ||
              lower.contains('behaviour');
        }
        return lower.contains(catLower);
      });
    }).toList();
  }

  void logProfileViewed(GuideProfileModel guide) {
    CarePartnerAnalytics.instance.logEvent(
      CarePartnerAnalytics.expertProfileViewed,
      parameters: <String, Object>{'specialist_id': guide.id},
    );
  }

  Future<void> bookSpecialist({
    required GuideProfileModel guide,
    required String category,
    required String language,
    required String slotLabel,
    DateTime? slotAt,
    String notes = '',
  }) async {
    if (_actionInFlight) {
      return;
    }
    _actionInFlight = true;
    changeProps(bookingStatus: const ApiResultStatus.loading());
    try {
      final String childId = preferences.getChildModel()?.reference?.id ?? '';
      final ApiResultStatus<ExpertBookingModel> res = await CarePartnerRepo
          .instance
          .createExpertBooking(
            childId: childId,
            specialistId: guide.id,
            specialistName: guide.name,
            category: category,
            language: language,
            durationMinutes: guide.sessionDurationMinutes,
            slotLabel: slotLabel,
            slotAt: slotAt,
            bookingUrl: guide.calendarUrl ?? '',
            amount: guide.priceAmount,
            currency: guide.currency,
            notes: notes,
          );
      if (res is Data<ExpertBookingModel>) {
        changeProps(
          bookings:
              CarePartnerRepo.instance.cachedSnapshot?.expertBookings ??
              <ExpertBookingModel>[res.data, ...state.bookings],
          bookingStatus: ApiResultStatus.data(
            data: AppLocale.trStatic(
              LocaleKeys.oneOnOneBookingSavedToast,
              '1-on-1 specialist booking saved.',
            ),
          ),
        );
      } else if (res is Error<ExpertBookingModel>) {
        changeProps(bookingStatus: res);
      }
    } finally {
      _actionInFlight = false;
    }
  }

  Future<void> completeSession({
    required String bookingId,
    required String agreedPlan,
  }) async {
    if (_actionInFlight) {
      return;
    }
    final String cleanPlan = agreedPlan.trim();
    if (cleanPlan.length < 5) {
      changeProps(
        bookingStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.enterAgreedNonMedicalStepError,
              'Please enter the agreed non-medical routine step before saving.',
            ),
          ),
        ),
      );
      return;
    }
    _actionInFlight = true;
    changeProps(bookingStatus: const ApiResultStatus.loading());
    try {
      final ApiResultStatus<bool> res = await CarePartnerRepo.instance
          .completeExpertBooking(
            bookingId: bookingId,
            agreedNonMedicalPlan: cleanPlan,
          );
      if (res is Data<bool>) {
        changeProps(
          bookings:
              CarePartnerRepo.instance.cachedSnapshot?.expertBookings ??
              state.bookings,
          bookingStatus: ApiResultStatus.data(
            data: AppLocale.trStatic(
              LocaleKeys.sessionCompletedPlanSyncedToast,
              'Session marked completed and plan synced to Journey.',
            ),
          ),
        );
      } else if (res is Error<bool>) {
        changeProps(bookingStatus: res);
      }
    } finally {
      _actionInFlight = false;
    }
  }
}
