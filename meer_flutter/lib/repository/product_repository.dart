import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';

class ProductRepository {
  ProductRepository({
    Future<bool> Function(int productId)? deleteProductCall,
    Future<bool> Function(int productId, bool isAvailable)?
    toggleProductAvailabilityCall,
  }) : _deleteProductCall = deleteProductCall ?? _deleteProductOnServer,
       _toggleProductAvailabilityCall =
           toggleProductAvailabilityCall ?? _toggleProductAvailabilityOnServer;

  final Future<bool> Function(int productId) _deleteProductCall;
  final Future<bool> Function(int productId, bool isAvailable)
  _toggleProductAvailabilityCall;

  static Future<bool> _deleteProductOnServer(int productId) {
    return client.product.deleteProduct(productId);
  }

  static Future<bool> _toggleProductAvailabilityOnServer(
    int productId,
    bool isAvailable,
  ) {
    return client.product.toggleProductAvailability(productId, isAvailable);
  }

  // 1.
  /// إضافة منتج جديد للأسرة المنتجة الحالية.
  Future<Either<Failure, Product>> addProduct(
    Product product,
  ) async {
    try {
      final insertedProduct = await client.product.addProduct(
        product,
      );

      return Right(insertedProduct);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر إضافة المنتج. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // 2.
  /// تعديل بيانات منتج مملوك للبائع الحالي.
  Future<Either<Failure, Product>> updateProduct(
    Product product,
  ) async {
    if (product.id == null) {
      return Left(
        ServerFailure('معرّف المنتج غير صالح.'),
      );
    }

    try {
      final updatedProduct = await client.product.updateProduct(
        product,
      );

      return Right(updatedProduct);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر تعديل المنتج. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // 3.
  /// حذف منتج مملوك للبائع الحالي.
  Future<Either<Failure, bool>> deleteProduct(
    int productId,
  ) async {
    try {
      final success = await _deleteProductCall(productId);

      if (!success) {
        return Left(
          ServerFailure('المنتج غير موجود أو سبق حذفه.'),
        );
      }

      return Right(success);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر حذف المنتج. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // 4.
  /// جلب المنتجات المتاحة للمشترين في مدينة محددة.
  Future<Either<Failure, List<ProductPresentation>>> getAllAvailableProducts(
    MeerCity city,
  ) async {
    try {
      final products = await client.product.getAllAvailableProducts(city);

      return Right(products);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر تحميل المنتجات. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // 5.
  /// جلب المنتجات المتاحة لأسرة منتجة محددة.
  Future<Either<Failure, List<Product>>> getProductsBySeller(
    int sellerId,
  ) async {
    try {
      final products = await client.product.getProductsBySeller(
        sellerId,
      );

      return Right(products);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر تحميل منتجات الأسرة المنتجة. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // 6.
  /// جلب جميع منتجات البائع الحالي،
  /// بما فيها المنتجات غير المتاحة.
  Future<Either<Failure, List<Product>>> getMyProducts() async {
    try {
      final products = await client.product.getMyProducts();

      return Right(products);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر تحميل منتجات متجرك. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // 7.
  /// تفعيل منتج أو إيقاف عرضه.
  Future<Either<Failure, bool>> toggleProductAvailability({
    required int productId,
    required bool isAvailable,
  }) async {
    try {
      final success = await _toggleProductAvailabilityCall(
        productId,
        isAvailable,
      );

      if (!success) {
        return Left(
          ServerFailure('المنتج غير موجود.'),
        );
      }

      return Right(success);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر تحديث حالة توفر المنتج. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
