// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'invite_caregiver_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$InviteCaregiverState {

 String get selectedRole; String get childName; String get email; String get emailError; String get partnerInviteCode; String get codeError; bool get isPrimaryParent; bool get isLoadingCode; bool get isJoiningWithCode; bool get allowSleep; bool get allowFeeding; bool get allowBehaviour; bool get allowHealth; bool get allowVaccination; bool get allowPlans; bool get allowChildEssentials; bool get allowFamilyNotes; bool get isSending; String get createdInvitationId; ApiResultStatus<dynamic> get sendStatus;
/// Create a copy of InviteCaregiverState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InviteCaregiverStateCopyWith<InviteCaregiverState> get copyWith => _$InviteCaregiverStateCopyWithImpl<InviteCaregiverState>(this as InviteCaregiverState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as InviteCaregiverState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InviteCaregiverState&&(identical(other.selectedRole, _this.selectedRole) || other.selectedRole == _this.selectedRole)&&(identical(other.childName, _this.childName) || other.childName == _this.childName)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.emailError, _this.emailError) || other.emailError == _this.emailError)&&(identical(other.partnerInviteCode, _this.partnerInviteCode) || other.partnerInviteCode == _this.partnerInviteCode)&&(identical(other.codeError, _this.codeError) || other.codeError == _this.codeError)&&(identical(other.isPrimaryParent, _this.isPrimaryParent) || other.isPrimaryParent == _this.isPrimaryParent)&&(identical(other.isLoadingCode, _this.isLoadingCode) || other.isLoadingCode == _this.isLoadingCode)&&(identical(other.isJoiningWithCode, _this.isJoiningWithCode) || other.isJoiningWithCode == _this.isJoiningWithCode)&&(identical(other.allowSleep, _this.allowSleep) || other.allowSleep == _this.allowSleep)&&(identical(other.allowFeeding, _this.allowFeeding) || other.allowFeeding == _this.allowFeeding)&&(identical(other.allowBehaviour, _this.allowBehaviour) || other.allowBehaviour == _this.allowBehaviour)&&(identical(other.allowHealth, _this.allowHealth) || other.allowHealth == _this.allowHealth)&&(identical(other.allowVaccination, _this.allowVaccination) || other.allowVaccination == _this.allowVaccination)&&(identical(other.allowPlans, _this.allowPlans) || other.allowPlans == _this.allowPlans)&&(identical(other.allowChildEssentials, _this.allowChildEssentials) || other.allowChildEssentials == _this.allowChildEssentials)&&(identical(other.allowFamilyNotes, _this.allowFamilyNotes) || other.allowFamilyNotes == _this.allowFamilyNotes)&&(identical(other.isSending, _this.isSending) || other.isSending == _this.isSending)&&(identical(other.createdInvitationId, _this.createdInvitationId) || other.createdInvitationId == _this.createdInvitationId)&&(identical(other.sendStatus, _this.sendStatus) || other.sendStatus == _this.sendStatus));
}


@override
int get hashCode {
  final _this = this as InviteCaregiverState;
  return Object.hashAll([runtimeType,_this.selectedRole,_this.childName,_this.email,_this.emailError,_this.partnerInviteCode,_this.codeError,_this.isPrimaryParent,_this.isLoadingCode,_this.isJoiningWithCode,_this.allowSleep,_this.allowFeeding,_this.allowBehaviour,_this.allowHealth,_this.allowVaccination,_this.allowPlans,_this.allowChildEssentials,_this.allowFamilyNotes,_this.isSending,_this.createdInvitationId,_this.sendStatus]);
}

@override
String toString() {
  final _this = this as InviteCaregiverState;
  return 'InviteCaregiverState(selectedRole: ${_this.selectedRole}, childName: ${_this.childName}, email: ${_this.email}, emailError: ${_this.emailError}, partnerInviteCode: ${_this.partnerInviteCode}, codeError: ${_this.codeError}, isPrimaryParent: ${_this.isPrimaryParent}, isLoadingCode: ${_this.isLoadingCode}, isJoiningWithCode: ${_this.isJoiningWithCode}, allowSleep: ${_this.allowSleep}, allowFeeding: ${_this.allowFeeding}, allowBehaviour: ${_this.allowBehaviour}, allowHealth: ${_this.allowHealth}, allowVaccination: ${_this.allowVaccination}, allowPlans: ${_this.allowPlans}, allowChildEssentials: ${_this.allowChildEssentials}, allowFamilyNotes: ${_this.allowFamilyNotes}, isSending: ${_this.isSending}, createdInvitationId: ${_this.createdInvitationId}, sendStatus: ${_this.sendStatus})';
}


}

/// @nodoc
abstract mixin class $InviteCaregiverStateCopyWith<$Res>  {
  factory $InviteCaregiverStateCopyWith(InviteCaregiverState value, $Res Function(InviteCaregiverState) _then) = _$InviteCaregiverStateCopyWithImpl;
@useResult
$Res call({
 String selectedRole, String childName, String email, String emailError, String partnerInviteCode, String codeError, bool isPrimaryParent, bool isLoadingCode, bool isJoiningWithCode, bool allowSleep, bool allowFeeding, bool allowBehaviour, bool allowHealth, bool allowVaccination, bool allowPlans, bool allowChildEssentials, bool allowFamilyNotes, bool isSending, String createdInvitationId, ApiResultStatus<dynamic> sendStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get sendStatus;

}
/// @nodoc
class _$InviteCaregiverStateCopyWithImpl<$Res>
    implements $InviteCaregiverStateCopyWith<$Res> {
  _$InviteCaregiverStateCopyWithImpl(this._self, this._then);

  final InviteCaregiverState _self;
  final $Res Function(InviteCaregiverState) _then;

/// Create a copy of InviteCaregiverState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? selectedRole = null,Object? childName = null,Object? email = null,Object? emailError = null,Object? partnerInviteCode = null,Object? codeError = null,Object? isPrimaryParent = null,Object? isLoadingCode = null,Object? isJoiningWithCode = null,Object? allowSleep = null,Object? allowFeeding = null,Object? allowBehaviour = null,Object? allowHealth = null,Object? allowVaccination = null,Object? allowPlans = null,Object? allowChildEssentials = null,Object? allowFamilyNotes = null,Object? isSending = null,Object? createdInvitationId = null,Object? sendStatus = null,}) {
  return _then(InviteCaregiverState(
selectedRole: null == selectedRole ? _self.selectedRole : selectedRole // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,emailError: null == emailError ? _self.emailError : emailError // ignore: cast_nullable_to_non_nullable
as String,partnerInviteCode: null == partnerInviteCode ? _self.partnerInviteCode : partnerInviteCode // ignore: cast_nullable_to_non_nullable
as String,codeError: null == codeError ? _self.codeError : codeError // ignore: cast_nullable_to_non_nullable
as String,isPrimaryParent: null == isPrimaryParent ? _self.isPrimaryParent : isPrimaryParent // ignore: cast_nullable_to_non_nullable
as bool,isLoadingCode: null == isLoadingCode ? _self.isLoadingCode : isLoadingCode // ignore: cast_nullable_to_non_nullable
as bool,isJoiningWithCode: null == isJoiningWithCode ? _self.isJoiningWithCode : isJoiningWithCode // ignore: cast_nullable_to_non_nullable
as bool,allowSleep: null == allowSleep ? _self.allowSleep : allowSleep // ignore: cast_nullable_to_non_nullable
as bool,allowFeeding: null == allowFeeding ? _self.allowFeeding : allowFeeding // ignore: cast_nullable_to_non_nullable
as bool,allowBehaviour: null == allowBehaviour ? _self.allowBehaviour : allowBehaviour // ignore: cast_nullable_to_non_nullable
as bool,allowHealth: null == allowHealth ? _self.allowHealth : allowHealth // ignore: cast_nullable_to_non_nullable
as bool,allowVaccination: null == allowVaccination ? _self.allowVaccination : allowVaccination // ignore: cast_nullable_to_non_nullable
as bool,allowPlans: null == allowPlans ? _self.allowPlans : allowPlans // ignore: cast_nullable_to_non_nullable
as bool,allowChildEssentials: null == allowChildEssentials ? _self.allowChildEssentials : allowChildEssentials // ignore: cast_nullable_to_non_nullable
as bool,allowFamilyNotes: null == allowFamilyNotes ? _self.allowFamilyNotes : allowFamilyNotes // ignore: cast_nullable_to_non_nullable
as bool,isSending: null == isSending ? _self.isSending : isSending // ignore: cast_nullable_to_non_nullable
as bool,createdInvitationId: null == createdInvitationId ? _self.createdInvitationId : createdInvitationId // ignore: cast_nullable_to_non_nullable
as String,sendStatus: null == sendStatus ? _self.sendStatus : sendStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of InviteCaregiverState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get sendStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.sendStatus, (value) {
    return _then(_self.copyWith(sendStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [InviteCaregiverState].
extension InviteCaregiverStatePatterns on InviteCaregiverState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InviteCaregiverState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InviteCaregiverState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InviteCaregiverState value)  $default,){
final _that = this;
switch (_that) {
case _InviteCaregiverState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InviteCaregiverState value)?  $default,){
final _that = this;
switch (_that) {
case _InviteCaregiverState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String selectedRole,  String childName,  String email,  String emailError,  String partnerInviteCode,  String codeError,  bool isPrimaryParent,  bool isLoadingCode,  bool isJoiningWithCode,  bool allowSleep,  bool allowFeeding,  bool allowBehaviour,  bool allowHealth,  bool allowVaccination,  bool allowPlans,  bool allowChildEssentials,  bool allowFamilyNotes,  bool isSending,  String createdInvitationId,  ApiResultStatus<dynamic> sendStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InviteCaregiverState() when $default != null:
return $default(_that.selectedRole,_that.childName,_that.email,_that.emailError,_that.partnerInviteCode,_that.codeError,_that.isPrimaryParent,_that.isLoadingCode,_that.isJoiningWithCode,_that.allowSleep,_that.allowFeeding,_that.allowBehaviour,_that.allowHealth,_that.allowVaccination,_that.allowPlans,_that.allowChildEssentials,_that.allowFamilyNotes,_that.isSending,_that.createdInvitationId,_that.sendStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String selectedRole,  String childName,  String email,  String emailError,  String partnerInviteCode,  String codeError,  bool isPrimaryParent,  bool isLoadingCode,  bool isJoiningWithCode,  bool allowSleep,  bool allowFeeding,  bool allowBehaviour,  bool allowHealth,  bool allowVaccination,  bool allowPlans,  bool allowChildEssentials,  bool allowFamilyNotes,  bool isSending,  String createdInvitationId,  ApiResultStatus<dynamic> sendStatus)  $default,) {final _that = this;
switch (_that) {
case _InviteCaregiverState():
return $default(_that.selectedRole,_that.childName,_that.email,_that.emailError,_that.partnerInviteCode,_that.codeError,_that.isPrimaryParent,_that.isLoadingCode,_that.isJoiningWithCode,_that.allowSleep,_that.allowFeeding,_that.allowBehaviour,_that.allowHealth,_that.allowVaccination,_that.allowPlans,_that.allowChildEssentials,_that.allowFamilyNotes,_that.isSending,_that.createdInvitationId,_that.sendStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String selectedRole,  String childName,  String email,  String emailError,  String partnerInviteCode,  String codeError,  bool isPrimaryParent,  bool isLoadingCode,  bool isJoiningWithCode,  bool allowSleep,  bool allowFeeding,  bool allowBehaviour,  bool allowHealth,  bool allowVaccination,  bool allowPlans,  bool allowChildEssentials,  bool allowFamilyNotes,  bool isSending,  String createdInvitationId,  ApiResultStatus<dynamic> sendStatus)?  $default,) {final _that = this;
switch (_that) {
case _InviteCaregiverState() when $default != null:
return $default(_that.selectedRole,_that.childName,_that.email,_that.emailError,_that.partnerInviteCode,_that.codeError,_that.isPrimaryParent,_that.isLoadingCode,_that.isJoiningWithCode,_that.allowSleep,_that.allowFeeding,_that.allowBehaviour,_that.allowHealth,_that.allowVaccination,_that.allowPlans,_that.allowChildEssentials,_that.allowFamilyNotes,_that.isSending,_that.createdInvitationId,_that.sendStatus);case _:
  return null;

}
}

}

/// @nodoc


class _InviteCaregiverState extends InviteCaregiverState {
  const _InviteCaregiverState({this.selectedRole = 'Partner', this.childName = 'your child', this.email = '', this.emailError = '', this.partnerInviteCode = '', this.codeError = '', this.isPrimaryParent = true, this.isLoadingCode = false, this.isJoiningWithCode = false, this.allowSleep = true, this.allowFeeding = true, this.allowBehaviour = false, this.allowHealth = false, this.allowVaccination = false, this.allowPlans = true, this.allowChildEssentials = false, this.allowFamilyNotes = true, this.isSending = false, this.createdInvitationId = '', this.sendStatus = const ApiResultStatus.initial()}): super._();
  

@override@JsonKey() final  String selectedRole;
@override@JsonKey() final  String childName;
@override@JsonKey() final  String email;
@override@JsonKey() final  String emailError;
@override@JsonKey() final  String partnerInviteCode;
@override@JsonKey() final  String codeError;
@override@JsonKey() final  bool isPrimaryParent;
@override@JsonKey() final  bool isLoadingCode;
@override@JsonKey() final  bool isJoiningWithCode;
@override@JsonKey() final  bool allowSleep;
@override@JsonKey() final  bool allowFeeding;
@override@JsonKey() final  bool allowBehaviour;
@override@JsonKey() final  bool allowHealth;
@override@JsonKey() final  bool allowVaccination;
@override@JsonKey() final  bool allowPlans;
@override@JsonKey() final  bool allowChildEssentials;
@override@JsonKey() final  bool allowFamilyNotes;
@override@JsonKey() final  bool isSending;
@override@JsonKey() final  String createdInvitationId;
@override@JsonKey() final  ApiResultStatus<dynamic> sendStatus;

/// Create a copy of InviteCaregiverState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InviteCaregiverStateCopyWith<_InviteCaregiverState> get copyWith => __$InviteCaregiverStateCopyWithImpl<_InviteCaregiverState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _InviteCaregiverState&&(identical(other.selectedRole, selectedRole) || other.selectedRole == selectedRole)&&(identical(other.childName, childName) || other.childName == childName)&&(identical(other.email, email) || other.email == email)&&(identical(other.emailError, emailError) || other.emailError == emailError)&&(identical(other.partnerInviteCode, partnerInviteCode) || other.partnerInviteCode == partnerInviteCode)&&(identical(other.codeError, codeError) || other.codeError == codeError)&&(identical(other.isPrimaryParent, isPrimaryParent) || other.isPrimaryParent == isPrimaryParent)&&(identical(other.isLoadingCode, isLoadingCode) || other.isLoadingCode == isLoadingCode)&&(identical(other.isJoiningWithCode, isJoiningWithCode) || other.isJoiningWithCode == isJoiningWithCode)&&(identical(other.allowSleep, allowSleep) || other.allowSleep == allowSleep)&&(identical(other.allowFeeding, allowFeeding) || other.allowFeeding == allowFeeding)&&(identical(other.allowBehaviour, allowBehaviour) || other.allowBehaviour == allowBehaviour)&&(identical(other.allowHealth, allowHealth) || other.allowHealth == allowHealth)&&(identical(other.allowVaccination, allowVaccination) || other.allowVaccination == allowVaccination)&&(identical(other.allowPlans, allowPlans) || other.allowPlans == allowPlans)&&(identical(other.allowChildEssentials, allowChildEssentials) || other.allowChildEssentials == allowChildEssentials)&&(identical(other.allowFamilyNotes, allowFamilyNotes) || other.allowFamilyNotes == allowFamilyNotes)&&(identical(other.isSending, isSending) || other.isSending == isSending)&&(identical(other.createdInvitationId, createdInvitationId) || other.createdInvitationId == createdInvitationId)&&(identical(other.sendStatus, sendStatus) || other.sendStatus == sendStatus));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,selectedRole,childName,email,emailError,partnerInviteCode,codeError,isPrimaryParent,isLoadingCode,isJoiningWithCode,allowSleep,allowFeeding,allowBehaviour,allowHealth,allowVaccination,allowPlans,allowChildEssentials,allowFamilyNotes,isSending,createdInvitationId,sendStatus]);
}

@override
String toString() {
    return 'InviteCaregiverState(selectedRole: $selectedRole, childName: $childName, email: $email, emailError: $emailError, partnerInviteCode: $partnerInviteCode, codeError: $codeError, isPrimaryParent: $isPrimaryParent, isLoadingCode: $isLoadingCode, isJoiningWithCode: $isJoiningWithCode, allowSleep: $allowSleep, allowFeeding: $allowFeeding, allowBehaviour: $allowBehaviour, allowHealth: $allowHealth, allowVaccination: $allowVaccination, allowPlans: $allowPlans, allowChildEssentials: $allowChildEssentials, allowFamilyNotes: $allowFamilyNotes, isSending: $isSending, createdInvitationId: $createdInvitationId, sendStatus: $sendStatus)';
}


}

/// @nodoc
abstract mixin class _$InviteCaregiverStateCopyWith<$Res> implements $InviteCaregiverStateCopyWith<$Res> {
  factory _$InviteCaregiverStateCopyWith(_InviteCaregiverState value, $Res Function(_InviteCaregiverState) _then) = __$InviteCaregiverStateCopyWithImpl;
@override @useResult
$Res call({
 String selectedRole, String childName, String email, String emailError, String partnerInviteCode, String codeError, bool isPrimaryParent, bool isLoadingCode, bool isJoiningWithCode, bool allowSleep, bool allowFeeding, bool allowBehaviour, bool allowHealth, bool allowVaccination, bool allowPlans, bool allowChildEssentials, bool allowFamilyNotes, bool isSending, String createdInvitationId, ApiResultStatus<dynamic> sendStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get sendStatus;

}
/// @nodoc
class __$InviteCaregiverStateCopyWithImpl<$Res>
    implements _$InviteCaregiverStateCopyWith<$Res> {
  __$InviteCaregiverStateCopyWithImpl(this._self, this._then);

  final _InviteCaregiverState _self;
  final $Res Function(_InviteCaregiverState) _then;

/// Create a copy of InviteCaregiverState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? selectedRole = null,Object? childName = null,Object? email = null,Object? emailError = null,Object? partnerInviteCode = null,Object? codeError = null,Object? isPrimaryParent = null,Object? isLoadingCode = null,Object? isJoiningWithCode = null,Object? allowSleep = null,Object? allowFeeding = null,Object? allowBehaviour = null,Object? allowHealth = null,Object? allowVaccination = null,Object? allowPlans = null,Object? allowChildEssentials = null,Object? allowFamilyNotes = null,Object? isSending = null,Object? createdInvitationId = null,Object? sendStatus = null,}) {
  return _then(_InviteCaregiverState(
selectedRole: null == selectedRole ? _self.selectedRole : selectedRole // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,emailError: null == emailError ? _self.emailError : emailError // ignore: cast_nullable_to_non_nullable
as String,partnerInviteCode: null == partnerInviteCode ? _self.partnerInviteCode : partnerInviteCode // ignore: cast_nullable_to_non_nullable
as String,codeError: null == codeError ? _self.codeError : codeError // ignore: cast_nullable_to_non_nullable
as String,isPrimaryParent: null == isPrimaryParent ? _self.isPrimaryParent : isPrimaryParent // ignore: cast_nullable_to_non_nullable
as bool,isLoadingCode: null == isLoadingCode ? _self.isLoadingCode : isLoadingCode // ignore: cast_nullable_to_non_nullable
as bool,isJoiningWithCode: null == isJoiningWithCode ? _self.isJoiningWithCode : isJoiningWithCode // ignore: cast_nullable_to_non_nullable
as bool,allowSleep: null == allowSleep ? _self.allowSleep : allowSleep // ignore: cast_nullable_to_non_nullable
as bool,allowFeeding: null == allowFeeding ? _self.allowFeeding : allowFeeding // ignore: cast_nullable_to_non_nullable
as bool,allowBehaviour: null == allowBehaviour ? _self.allowBehaviour : allowBehaviour // ignore: cast_nullable_to_non_nullable
as bool,allowHealth: null == allowHealth ? _self.allowHealth : allowHealth // ignore: cast_nullable_to_non_nullable
as bool,allowVaccination: null == allowVaccination ? _self.allowVaccination : allowVaccination // ignore: cast_nullable_to_non_nullable
as bool,allowPlans: null == allowPlans ? _self.allowPlans : allowPlans // ignore: cast_nullable_to_non_nullable
as bool,allowChildEssentials: null == allowChildEssentials ? _self.allowChildEssentials : allowChildEssentials // ignore: cast_nullable_to_non_nullable
as bool,allowFamilyNotes: null == allowFamilyNotes ? _self.allowFamilyNotes : allowFamilyNotes // ignore: cast_nullable_to_non_nullable
as bool,isSending: null == isSending ? _self.isSending : isSending // ignore: cast_nullable_to_non_nullable
as bool,createdInvitationId: null == createdInvitationId ? _self.createdInvitationId : createdInvitationId // ignore: cast_nullable_to_non_nullable
as String,sendStatus: null == sendStatus ? _self.sendStatus : sendStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of InviteCaregiverState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get sendStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.sendStatus, (value) {
    return _then(_self.copyWith(sendStatus: value));
  });
}
}

// dart format on
