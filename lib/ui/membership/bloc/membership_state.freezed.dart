// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'membership_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MembershipState {

 MembershipStateData get membership; MembershipConfig get config; CarePartnerSnapshot? get carePartnerSnapshot; ApiResultStatus<dynamic> get loadStatus; ApiResultStatus<dynamic> get checkoutStatus; ApiResultStatus<dynamic> get manageStatus;
/// Create a copy of MembershipState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MembershipStateCopyWith<MembershipState> get copyWith => _$MembershipStateCopyWithImpl<MembershipState>(this as MembershipState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MembershipState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MembershipState&&(identical(other.membership, _this.membership) || other.membership == _this.membership)&&(identical(other.config, _this.config) || other.config == _this.config)&&(identical(other.carePartnerSnapshot, _this.carePartnerSnapshot) || other.carePartnerSnapshot == _this.carePartnerSnapshot)&&(identical(other.loadStatus, _this.loadStatus) || other.loadStatus == _this.loadStatus)&&(identical(other.checkoutStatus, _this.checkoutStatus) || other.checkoutStatus == _this.checkoutStatus)&&(identical(other.manageStatus, _this.manageStatus) || other.manageStatus == _this.manageStatus));
}


@override
int get hashCode {
  final _this = this as MembershipState;
  return Object.hash(runtimeType,_this.membership,_this.config,_this.carePartnerSnapshot,_this.loadStatus,_this.checkoutStatus,_this.manageStatus);
}

@override
String toString() {
  final _this = this as MembershipState;
  return 'MembershipState(membership: ${_this.membership}, config: ${_this.config}, carePartnerSnapshot: ${_this.carePartnerSnapshot}, loadStatus: ${_this.loadStatus}, checkoutStatus: ${_this.checkoutStatus}, manageStatus: ${_this.manageStatus})';
}


}

/// @nodoc
abstract mixin class $MembershipStateCopyWith<$Res>  {
  factory $MembershipStateCopyWith(MembershipState value, $Res Function(MembershipState) _then) = _$MembershipStateCopyWithImpl;
@useResult
$Res call({
 MembershipStateData membership, MembershipConfig config, CarePartnerSnapshot? carePartnerSnapshot, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> checkoutStatus, ApiResultStatus<dynamic> manageStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;$ApiResultStatusCopyWith<dynamic, $Res> get checkoutStatus;$ApiResultStatusCopyWith<dynamic, $Res> get manageStatus;

}
/// @nodoc
class _$MembershipStateCopyWithImpl<$Res>
    implements $MembershipStateCopyWith<$Res> {
  _$MembershipStateCopyWithImpl(this._self, this._then);

  final MembershipState _self;
  final $Res Function(MembershipState) _then;

/// Create a copy of MembershipState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? membership = null,Object? config = null,Object? carePartnerSnapshot = freezed,Object? loadStatus = null,Object? checkoutStatus = null,Object? manageStatus = null,}) {
  return _then(MembershipState(
membership: null == membership ? _self.membership : membership // ignore: cast_nullable_to_non_nullable
as MembershipStateData,config: null == config ? _self.config : config // ignore: cast_nullable_to_non_nullable
as MembershipConfig,carePartnerSnapshot: freezed == carePartnerSnapshot ? _self.carePartnerSnapshot : carePartnerSnapshot // ignore: cast_nullable_to_non_nullable
as CarePartnerSnapshot?,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,checkoutStatus: null == checkoutStatus ? _self.checkoutStatus : checkoutStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,manageStatus: null == manageStatus ? _self.manageStatus : manageStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of MembershipState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of MembershipState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get checkoutStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.checkoutStatus, (value) {
    return _then(_self.copyWith(checkoutStatus: value));
  });
}/// Create a copy of MembershipState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get manageStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.manageStatus, (value) {
    return _then(_self.copyWith(manageStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [MembershipState].
extension MembershipStatePatterns on MembershipState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MembershipState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MembershipState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MembershipState value)  $default,){
final _that = this;
switch (_that) {
case _MembershipState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MembershipState value)?  $default,){
final _that = this;
switch (_that) {
case _MembershipState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( MembershipStateData membership,  MembershipConfig config,  CarePartnerSnapshot? carePartnerSnapshot,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> checkoutStatus,  ApiResultStatus<dynamic> manageStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MembershipState() when $default != null:
return $default(_that.membership,_that.config,_that.carePartnerSnapshot,_that.loadStatus,_that.checkoutStatus,_that.manageStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( MembershipStateData membership,  MembershipConfig config,  CarePartnerSnapshot? carePartnerSnapshot,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> checkoutStatus,  ApiResultStatus<dynamic> manageStatus)  $default,) {final _that = this;
switch (_that) {
case _MembershipState():
return $default(_that.membership,_that.config,_that.carePartnerSnapshot,_that.loadStatus,_that.checkoutStatus,_that.manageStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( MembershipStateData membership,  MembershipConfig config,  CarePartnerSnapshot? carePartnerSnapshot,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> checkoutStatus,  ApiResultStatus<dynamic> manageStatus)?  $default,) {final _that = this;
switch (_that) {
case _MembershipState() when $default != null:
return $default(_that.membership,_that.config,_that.carePartnerSnapshot,_that.loadStatus,_that.checkoutStatus,_that.manageStatus);case _:
  return null;

}
}

}

/// @nodoc


class _MembershipState implements MembershipState {
  const _MembershipState({this.membership = const MembershipStateData(), this.config = ProgramsAndExpertContent.defaultConfig, this.carePartnerSnapshot, this.loadStatus = const ApiResultStatus.initial(), this.checkoutStatus = const ApiResultStatus.initial(), this.manageStatus = const ApiResultStatus.initial()});
  

@override@JsonKey() final  MembershipStateData membership;
@override@JsonKey() final  MembershipConfig config;
@override final  CarePartnerSnapshot? carePartnerSnapshot;
@override@JsonKey() final  ApiResultStatus<dynamic> loadStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> checkoutStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> manageStatus;

/// Create a copy of MembershipState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MembershipStateCopyWith<_MembershipState> get copyWith => __$MembershipStateCopyWithImpl<_MembershipState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MembershipState&&(identical(other.membership, membership) || other.membership == membership)&&(identical(other.config, config) || other.config == config)&&(identical(other.carePartnerSnapshot, carePartnerSnapshot) || other.carePartnerSnapshot == carePartnerSnapshot)&&(identical(other.loadStatus, loadStatus) || other.loadStatus == loadStatus)&&(identical(other.checkoutStatus, checkoutStatus) || other.checkoutStatus == checkoutStatus)&&(identical(other.manageStatus, manageStatus) || other.manageStatus == manageStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,membership,config,carePartnerSnapshot,loadStatus,checkoutStatus,manageStatus);
}

@override
String toString() {
    return 'MembershipState(membership: $membership, config: $config, carePartnerSnapshot: $carePartnerSnapshot, loadStatus: $loadStatus, checkoutStatus: $checkoutStatus, manageStatus: $manageStatus)';
}


}

/// @nodoc
abstract mixin class _$MembershipStateCopyWith<$Res> implements $MembershipStateCopyWith<$Res> {
  factory _$MembershipStateCopyWith(_MembershipState value, $Res Function(_MembershipState) _then) = __$MembershipStateCopyWithImpl;
@override @useResult
$Res call({
 MembershipStateData membership, MembershipConfig config, CarePartnerSnapshot? carePartnerSnapshot, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> checkoutStatus, ApiResultStatus<dynamic> manageStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get checkoutStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get manageStatus;

}
/// @nodoc
class __$MembershipStateCopyWithImpl<$Res>
    implements _$MembershipStateCopyWith<$Res> {
  __$MembershipStateCopyWithImpl(this._self, this._then);

  final _MembershipState _self;
  final $Res Function(_MembershipState) _then;

/// Create a copy of MembershipState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? membership = null,Object? config = null,Object? carePartnerSnapshot = freezed,Object? loadStatus = null,Object? checkoutStatus = null,Object? manageStatus = null,}) {
  return _then(_MembershipState(
membership: null == membership ? _self.membership : membership // ignore: cast_nullable_to_non_nullable
as MembershipStateData,config: null == config ? _self.config : config // ignore: cast_nullable_to_non_nullable
as MembershipConfig,carePartnerSnapshot: freezed == carePartnerSnapshot ? _self.carePartnerSnapshot : carePartnerSnapshot // ignore: cast_nullable_to_non_nullable
as CarePartnerSnapshot?,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,checkoutStatus: null == checkoutStatus ? _self.checkoutStatus : checkoutStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,manageStatus: null == manageStatus ? _self.manageStatus : manageStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of MembershipState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of MembershipState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get checkoutStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.checkoutStatus, (value) {
    return _then(_self.copyWith(checkoutStatus: value));
  });
}/// Create a copy of MembershipState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get manageStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.manageStatus, (value) {
    return _then(_self.copyWith(manageStatus: value));
  });
}
}

// dart format on
