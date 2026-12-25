import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';

part 'invite_caregiver_state.freezed.dart';

@freezed
abstract class InviteCaregiverState with _$InviteCaregiverState {
  const InviteCaregiverState._();

  const factory InviteCaregiverState({
    @Default('Partner') String selectedRole,
    @Default('your child') String childName,
    @Default('') String email,
    @Default('') String emailError,
    @Default('') String partnerInviteCode,
    @Default('') String codeError,
    @Default(true) bool isPrimaryParent,
    @Default(false) bool isLoadingCode,
    @Default(false) bool isJoiningWithCode,
    @Default(true) bool allowSleep,
    @Default(true) bool allowFeeding,
    @Default(false) bool allowBehaviour,
    @Default(false) bool allowHealth,
    @Default(false) bool allowVaccination,
    @Default(true) bool allowPlans,
    @Default(false) bool allowChildEssentials,
    @Default(true) bool allowFamilyNotes,
    @Default(false) bool isSending,
    @Default('') String createdInvitationId,
    @Default(ApiResultStatus.initial()) ApiResultStatus sendStatus,
  }) = _InviteCaregiverState;

  String get emailOrPhone => email;
}
