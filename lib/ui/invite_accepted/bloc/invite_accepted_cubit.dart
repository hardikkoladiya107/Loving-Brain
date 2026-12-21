import 'package:flutter_bloc/flutter_bloc.dart';
import 'invite_accepted_state.dart';

class InviteAcceptedCubit extends Cubit<InviteAcceptedState> {
  InviteAcceptedCubit() : super(const InviteAcceptedState());

  void init() {}

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const InviteAcceptedState());
  }
}
