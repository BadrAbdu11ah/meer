// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'home_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HomeState {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'HomeState()';
}


}

/// @nodoc
class $HomeStateCopyWith<$Res>  {
$HomeStateCopyWith(HomeState _, $Res Function(HomeState) __);
}


/// Adds pattern-matching-related methods to [HomeState].
extension HomeStatePatterns on HomeState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( _HomeInitial value)?  initial,TResult Function( _HomeLoading value)?  loading,TResult Function( _HomeProductsLoaded value)?  productsLoaded,TResult Function( _HomeNoSellers value)?  noSellers,TResult Function( _HomeError value)?  error,required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HomeInitial() when initial != null:
return initial(_that);case _HomeLoading() when loading != null:
return loading(_that);case _HomeProductsLoaded() when productsLoaded != null:
return productsLoaded(_that);case _HomeNoSellers() when noSellers != null:
return noSellers(_that);case _HomeError() when error != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( _HomeInitial value)  initial,required TResult Function( _HomeLoading value)  loading,required TResult Function( _HomeProductsLoaded value)  productsLoaded,required TResult Function( _HomeNoSellers value)  noSellers,required TResult Function( _HomeError value)  error,}){
final _that = this;
switch (_that) {
case _HomeInitial():
return initial(_that);case _HomeLoading():
return loading(_that);case _HomeProductsLoaded():
return productsLoaded(_that);case _HomeNoSellers():
return noSellers(_that);case _HomeError():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( _HomeInitial value)?  initial,TResult? Function( _HomeLoading value)?  loading,TResult? Function( _HomeProductsLoaded value)?  productsLoaded,TResult? Function( _HomeNoSellers value)?  noSellers,TResult? Function( _HomeError value)?  error,}){
final _that = this;
switch (_that) {
case _HomeInitial() when initial != null:
return initial(_that);case _HomeLoading() when loading != null:
return loading(_that);case _HomeProductsLoaded() when productsLoaded != null:
return productsLoaded(_that);case _HomeNoSellers() when noSellers != null:
return noSellers(_that);case _HomeError() when error != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  initial,TResult Function()?  loading,TResult Function( List<ProductPresentation> products,  bool hasMore,  bool isLoadingMore,  String? error)?  productsLoaded,TResult Function()?  noSellers,TResult Function( String message)?  error,required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HomeInitial() when initial != null:
return initial();case _HomeLoading() when loading != null:
return loading();case _HomeProductsLoaded() when productsLoaded != null:
return productsLoaded(_that.products,_that.hasMore,_that.isLoadingMore,_that.error);case _HomeNoSellers() when noSellers != null:
return noSellers();case _HomeError() when error != null:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  initial,required TResult Function()  loading,required TResult Function( List<ProductPresentation> products,  bool hasMore,  bool isLoadingMore,  String? error)  productsLoaded,required TResult Function()  noSellers,required TResult Function( String message)  error,}) {final _that = this;
switch (_that) {
case _HomeInitial():
return initial();case _HomeLoading():
return loading();case _HomeProductsLoaded():
return productsLoaded(_that.products,_that.hasMore,_that.isLoadingMore,_that.error);case _HomeNoSellers():
return noSellers();case _HomeError():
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  initial,TResult? Function()?  loading,TResult? Function( List<ProductPresentation> products,  bool hasMore,  bool isLoadingMore,  String? error)?  productsLoaded,TResult? Function()?  noSellers,TResult? Function( String message)?  error,}) {final _that = this;
switch (_that) {
case _HomeInitial() when initial != null:
return initial();case _HomeLoading() when loading != null:
return loading();case _HomeProductsLoaded() when productsLoaded != null:
return productsLoaded(_that.products,_that.hasMore,_that.isLoadingMore,_that.error);case _HomeNoSellers() when noSellers != null:
return noSellers();case _HomeError() when error != null:
return error(_that.message);case _:
  return null;

}
}

}

/// @nodoc


class _HomeInitial implements HomeState {
  const _HomeInitial();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HomeInitial);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'HomeState.initial()';
}


}




/// @nodoc


class _HomeLoading implements HomeState {
  const _HomeLoading();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HomeLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'HomeState.loading()';
}


}




/// @nodoc


class _HomeProductsLoaded implements HomeState {
  const _HomeProductsLoaded({required final  List<ProductPresentation> products, this.hasMore = false, this.isLoadingMore = false, this.error}): _products = products;


 final  List<ProductPresentation> _products;
 List<ProductPresentation> get products {
  if (_products is EqualUnmodifiableListView) return _products;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_products);
}

@JsonKey() final  bool hasMore;
@JsonKey() final  bool isLoadingMore;
 final  String? error;

/// Create a copy of HomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HomeProductsLoadedCopyWith<_HomeProductsLoaded> get copyWith => __$HomeProductsLoadedCopyWithImpl<_HomeProductsLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HomeProductsLoaded&&const DeepCollectionEquality().equals(other._products, _products)&&(identical(other.hasMore, hasMore) || other.hasMore == hasMore)&&(identical(other.isLoadingMore, isLoadingMore) || other.isLoadingMore == isLoadingMore)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_products),hasMore,isLoadingMore,error);

@override
String toString() {
  return 'HomeState.productsLoaded(products: $products, hasMore: $hasMore, isLoadingMore: $isLoadingMore, error: $error)';
}


}

/// @nodoc
abstract mixin class _$HomeProductsLoadedCopyWith<$Res> implements $HomeStateCopyWith<$Res> {
  factory _$HomeProductsLoadedCopyWith(_HomeProductsLoaded value, $Res Function(_HomeProductsLoaded) _then) = __$HomeProductsLoadedCopyWithImpl;
@useResult
$Res call({
 List<ProductPresentation> products, bool hasMore, bool isLoadingMore, String? error
});




}
/// @nodoc
class __$HomeProductsLoadedCopyWithImpl<$Res>
    implements _$HomeProductsLoadedCopyWith<$Res> {
  __$HomeProductsLoadedCopyWithImpl(this._self, this._then);

  final _HomeProductsLoaded _self;
  final $Res Function(_HomeProductsLoaded) _then;

/// Create a copy of HomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? products = null,Object? hasMore = null,Object? isLoadingMore = null,Object? error = freezed,}) {
  return _then(_HomeProductsLoaded(
products: null == products ? _self._products : products // ignore: cast_nullable_to_non_nullable
as List<ProductPresentation>,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,isLoadingMore: null == isLoadingMore ? _self.isLoadingMore : isLoadingMore // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class _HomeNoSellers implements HomeState {
  const _HomeNoSellers();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HomeNoSellers);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'HomeState.noSellers()';
}


}




/// @nodoc


class _HomeError implements HomeState {
  const _HomeError(this.message);


 final  String message;

/// Create a copy of HomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HomeErrorCopyWith<_HomeError> get copyWith => __$HomeErrorCopyWithImpl<_HomeError>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HomeError&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,message);

@override
String toString() {
  return 'HomeState.error(message: $message)';
}


}

/// @nodoc
abstract mixin class _$HomeErrorCopyWith<$Res> implements $HomeStateCopyWith<$Res> {
  factory _$HomeErrorCopyWith(_HomeError value, $Res Function(_HomeError) _then) = __$HomeErrorCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class __$HomeErrorCopyWithImpl<$Res>
    implements _$HomeErrorCopyWith<$Res> {
  __$HomeErrorCopyWithImpl(this._self, this._then);

  final _HomeError _self;
  final $Res Function(_HomeError) _then;

/// Create a copy of HomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(_HomeError(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$HomeEvent {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'HomeEvent()';
}


}

/// @nodoc
class $HomeEventCopyWith<$Res>  {
$HomeEventCopyWith(HomeEvent _, $Res Function(HomeEvent) __);
}


/// Adds pattern-matching-related methods to [HomeEvent].
extension HomeEventPatterns on HomeEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( HomeStarted value)?  started,TResult Function( HomeProductsRequested value)?  productsRequested,TResult Function( HomeCityChanged value)?  cityChanged,TResult Function( HomeLoadMoreRequested value)?  loadMoreRequested,required TResult orElse(),}){
final _that = this;
switch (_that) {
case HomeStarted() when started != null:
return started(_that);case HomeProductsRequested() when productsRequested != null:
return productsRequested(_that);case HomeCityChanged() when cityChanged != null:
return cityChanged(_that);case HomeLoadMoreRequested() when loadMoreRequested != null:
return loadMoreRequested(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( HomeStarted value)  started,required TResult Function( HomeProductsRequested value)  productsRequested,required TResult Function( HomeCityChanged value)  cityChanged,required TResult Function( HomeLoadMoreRequested value)  loadMoreRequested,}){
final _that = this;
switch (_that) {
case HomeStarted():
return started(_that);case HomeProductsRequested():
return productsRequested(_that);case HomeCityChanged():
return cityChanged(_that);case HomeLoadMoreRequested():
return loadMoreRequested(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( HomeStarted value)?  started,TResult? Function( HomeProductsRequested value)?  productsRequested,TResult? Function( HomeCityChanged value)?  cityChanged,TResult? Function( HomeLoadMoreRequested value)?  loadMoreRequested,}){
final _that = this;
switch (_that) {
case HomeStarted() when started != null:
return started(_that);case HomeProductsRequested() when productsRequested != null:
return productsRequested(_that);case HomeCityChanged() when cityChanged != null:
return cityChanged(_that);case HomeLoadMoreRequested() when loadMoreRequested != null:
return loadMoreRequested(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  started,TResult Function()?  productsRequested,TResult Function( MeerCity city)?  cityChanged,TResult Function()?  loadMoreRequested,required TResult orElse(),}) {final _that = this;
switch (_that) {
case HomeStarted() when started != null:
return started();case HomeProductsRequested() when productsRequested != null:
return productsRequested();case HomeCityChanged() when cityChanged != null:
return cityChanged(_that.city);case HomeLoadMoreRequested() when loadMoreRequested != null:
return loadMoreRequested();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  started,required TResult Function()  productsRequested,required TResult Function( MeerCity city)  cityChanged,required TResult Function()  loadMoreRequested,}) {final _that = this;
switch (_that) {
case HomeStarted():
return started();case HomeProductsRequested():
return productsRequested();case HomeCityChanged():
return cityChanged(_that.city);case HomeLoadMoreRequested():
return loadMoreRequested();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  started,TResult? Function()?  productsRequested,TResult? Function( MeerCity city)?  cityChanged,TResult? Function()?  loadMoreRequested,}) {final _that = this;
switch (_that) {
case HomeStarted() when started != null:
return started();case HomeProductsRequested() when productsRequested != null:
return productsRequested();case HomeCityChanged() when cityChanged != null:
return cityChanged(_that.city);case HomeLoadMoreRequested() when loadMoreRequested != null:
return loadMoreRequested();case _:
  return null;

}
}

}

/// @nodoc


class HomeStarted implements HomeEvent {
  const HomeStarted();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeStarted);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'HomeEvent.started()';
}


}




/// @nodoc


class HomeProductsRequested implements HomeEvent {
  const HomeProductsRequested();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeProductsRequested);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'HomeEvent.productsRequested()';
}


}




/// @nodoc


class HomeCityChanged implements HomeEvent {
  const HomeCityChanged(this.city);


 final  MeerCity city;

/// Create a copy of HomeEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HomeCityChangedCopyWith<HomeCityChanged> get copyWith => _$HomeCityChangedCopyWithImpl<HomeCityChanged>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeCityChanged&&(identical(other.city, city) || other.city == city));
}


@override
int get hashCode => Object.hash(runtimeType,city);

@override
String toString() {
  return 'HomeEvent.cityChanged(city: $city)';
}


}

/// @nodoc
abstract mixin class $HomeCityChangedCopyWith<$Res> implements $HomeEventCopyWith<$Res> {
  factory $HomeCityChangedCopyWith(HomeCityChanged value, $Res Function(HomeCityChanged) _then) = _$HomeCityChangedCopyWithImpl;
@useResult
$Res call({
 MeerCity city
});




}
/// @nodoc
class _$HomeCityChangedCopyWithImpl<$Res>
    implements $HomeCityChangedCopyWith<$Res> {
  _$HomeCityChangedCopyWithImpl(this._self, this._then);

  final HomeCityChanged _self;
  final $Res Function(HomeCityChanged) _then;

/// Create a copy of HomeEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? city = null,}) {
  return _then(HomeCityChanged(
null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as MeerCity,
  ));
}


}

/// @nodoc


class HomeLoadMoreRequested implements HomeEvent {
  const HomeLoadMoreRequested();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeLoadMoreRequested);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'HomeEvent.loadMoreRequested()';
}


}




// dart format on
