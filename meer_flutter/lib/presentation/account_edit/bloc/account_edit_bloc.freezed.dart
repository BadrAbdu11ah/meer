// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account_edit_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AccountEditEvent {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountEditEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditEvent()';
}


}

/// @nodoc
class $AccountEditEventCopyWith<$Res>  {
$AccountEditEventCopyWith(AccountEditEvent _, $Res Function(AccountEditEvent) __);
}


/// Adds pattern-matching-related methods to [AccountEditEvent].
extension AccountEditEventPatterns on AccountEditEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( _AccountEditStarted value)?  started,TResult Function( _AccountEditSaveRequested value)?  saveRequested,TResult Function( _AccountEditCurrentLocationRequested value)?  currentLocationRequested,TResult Function( _AccountEditGoogleLinkRequested value)?  googleLinkRequested,TResult Function( _AccountEditGoogleMergeConfirmationAccepted value)?  googleMergeConfirmationAccepted,TResult Function( _AccountEditGoogleMergeConfirmationCancelled value)?  googleMergeConfirmationCancelled,required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccountEditStarted() when started != null:
return started(_that);case _AccountEditSaveRequested() when saveRequested != null:
return saveRequested(_that);case _AccountEditCurrentLocationRequested() when currentLocationRequested != null:
return currentLocationRequested(_that);case _AccountEditGoogleLinkRequested() when googleLinkRequested != null:
return googleLinkRequested(_that);case _AccountEditGoogleMergeConfirmationAccepted() when googleMergeConfirmationAccepted != null:
return googleMergeConfirmationAccepted(_that);case _AccountEditGoogleMergeConfirmationCancelled() when googleMergeConfirmationCancelled != null:
return googleMergeConfirmationCancelled(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( _AccountEditStarted value)  started,required TResult Function( _AccountEditSaveRequested value)  saveRequested,required TResult Function( _AccountEditCurrentLocationRequested value)  currentLocationRequested,required TResult Function( _AccountEditGoogleLinkRequested value)  googleLinkRequested,required TResult Function( _AccountEditGoogleMergeConfirmationAccepted value)  googleMergeConfirmationAccepted,required TResult Function( _AccountEditGoogleMergeConfirmationCancelled value)  googleMergeConfirmationCancelled,}){
final _that = this;
switch (_that) {
case _AccountEditStarted():
return started(_that);case _AccountEditSaveRequested():
return saveRequested(_that);case _AccountEditCurrentLocationRequested():
return currentLocationRequested(_that);case _AccountEditGoogleLinkRequested():
return googleLinkRequested(_that);case _AccountEditGoogleMergeConfirmationAccepted():
return googleMergeConfirmationAccepted(_that);case _AccountEditGoogleMergeConfirmationCancelled():
return googleMergeConfirmationCancelled(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( _AccountEditStarted value)?  started,TResult? Function( _AccountEditSaveRequested value)?  saveRequested,TResult? Function( _AccountEditCurrentLocationRequested value)?  currentLocationRequested,TResult? Function( _AccountEditGoogleLinkRequested value)?  googleLinkRequested,TResult? Function( _AccountEditGoogleMergeConfirmationAccepted value)?  googleMergeConfirmationAccepted,TResult? Function( _AccountEditGoogleMergeConfirmationCancelled value)?  googleMergeConfirmationCancelled,}){
final _that = this;
switch (_that) {
case _AccountEditStarted() when started != null:
return started(_that);case _AccountEditSaveRequested() when saveRequested != null:
return saveRequested(_that);case _AccountEditCurrentLocationRequested() when currentLocationRequested != null:
return currentLocationRequested(_that);case _AccountEditGoogleLinkRequested() when googleLinkRequested != null:
return googleLinkRequested(_that);case _AccountEditGoogleMergeConfirmationAccepted() when googleMergeConfirmationAccepted != null:
return googleMergeConfirmationAccepted(_that);case _AccountEditGoogleMergeConfirmationCancelled() when googleMergeConfirmationCancelled != null:
return googleMergeConfirmationCancelled(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  started,TResult Function( String fullName,  String? address,  double? latitude,  double? longitude)?  saveRequested,TResult Function()?  currentLocationRequested,TResult Function()?  googleLinkRequested,TResult Function()?  googleMergeConfirmationAccepted,TResult Function()?  googleMergeConfirmationCancelled,required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccountEditStarted() when started != null:
return started();case _AccountEditSaveRequested() when saveRequested != null:
return saveRequested(_that.fullName,_that.address,_that.latitude,_that.longitude);case _AccountEditCurrentLocationRequested() when currentLocationRequested != null:
return currentLocationRequested();case _AccountEditGoogleLinkRequested() when googleLinkRequested != null:
return googleLinkRequested();case _AccountEditGoogleMergeConfirmationAccepted() when googleMergeConfirmationAccepted != null:
return googleMergeConfirmationAccepted();case _AccountEditGoogleMergeConfirmationCancelled() when googleMergeConfirmationCancelled != null:
return googleMergeConfirmationCancelled();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  started,required TResult Function( String fullName,  String? address,  double? latitude,  double? longitude)  saveRequested,required TResult Function()  currentLocationRequested,required TResult Function()  googleLinkRequested,required TResult Function()  googleMergeConfirmationAccepted,required TResult Function()  googleMergeConfirmationCancelled,}) {final _that = this;
switch (_that) {
case _AccountEditStarted():
return started();case _AccountEditSaveRequested():
return saveRequested(_that.fullName,_that.address,_that.latitude,_that.longitude);case _AccountEditCurrentLocationRequested():
return currentLocationRequested();case _AccountEditGoogleLinkRequested():
return googleLinkRequested();case _AccountEditGoogleMergeConfirmationAccepted():
return googleMergeConfirmationAccepted();case _AccountEditGoogleMergeConfirmationCancelled():
return googleMergeConfirmationCancelled();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  started,TResult? Function( String fullName,  String? address,  double? latitude,  double? longitude)?  saveRequested,TResult? Function()?  currentLocationRequested,TResult? Function()?  googleLinkRequested,TResult? Function()?  googleMergeConfirmationAccepted,TResult? Function()?  googleMergeConfirmationCancelled,}) {final _that = this;
switch (_that) {
case _AccountEditStarted() when started != null:
return started();case _AccountEditSaveRequested() when saveRequested != null:
return saveRequested(_that.fullName,_that.address,_that.latitude,_that.longitude);case _AccountEditCurrentLocationRequested() when currentLocationRequested != null:
return currentLocationRequested();case _AccountEditGoogleLinkRequested() when googleLinkRequested != null:
return googleLinkRequested();case _AccountEditGoogleMergeConfirmationAccepted() when googleMergeConfirmationAccepted != null:
return googleMergeConfirmationAccepted();case _AccountEditGoogleMergeConfirmationCancelled() when googleMergeConfirmationCancelled != null:
return googleMergeConfirmationCancelled();case _:
  return null;

}
}

}

/// @nodoc


class _AccountEditStarted implements AccountEditEvent {
  const _AccountEditStarted();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditStarted);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditEvent.started()';
}


}




/// @nodoc


class _AccountEditSaveRequested implements AccountEditEvent {
  const _AccountEditSaveRequested({required this.fullName, required this.address, required this.latitude, required this.longitude});


 final  String fullName;
 final  String? address;
 final  double? latitude;
 final  double? longitude;

/// Create a copy of AccountEditEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountEditSaveRequestedCopyWith<_AccountEditSaveRequested> get copyWith => __$AccountEditSaveRequestedCopyWithImpl<_AccountEditSaveRequested>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditSaveRequested&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.address, address) || other.address == address)&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude));
}


@override
int get hashCode => Object.hash(runtimeType,fullName,address,latitude,longitude);

@override
String toString() {
  return 'AccountEditEvent.saveRequested(fullName: $fullName, address: $address, latitude: $latitude, longitude: $longitude)';
}


}

/// @nodoc
abstract mixin class _$AccountEditSaveRequestedCopyWith<$Res> implements $AccountEditEventCopyWith<$Res> {
  factory _$AccountEditSaveRequestedCopyWith(_AccountEditSaveRequested value, $Res Function(_AccountEditSaveRequested) _then) = __$AccountEditSaveRequestedCopyWithImpl;
@useResult
$Res call({
 String fullName, String? address, double? latitude, double? longitude
});




}
/// @nodoc
class __$AccountEditSaveRequestedCopyWithImpl<$Res>
    implements _$AccountEditSaveRequestedCopyWith<$Res> {
  __$AccountEditSaveRequestedCopyWithImpl(this._self, this._then);

  final _AccountEditSaveRequested _self;
  final $Res Function(_AccountEditSaveRequested) _then;

/// Create a copy of AccountEditEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? fullName = null,Object? address = freezed,Object? latitude = freezed,Object? longitude = freezed,}) {
  return _then(_AccountEditSaveRequested(
fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}

/// @nodoc


class _AccountEditCurrentLocationRequested implements AccountEditEvent {
  const _AccountEditCurrentLocationRequested();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditCurrentLocationRequested);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditEvent.currentLocationRequested()';
}


}




/// @nodoc


class _AccountEditGoogleLinkRequested implements AccountEditEvent {
  const _AccountEditGoogleLinkRequested();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditGoogleLinkRequested);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditEvent.googleLinkRequested()';
}


}




/// @nodoc


class _AccountEditGoogleMergeConfirmationAccepted implements AccountEditEvent {
  const _AccountEditGoogleMergeConfirmationAccepted();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditGoogleMergeConfirmationAccepted);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditEvent.googleMergeConfirmationAccepted()';
}


}




/// @nodoc


class _AccountEditGoogleMergeConfirmationCancelled implements AccountEditEvent {
  const _AccountEditGoogleMergeConfirmationCancelled();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditGoogleMergeConfirmationCancelled);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditEvent.googleMergeConfirmationCancelled()';
}


}




/// @nodoc
mixin _$AccountEditState {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountEditState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditState()';
}


}

/// @nodoc
class $AccountEditStateCopyWith<$Res>  {
$AccountEditStateCopyWith(AccountEditState _, $Res Function(AccountEditState) __);
}


/// Adds pattern-matching-related methods to [AccountEditState].
extension AccountEditStatePatterns on AccountEditState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( _AccountEditLoading value)?  loading,TResult Function( _AccountEditLoadError value)?  loadError,TResult Function( _AccountEditReady value)?  ready,TResult Function( _AccountEditSaving value)?  saving,TResult Function( _AccountEditSaved value)?  saved,TResult Function( _AccountEditSaveError value)?  saveError,TResult Function( _AccountEditLocating value)?  locating,TResult Function( _AccountEditLocationFound value)?  locationFound,TResult Function( _AccountEditLocationError value)?  locationError,TResult Function( _AccountEditLinkingGoogle value)?  linkingGoogle,TResult Function( _AccountEditGoogleLinked value)?  googleLinked,TResult Function( _AccountEditGoogleLinkCancelled value)?  googleLinkCancelled,TResult Function( _AccountEditGoogleMergeConfirmationRequired value)?  googleMergeConfirmationRequired,TResult Function( _AccountEditGoogleMergeCompleted value)?  googleMergeCompleted,TResult Function( _AccountEditGoogleLinkError value)?  googleLinkError,required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccountEditLoading() when loading != null:
return loading(_that);case _AccountEditLoadError() when loadError != null:
return loadError(_that);case _AccountEditReady() when ready != null:
return ready(_that);case _AccountEditSaving() when saving != null:
return saving(_that);case _AccountEditSaved() when saved != null:
return saved(_that);case _AccountEditSaveError() when saveError != null:
return saveError(_that);case _AccountEditLocating() when locating != null:
return locating(_that);case _AccountEditLocationFound() when locationFound != null:
return locationFound(_that);case _AccountEditLocationError() when locationError != null:
return locationError(_that);case _AccountEditLinkingGoogle() when linkingGoogle != null:
return linkingGoogle(_that);case _AccountEditGoogleLinked() when googleLinked != null:
return googleLinked(_that);case _AccountEditGoogleLinkCancelled() when googleLinkCancelled != null:
return googleLinkCancelled(_that);case _AccountEditGoogleMergeConfirmationRequired() when googleMergeConfirmationRequired != null:
return googleMergeConfirmationRequired(_that);case _AccountEditGoogleMergeCompleted() when googleMergeCompleted != null:
return googleMergeCompleted(_that);case _AccountEditGoogleLinkError() when googleLinkError != null:
return googleLinkError(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( _AccountEditLoading value)  loading,required TResult Function( _AccountEditLoadError value)  loadError,required TResult Function( _AccountEditReady value)  ready,required TResult Function( _AccountEditSaving value)  saving,required TResult Function( _AccountEditSaved value)  saved,required TResult Function( _AccountEditSaveError value)  saveError,required TResult Function( _AccountEditLocating value)  locating,required TResult Function( _AccountEditLocationFound value)  locationFound,required TResult Function( _AccountEditLocationError value)  locationError,required TResult Function( _AccountEditLinkingGoogle value)  linkingGoogle,required TResult Function( _AccountEditGoogleLinked value)  googleLinked,required TResult Function( _AccountEditGoogleLinkCancelled value)  googleLinkCancelled,required TResult Function( _AccountEditGoogleMergeConfirmationRequired value)  googleMergeConfirmationRequired,required TResult Function( _AccountEditGoogleMergeCompleted value)  googleMergeCompleted,required TResult Function( _AccountEditGoogleLinkError value)  googleLinkError,}){
final _that = this;
switch (_that) {
case _AccountEditLoading():
return loading(_that);case _AccountEditLoadError():
return loadError(_that);case _AccountEditReady():
return ready(_that);case _AccountEditSaving():
return saving(_that);case _AccountEditSaved():
return saved(_that);case _AccountEditSaveError():
return saveError(_that);case _AccountEditLocating():
return locating(_that);case _AccountEditLocationFound():
return locationFound(_that);case _AccountEditLocationError():
return locationError(_that);case _AccountEditLinkingGoogle():
return linkingGoogle(_that);case _AccountEditGoogleLinked():
return googleLinked(_that);case _AccountEditGoogleLinkCancelled():
return googleLinkCancelled(_that);case _AccountEditGoogleMergeConfirmationRequired():
return googleMergeConfirmationRequired(_that);case _AccountEditGoogleMergeCompleted():
return googleMergeCompleted(_that);case _AccountEditGoogleLinkError():
return googleLinkError(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( _AccountEditLoading value)?  loading,TResult? Function( _AccountEditLoadError value)?  loadError,TResult? Function( _AccountEditReady value)?  ready,TResult? Function( _AccountEditSaving value)?  saving,TResult? Function( _AccountEditSaved value)?  saved,TResult? Function( _AccountEditSaveError value)?  saveError,TResult? Function( _AccountEditLocating value)?  locating,TResult? Function( _AccountEditLocationFound value)?  locationFound,TResult? Function( _AccountEditLocationError value)?  locationError,TResult? Function( _AccountEditLinkingGoogle value)?  linkingGoogle,TResult? Function( _AccountEditGoogleLinked value)?  googleLinked,TResult? Function( _AccountEditGoogleLinkCancelled value)?  googleLinkCancelled,TResult? Function( _AccountEditGoogleMergeConfirmationRequired value)?  googleMergeConfirmationRequired,TResult? Function( _AccountEditGoogleMergeCompleted value)?  googleMergeCompleted,TResult? Function( _AccountEditGoogleLinkError value)?  googleLinkError,}){
final _that = this;
switch (_that) {
case _AccountEditLoading() when loading != null:
return loading(_that);case _AccountEditLoadError() when loadError != null:
return loadError(_that);case _AccountEditReady() when ready != null:
return ready(_that);case _AccountEditSaving() when saving != null:
return saving(_that);case _AccountEditSaved() when saved != null:
return saved(_that);case _AccountEditSaveError() when saveError != null:
return saveError(_that);case _AccountEditLocating() when locating != null:
return locating(_that);case _AccountEditLocationFound() when locationFound != null:
return locationFound(_that);case _AccountEditLocationError() when locationError != null:
return locationError(_that);case _AccountEditLinkingGoogle() when linkingGoogle != null:
return linkingGoogle(_that);case _AccountEditGoogleLinked() when googleLinked != null:
return googleLinked(_that);case _AccountEditGoogleLinkCancelled() when googleLinkCancelled != null:
return googleLinkCancelled(_that);case _AccountEditGoogleMergeConfirmationRequired() when googleMergeConfirmationRequired != null:
return googleMergeConfirmationRequired(_that);case _AccountEditGoogleMergeCompleted() when googleMergeCompleted != null:
return googleMergeCompleted(_that);case _AccountEditGoogleLinkError() when googleLinkError != null:
return googleLinkError(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  loading,TResult Function( String message)?  loadError,TResult Function( MeerUserProfile profile,  LinkedAuthMethods authMethods)?  ready,TResult Function()?  saving,TResult Function( MeerUserProfile profile)?  saved,TResult Function( String message)?  saveError,TResult Function()?  locating,TResult Function( double latitude,  double longitude)?  locationFound,TResult Function( String message)?  locationError,TResult Function()?  linkingGoogle,TResult Function( LinkedAuthMethods methods)?  googleLinked,TResult Function()?  googleLinkCancelled,TResult Function( GoogleMergeConfirmationDetails details)?  googleMergeConfirmationRequired,TResult Function()?  googleMergeCompleted,TResult Function( String message)?  googleLinkError,required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccountEditLoading() when loading != null:
return loading();case _AccountEditLoadError() when loadError != null:
return loadError(_that.message);case _AccountEditReady() when ready != null:
return ready(_that.profile,_that.authMethods);case _AccountEditSaving() when saving != null:
return saving();case _AccountEditSaved() when saved != null:
return saved(_that.profile);case _AccountEditSaveError() when saveError != null:
return saveError(_that.message);case _AccountEditLocating() when locating != null:
return locating();case _AccountEditLocationFound() when locationFound != null:
return locationFound(_that.latitude,_that.longitude);case _AccountEditLocationError() when locationError != null:
return locationError(_that.message);case _AccountEditLinkingGoogle() when linkingGoogle != null:
return linkingGoogle();case _AccountEditGoogleLinked() when googleLinked != null:
return googleLinked(_that.methods);case _AccountEditGoogleLinkCancelled() when googleLinkCancelled != null:
return googleLinkCancelled();case _AccountEditGoogleMergeConfirmationRequired() when googleMergeConfirmationRequired != null:
return googleMergeConfirmationRequired(_that.details);case _AccountEditGoogleMergeCompleted() when googleMergeCompleted != null:
return googleMergeCompleted();case _AccountEditGoogleLinkError() when googleLinkError != null:
return googleLinkError(_that.message);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  loading,required TResult Function( String message)  loadError,required TResult Function( MeerUserProfile profile,  LinkedAuthMethods authMethods)  ready,required TResult Function()  saving,required TResult Function( MeerUserProfile profile)  saved,required TResult Function( String message)  saveError,required TResult Function()  locating,required TResult Function( double latitude,  double longitude)  locationFound,required TResult Function( String message)  locationError,required TResult Function()  linkingGoogle,required TResult Function( LinkedAuthMethods methods)  googleLinked,required TResult Function()  googleLinkCancelled,required TResult Function( GoogleMergeConfirmationDetails details)  googleMergeConfirmationRequired,required TResult Function()  googleMergeCompleted,required TResult Function( String message)  googleLinkError,}) {final _that = this;
switch (_that) {
case _AccountEditLoading():
return loading();case _AccountEditLoadError():
return loadError(_that.message);case _AccountEditReady():
return ready(_that.profile,_that.authMethods);case _AccountEditSaving():
return saving();case _AccountEditSaved():
return saved(_that.profile);case _AccountEditSaveError():
return saveError(_that.message);case _AccountEditLocating():
return locating();case _AccountEditLocationFound():
return locationFound(_that.latitude,_that.longitude);case _AccountEditLocationError():
return locationError(_that.message);case _AccountEditLinkingGoogle():
return linkingGoogle();case _AccountEditGoogleLinked():
return googleLinked(_that.methods);case _AccountEditGoogleLinkCancelled():
return googleLinkCancelled();case _AccountEditGoogleMergeConfirmationRequired():
return googleMergeConfirmationRequired(_that.details);case _AccountEditGoogleMergeCompleted():
return googleMergeCompleted();case _AccountEditGoogleLinkError():
return googleLinkError(_that.message);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  loading,TResult? Function( String message)?  loadError,TResult? Function( MeerUserProfile profile,  LinkedAuthMethods authMethods)?  ready,TResult? Function()?  saving,TResult? Function( MeerUserProfile profile)?  saved,TResult? Function( String message)?  saveError,TResult? Function()?  locating,TResult? Function( double latitude,  double longitude)?  locationFound,TResult? Function( String message)?  locationError,TResult? Function()?  linkingGoogle,TResult? Function( LinkedAuthMethods methods)?  googleLinked,TResult? Function()?  googleLinkCancelled,TResult? Function( GoogleMergeConfirmationDetails details)?  googleMergeConfirmationRequired,TResult? Function()?  googleMergeCompleted,TResult? Function( String message)?  googleLinkError,}) {final _that = this;
switch (_that) {
case _AccountEditLoading() when loading != null:
return loading();case _AccountEditLoadError() when loadError != null:
return loadError(_that.message);case _AccountEditReady() when ready != null:
return ready(_that.profile,_that.authMethods);case _AccountEditSaving() when saving != null:
return saving();case _AccountEditSaved() when saved != null:
return saved(_that.profile);case _AccountEditSaveError() when saveError != null:
return saveError(_that.message);case _AccountEditLocating() when locating != null:
return locating();case _AccountEditLocationFound() when locationFound != null:
return locationFound(_that.latitude,_that.longitude);case _AccountEditLocationError() when locationError != null:
return locationError(_that.message);case _AccountEditLinkingGoogle() when linkingGoogle != null:
return linkingGoogle();case _AccountEditGoogleLinked() when googleLinked != null:
return googleLinked(_that.methods);case _AccountEditGoogleLinkCancelled() when googleLinkCancelled != null:
return googleLinkCancelled();case _AccountEditGoogleMergeConfirmationRequired() when googleMergeConfirmationRequired != null:
return googleMergeConfirmationRequired(_that.details);case _AccountEditGoogleMergeCompleted() when googleMergeCompleted != null:
return googleMergeCompleted();case _AccountEditGoogleLinkError() when googleLinkError != null:
return googleLinkError(_that.message);case _:
  return null;

}
}

}

/// @nodoc


class _AccountEditLoading implements AccountEditState {
  const _AccountEditLoading();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditState.loading()';
}


}




/// @nodoc


class _AccountEditLoadError implements AccountEditState {
  const _AccountEditLoadError(this.message);


 final  String message;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountEditLoadErrorCopyWith<_AccountEditLoadError> get copyWith => __$AccountEditLoadErrorCopyWithImpl<_AccountEditLoadError>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditLoadError&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,message);

@override
String toString() {
  return 'AccountEditState.loadError(message: $message)';
}


}

/// @nodoc
abstract mixin class _$AccountEditLoadErrorCopyWith<$Res> implements $AccountEditStateCopyWith<$Res> {
  factory _$AccountEditLoadErrorCopyWith(_AccountEditLoadError value, $Res Function(_AccountEditLoadError) _then) = __$AccountEditLoadErrorCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class __$AccountEditLoadErrorCopyWithImpl<$Res>
    implements _$AccountEditLoadErrorCopyWith<$Res> {
  __$AccountEditLoadErrorCopyWithImpl(this._self, this._then);

  final _AccountEditLoadError _self;
  final $Res Function(_AccountEditLoadError) _then;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(_AccountEditLoadError(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class _AccountEditReady implements AccountEditState {
  const _AccountEditReady({required this.profile, required this.authMethods});


 final  MeerUserProfile profile;
 final  LinkedAuthMethods authMethods;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountEditReadyCopyWith<_AccountEditReady> get copyWith => __$AccountEditReadyCopyWithImpl<_AccountEditReady>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditReady&&(identical(other.profile, profile) || other.profile == profile)&&(identical(other.authMethods, authMethods) || other.authMethods == authMethods));
}


@override
int get hashCode => Object.hash(runtimeType,profile,authMethods);

@override
String toString() {
  return 'AccountEditState.ready(profile: $profile, authMethods: $authMethods)';
}


}

/// @nodoc
abstract mixin class _$AccountEditReadyCopyWith<$Res> implements $AccountEditStateCopyWith<$Res> {
  factory _$AccountEditReadyCopyWith(_AccountEditReady value, $Res Function(_AccountEditReady) _then) = __$AccountEditReadyCopyWithImpl;
@useResult
$Res call({
 MeerUserProfile profile, LinkedAuthMethods authMethods
});




}
/// @nodoc
class __$AccountEditReadyCopyWithImpl<$Res>
    implements _$AccountEditReadyCopyWith<$Res> {
  __$AccountEditReadyCopyWithImpl(this._self, this._then);

  final _AccountEditReady _self;
  final $Res Function(_AccountEditReady) _then;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? profile = null,Object? authMethods = null,}) {
  return _then(_AccountEditReady(
profile: null == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as MeerUserProfile,authMethods: null == authMethods ? _self.authMethods : authMethods // ignore: cast_nullable_to_non_nullable
as LinkedAuthMethods,
  ));
}


}

/// @nodoc


class _AccountEditSaving implements AccountEditState {
  const _AccountEditSaving();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditSaving);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditState.saving()';
}


}




/// @nodoc


class _AccountEditSaved implements AccountEditState {
  const _AccountEditSaved(this.profile);


 final  MeerUserProfile profile;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountEditSavedCopyWith<_AccountEditSaved> get copyWith => __$AccountEditSavedCopyWithImpl<_AccountEditSaved>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditSaved&&(identical(other.profile, profile) || other.profile == profile));
}


@override
int get hashCode => Object.hash(runtimeType,profile);

@override
String toString() {
  return 'AccountEditState.saved(profile: $profile)';
}


}

/// @nodoc
abstract mixin class _$AccountEditSavedCopyWith<$Res> implements $AccountEditStateCopyWith<$Res> {
  factory _$AccountEditSavedCopyWith(_AccountEditSaved value, $Res Function(_AccountEditSaved) _then) = __$AccountEditSavedCopyWithImpl;
@useResult
$Res call({
 MeerUserProfile profile
});




}
/// @nodoc
class __$AccountEditSavedCopyWithImpl<$Res>
    implements _$AccountEditSavedCopyWith<$Res> {
  __$AccountEditSavedCopyWithImpl(this._self, this._then);

  final _AccountEditSaved _self;
  final $Res Function(_AccountEditSaved) _then;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? profile = null,}) {
  return _then(_AccountEditSaved(
null == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as MeerUserProfile,
  ));
}


}

/// @nodoc


class _AccountEditSaveError implements AccountEditState {
  const _AccountEditSaveError(this.message);


 final  String message;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountEditSaveErrorCopyWith<_AccountEditSaveError> get copyWith => __$AccountEditSaveErrorCopyWithImpl<_AccountEditSaveError>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditSaveError&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,message);

@override
String toString() {
  return 'AccountEditState.saveError(message: $message)';
}


}

/// @nodoc
abstract mixin class _$AccountEditSaveErrorCopyWith<$Res> implements $AccountEditStateCopyWith<$Res> {
  factory _$AccountEditSaveErrorCopyWith(_AccountEditSaveError value, $Res Function(_AccountEditSaveError) _then) = __$AccountEditSaveErrorCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class __$AccountEditSaveErrorCopyWithImpl<$Res>
    implements _$AccountEditSaveErrorCopyWith<$Res> {
  __$AccountEditSaveErrorCopyWithImpl(this._self, this._then);

  final _AccountEditSaveError _self;
  final $Res Function(_AccountEditSaveError) _then;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(_AccountEditSaveError(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class _AccountEditLocating implements AccountEditState {
  const _AccountEditLocating();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditLocating);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditState.locating()';
}


}




/// @nodoc


class _AccountEditLocationFound implements AccountEditState {
  const _AccountEditLocationFound({required this.latitude, required this.longitude});


 final  double latitude;
 final  double longitude;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountEditLocationFoundCopyWith<_AccountEditLocationFound> get copyWith => __$AccountEditLocationFoundCopyWithImpl<_AccountEditLocationFound>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditLocationFound&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude));
}


@override
int get hashCode => Object.hash(runtimeType,latitude,longitude);

@override
String toString() {
  return 'AccountEditState.locationFound(latitude: $latitude, longitude: $longitude)';
}


}

/// @nodoc
abstract mixin class _$AccountEditLocationFoundCopyWith<$Res> implements $AccountEditStateCopyWith<$Res> {
  factory _$AccountEditLocationFoundCopyWith(_AccountEditLocationFound value, $Res Function(_AccountEditLocationFound) _then) = __$AccountEditLocationFoundCopyWithImpl;
@useResult
$Res call({
 double latitude, double longitude
});




}
/// @nodoc
class __$AccountEditLocationFoundCopyWithImpl<$Res>
    implements _$AccountEditLocationFoundCopyWith<$Res> {
  __$AccountEditLocationFoundCopyWithImpl(this._self, this._then);

  final _AccountEditLocationFound _self;
  final $Res Function(_AccountEditLocationFound) _then;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? latitude = null,Object? longitude = null,}) {
  return _then(_AccountEditLocationFound(
latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

/// @nodoc


class _AccountEditLocationError implements AccountEditState {
  const _AccountEditLocationError(this.message);


 final  String message;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountEditLocationErrorCopyWith<_AccountEditLocationError> get copyWith => __$AccountEditLocationErrorCopyWithImpl<_AccountEditLocationError>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditLocationError&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,message);

@override
String toString() {
  return 'AccountEditState.locationError(message: $message)';
}


}

/// @nodoc
abstract mixin class _$AccountEditLocationErrorCopyWith<$Res> implements $AccountEditStateCopyWith<$Res> {
  factory _$AccountEditLocationErrorCopyWith(_AccountEditLocationError value, $Res Function(_AccountEditLocationError) _then) = __$AccountEditLocationErrorCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class __$AccountEditLocationErrorCopyWithImpl<$Res>
    implements _$AccountEditLocationErrorCopyWith<$Res> {
  __$AccountEditLocationErrorCopyWithImpl(this._self, this._then);

  final _AccountEditLocationError _self;
  final $Res Function(_AccountEditLocationError) _then;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(_AccountEditLocationError(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class _AccountEditLinkingGoogle implements AccountEditState {
  const _AccountEditLinkingGoogle();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditLinkingGoogle);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditState.linkingGoogle()';
}


}




/// @nodoc


class _AccountEditGoogleLinked implements AccountEditState {
  const _AccountEditGoogleLinked(this.methods);


 final  LinkedAuthMethods methods;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountEditGoogleLinkedCopyWith<_AccountEditGoogleLinked> get copyWith => __$AccountEditGoogleLinkedCopyWithImpl<_AccountEditGoogleLinked>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditGoogleLinked&&(identical(other.methods, methods) || other.methods == methods));
}


@override
int get hashCode => Object.hash(runtimeType,methods);

@override
String toString() {
  return 'AccountEditState.googleLinked(methods: $methods)';
}


}

/// @nodoc
abstract mixin class _$AccountEditGoogleLinkedCopyWith<$Res> implements $AccountEditStateCopyWith<$Res> {
  factory _$AccountEditGoogleLinkedCopyWith(_AccountEditGoogleLinked value, $Res Function(_AccountEditGoogleLinked) _then) = __$AccountEditGoogleLinkedCopyWithImpl;
@useResult
$Res call({
 LinkedAuthMethods methods
});




}
/// @nodoc
class __$AccountEditGoogleLinkedCopyWithImpl<$Res>
    implements _$AccountEditGoogleLinkedCopyWith<$Res> {
  __$AccountEditGoogleLinkedCopyWithImpl(this._self, this._then);

  final _AccountEditGoogleLinked _self;
  final $Res Function(_AccountEditGoogleLinked) _then;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? methods = null,}) {
  return _then(_AccountEditGoogleLinked(
null == methods ? _self.methods : methods // ignore: cast_nullable_to_non_nullable
as LinkedAuthMethods,
  ));
}


}

/// @nodoc


class _AccountEditGoogleLinkCancelled implements AccountEditState {
  const _AccountEditGoogleLinkCancelled();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditGoogleLinkCancelled);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditState.googleLinkCancelled()';
}


}




/// @nodoc


class _AccountEditGoogleMergeConfirmationRequired implements AccountEditState {
  const _AccountEditGoogleMergeConfirmationRequired(this.details);


 final  GoogleMergeConfirmationDetails details;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountEditGoogleMergeConfirmationRequiredCopyWith<_AccountEditGoogleMergeConfirmationRequired> get copyWith => __$AccountEditGoogleMergeConfirmationRequiredCopyWithImpl<_AccountEditGoogleMergeConfirmationRequired>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditGoogleMergeConfirmationRequired&&(identical(other.details, details) || other.details == details));
}


@override
int get hashCode => Object.hash(runtimeType,details);

@override
String toString() {
  return 'AccountEditState.googleMergeConfirmationRequired(details: $details)';
}


}

/// @nodoc
abstract mixin class _$AccountEditGoogleMergeConfirmationRequiredCopyWith<$Res> implements $AccountEditStateCopyWith<$Res> {
  factory _$AccountEditGoogleMergeConfirmationRequiredCopyWith(_AccountEditGoogleMergeConfirmationRequired value, $Res Function(_AccountEditGoogleMergeConfirmationRequired) _then) = __$AccountEditGoogleMergeConfirmationRequiredCopyWithImpl;
@useResult
$Res call({
 GoogleMergeConfirmationDetails details
});




}
/// @nodoc
class __$AccountEditGoogleMergeConfirmationRequiredCopyWithImpl<$Res>
    implements _$AccountEditGoogleMergeConfirmationRequiredCopyWith<$Res> {
  __$AccountEditGoogleMergeConfirmationRequiredCopyWithImpl(this._self, this._then);

  final _AccountEditGoogleMergeConfirmationRequired _self;
  final $Res Function(_AccountEditGoogleMergeConfirmationRequired) _then;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? details = null,}) {
  return _then(_AccountEditGoogleMergeConfirmationRequired(
null == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as GoogleMergeConfirmationDetails,
  ));
}


}

/// @nodoc


class _AccountEditGoogleMergeCompleted implements AccountEditState {
  const _AccountEditGoogleMergeCompleted();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditGoogleMergeCompleted);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEditState.googleMergeCompleted()';
}


}




/// @nodoc


class _AccountEditGoogleLinkError implements AccountEditState {
  const _AccountEditGoogleLinkError(this.message);


 final  String message;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountEditGoogleLinkErrorCopyWith<_AccountEditGoogleLinkError> get copyWith => __$AccountEditGoogleLinkErrorCopyWithImpl<_AccountEditGoogleLinkError>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountEditGoogleLinkError&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,message);

@override
String toString() {
  return 'AccountEditState.googleLinkError(message: $message)';
}


}

/// @nodoc
abstract mixin class _$AccountEditGoogleLinkErrorCopyWith<$Res> implements $AccountEditStateCopyWith<$Res> {
  factory _$AccountEditGoogleLinkErrorCopyWith(_AccountEditGoogleLinkError value, $Res Function(_AccountEditGoogleLinkError) _then) = __$AccountEditGoogleLinkErrorCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class __$AccountEditGoogleLinkErrorCopyWithImpl<$Res>
    implements _$AccountEditGoogleLinkErrorCopyWith<$Res> {
  __$AccountEditGoogleLinkErrorCopyWithImpl(this._self, this._then);

  final _AccountEditGoogleLinkError _self;
  final $Res Function(_AccountEditGoogleLinkError) _then;

/// Create a copy of AccountEditState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(_AccountEditGoogleLinkError(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
