import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/mentorship_repo.dart';

import 'mentorship_unavailable_state.dart';

/// Cubit for Screen 71 (Mentor Service Unavailable / Waitlist).
/// Conforms to AGENTS.md §4.2 and §7.
class MentorshipUnavailableCubit extends Cubit<MentorshipUnavailableState> {
  MentorshipUnavailableCubit() : super(const MentorshipUnavailableState());

  void init() {
    if (isClosed) {
      return;
    }
    emit(const MentorshipUnavailableState());
  }

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const MentorshipUnavailableState());
  }

  void changeProps({
    bool? isWaitlistJoined,
    bool? isLoading,
    ApiResultStatus? waitlistStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        isWaitlistJoined: isWaitlistJoined ?? state.isWaitlistJoined,
        isLoading: isLoading ?? state.isLoading,
        waitlistStatus: waitlistStatus ?? ApiResultStatus.initial(),
      ),
    );
  }

  Future<void> joinWaitlist({
    String? supportArea,
    String? preferredGuideId,
  }) async {
    changeProps(
      isLoading: true,
      waitlistStatus: const ApiResultStatus.loading(),
    );

    final String rawUserId = preferences.getUserModel()?.uid?.trim() ?? '';
    if (rawUserId.isEmpty && Firebase.apps.isNotEmpty) {
      changeProps(
        isLoading: false,
        waitlistStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.pleaseSignInAgainWaitlistError,
              'Please sign in again to join the waitlist.',
            ),
          ),
        ),
      );
      return;
    }
    final String userId = rawUserId.isNotEmpty ? rawUserId : 'user_local';
    final String rawChildId =
        preferences.getChildModel()?.reference?.id.trim() ?? '';
    final String childId = rawChildId.isNotEmpty ? rawChildId : 'child_local';

    final ApiResultStatus<bool> result = await MentorshipRepo.instance
        .joinWaitlist(
          userId: userId,
          childId: childId,
          supportArea: supportArea,
          preferredGuideId: preferredGuideId,
        );

    changeProps(
      isLoading: false,
      isWaitlistJoined: result is Data<bool>,
      waitlistStatus: result,
    );
  }
}
