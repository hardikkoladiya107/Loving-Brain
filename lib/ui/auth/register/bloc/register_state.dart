import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:loving_brain/model/api_result_status.dart';

part 'register_state.freezed.dart';

@freezed
abstract class RegisterState with _$RegisterState {
  const factory RegisterState({
    @Default('') String phoneNumber,
    @Default('') String phoneNumberError,
    @Default('') String emailAddress,
    @Default('') String emailAddressError,
    @Default(false) bool isTermsAndConditionAccepted,
    @Default(ApiResultStatus.initial()) ApiResultStatus apiResultStatus,
    @Default(false) bool isAuthSubmitting,
    @Default(false) bool isPhoneAuth,
    @Default('') String phoneVerificationId,
    int? phoneResendToken,
    @Default('') String linkedEmail,
    @Default('') String linkedPhone,
  }) = _RegisterState;
}
