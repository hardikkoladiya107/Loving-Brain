import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'family_snapshot_state.dart';

class FamilySnapshotCubit extends Cubit<FamilySnapshotState> {
  FamilySnapshotCubit() : super(const FamilySnapshotState());

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const FamilySnapshotState());
  }

  void init() {
    final UserModel? user = preferences.getUserModel();
    final ChildModel? child = preferences.getChildModel();

    final String? childName = child?.childName?.trim();
    final String? userChildName = user?.childName?.trim();
    final String cName = (childName != null && childName.isNotEmpty)
        ? childName
        : (userChildName != null && userChildName.isNotEmpty)
        ? userChildName
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');

    String noticed = AppLocale.trStatic(
      LocaleKeys.eveningsLookHardestStretch,
      'Evenings look like the hardest stretch',
    );
    final List<String>? difficultTimes = child?.difficultTimes;
    final String? primaryConcern = child?.primaryConcern;
    if (difficultTimes != null && difficultTimes.isNotEmpty) {
      noticed = AppLocale.trStatic(
        LocaleKeys.timeLooksHardestStretch,
        '${difficultTimes.first} looks like the hardest stretch',
        namedArgs: <String, String>{'time': difficultTimes.first},
      );
    } else if (primaryConcern != null && primaryConcern.trim().isNotEmpty) {
      noticed = AppLocale.trStatic(
        LocaleKeys.concernIsMainFocusRightNow,
        '$primaryConcern is the main focus right now',
        namedArgs: <String, String>{'concern': primaryConcern},
      );
    }

    String tryFirst = AppLocale.trStatic(
      LocaleKeys.startWindDown15MinEarlier,
      'Start wind-down 15 minutes earlier',
    );
    final String? successGoal = child?.successGoal;
    if (successGoal != null && successGoal.trim().isNotEmpty) {
      tryFirst = successGoal;
    }

    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        childName: cName,
        whatWeNoticed: noticed,
        tryThisFirst: tryFirst,
      ),
    );
  }
}
