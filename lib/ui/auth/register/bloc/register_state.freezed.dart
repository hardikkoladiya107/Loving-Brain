// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'register_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RegisterState {

 String get phoneNumber; String get phoneNumberError; String get emailAddress; String get emailAddressError; bool get isTermsAndConditionAccepted; ApiResultStatus<dynamic> get apiResultStatus; bool get isAuthSubmitting; bool get isPhoneAuth; String get phoneVerificationId; int? get phoneResendToken; String get linkedEmail; String get linkedPhone;
/// Create a copy of RegisterState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RegisterStateCopyWith<RegisterState> get copyWith => _$RegisterStateCopyWithImpl<RegisterState>(this as RegisterState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RegisterState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RegisterState&&(identical(other.phoneNumber, _this.phoneNumber) || other.phoneNumber == _this.phoneNumber)&&(identical(other.phoneNumberError, _this.phoneNumberError) || other.phoneNumberError == _this.phoneNumberError)&&(identical(other.emailAddress, _this.emailAddress) || other.emailAddress == _this.emailAddress)&&(identical(other.emailAddressError, _this.emailAddressError) || other.emailAddressError == _this.emailAddressError)&&(identical(other.isTermsAndConditionAccepted, _this.isTermsAndConditionAccepted) || other.isTermsAndConditionAccepted == _this.isTermsAndConditionAccepted)&&(identical(other.apiResultStatus, _this.apiResultStatus) || other.apiResultStatus == _this.apiResultStatus)&&(identical(other.isAuthSubmitting, _this.isAuthSubmitting) || other.isAuthSubmitting == _this.isAuthSubmitting)&&(identical(other.isPhoneAuth, _this.isPhoneAuth) || other.isPhoneAuth == _this.isPhoneAuth)&&(identical(other.phoneVerificationId, _this.phoneVerificationId) || other.phoneVerificationId == _this.phoneVerificationId)&&(identical(other.phoneResendToken, _this.phoneResendToken) || other.phoneResendToken == _this.phoneResendToken)&&(identical(other.linkedEmail, _this.linkedEmail) || other.linkedEmail == _this.linkedEmail)&&(identical(other.linkedPhone, _this.linkedPhone) || other.linkedPhone == _this.linkedPhone));
}


@override
int get hashCode {
  final _this = this as RegisterState;
  return Object.hash(runtimeType,_this.phoneNumber,_this.phoneNumberError,_this.emailAddress,_this.emailAddressError,_this.isTermsAndConditionAccepted,_this.apiResultStatus,_this.isAuthSubmitting,_this.isPhoneAuth,_this.phoneVerificationId,_this.phoneResendToken,_this.linkedEmail,_this.linkedPhone);
}

@override
String toString() {
  final _this = this as RegisterState;
  return 'RegisterState(phoneNumber: ${_this.phoneNumber}, phoneNumberError: ${_this.phoneNumberError}, emailAddress: ${_this.emailAddress}, emailAddressError: ${_this.emailAddressError}, isTermsAndConditionAccepted: ${_this.isTermsAndConditionAccepted}, apiResultStatus: ${_this.apiResultStatus}, isAuthSubmitting: ${_this.isAuthSubmitting}, isPhoneAuth: ${_this.isPhoneAuth}, phoneVerificationId: ${_this.phoneVerificationId}, phoneResendToken: ${_this.phoneResendToken}, linkedEmail: ${_this.linkedEmail}, linkedPhone: ${_this.linkedPhone})';
}


}

/// @nodoc
abstract mixin class $RegisterStateCopyWith<$Res>  {
  factory $RegisterStateCopyWith(RegisterState value, $Res Function(RegisterState) _then) = _$RegisterStateCopyWithImpl;
@useResult
$Res call({
 String phoneNumber, String phoneNumberError, String emailAddress, String emailAddressError, bool isTermsAndConditionAccepted, ApiResultStatus<dynamic> apiResultStatus, bool isAuthSubmitting, bool isPhoneAuth, String phoneVerificationId, int? phoneResendToken, String linkedEmail, String linkedPhone
});


$ApiResultStatusCopyWith<dynamic, $Res> get apiResultStatus;

}
/// @nodoc
class _$RegisterStateCopyWithImpl<$Res>
    implements $RegisterStateCopyWith<$Res> {
  _$RegisterStateCopyWithImpl(this._self, this._then);

  final RegisterState _self;
  final $Res Function(RegisterState) _then;

/// Create a copy of RegisterState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? phoneNumber = null,Object? phoneNumberError = null,Object? emailAddress = null,Object? emailAddressError = null,Object? isTermsAndConditionAccepted = null,Object? apiResultStatus = null,Object? isAuthSubmitting = null,Object? isPhoneAuth = null,Object? phoneVerificationId = null,Object? phoneResendToken = freezed,Object? linkedEmail = null,Object? linkedPhone = null,}) {
  return _then(RegisterState(
phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,phoneNumberError: null == phoneNumberError ? _self.phoneNumberError : phoneNumberError // ignore: cast_nullable_to_non_nullable
as String,emailAddress: null == emailAddress ? _self.emailAddress : emailAddress // ignore: cast_nullable_to_non_nullable
as String,emailAddressError: null == emailAddressError ? _self.emailAddressError : emailAddressError // ignore: cast_nullable_to_non_nullable
as String,isTermsAndConditionAccepted: null == isTermsAndConditionAccepted ? _self.isTermsAndConditionAccepted : isTermsAndConditionAccepted // ignore: cast_nullable_to_non_nullable
as bool,apiResultStatus: null == apiResultStatus ? _self.apiResultStatus : apiResultStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,isAuthSubmitting: null == isAuthSubmitting ? _self.isAuthSubmitting : isAuthSubmitting // ignore: cast_nullable_to_non_nullable
as bool,isPhoneAuth: null == isPhoneAuth ? _self.isPhoneAuth : isPhoneAuth // ignore: cast_nullable_to_non_nullable
as bool,phoneVerificationId: null == phoneVerificationId ? _self.phoneVerificationId : phoneVerificationId // ignore: cast_nullable_to_non_nullable
as String,phoneResendToken: freezed == phoneResendToken ? _self.phoneResendToken : phoneResendToken // ignore: cast_nullable_to_non_nullable
as int?,linkedEmail: null == linkedEmail ? _self.linkedEmail : linkedEmail // ignore: cast_nullable_to_non_nullable
as String,linkedPhone: null == linkedPhone ? _self.linkedPhone : linkedPhone // ignore: cast_nullable_to_non_nullable
as String,
  ));
}
/// Create a copy of RegisterState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get apiResultStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.apiResultStatus, (value) {
    return _then(_self.copyWith(apiResultStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [RegisterState].
extension RegisterStatePatterns on RegisterState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RegisterState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RegisterState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RegisterState value)  $default,){
final _that = this;
switch (_that) {
case _RegisterState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RegisterState value)?  $default,){
final _that = this;
switch (_that) {
case _RegisterState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String phoneNumber,  String phoneNumberError,  String emailAddress,  String emailAddressError,  bool isTermsAndConditionAccepted,  ApiResultStatus<dynamic> apiResultStatus,  bool isAuthSubmitting,  bool isPhoneAuth,  String phoneVerificationId,  int? phoneResendToken,  String linkedEmail,  String linkedPhone)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RegisterState() when $default != null:
return $default(_that.phoneNumber,_that.phoneNumberError,_that.emailAddress,_that.emailAddressError,_that.isTermsAndConditionAccepted,_that.apiResultStatus,_that.isAuthSubmitting,_that.isPhoneAuth,_that.phoneVerificationId,_that.phoneResendToken,_that.linkedEmail,_that.linkedPhone);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String phoneNumber,  String phoneNumberError,  String emailAddress,  String emailAddressError,  bool isTermsAndConditionAccepted,  ApiResultStatus<dynamic> apiResultStatus,  bool isAuthSubmitting,  bool isPhoneAuth,  String phoneVerificationId,  int? phoneResendToken,  String linkedEmail,  String linkedPhone)  $default,) {final _that = this;
switch (_that) {
case _RegisterState():
return $default(_that.phoneNumber,_that.phoneNumberError,_that.emailAddress,_that.emailAddressError,_that.isTermsAndConditionAccepted,_that.apiResultStatus,_that.isAuthSubmitting,_that.isPhoneAuth,_that.phoneVerificationId,_that.phoneResendToken,_that.linkedEmail,_that.linkedPhone);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String phoneNumber,  String phoneNumberError,  String emailAddress,  String emailAddressError,  bool isTermsAndConditionAccepted,  ApiResultStatus<dynamic> apiResultStatus,  bool isAuthSubmitting,  bool isPhoneAuth,  String phoneVerificationId,  int? phoneResendToken,  String linkedEmail,  String linkedPhone)?  $default,) {final _that = this;
switch (_that) {
case _RegisterState() when $default != null:
return $default(_that.phoneNumber,_that.phoneNumberError,_that.emailAddress,_that.emailAddressError,_that.isTermsAndConditionAccepted,_that.apiResultStatus,_that.isAuthSubmitting,_that.isPhoneAuth,_that.phoneVerificationId,_that.phoneResendToken,_that.linkedEmail,_that.linkedPhone);case _:
  return null;

}
}

}

/// @nodoc


class _RegisterState implements RegisterState {
  const _RegisterState({this.phoneNumber = '', this.phoneNumberError = '', this.emailAddress = '', this.emailAddressError = '', this.isTermsAndConditionAccepted = false, this.apiResultStatus = const ApiResultStatus.initial(), this.isAuthSubmitting = false, this.isPhoneAuth = false, this.phoneVerificationId = '', this.phoneResendToken, this.linkedEmail = '', this.linkedPhone = ''});
  

@override@JsonKey() final  String phoneNumber;
@override@JsonKey() final  String phoneNumberError;
@override@JsonKey() final  String emailAddress;
@override@JsonKey() final  String emailAddressError;
@override@JsonKey() final  bool isTermsAndConditionAccepted;
@override@JsonKey() final  ApiResultStatus<dynamic> apiResultStatus;
@override@JsonKey() final  bool isAuthSubmitting;
@override@JsonKey() final  bool isPhoneAuth;
@override@JsonKey() final  String phoneVerificationId;
@override final  int? phoneResendToken;
@override@JsonKey() final  String linkedEmail;
@override@JsonKey() final  String linkedPhone;

/// Create a copy of RegisterState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RegisterStateCopyWith<_RegisterState> get copyWith => __$RegisterStateCopyWithImpl<_RegisterState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RegisterState&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.phoneNumberError, phoneNumberError) || other.phoneNumberError == phoneNumberError)&&(identical(other.emailAddress, emailAddress) || other.emailAddress == emailAddress)&&(identical(other.emailAddressError, emailAddressError) || other.emailAddressError == emailAddressError)&&(identical(other.isTermsAndConditionAccepted, isTermsAndConditionAccepted) || other.isTermsAndConditionAccepted == isTermsAndConditionAccepted)&&(identical(other.apiResultStatus, apiResultStatus) || other.apiResultStatus == apiResultStatus)&&(identical(other.isAuthSubmitting, isAuthSubmitting) || other.isAuthSubmitting == isAuthSubmitting)&&(identical(other.isPhoneAuth, isPhoneAuth) || other.isPhoneAuth == isPhoneAuth)&&(identical(other.phoneVerificationId, phoneVerificationId) || other.phoneVerificationId == phoneVerificationId)&&(identical(other.phoneResendToken, phoneResendToken) || other.phoneResendToken == phoneResendToken)&&(identical(other.linkedEmail, linkedEmail) || other.linkedEmail == linkedEmail)&&(identical(other.linkedPhone, linkedPhone) || other.linkedPhone == linkedPhone));
}


@override
int get hashCode {
    return Object.hash(runtimeType,phoneNumber,phoneNumberError,emailAddress,emailAddressError,isTermsAndConditionAccepted,apiResultStatus,isAuthSubmitting,isPhoneAuth,phoneVerificationId,phoneResendToken,linkedEmail,linkedPhone);
}

@override
String toString() {
    return 'RegisterState(phoneNumber: $phoneNumber, phoneNumberError: $phoneNumberError, emailAddress: $emailAddress, emailAddressError: $emailAddressError, isTermsAndConditionAccepted: $isTermsAndConditionAccepted, apiResultStatus: $apiResultStatus, isAuthSubmitting: $isAuthSubmitting, isPhoneAuth: $isPhoneAuth, phoneVerificationId: $phoneVerificationId, phoneResendToken: $phoneResendToken, linkedEmail: $linkedEmail, linkedPhone: $linkedPhone)';
}


}

/// @nodoc
abstract mixin class _$RegisterStateCopyWith<$Res> implements $RegisterStateCopyWith<$Res> {
  factory _$RegisterStateCopyWith(_RegisterState value, $Res Function(_RegisterState) _then) = __$RegisterStateCopyWithImpl;
@override @useResult
$Res call({
 String phoneNumber, String phoneNumberError, String emailAddress, String emailAddressError, bool isTermsAndConditionAccepted, ApiResultStatus<dynamic> apiResultStatus, bool isAuthSubmitting, bool isPhoneAuth, String phoneVerificationId, int? phoneResendToken, String linkedEmail, String linkedPhone
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get apiResultStatus;

}
/// @nodoc
class __$RegisterStateCopyWithImpl<$Res>
    implements _$RegisterStateCopyWith<$Res> {
  __$RegisterStateCopyWithImpl(this._self, this._then);

  final _RegisterState _self;
  final $Res Function(_RegisterState) _then;

/// Create a copy of RegisterState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? phoneNumber = null,Object? phoneNumberError = null,Object? emailAddress = null,Object? emailAddressError = null,Object? isTermsAndConditionAccepted = null,Object? apiResultStatus = null,Object? isAuthSubmitting = null,Object? isPhoneAuth = null,Object? phoneVerificationId = null,Object? phoneResendToken = freezed,Object? linkedEmail = null,Object? linkedPhone = null,}) {
  return _then(_RegisterState(
phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,phoneNumberError: null == phoneNumberError ? _self.phoneNumberError : phoneNumberError // ignore: cast_nullable_to_non_nullable
as String,emailAddress: null == emailAddress ? _self.emailAddress : emailAddress // ignore: cast_nullable_to_non_nullable
as String,emailAddressError: null == emailAddressError ? _self.emailAddressError : emailAddressError // ignore: cast_nullable_to_non_nullable
as String,isTermsAndConditionAccepted: null == isTermsAndConditionAccepted ? _self.isTermsAndConditionAccepted : isTermsAndConditionAccepted // ignore: cast_nullable_to_non_nullable
as bool,apiResultStatus: null == apiResultStatus ? _self.apiResultStatus : apiResultStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,isAuthSubmitting: null == isAuthSubmitting ? _self.isAuthSubmitting : isAuthSubmitting // ignore: cast_nullable_to_non_nullable
as bool,isPhoneAuth: null == isPhoneAuth ? _self.isPhoneAuth : isPhoneAuth // ignore: cast_nullable_to_non_nullable
as bool,phoneVerificationId: null == phoneVerificationId ? _self.phoneVerificationId : phoneVerificationId // ignore: cast_nullable_to_non_nullable
as String,phoneResendToken: freezed == phoneResendToken ? _self.phoneResendToken : phoneResendToken // ignore: cast_nullable_to_non_nullable
as int?,linkedEmail: null == linkedEmail ? _self.linkedEmail : linkedEmail // ignore: cast_nullable_to_non_nullable
as String,linkedPhone: null == linkedPhone ? _self.linkedPhone : linkedPhone // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of RegisterState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get apiResultStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.apiResultStatus, (value) {
    return _then(_self.copyWith(apiResultStatus: value));
  });
}
}

// dart format on
