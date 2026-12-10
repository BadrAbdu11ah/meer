import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';
import 'package:meer_flutter/repository/local/city_local_repository.dart';

abstract interface class SearchApi {
  Future<ProductPresentationPage> searchProducts(
    String search,
    MeerCity city, {
    required int limit,
    required int offset,
  });
}

class SearchRepository {
  final CityLocalRepository _cityRepository;
  final SearchApi _api;

  SearchRepository(
    this._cityRepository, {
    SearchApi? api,
  }) : _api = api ?? _ServerpodSearchApi();

  /// البحث عن المنتجات المتاحة في المدينة المختارة.
  /// البحث عن المنتجات المتاحة في المدينة المختارة.
  Future<Either<Failure, ProductPresentationPage>> searchResults(
    String search, {
    int limit = 20,
    int offset = 0,
  }) async {
    final query = search.trim();

    if (query.isEmpty) {
      return Right(
        ProductPresentationPage(
          items: [],
          hasMore: false,
          nextOffset: null,
        ),
      );
    }

    try {
      final page = await _api.searchProducts(
        query,
        _cityRepository.current,
        limit: limit,
        offset: offset,
      );

      return Right(page);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر البحث عن المنتجات. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }
}

class _ServerpodSearchApi implements SearchApi {
  @override
  Future<ProductPresentationPage> searchProducts(
    String search,
    MeerCity city, {
    required int limit,
    required int offset,
  }) {
    return client.product.searchProducts(
      search,
      city,
      limit: limit,
      offset: offset,
    );
  }
}
