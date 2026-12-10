import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';

abstract interface class ProductApi {
  Future<ProductPresentationPage> getAllAvailableProducts(
    MeerCity city, {
    required int limit,
    required int offset,
  });

  Future<ProductPage> getProductsBySeller(
    int sellerId, {
    required int limit,
    required int offset,
  });

  Future<ProductPage> getMyProducts({
    required int limit,
    required int offset,
  });
}

class _ServerpodProductApi implements ProductApi {
  @override
  Future<ProductPresentationPage> getAllAvailableProducts(
    MeerCity city, {
    required int limit,
    required int offset,
  }) {
    return client.product.getAllAvailableProducts(
      city,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<ProductPage> getProductsBySeller(
    int sellerId, {
    required int limit,
    required int offset,
  }) {
    return client.product.getProductsBySeller(
      sellerId,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<ProductPage> getMyProducts({
    required int limit,
    required int offset,
  }) {
    return client.product.getMyProducts(limit: limit, offset: offset);
  }
}

class ProductRepository {
  ProductRepository({
    ProductApi? api,
    Future<bool> Function(int productId)? deleteProductCall,
    Future<bool> Function(int productId, bool isAvailable)?
    toggleProductAvailabilityCall,
  }) : _api = api ?? _ServerpodProductApi(),
       _deleteProductCall = deleteProductCall ?? _deleteProductOnServer,
       _toggleProductAvailabilityCall =
           toggleProductAvailabilityCall ?? _toggleProductAvailabilityOnServer;

  final ProductApi _api;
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
  Future<Either<Failure, ProductPresentationPage>> getAllAvailableProducts(
    MeerCity city, {
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final page = await _api.getAllAvailableProducts(
        city,
        limit: limit,
        offset: offset,
      );

      return Right(page);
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
  Future<Either<Failure, ProductPage>> getProductsBySeller(
    int sellerId, {
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final page = await _api.getProductsBySeller(
        sellerId,
        limit: limit,
        offset: offset,
      );

      return Right(page);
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
  Future<Either<Failure, ProductPage>> getMyProducts({
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final page = await _api.getMyProducts(limit: limit, offset: offset);

      return Right(page);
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
