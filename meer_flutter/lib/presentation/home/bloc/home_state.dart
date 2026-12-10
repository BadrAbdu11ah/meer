part of 'home_bloc.dart';

@freezed
sealed class HomeState with _$HomeState {
  const factory HomeState.initial() = _HomeInitial;

  const factory HomeState.loading() = _HomeLoading;

  const factory HomeState.productsLoaded({
    required List<ProductPresentation> products,
    @Default(false) bool hasMore,
    @Default(false) bool isLoadingMore,
    String? error,
  }) = _HomeProductsLoaded;

  const factory HomeState.noSellers() = _HomeNoSellers;

  const factory HomeState.error(String message) = _HomeError;
}
