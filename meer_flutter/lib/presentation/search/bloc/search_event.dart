part of 'search_bloc.dart';

@freezed
class SearchEvent with _$SearchEvent {
  const factory SearchEvent.queryChanged(String query) = QueryChanged;
  const factory SearchEvent.clearSearch() = ClearSearch;
  const factory SearchEvent.loadMoreRequested() = SearchLoadMoreRequested;
}
