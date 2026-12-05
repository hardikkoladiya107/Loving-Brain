// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'my_experts_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MyExpertsState {

 String get selectedCategory; List<GuideProfileModel> get specialists; List<ExpertBookingModel> get bookings; ApiResultStatus<dynamic> get loadStatus; ApiResultStatus<dynamic> get bookingStatus;
/// Create a copy of MyExpertsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MyExpertsStateCopyWith<MyExpertsState> get copyWith => _$MyExpertsStateCopyWithImpl<MyExpertsState>(this as MyExpertsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MyExpertsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MyExpertsState&&(identical(other.selectedCategory, _this.selectedCategory) || other.selectedCategory == _this.selectedCategory)&&const DeepCollectionEquality().equals(other.specialists, _this.specialists)&&const DeepCollectionEquality().equals(other.bookings, _this.bookings)&&(identical(other.loadStatus, _this.loadStatus) || other.loadStatus == _this.loadStatus)&&(identical(other.bookingStatus, _this.bookingStatus) || other.bookingStatus == _this.bookingStatus));
}


@override
int get hashCode {
  final _this = this as MyExpertsState;
  return Object.hash(runtimeType,_this.selectedCategory,const DeepCollectionEquality().hash(_this.specialists),const DeepCollectionEquality().hash(_this.bookings),_this.loadStatus,_this.bookingStatus);
}

@override
String toString() {
  final _this = this as MyExpertsState;
  return 'MyExpertsState(selectedCategory: ${_this.selectedCategory}, specialists: ${_this.specialists}, bookings: ${_this.bookings}, loadStatus: ${_this.loadStatus}, bookingStatus: ${_this.bookingStatus})';
}


}

/// @nodoc
abstract mixin class $MyExpertsStateCopyWith<$Res>  {
  factory $MyExpertsStateCopyWith(MyExpertsState value, $Res Function(MyExpertsState) _then) = _$MyExpertsStateCopyWithImpl;
@useResult
$Res call({
 String selectedCategory, List<GuideProfileModel> specialists, List<ExpertBookingModel> bookings, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> bookingStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;$ApiResultStatusCopyWith<dynamic, $Res> get bookingStatus;

}
/// @nodoc
class _$MyExpertsStateCopyWithImpl<$Res>
    implements $MyExpertsStateCopyWith<$Res> {
  _$MyExpertsStateCopyWithImpl(this._self, this._then);

  final MyExpertsState _self;
  final $Res Function(MyExpertsState) _then;

/// Create a copy of MyExpertsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? selectedCategory = null,Object? specialists = null,Object? bookings = null,Object? loadStatus = null,Object? bookingStatus = null,}) {
  return _then(MyExpertsState(
selectedCategory: null == selectedCategory ? _self.selectedCategory : selectedCategory // ignore: cast_nullable_to_non_nullable
as String,specialists: null == specialists ? _self.specialists : specialists // ignore: cast_nullable_to_non_nullable
as List<GuideProfileModel>,bookings: null == bookings ? _self.bookings : bookings // ignore: cast_nullable_to_non_nullable
as List<ExpertBookingModel>,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,bookingStatus: null == bookingStatus ? _self.bookingStatus : bookingStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of MyExpertsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of MyExpertsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get bookingStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.bookingStatus, (value) {
    return _then(_self.copyWith(bookingStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [MyExpertsState].
extension MyExpertsStatePatterns on MyExpertsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MyExpertsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MyExpertsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MyExpertsState value)  $default,){
final _that = this;
switch (_that) {
case _MyExpertsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MyExpertsState value)?  $default,){
final _that = this;
switch (_that) {
case _MyExpertsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String selectedCategory,  List<GuideProfileModel> specialists,  List<ExpertBookingModel> bookings,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> bookingStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MyExpertsState() when $default != null:
return $default(_that.selectedCategory,_that.specialists,_that.bookings,_that.loadStatus,_that.bookingStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String selectedCategory,  List<GuideProfileModel> specialists,  List<ExpertBookingModel> bookings,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> bookingStatus)  $default,) {final _that = this;
switch (_that) {
case _MyExpertsState():
return $default(_that.selectedCategory,_that.specialists,_that.bookings,_that.loadStatus,_that.bookingStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String selectedCategory,  List<GuideProfileModel> specialists,  List<ExpertBookingModel> bookings,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> bookingStatus)?  $default,) {final _that = this;
switch (_that) {
case _MyExpertsState() when $default != null:
return $default(_that.selectedCategory,_that.specialists,_that.bookings,_that.loadStatus,_that.bookingStatus);case _:
  return null;

}
}

}

/// @nodoc


class _MyExpertsState implements MyExpertsState {
  const _MyExpertsState({this.selectedCategory = 'All',  List<GuideProfileModel> specialists = const <GuideProfileModel>[],  List<ExpertBookingModel> bookings = const <ExpertBookingModel>[], this.loadStatus = const ApiResultStatus.initial(), this.bookingStatus = const ApiResultStatus.initial()}): _specialists = specialists,_bookings = bookings;
  

@override@JsonKey() final  String selectedCategory;
 final  List<GuideProfileModel> _specialists;
@override@JsonKey() List<GuideProfileModel> get specialists {
  if (_specialists is EqualUnmodifiableListView) return _specialists;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_specialists);
}

 final  List<ExpertBookingModel> _bookings;
@override@JsonKey() List<ExpertBookingModel> get bookings {
  if (_bookings is EqualUnmodifiableListView) return _bookings;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_bookings);
}

@override@JsonKey() final  ApiResultStatus<dynamic> loadStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> bookingStatus;

/// Create a copy of MyExpertsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MyExpertsStateCopyWith<_MyExpertsState> get copyWith => __$MyExpertsStateCopyWithImpl<_MyExpertsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MyExpertsState&&(identical(other.selectedCategory, selectedCategory) || other.selectedCategory == selectedCategory)&&const DeepCollectionEquality().equals(other.specialists, _specialists)&&const DeepCollectionEquality().equals(other.bookings, _bookings)&&(identical(other.loadStatus, loadStatus) || other.loadStatus == loadStatus)&&(identical(other.bookingStatus, bookingStatus) || other.bookingStatus == bookingStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,selectedCategory,const DeepCollectionEquality().hash(_specialists),const DeepCollectionEquality().hash(_bookings),loadStatus,bookingStatus);
}

@override
String toString() {
    return 'MyExpertsState(selectedCategory: $selectedCategory, specialists: $specialists, bookings: $bookings, loadStatus: $loadStatus, bookingStatus: $bookingStatus)';
}


}

/// @nodoc
abstract mixin class _$MyExpertsStateCopyWith<$Res> implements $MyExpertsStateCopyWith<$Res> {
  factory _$MyExpertsStateCopyWith(_MyExpertsState value, $Res Function(_MyExpertsState) _then) = __$MyExpertsStateCopyWithImpl;
@override @useResult
$Res call({
 String selectedCategory, List<GuideProfileModel> specialists, List<ExpertBookingModel> bookings, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> bookingStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get bookingStatus;

}
/// @nodoc
class __$MyExpertsStateCopyWithImpl<$Res>
    implements _$MyExpertsStateCopyWith<$Res> {
  __$MyExpertsStateCopyWithImpl(this._self, this._then);

  final _MyExpertsState _self;
  final $Res Function(_MyExpertsState) _then;

/// Create a copy of MyExpertsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? selectedCategory = null,Object? specialists = null,Object? bookings = null,Object? loadStatus = null,Object? bookingStatus = null,}) {
  return _then(_MyExpertsState(
selectedCategory: null == selectedCategory ? _self.selectedCategory : selectedCategory // ignore: cast_nullable_to_non_nullable
as String,specialists: null == specialists ? _self._specialists : specialists // ignore: cast_nullable_to_non_nullable
as List<GuideProfileModel>,bookings: null == bookings ? _self._bookings : bookings // ignore: cast_nullable_to_non_nullable
as List<ExpertBookingModel>,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,bookingStatus: null == bookingStatus ? _self.bookingStatus : bookingStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of MyExpertsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of MyExpertsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get bookingStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.bookingStatus, (value) {
    return _then(_self.copyWith(bookingStatus: value));
  });
}
}

// dart format on
