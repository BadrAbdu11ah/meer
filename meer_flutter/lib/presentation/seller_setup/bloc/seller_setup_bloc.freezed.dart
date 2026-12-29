// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'seller_setup_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SellerSetupEvent {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SellerSetupEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SellerSetupEvent()';
}


}

/// @nodoc
class $SellerSetupEventCopyWith<$Res>  {
$SellerSetupEventCopyWith(SellerSetupEvent _, $Res Function(SellerSetupEvent) __);
}


/// Adds pattern-matching-related methods to [SellerSetupEvent].
extension SellerSetupEventPatterns on SellerSetupEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( _SellerSetupSubmitted value)?  submitted,TResult Function( _SellerSetupLocationRequested value)?  locationRequested,TResult Function( _SellerSetupPhoneLinkStatusChanged value)?  phoneLinkStatusChanged,required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SellerSetupSubmitted() when submitted != null:
return submitted(_that);case _SellerSetupLocationRequested() when locationRequested != null:
return locationRequested(_that);case _SellerSetupPhoneLinkStatusChanged() when phoneLinkStatusChanged != null:
return phoneLinkStatusChanged(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( _SellerSetupSubmitted value)  submitted,required TResult Function( _SellerSetupLocationRequested value)  locationRequested,required TResult Function( _SellerSetupPhoneLinkStatusChanged value)  phoneLinkStatusChanged,}){
final _that = this;
switch (_that) {
case _SellerSetupSubmitted():
return submitted(_that);case _SellerSetupLocationRequested():
return locationRequested(_that);case _SellerSetupPhoneLinkStatusChanged():
return phoneLinkStatusChanged(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( _SellerSetupSubmitted value)?  submitted,TResult? Function( _SellerSetupLocationRequested value)?  locationRequested,TResult? Function( _SellerSetupPhoneLinkStatusChanged value)?  phoneLinkStatusChanged,}){
final _that = this;
switch (_that) {
case _SellerSetupSubmitted() when submitted != null:
return submitted(_that);case _SellerSetupLocationRequested() when locationRequested != null:
return locationRequested(_that);case _SellerSetupPhoneLinkStatusChanged() when phoneLinkStatusChanged != null:
return phoneLinkStatusChanged(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String storeName,  String? storeDescription,  String storeAddress,  MeerCity city,  String? district,  double latitude,  double longitude,  bool offersDelivery,  double deliveryFee,  bool isEditing)?  submitted,TResult Function()?  locationRequested,TResult Function( bool ready,  bool phoneLinked)?  phoneLinkStatusChanged,required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SellerSetupSubmitted() when submitted != null:
return submitted(_that.storeName,_that.storeDescription,_that.storeAddress,_that.city,_that.district,_that.latitude,_that.longitude,_that.offersDelivery,_that.deliveryFee,_that.isEditing);case _SellerSetupLocationRequested() when locationRequested != null:
return locationRequested();case _SellerSetupPhoneLinkStatusChanged() when phoneLinkStatusChanged != null:
return phoneLinkStatusChanged(_that.ready,_that.phoneLinked);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String storeName,  String? storeDescription,  String storeAddress,  MeerCity city,  String? district,  double latitude,  double longitude,  bool offersDelivery,  double deliveryFee,  bool isEditing)  submitted,required TResult Function()  locationRequested,required TResult Function( bool ready,  bool phoneLinked)  phoneLinkStatusChanged,}) {final _that = this;
switch (_that) {
case _SellerSetupSubmitted():
return submitted(_that.storeName,_that.storeDescription,_that.storeAddress,_that.city,_that.district,_that.latitude,_that.longitude,_that.offersDelivery,_that.deliveryFee,_that.isEditing);case _SellerSetupLocationRequested():
return locationRequested();case _SellerSetupPhoneLinkStatusChanged():
return phoneLinkStatusChanged(_that.ready,_that.phoneLinked);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String storeName,  String? storeDescription,  String storeAddress,  MeerCity city,  String? district,  double latitude,  double longitude,  bool offersDelivery,  double deliveryFee,  bool isEditing)?  submitted,TResult? Function()?  locationRequested,TResult? Function( bool ready,  bool phoneLinked)?  phoneLinkStatusChanged,}) {final _that = this;
switch (_that) {
case _SellerSetupSubmitted() when submitted != null:
return submitted(_that.storeName,_that.storeDescription,_that.storeAddress,_that.city,_that.district,_that.latitude,_that.longitude,_that.offersDelivery,_that.deliveryFee,_that.isEditing);case _SellerSetupLocationRequested() when locationRequested != null:
return locationRequested();case _SellerSetupPhoneLinkStatusChanged() when phoneLinkStatusChanged != null:
return phoneLinkStatusChanged(_that.ready,_that.phoneLinked);case _:
  return null;

}
}

}

/// @nodoc


class _SellerSetupSubmitted implements SellerSetupEvent {
  const _SellerSetupSubmitted({required this.storeName, required this.storeDescription, required this.storeAddress, required this.city, required this.district, required this.latitude, required this.longitude, required this.offersDelivery, required this.deliveryFee, required this.isEditing});


 final  String storeName;
 final  String? storeDescription;
 final  String storeAddress;
 final  MeerCity city;
 final  String? district;
 final  double latitude;
 final  double longitude;
 final  bool offersDelivery;
 final  double deliveryFee;
/// true عند تعديل بيانات بائع موجود؛ في هذه الحالة لا تُطبَّق
/// بوابة ربط الهاتف لأن الخادم يقبل الحفظ بصيغة profile.phone.
 final  bool isEditing;

/// Create a copy of SellerSetupEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SellerSetupSubmittedCopyWith<_SellerSetupSubmitted> get copyWith => __$SellerSetupSubmittedCopyWithImpl<_SellerSetupSubmitted>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SellerSetupSubmitted&&(identical(other.storeName, storeName) || other.storeName == storeName)&&(identical(other.storeDescription, storeDescription) || other.storeDescription == storeDescription)&&(identical(other.storeAddress, storeAddress) || other.storeAddress == storeAddress)&&(identical(other.city, city) || other.city == city)&&(identical(other.district, district) || other.district == district)&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.offersDelivery, offersDelivery) || other.offersDelivery == offersDelivery)&&(identical(other.deliveryFee, deliveryFee) || other.deliveryFee == deliveryFee)&&(identical(other.isEditing, isEditing) || other.isEditing == isEditing));
}


@override
int get hashCode => Object.hash(runtimeType,storeName,storeDescription,storeAddress,city,district,latitude,longitude,offersDelivery,deliveryFee,isEditing);

@override
String toString() {
  return 'SellerSetupEvent.submitted(storeName: $storeName, storeDescription: $storeDescription, storeAddress: $storeAddress, city: $city, district: $district, latitude: $latitude, longitude: $longitude, offersDelivery: $offersDelivery, deliveryFee: $deliveryFee, isEditing: $isEditing)';
}


}

/// @nodoc
abstract mixin class _$SellerSetupSubmittedCopyWith<$Res> implements $SellerSetupEventCopyWith<$Res> {
  factory _$SellerSetupSubmittedCopyWith(_SellerSetupSubmitted value, $Res Function(_SellerSetupSubmitted) _then) = __$SellerSetupSubmittedCopyWithImpl;
@useResult
$Res call({
 String storeName, String? storeDescription, String storeAddress, MeerCity city, String? district, double latitude, double longitude, bool offersDelivery, double deliveryFee, bool isEditing
});




}
/// @nodoc
class __$SellerSetupSubmittedCopyWithImpl<$Res>
    implements _$SellerSetupSubmittedCopyWith<$Res> {
  __$SellerSetupSubmittedCopyWithImpl(this._self, this._then);

  final _SellerSetupSubmitted _self;
  final $Res Function(_SellerSetupSubmitted) _then;

/// Create a copy of SellerSetupEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? storeName = null,Object? storeDescription = freezed,Object? storeAddress = null,Object? city = null,Object? district = freezed,Object? latitude = null,Object? longitude = null,Object? offersDelivery = null,Object? deliveryFee = null,Object? isEditing = null,}) {
  return _then(_SellerSetupSubmitted(
storeName: null == storeName ? _self.storeName : storeName // ignore: cast_nullable_to_non_nullable
as String,storeDescription: freezed == storeDescription ? _self.storeDescription : storeDescription // ignore: cast_nullable_to_non_nullable
as String?,storeAddress: null == storeAddress ? _self.storeAddress : storeAddress // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as MeerCity,district: freezed == district ? _self.district : district // ignore: cast_nullable_to_non_nullable
as String?,latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,offersDelivery: null == offersDelivery ? _self.offersDelivery : offersDelivery // ignore: cast_nullable_to_non_nullable
as bool,deliveryFee: null == deliveryFee ? _self.deliveryFee : deliveryFee // ignore: cast_nullable_to_non_nullable
as double,isEditing: null == isEditing ? _self.isEditing : isEditing // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class _SellerSetupLocationRequested implements SellerSetupEvent {
  const _SellerSetupLocationRequested();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SellerSetupLocationRequested);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SellerSetupEvent.locationRequested()';
}


}




/// @nodoc


class _SellerSetupPhoneLinkStatusChanged implements SellerSetupEvent {
  const _SellerSetupPhoneLinkStatusChanged({required this.ready, required this.phoneLinked});


 final  bool ready;
 final  bool phoneLinked;

/// Create a copy of SellerSetupEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SellerSetupPhoneLinkStatusChangedCopyWith<_SellerSetupPhoneLinkStatusChanged> get copyWith => __$SellerSetupPhoneLinkStatusChangedCopyWithImpl<_SellerSetupPhoneLinkStatusChanged>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SellerSetupPhoneLinkStatusChanged&&(identical(other.ready, ready) || other.ready == ready)&&(identical(other.phoneLinked, phoneLinked) || other.phoneLinked == phoneLinked));
}


@override
int get hashCode => Object.hash(runtimeType,ready,phoneLinked);

@override
String toString() {
  return 'SellerSetupEvent.phoneLinkStatusChanged(ready: $ready, phoneLinked: $phoneLinked)';
}


}

/// @nodoc
abstract mixin class _$SellerSetupPhoneLinkStatusChangedCopyWith<$Res> implements $SellerSetupEventCopyWith<$Res> {
  factory _$SellerSetupPhoneLinkStatusChangedCopyWith(_SellerSetupPhoneLinkStatusChanged value, $Res Function(_SellerSetupPhoneLinkStatusChanged) _then) = __$SellerSetupPhoneLinkStatusChangedCopyWithImpl;
@useResult
$Res call({
 bool ready, bool phoneLinked
});




}
/// @nodoc
class __$SellerSetupPhoneLinkStatusChangedCopyWithImpl<$Res>
    implements _$SellerSetupPhoneLinkStatusChangedCopyWith<$Res> {
  __$SellerSetupPhoneLinkStatusChangedCopyWithImpl(this._self, this._then);

  final _SellerSetupPhoneLinkStatusChanged _self;
  final $Res Function(_SellerSetupPhoneLinkStatusChanged) _then;

/// Create a copy of SellerSetupEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? ready = null,Object? phoneLinked = null,}) {
  return _then(_SellerSetupPhoneLinkStatusChanged(
ready: null == ready ? _self.ready : ready // ignore: cast_nullable_to_non_nullable
as bool,phoneLinked: null == phoneLinked ? _self.phoneLinked : phoneLinked // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$SellerSetupState {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SellerSetupState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SellerSetupState()';
}


}

/// @nodoc
class $SellerSetupStateCopyWith<$Res>  {
$SellerSetupStateCopyWith(SellerSetupState _, $Res Function(SellerSetupState) __);
}


/// Adds pattern-matching-related methods to [SellerSetupState].
extension SellerSetupStatePatterns on SellerSetupState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( _SellerSetupInitial value)?  initial,TResult Function( _SellerSetupSubmitting value)?  submitting,TResult Function( _SellerSetupLocating value)?  locating,TResult Function( _SellerSetupLocationFound value)?  locationFound,TResult Function( _SellerSetupSuccess value)?  success,TResult Function( _SellerSetupFailure value)?  failure,required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SellerSetupInitial() when initial != null:
return initial(_that);case _SellerSetupSubmitting() when submitting != null:
return submitting(_that);case _SellerSetupLocating() when locating != null:
return locating(_that);case _SellerSetupLocationFound() when locationFound != null:
return locationFound(_that);case _SellerSetupSuccess() when success != null:
return success(_that);case _SellerSetupFailure() when failure != null:
return failure(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( _SellerSetupInitial value)  initial,required TResult Function( _SellerSetupSubmitting value)  submitting,required TResult Function( _SellerSetupLocating value)  locating,required TResult Function( _SellerSetupLocationFound value)  locationFound,required TResult Function( _SellerSetupSuccess value)  success,required TResult Function( _SellerSetupFailure value)  failure,}){
final _that = this;
switch (_that) {
case _SellerSetupInitial():
return initial(_that);case _SellerSetupSubmitting():
return submitting(_that);case _SellerSetupLocating():
return locating(_that);case _SellerSetupLocationFound():
return locationFound(_that);case _SellerSetupSuccess():
return success(_that);case _SellerSetupFailure():
return failure(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( _SellerSetupInitial value)?  initial,TResult? Function( _SellerSetupSubmitting value)?  submitting,TResult? Function( _SellerSetupLocating value)?  locating,TResult? Function( _SellerSetupLocationFound value)?  locationFound,TResult? Function( _SellerSetupSuccess value)?  success,TResult? Function( _SellerSetupFailure value)?  failure,}){
final _that = this;
switch (_that) {
case _SellerSetupInitial() when initial != null:
return initial(_that);case _SellerSetupSubmitting() when submitting != null:
return submitting(_that);case _SellerSetupLocating() when locating != null:
return locating(_that);case _SellerSetupLocationFound() when locationFound != null:
return locationFound(_that);case _SellerSetupSuccess() when success != null:
return success(_that);case _SellerSetupFailure() when failure != null:
return failure(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  initial,TResult Function()?  submitting,TResult Function()?  locating,TResult Function( double latitude,  double longitude)?  locationFound,TResult Function( MeerUserProfile profile)?  success,TResult Function( String message)?  failure,required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SellerSetupInitial() when initial != null:
return initial();case _SellerSetupSubmitting() when submitting != null:
return submitting();case _SellerSetupLocating() when locating != null:
return locating();case _SellerSetupLocationFound() when locationFound != null:
return locationFound(_that.latitude,_that.longitude);case _SellerSetupSuccess() when success != null:
return success(_that.profile);case _SellerSetupFailure() when failure != null:
return failure(_that.message);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  initial,required TResult Function()  submitting,required TResult Function()  locating,required TResult Function( double latitude,  double longitude)  locationFound,required TResult Function( MeerUserProfile profile)  success,required TResult Function( String message)  failure,}) {final _that = this;
switch (_that) {
case _SellerSetupInitial():
return initial();case _SellerSetupSubmitting():
return submitting();case _SellerSetupLocating():
return locating();case _SellerSetupLocationFound():
return locationFound(_that.latitude,_that.longitude);case _SellerSetupSuccess():
return success(_that.profile);case _SellerSetupFailure():
return failure(_that.message);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  initial,TResult? Function()?  submitting,TResult? Function()?  locating,TResult? Function( double latitude,  double longitude)?  locationFound,TResult? Function( MeerUserProfile profile)?  success,TResult? Function( String message)?  failure,}) {final _that = this;
switch (_that) {
case _SellerSetupInitial() when initial != null:
return initial();case _SellerSetupSubmitting() when submitting != null:
return submitting();case _SellerSetupLocating() when locating != null:
return locating();case _SellerSetupLocationFound() when locationFound != null:
return locationFound(_that.latitude,_that.longitude);case _SellerSetupSuccess() when success != null:
return success(_that.profile);case _SellerSetupFailure() when failure != null:
return failure(_that.message);case _:
  return null;

}
}

}

/// @nodoc


class _SellerSetupInitial implements SellerSetupState {
  const _SellerSetupInitial();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SellerSetupInitial);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SellerSetupState.initial()';
}


}




/// @nodoc


class _SellerSetupSubmitting implements SellerSetupState {
  const _SellerSetupSubmitting();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SellerSetupSubmitting);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SellerSetupState.submitting()';
}


}




/// @nodoc


class _SellerSetupLocating implements SellerSetupState {
  const _SellerSetupLocating();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SellerSetupLocating);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'SellerSetupState.locating()';
}


}




/// @nodoc


class _SellerSetupLocationFound implements SellerSetupState {
  const _SellerSetupLocationFound({required this.latitude, required this.longitude});


 final  double latitude;
 final  double longitude;

/// Create a copy of SellerSetupState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SellerSetupLocationFoundCopyWith<_SellerSetupLocationFound> get copyWith => __$SellerSetupLocationFoundCopyWithImpl<_SellerSetupLocationFound>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SellerSetupLocationFound&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude));
}


@override
int get hashCode => Object.hash(runtimeType,latitude,longitude);

@override
String toString() {
  return 'SellerSetupState.locationFound(latitude: $latitude, longitude: $longitude)';
}


}

/// @nodoc
abstract mixin class _$SellerSetupLocationFoundCopyWith<$Res> implements $SellerSetupStateCopyWith<$Res> {
  factory _$SellerSetupLocationFoundCopyWith(_SellerSetupLocationFound value, $Res Function(_SellerSetupLocationFound) _then) = __$SellerSetupLocationFoundCopyWithImpl;
@useResult
$Res call({
 double latitude, double longitude
});




}
/// @nodoc
class __$SellerSetupLocationFoundCopyWithImpl<$Res>
    implements _$SellerSetupLocationFoundCopyWith<$Res> {
  __$SellerSetupLocationFoundCopyWithImpl(this._self, this._then);

  final _SellerSetupLocationFound _self;
  final $Res Function(_SellerSetupLocationFound) _then;

/// Create a copy of SellerSetupState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? latitude = null,Object? longitude = null,}) {
  return _then(_SellerSetupLocationFound(
latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

/// @nodoc


class _SellerSetupSuccess implements SellerSetupState {
  const _SellerSetupSuccess({required this.profile});


 final  MeerUserProfile profile;

/// Create a copy of SellerSetupState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SellerSetupSuccessCopyWith<_SellerSetupSuccess> get copyWith => __$SellerSetupSuccessCopyWithImpl<_SellerSetupSuccess>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SellerSetupSuccess&&(identical(other.profile, profile) || other.profile == profile));
}


@override
int get hashCode => Object.hash(runtimeType,profile);

@override
String toString() {
  return 'SellerSetupState.success(profile: $profile)';
}


}

/// @nodoc
abstract mixin class _$SellerSetupSuccessCopyWith<$Res> implements $SellerSetupStateCopyWith<$Res> {
  factory _$SellerSetupSuccessCopyWith(_SellerSetupSuccess value, $Res Function(_SellerSetupSuccess) _then) = __$SellerSetupSuccessCopyWithImpl;
@useResult
$Res call({
 MeerUserProfile profile
});




}
/// @nodoc
class __$SellerSetupSuccessCopyWithImpl<$Res>
    implements _$SellerSetupSuccessCopyWith<$Res> {
  __$SellerSetupSuccessCopyWithImpl(this._self, this._then);

  final _SellerSetupSuccess _self;
  final $Res Function(_SellerSetupSuccess) _then;

/// Create a copy of SellerSetupState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? profile = null,}) {
  return _then(_SellerSetupSuccess(
profile: null == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as MeerUserProfile,
  ));
}


}

/// @nodoc


class _SellerSetupFailure implements SellerSetupState {
  const _SellerSetupFailure(this.message);


 final  String message;

/// Create a copy of SellerSetupState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SellerSetupFailureCopyWith<_SellerSetupFailure> get copyWith => __$SellerSetupFailureCopyWithImpl<_SellerSetupFailure>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SellerSetupFailure&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,message);

@override
String toString() {
  return 'SellerSetupState.failure(message: $message)';
}


}

/// @nodoc
abstract mixin class _$SellerSetupFailureCopyWith<$Res> implements $SellerSetupStateCopyWith<$Res> {
  factory _$SellerSetupFailureCopyWith(_SellerSetupFailure value, $Res Function(_SellerSetupFailure) _then) = __$SellerSetupFailureCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class __$SellerSetupFailureCopyWithImpl<$Res>
    implements _$SellerSetupFailureCopyWith<$Res> {
  __$SellerSetupFailureCopyWithImpl(this._self, this._then);

  final _SellerSetupFailure _self;
  final $Res Function(_SellerSetupFailure) _then;

/// Create a copy of SellerSetupState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(_SellerSetupFailure(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
