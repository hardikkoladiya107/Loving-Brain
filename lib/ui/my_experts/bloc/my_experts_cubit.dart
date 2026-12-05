import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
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

  static const List<GuideProfileModel> defaultExpertProfiles =
      <GuideProfileModel>[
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
          calendarUrl: 'https://cal.lovingbrain.com/ananya-lactation',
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
          calendarUrl: 'https://cal.lovingbrain.com/elena-sleep',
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
          calendarUrl: 'https://cal.lovingbrain.com/priya-coach',
        ),
      ];

  Future<void> init({String initialCategory = 'All'}) async {
    changeProps(
      selectedCategory: initialCategory,
      loadStatus: const ApiResultStatus.loading(),
    );

    final String? childId = preferences.getChildModel()?.reference?.id;
    final ApiResultStatus<List<GuideProfileModel>> guidesRes =
        await MentorshipRepo.instance.getGuides();
    final List<GuideProfileModel> fetchedGuides =
        guidesRes is Data<List<GuideProfileModel>> && guidesRes.data.isNotEmpty
        ? guidesRes.data
        : defaultExpertProfiles;

    // Ensure all 3 ARR categories are always represented cleanly.
    final List<GuideProfileModel> merged = List<GuideProfileModel>.from(
      fetchedGuides,
    );
    for (final GuideProfileModel fallback in defaultExpertProfiles) {
      final bool exists = merged.any(
        (GuideProfileModel g) => g.id == fallback.id,
      );
      if (!exists) {
        merged.add(fallback);
      }
    }

    final ApiResultStatus<CarePartnerSnapshot> snapRes = await CarePartnerRepo
        .instance
        .loadSnapshot(childId: childId, syncCareSchedule: false);
    final List<ExpertBookingModel> bookings =
        snapRes is Data<CarePartnerSnapshot>
        ? snapRes.data.expertBookings
        : (CarePartnerRepo.instance.cachedSnapshot?.expertBookings ??
              <ExpertBookingModel>[]);

    changeProps(
      specialists: merged,
      bookings: bookings,
      loadStatus: const ApiResultStatus.data(data: true),
    );
  }

  void reset() {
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
    if (state.selectedCategory == 'All') {
      return state.specialists;
    }
    final String catLower = state.selectedCategory.toLowerCase();
    return state.specialists.where((GuideProfileModel g) {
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
    String notes = '',
  }) async {
    changeProps(bookingStatus: const ApiResultStatus.loading());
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
          bookingUrl: guide.calendarUrl ?? '',
          amount: guide.priceAmount,
          currency: guide.currency,
          notes: notes,
        );
    if (res is Data<ExpertBookingModel>) {
      changeProps(
        bookings: CarePartnerRepo.instance.cachedSnapshot?.expertBookings ??
            <ExpertBookingModel>[res.data, ...state.bookings],
        bookingStatus: const ApiResultStatus.data(
          data: '1-on-1 specialist booking saved.',
        ),
      );
    } else if (res is Error<ExpertBookingModel>) {
      changeProps(bookingStatus: res);
    }
  }

  Future<void> completeSession({
    required String bookingId,
    required String agreedPlan,
  }) async {
    changeProps(bookingStatus: const ApiResultStatus.loading());
    final ApiResultStatus<bool> res = await CarePartnerRepo.instance
        .completeExpertBooking(
          bookingId: bookingId,
          agreedNonMedicalPlan: agreedPlan,
        );
    if (res is Data<bool>) {
      changeProps(
        bookings: CarePartnerRepo.instance.cachedSnapshot?.expertBookings ??
            state.bookings,
        bookingStatus: const ApiResultStatus.data(
          data: 'Session marked completed and plan synced to Journey.',
        ),
      );
    } else if (res is Error<bool>) {
      changeProps(bookingStatus: res);
    }
  }
}
