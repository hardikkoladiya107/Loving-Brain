// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'care_pass_entry_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CarePassEntryState {

 bool get fromOnboarding; String get codeInput; String get codeError; bool get isActivatedBannerVisible; CarePartnerSnapshot? get snapshot; ClinicPartnerModel? get activatedClinic; ClinicPartnerModel? get previewClinic; DateTime? get previewExpiresAt; String get selectedChildId; String get selectedChildName; List<ChildModel> get children; ApiResultStatus<dynamic> get loadStatus; ApiResultStatus<dynamic> get previewStatus; ApiResultStatus<dynamic> get submitStatus; ApiResultStatus<dynamic> get personalPassStatus; ApiResultStatus<dynamic> get unlinkStatus;
/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CarePassEntryStateCopyWith<CarePassEntryState> get copyWith => _$CarePassEntryStateCopyWithImpl<CarePassEntryState>(this as CarePassEntryState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CarePassEntryState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CarePassEntryState&&(identical(other.fromOnboarding, _this.fromOnboarding) || other.fromOnboarding == _this.fromOnboarding)&&(identical(other.codeInput, _this.codeInput) || other.codeInput == _this.codeInput)&&(identical(other.codeError, _this.codeError) || other.codeError == _this.codeError)&&(identical(other.isActivatedBannerVisible, _this.isActivatedBannerVisible) || other.isActivatedBannerVisible == _this.isActivatedBannerVisible)&&(identical(other.snapshot, _this.snapshot) || other.snapshot == _this.snapshot)&&(identical(other.activatedClinic, _this.activatedClinic) || other.activatedClinic == _this.activatedClinic)&&(identical(other.previewClinic, _this.previewClinic) || other.previewClinic == _this.previewClinic)&&(identical(other.previewExpiresAt, _this.previewExpiresAt) || other.previewExpiresAt == _this.previewExpiresAt)&&(identical(other.selectedChildId, _this.selectedChildId) || other.selectedChildId == _this.selectedChildId)&&(identical(other.selectedChildName, _this.selectedChildName) || other.selectedChildName == _this.selectedChildName)&&const DeepCollectionEquality().equals(other.children, _this.children)&&(identical(other.loadStatus, _this.loadStatus) || other.loadStatus == _this.loadStatus)&&(identical(other.previewStatus, _this.previewStatus) || other.previewStatus == _this.previewStatus)&&(identical(other.submitStatus, _this.submitStatus) || other.submitStatus == _this.submitStatus)&&(identical(other.personalPassStatus, _this.personalPassStatus) || other.personalPassStatus == _this.personalPassStatus)&&(identical(other.unlinkStatus, _this.unlinkStatus) || other.unlinkStatus == _this.unlinkStatus));
}


@override
int get hashCode {
  final _this = this as CarePassEntryState;
  return Object.hash(runtimeType,_this.fromOnboarding,_this.codeInput,_this.codeError,_this.isActivatedBannerVisible,_this.snapshot,_this.activatedClinic,_this.previewClinic,_this.previewExpiresAt,_this.selectedChildId,_this.selectedChildName,const DeepCollectionEquality().hash(_this.children),_this.loadStatus,_this.previewStatus,_this.submitStatus,_this.personalPassStatus,_this.unlinkStatus);
}

@override
String toString() {
  final _this = this as CarePassEntryState;
  return 'CarePassEntryState(fromOnboarding: ${_this.fromOnboarding}, codeInput: ${_this.codeInput}, codeError: ${_this.codeError}, isActivatedBannerVisible: ${_this.isActivatedBannerVisible}, snapshot: ${_this.snapshot}, activatedClinic: ${_this.activatedClinic}, previewClinic: ${_this.previewClinic}, previewExpiresAt: ${_this.previewExpiresAt}, selectedChildId: ${_this.selectedChildId}, selectedChildName: ${_this.selectedChildName}, children: ${_this.children}, loadStatus: ${_this.loadStatus}, previewStatus: ${_this.previewStatus}, submitStatus: ${_this.submitStatus}, personalPassStatus: ${_this.personalPassStatus}, unlinkStatus: ${_this.unlinkStatus})';
}


}

/// @nodoc
abstract mixin class $CarePassEntryStateCopyWith<$Res>  {
  factory $CarePassEntryStateCopyWith(CarePassEntryState value, $Res Function(CarePassEntryState) _then) = _$CarePassEntryStateCopyWithImpl;
@useResult
$Res call({
 bool fromOnboarding, String codeInput, String codeError, bool isActivatedBannerVisible, CarePartnerSnapshot? snapshot, ClinicPartnerModel? activatedClinic, ClinicPartnerModel? previewClinic, DateTime? previewExpiresAt, String selectedChildId, String selectedChildName, List<ChildModel> children, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> previewStatus, ApiResultStatus<dynamic> submitStatus, ApiResultStatus<dynamic> personalPassStatus, ApiResultStatus<dynamic> unlinkStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;$ApiResultStatusCopyWith<dynamic, $Res> get previewStatus;$ApiResultStatusCopyWith<dynamic, $Res> get submitStatus;$ApiResultStatusCopyWith<dynamic, $Res> get personalPassStatus;$ApiResultStatusCopyWith<dynamic, $Res> get unlinkStatus;

}
/// @nodoc
class _$CarePassEntryStateCopyWithImpl<$Res>
    implements $CarePassEntryStateCopyWith<$Res> {
  _$CarePassEntryStateCopyWithImpl(this._self, this._then);

  final CarePassEntryState _self;
  final $Res Function(CarePassEntryState) _then;

/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fromOnboarding = null,Object? codeInput = null,Object? codeError = null,Object? isActivatedBannerVisible = null,Object? snapshot = freezed,Object? activatedClinic = freezed,Object? previewClinic = freezed,Object? previewExpiresAt = freezed,Object? selectedChildId = null,Object? selectedChildName = null,Object? children = null,Object? loadStatus = null,Object? previewStatus = null,Object? submitStatus = null,Object? personalPassStatus = null,Object? unlinkStatus = null,}) {
  return _then(CarePassEntryState(
fromOnboarding: null == fromOnboarding ? _self.fromOnboarding : fromOnboarding // ignore: cast_nullable_to_non_nullable
as bool,codeInput: null == codeInput ? _self.codeInput : codeInput // ignore: cast_nullable_to_non_nullable
as String,codeError: null == codeError ? _self.codeError : codeError // ignore: cast_nullable_to_non_nullable
as String,isActivatedBannerVisible: null == isActivatedBannerVisible ? _self.isActivatedBannerVisible : isActivatedBannerVisible // ignore: cast_nullable_to_non_nullable
as bool,snapshot: freezed == snapshot ? _self.snapshot : snapshot // ignore: cast_nullable_to_non_nullable
as CarePartnerSnapshot?,activatedClinic: freezed == activatedClinic ? _self.activatedClinic : activatedClinic // ignore: cast_nullable_to_non_nullable
as ClinicPartnerModel?,previewClinic: freezed == previewClinic ? _self.previewClinic : previewClinic // ignore: cast_nullable_to_non_nullable
as ClinicPartnerModel?,previewExpiresAt: freezed == previewExpiresAt ? _self.previewExpiresAt : previewExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,selectedChildId: null == selectedChildId ? _self.selectedChildId : selectedChildId // ignore: cast_nullable_to_non_nullable
as String,selectedChildName: null == selectedChildName ? _self.selectedChildName : selectedChildName // ignore: cast_nullable_to_non_nullable
as String,children: null == children ? _self.children : children // ignore: cast_nullable_to_non_nullable
as List<ChildModel>,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,previewStatus: null == previewStatus ? _self.previewStatus : previewStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,submitStatus: null == submitStatus ? _self.submitStatus : submitStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,personalPassStatus: null == personalPassStatus ? _self.personalPassStatus : personalPassStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,unlinkStatus: null == unlinkStatus ? _self.unlinkStatus : unlinkStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get previewStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.previewStatus, (value) {
    return _then(_self.copyWith(previewStatus: value));
  });
}/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get submitStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.submitStatus, (value) {
    return _then(_self.copyWith(submitStatus: value));
  });
}/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get personalPassStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.personalPassStatus, (value) {
    return _then(_self.copyWith(personalPassStatus: value));
  });
}/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get unlinkStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.unlinkStatus, (value) {
    return _then(_self.copyWith(unlinkStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [CarePassEntryState].
extension CarePassEntryStatePatterns on CarePassEntryState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CarePassEntryState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CarePassEntryState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CarePassEntryState value)  $default,){
final _that = this;
switch (_that) {
case _CarePassEntryState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CarePassEntryState value)?  $default,){
final _that = this;
switch (_that) {
case _CarePassEntryState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool fromOnboarding,  String codeInput,  String codeError,  bool isActivatedBannerVisible,  CarePartnerSnapshot? snapshot,  ClinicPartnerModel? activatedClinic,  ClinicPartnerModel? previewClinic,  DateTime? previewExpiresAt,  String selectedChildId,  String selectedChildName,  List<ChildModel> children,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> previewStatus,  ApiResultStatus<dynamic> submitStatus,  ApiResultStatus<dynamic> personalPassStatus,  ApiResultStatus<dynamic> unlinkStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CarePassEntryState() when $default != null:
return $default(_that.fromOnboarding,_that.codeInput,_that.codeError,_that.isActivatedBannerVisible,_that.snapshot,_that.activatedClinic,_that.previewClinic,_that.previewExpiresAt,_that.selectedChildId,_that.selectedChildName,_that.children,_that.loadStatus,_that.previewStatus,_that.submitStatus,_that.personalPassStatus,_that.unlinkStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool fromOnboarding,  String codeInput,  String codeError,  bool isActivatedBannerVisible,  CarePartnerSnapshot? snapshot,  ClinicPartnerModel? activatedClinic,  ClinicPartnerModel? previewClinic,  DateTime? previewExpiresAt,  String selectedChildId,  String selectedChildName,  List<ChildModel> children,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> previewStatus,  ApiResultStatus<dynamic> submitStatus,  ApiResultStatus<dynamic> personalPassStatus,  ApiResultStatus<dynamic> unlinkStatus)  $default,) {final _that = this;
switch (_that) {
case _CarePassEntryState():
return $default(_that.fromOnboarding,_that.codeInput,_that.codeError,_that.isActivatedBannerVisible,_that.snapshot,_that.activatedClinic,_that.previewClinic,_that.previewExpiresAt,_that.selectedChildId,_that.selectedChildName,_that.children,_that.loadStatus,_that.previewStatus,_that.submitStatus,_that.personalPassStatus,_that.unlinkStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool fromOnboarding,  String codeInput,  String codeError,  bool isActivatedBannerVisible,  CarePartnerSnapshot? snapshot,  ClinicPartnerModel? activatedClinic,  ClinicPartnerModel? previewClinic,  DateTime? previewExpiresAt,  String selectedChildId,  String selectedChildName,  List<ChildModel> children,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> previewStatus,  ApiResultStatus<dynamic> submitStatus,  ApiResultStatus<dynamic> personalPassStatus,  ApiResultStatus<dynamic> unlinkStatus)?  $default,) {final _that = this;
switch (_that) {
case _CarePassEntryState() when $default != null:
return $default(_that.fromOnboarding,_that.codeInput,_that.codeError,_that.isActivatedBannerVisible,_that.snapshot,_that.activatedClinic,_that.previewClinic,_that.previewExpiresAt,_that.selectedChildId,_that.selectedChildName,_that.children,_that.loadStatus,_that.previewStatus,_that.submitStatus,_that.personalPassStatus,_that.unlinkStatus);case _:
  return null;

}
}

}

/// @nodoc


class _CarePassEntryState implements CarePassEntryState {
  const _CarePassEntryState({this.fromOnboarding = false, this.codeInput = '', this.codeError = '', this.isActivatedBannerVisible = false, this.snapshot, this.activatedClinic, this.previewClinic, this.previewExpiresAt, this.selectedChildId = '', this.selectedChildName = '',  List<ChildModel> children = const <ChildModel>[], this.loadStatus = const ApiResultStatus.initial(), this.previewStatus = const ApiResultStatus.initial(), this.submitStatus = const ApiResultStatus.initial(), this.personalPassStatus = const ApiResultStatus.initial(), this.unlinkStatus = const ApiResultStatus.initial()}): _children = children;
  

@override@JsonKey() final  bool fromOnboarding;
@override@JsonKey() final  String codeInput;
@override@JsonKey() final  String codeError;
@override@JsonKey() final  bool isActivatedBannerVisible;
@override final  CarePartnerSnapshot? snapshot;
@override final  ClinicPartnerModel? activatedClinic;
@override final  ClinicPartnerModel? previewClinic;
@override final  DateTime? previewExpiresAt;
@override@JsonKey() final  String selectedChildId;
@override@JsonKey() final  String selectedChildName;
 final  List<ChildModel> _children;
@override@JsonKey() List<ChildModel> get children {
  if (_children is EqualUnmodifiableListView) return _children;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_children);
}

@override@JsonKey() final  ApiResultStatus<dynamic> loadStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> previewStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> submitStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> personalPassStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> unlinkStatus;

/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CarePassEntryStateCopyWith<_CarePassEntryState> get copyWith => __$CarePassEntryStateCopyWithImpl<_CarePassEntryState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CarePassEntryState&&(identical(other.fromOnboarding, fromOnboarding) || other.fromOnboarding == fromOnboarding)&&(identical(other.codeInput, codeInput) || other.codeInput == codeInput)&&(identical(other.codeError, codeError) || other.codeError == codeError)&&(identical(other.isActivatedBannerVisible, isActivatedBannerVisible) || other.isActivatedBannerVisible == isActivatedBannerVisible)&&(identical(other.snapshot, snapshot) || other.snapshot == snapshot)&&(identical(other.activatedClinic, activatedClinic) || other.activatedClinic == activatedClinic)&&(identical(other.previewClinic, previewClinic) || other.previewClinic == previewClinic)&&(identical(other.previewExpiresAt, previewExpiresAt) || other.previewExpiresAt == previewExpiresAt)&&(identical(other.selectedChildId, selectedChildId) || other.selectedChildId == selectedChildId)&&(identical(other.selectedChildName, selectedChildName) || other.selectedChildName == selectedChildName)&&const DeepCollectionEquality().equals(other.children, _children)&&(identical(other.loadStatus, loadStatus) || other.loadStatus == loadStatus)&&(identical(other.previewStatus, previewStatus) || other.previewStatus == previewStatus)&&(identical(other.submitStatus, submitStatus) || other.submitStatus == submitStatus)&&(identical(other.personalPassStatus, personalPassStatus) || other.personalPassStatus == personalPassStatus)&&(identical(other.unlinkStatus, unlinkStatus) || other.unlinkStatus == unlinkStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,fromOnboarding,codeInput,codeError,isActivatedBannerVisible,snapshot,activatedClinic,previewClinic,previewExpiresAt,selectedChildId,selectedChildName,const DeepCollectionEquality().hash(_children),loadStatus,previewStatus,submitStatus,personalPassStatus,unlinkStatus);
}

@override
String toString() {
    return 'CarePassEntryState(fromOnboarding: $fromOnboarding, codeInput: $codeInput, codeError: $codeError, isActivatedBannerVisible: $isActivatedBannerVisible, snapshot: $snapshot, activatedClinic: $activatedClinic, previewClinic: $previewClinic, previewExpiresAt: $previewExpiresAt, selectedChildId: $selectedChildId, selectedChildName: $selectedChildName, children: $children, loadStatus: $loadStatus, previewStatus: $previewStatus, submitStatus: $submitStatus, personalPassStatus: $personalPassStatus, unlinkStatus: $unlinkStatus)';
}


}

/// @nodoc
abstract mixin class _$CarePassEntryStateCopyWith<$Res> implements $CarePassEntryStateCopyWith<$Res> {
  factory _$CarePassEntryStateCopyWith(_CarePassEntryState value, $Res Function(_CarePassEntryState) _then) = __$CarePassEntryStateCopyWithImpl;
@override @useResult
$Res call({
 bool fromOnboarding, String codeInput, String codeError, bool isActivatedBannerVisible, CarePartnerSnapshot? snapshot, ClinicPartnerModel? activatedClinic, ClinicPartnerModel? previewClinic, DateTime? previewExpiresAt, String selectedChildId, String selectedChildName, List<ChildModel> children, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> previewStatus, ApiResultStatus<dynamic> submitStatus, ApiResultStatus<dynamic> personalPassStatus, ApiResultStatus<dynamic> unlinkStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get previewStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get submitStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get personalPassStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get unlinkStatus;

}
/// @nodoc
class __$CarePassEntryStateCopyWithImpl<$Res>
    implements _$CarePassEntryStateCopyWith<$Res> {
  __$CarePassEntryStateCopyWithImpl(this._self, this._then);

  final _CarePassEntryState _self;
  final $Res Function(_CarePassEntryState) _then;

/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fromOnboarding = null,Object? codeInput = null,Object? codeError = null,Object? isActivatedBannerVisible = null,Object? snapshot = freezed,Object? activatedClinic = freezed,Object? previewClinic = freezed,Object? previewExpiresAt = freezed,Object? selectedChildId = null,Object? selectedChildName = null,Object? children = null,Object? loadStatus = null,Object? previewStatus = null,Object? submitStatus = null,Object? personalPassStatus = null,Object? unlinkStatus = null,}) {
  return _then(_CarePassEntryState(
fromOnboarding: null == fromOnboarding ? _self.fromOnboarding : fromOnboarding // ignore: cast_nullable_to_non_nullable
as bool,codeInput: null == codeInput ? _self.codeInput : codeInput // ignore: cast_nullable_to_non_nullable
as String,codeError: null == codeError ? _self.codeError : codeError // ignore: cast_nullable_to_non_nullable
as String,isActivatedBannerVisible: null == isActivatedBannerVisible ? _self.isActivatedBannerVisible : isActivatedBannerVisible // ignore: cast_nullable_to_non_nullable
as bool,snapshot: freezed == snapshot ? _self.snapshot : snapshot // ignore: cast_nullable_to_non_nullable
as CarePartnerSnapshot?,activatedClinic: freezed == activatedClinic ? _self.activatedClinic : activatedClinic // ignore: cast_nullable_to_non_nullable
as ClinicPartnerModel?,previewClinic: freezed == previewClinic ? _self.previewClinic : previewClinic // ignore: cast_nullable_to_non_nullable
as ClinicPartnerModel?,previewExpiresAt: freezed == previewExpiresAt ? _self.previewExpiresAt : previewExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,selectedChildId: null == selectedChildId ? _self.selectedChildId : selectedChildId // ignore: cast_nullable_to_non_nullable
as String,selectedChildName: null == selectedChildName ? _self.selectedChildName : selectedChildName // ignore: cast_nullable_to_non_nullable
as String,children: null == children ? _self._children : children // ignore: cast_nullable_to_non_nullable
as List<ChildModel>,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,previewStatus: null == previewStatus ? _self.previewStatus : previewStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,submitStatus: null == submitStatus ? _self.submitStatus : submitStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,personalPassStatus: null == personalPassStatus ? _self.personalPassStatus : personalPassStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,unlinkStatus: null == unlinkStatus ? _self.unlinkStatus : unlinkStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get previewStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.previewStatus, (value) {
    return _then(_self.copyWith(previewStatus: value));
  });
}/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get submitStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.submitStatus, (value) {
    return _then(_self.copyWith(submitStatus: value));
  });
}/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get personalPassStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.personalPassStatus, (value) {
    return _then(_self.copyWith(personalPassStatus: value));
  });
}/// Create a copy of CarePassEntryState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get unlinkStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.unlinkStatus, (value) {
    return _then(_self.copyWith(unlinkStatus: value));
  });
}
}

// dart format on
