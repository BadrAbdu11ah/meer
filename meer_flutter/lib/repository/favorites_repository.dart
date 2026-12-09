import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';

class FavoritesRepository {
  // 1.
  /// جلب مفضلة المستخدم الحالي.
  Future<Either<Failure, List<ProductPresentation>>> getMyFavorites() async {
    try {
      final products = await client.favorite.getMyFavorites();
      return Right(products);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر تحميل المفضلة. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // 2.
  /// إضافة منتج إلى المفضلة.
  Future<Either<Failure, List<ProductPresentation>>> addFavorite(
    Product product,
  ) async {
    if (product.id == null) {
      return Left(
        ServerFailure('معرّف المنتج غير صالح.'),
      );
    }

    try {
      final success = await client.favorite.addFavorite(
        product.id!,
      );

      if (!success) {
        return Left(
          ServerFailure('تعذرت إضافة المنتج إلى المفضلة.'),
        );
      }

      final products = await client.favorite.getMyFavorites();
      return Right(products);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذرت إضافة المنتج إلى المفضلة. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // 3.
  /// إزالة منتج من المفضلة.
  Future<Either<Failure, List<ProductPresentation>>> removeFavorite(
    int productId,
  ) async {
    try {
      final success = await client.favorite.removeFavorite(
        productId,
      );

      if (!success) {
        return Left(
          ServerFailure('المنتج غير موجود في المفضلة.'),
        );
      }

      final products = await client.favorite.getMyFavorites();
      return Right(products);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذرت إزالة المنتج من المفضلة. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // 4.
  /// إفراغ المفضلة.
  Future<Either<Failure, List<ProductPresentation>>> clearFavorites() async {
    try {
      await client.favorite.clearMyFavorites();

      final products = await client.favorite.getMyFavorites();
      return Right(products);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر إفراغ المفضلة. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
