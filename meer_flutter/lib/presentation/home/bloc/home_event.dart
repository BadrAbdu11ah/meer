part of 'home_bloc.dart';

@freezed
sealed class HomeEvent with _$HomeEvent {
  const factory HomeEvent.started() = HomeStarted;

  const factory HomeEvent.productsRequested() = HomeProductsRequested;

  const factory HomeEvent.cityChanged(MeerCity city) = HomeCityChanged;

  const factory HomeEvent.loadMoreRequested() = HomeLoadMoreRequested;
}
