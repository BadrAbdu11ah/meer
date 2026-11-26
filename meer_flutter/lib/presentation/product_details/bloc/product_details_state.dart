part of 'product_details_bloc.dart';

@freezed
sealed class ProductDetailsState with _$ProductDetailsState {
  const factory ProductDetailsState.initial() = ProductDetailsInitial;

  const factory ProductDetailsState.loading() = ProductDetailsLoading;

  const factory ProductDetailsState.loaded({
    required bool isOwnProduct,
  }) = ProductDetailsLoaded;

  const factory ProductDetailsState.error(
    String message,
  ) = ProductDetailsError;
}
