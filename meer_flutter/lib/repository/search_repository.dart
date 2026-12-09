import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';
import 'package:meer_flutter/repository/local/city_local_repository.dart';

class SearchRepository {
  final CityLocalRepository _cityRepository;

  SearchRepository(this._cityRepository);

  /// البحث عن المنتجات المتاحة في المدينة المختارة.
  /// البحث عن المنتجات المتاحة في المدينة المختارة.
  Future<Either<Failure, List<ProductPresentation>>> searchResults(
    String search,
  ) async {
    final query = search.trim();

    if (query.isEmpty) {
      return Right(<ProductPresentation>[]);
    }

    try {
      final products = await client.product.searchProducts(
        query,
        _cityRepository.current,
      );

      return Right(products);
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
