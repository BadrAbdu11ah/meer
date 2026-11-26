// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'product_details_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProductDetailsEvent {

 int get sellerId;
/// Create a copy of ProductDetailsEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductDetailsEventCopyWith<ProductDetailsEvent> get copyWith => _$ProductDetailsEventCopyWithImpl<ProductDetailsEvent>(this as ProductDetailsEvent, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductDetailsEvent&&(identical(other.sellerId, sellerId) || other.sellerId == sellerId));
}


@override
int get hashCode => Object.hash(runtimeType,sellerId);

@override
String toString() {
  return 'ProductDetailsEvent(sellerId: $sellerId)';
}


}

/// @nodoc
abstract mixin class $ProductDetailsEventCopyWith<$Res>  {
  factory $ProductDetailsEventCopyWith(ProductDetailsEvent value, $Res Function(ProductDetailsEvent) _then) = _$ProductDetailsEventCopyWithImpl;
@useResult
$Res call({
 int sellerId
});




}
/// @nodoc
class _$ProductDetailsEventCopyWithImpl<$Res>
    implements $ProductDetailsEventCopyWith<$Res> {
  _$ProductDetailsEventCopyWithImpl(this._self, this._then);

  final ProductDetailsEvent _self;
  final $Res Function(ProductDetailsEvent) _then;

/// Create a copy of ProductDetailsEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sellerId = null,}) {
  return _then(_self.copyWith(
sellerId: null == sellerId ? _self.sellerId : sellerId // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ProductDetailsEvent].
extension ProductDetailsEventPatterns on ProductDetailsEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( ProductDetailsOwnershipCheckRequested value)?  ownershipCheckRequested,required TResult orElse(),}){
final _that = this;
switch (_that) {
case ProductDetailsOwnershipCheckRequested() when ownershipCheckRequested != null:
return ownershipCheckRequested(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( ProductDetailsOwnershipCheckRequested value)  ownershipCheckRequested,}){
final _that = this;
switch (_that) {
case ProductDetailsOwnershipCheckRequested():
return ownershipCheckRequested(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( ProductDetailsOwnershipCheckRequested value)?  ownershipCheckRequested,}){
final _that = this;
switch (_that) {
case ProductDetailsOwnershipCheckRequested() when ownershipCheckRequested != null:
return ownershipCheckRequested(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( int sellerId)?  ownershipCheckRequested,required TResult orElse(),}) {final _that = this;
switch (_that) {
case ProductDetailsOwnershipCheckRequested() when ownershipCheckRequested != null:
return ownershipCheckRequested(_that.sellerId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( int sellerId)  ownershipCheckRequested,}) {final _that = this;
switch (_that) {
case ProductDetailsOwnershipCheckRequested():
return ownershipCheckRequested(_that.sellerId);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( int sellerId)?  ownershipCheckRequested,}) {final _that = this;
switch (_that) {
case ProductDetailsOwnershipCheckRequested() when ownershipCheckRequested != null:
return ownershipCheckRequested(_that.sellerId);case _:
  return null;

}
}

}

/// @nodoc


class ProductDetailsOwnershipCheckRequested implements ProductDetailsEvent {
  const ProductDetailsOwnershipCheckRequested({required this.sellerId});
  

@override final  int sellerId;

/// Create a copy of ProductDetailsEvent
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductDetailsOwnershipCheckRequestedCopyWith<ProductDetailsOwnershipCheckRequested> get copyWith => _$ProductDetailsOwnershipCheckRequestedCopyWithImpl<ProductDetailsOwnershipCheckRequested>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductDetailsOwnershipCheckRequested&&(identical(other.sellerId, sellerId) || other.sellerId == sellerId));
}


@override
int get hashCode => Object.hash(runtimeType,sellerId);

@override
String toString() {
  return 'ProductDetailsEvent.ownershipCheckRequested(sellerId: $sellerId)';
}


}

/// @nodoc
abstract mixin class $ProductDetailsOwnershipCheckRequestedCopyWith<$Res> implements $ProductDetailsEventCopyWith<$Res> {
  factory $ProductDetailsOwnershipCheckRequestedCopyWith(ProductDetailsOwnershipCheckRequested value, $Res Function(ProductDetailsOwnershipCheckRequested) _then) = _$ProductDetailsOwnershipCheckRequestedCopyWithImpl;
@override @useResult
$Res call({
 int sellerId
});




}
/// @nodoc
class _$ProductDetailsOwnershipCheckRequestedCopyWithImpl<$Res>
    implements $ProductDetailsOwnershipCheckRequestedCopyWith<$Res> {
  _$ProductDetailsOwnershipCheckRequestedCopyWithImpl(this._self, this._then);

  final ProductDetailsOwnershipCheckRequested _self;
  final $Res Function(ProductDetailsOwnershipCheckRequested) _then;

/// Create a copy of ProductDetailsEvent
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sellerId = null,}) {
  return _then(ProductDetailsOwnershipCheckRequested(
sellerId: null == sellerId ? _self.sellerId : sellerId // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$ProductDetailsState {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductDetailsState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ProductDetailsState()';
}


}

/// @nodoc
class $ProductDetailsStateCopyWith<$Res>  {
$ProductDetailsStateCopyWith(ProductDetailsState _, $Res Function(ProductDetailsState) __);
}


/// Adds pattern-matching-related methods to [ProductDetailsState].
extension ProductDetailsStatePatterns on ProductDetailsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( ProductDetailsInitial value)?  initial,TResult Function( ProductDetailsLoading value)?  loading,TResult Function( ProductDetailsLoaded value)?  loaded,TResult Function( ProductDetailsError value)?  error,required TResult orElse(),}){
final _that = this;
switch (_that) {
case ProductDetailsInitial() when initial != null:
return initial(_that);case ProductDetailsLoading() when loading != null:
return loading(_that);case ProductDetailsLoaded() when loaded != null:
return loaded(_that);case ProductDetailsError() when error != null:
return error(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( ProductDetailsInitial value)  initial,required TResult Function( ProductDetailsLoading value)  loading,required TResult Function( ProductDetailsLoaded value)  loaded,required TResult Function( ProductDetailsError value)  error,}){
final _that = this;
switch (_that) {
case ProductDetailsInitial():
return initial(_that);case ProductDetailsLoading():
return loading(_that);case ProductDetailsLoaded():
return loaded(_that);case ProductDetailsError():
return error(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( ProductDetailsInitial value)?  initial,TResult? Function( ProductDetailsLoading value)?  loading,TResult? Function( ProductDetailsLoaded value)?  loaded,TResult? Function( ProductDetailsError value)?  error,}){
final _that = this;
switch (_that) {
case ProductDetailsInitial() when initial != null:
return initial(_that);case ProductDetailsLoading() when loading != null:
return loading(_that);case ProductDetailsLoaded() when loaded != null:
return loaded(_that);case ProductDetailsError() when error != null:
return error(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  initial,TResult Function()?  loading,TResult Function( bool isOwnProduct)?  loaded,TResult Function( String message)?  error,required TResult orElse(),}) {final _that = this;
switch (_that) {
case ProductDetailsInitial() when initial != null:
return initial();case ProductDetailsLoading() when loading != null:
return loading();case ProductDetailsLoaded() when loaded != null:
return loaded(_that.isOwnProduct);case ProductDetailsError() when error != null:
return error(_that.message);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  initial,required TResult Function()  loading,required TResult Function( bool isOwnProduct)  loaded,required TResult Function( String message)  error,}) {final _that = this;
switch (_that) {
case ProductDetailsInitial():
return initial();case ProductDetailsLoading():
return loading();case ProductDetailsLoaded():
return loaded(_that.isOwnProduct);case ProductDetailsError():
return error(_that.message);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  initial,TResult? Function()?  loading,TResult? Function( bool isOwnProduct)?  loaded,TResult? Function( String message)?  error,}) {final _that = this;
switch (_that) {
case ProductDetailsInitial() when initial != null:
return initial();case ProductDetailsLoading() when loading != null:
return loading();case ProductDetailsLoaded() when loaded != null:
return loaded(_that.isOwnProduct);case ProductDetailsError() when error != null:
return error(_that.message);case _:
  return null;

}
}

}

/// @nodoc


class ProductDetailsInitial implements ProductDetailsState {
  const ProductDetailsInitial();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductDetailsInitial);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ProductDetailsState.initial()';
}


}




/// @nodoc


class ProductDetailsLoading implements ProductDetailsState {
  const ProductDetailsLoading();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductDetailsLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ProductDetailsState.loading()';
}


}




/// @nodoc


class ProductDetailsLoaded implements ProductDetailsState {
  const ProductDetailsLoaded({required this.isOwnProduct});
  

 final  bool isOwnProduct;

/// Create a copy of ProductDetailsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductDetailsLoadedCopyWith<ProductDetailsLoaded> get copyWith => _$ProductDetailsLoadedCopyWithImpl<ProductDetailsLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductDetailsLoaded&&(identical(other.isOwnProduct, isOwnProduct) || other.isOwnProduct == isOwnProduct));
}


@override
int get hashCode => Object.hash(runtimeType,isOwnProduct);

@override
String toString() {
  return 'ProductDetailsState.loaded(isOwnProduct: $isOwnProduct)';
}


}

/// @nodoc
abstract mixin class $ProductDetailsLoadedCopyWith<$Res> implements $ProductDetailsStateCopyWith<$Res> {
  factory $ProductDetailsLoadedCopyWith(ProductDetailsLoaded value, $Res Function(ProductDetailsLoaded) _then) = _$ProductDetailsLoadedCopyWithImpl;
@useResult
$Res call({
 bool isOwnProduct
});




}
/// @nodoc
class _$ProductDetailsLoadedCopyWithImpl<$Res>
    implements $ProductDetailsLoadedCopyWith<$Res> {
  _$ProductDetailsLoadedCopyWithImpl(this._self, this._then);

  final ProductDetailsLoaded _self;
  final $Res Function(ProductDetailsLoaded) _then;

/// Create a copy of ProductDetailsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? isOwnProduct = null,}) {
  return _then(ProductDetailsLoaded(
isOwnProduct: null == isOwnProduct ? _self.isOwnProduct : isOwnProduct // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class ProductDetailsError implements ProductDetailsState {
  const ProductDetailsError(this.message);
  

 final  String message;

/// Create a copy of ProductDetailsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductDetailsErrorCopyWith<ProductDetailsError> get copyWith => _$ProductDetailsErrorCopyWithImpl<ProductDetailsError>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductDetailsError&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,message);

@override
String toString() {
  return 'ProductDetailsState.error(message: $message)';
}


}

/// @nodoc
abstract mixin class $ProductDetailsErrorCopyWith<$Res> implements $ProductDetailsStateCopyWith<$Res> {
  factory $ProductDetailsErrorCopyWith(ProductDetailsError value, $Res Function(ProductDetailsError) _then) = _$ProductDetailsErrorCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class _$ProductDetailsErrorCopyWithImpl<$Res>
    implements $ProductDetailsErrorCopyWith<$Res> {
  _$ProductDetailsErrorCopyWithImpl(this._self, this._then);

  final ProductDetailsError _self;
  final $Res Function(ProductDetailsError) _then;

/// Create a copy of ProductDetailsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(ProductDetailsError(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
