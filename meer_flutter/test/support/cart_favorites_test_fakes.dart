import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/cart/models/cart_item.dart';
import 'package:meer_flutter/repository/cart_repository.dart';
import 'package:meer_flutter/repository/favorites_repository.dart';

/// مستودع سلة يتحكم بالاختبارات في اكتمال كل طلب على حدة.
class FakeCartRepository extends CartRepository {
  final List<Completer<Either<Failure, List<CartItem>>>> pending = [];

  int getMyCartCalls = 0;

  Either<Failure, List<CartItem>> clearCartResult = const Right([]);

  @override
  Future<Either<Failure, List<CartItem>>> getMyCart() {
    getMyCartCalls++;
    final completer = Completer<Either<Failure, List<CartItem>>>();
    pending.add(completer);
    return completer.future;
  }

  void completeRequest(
    int index,
    Either<Failure, List<CartItem>> result,
  ) {
    pending[index].complete(result);
  }

  @override
  Future<Either<Failure, List<CartItem>>> clearCart() async {
    return clearCartResult;
  }
}

/// مستودع مفضلة يتحكم بالاختبارات في اكتمال كل طلب على حدة.
class FakeFavoritesRepository extends FavoritesRepository {
  final List<Completer<Either<Failure, List<ProductPresentation>>>> pending =
      [];

  int getMyFavoritesCalls = 0;

  Either<Failure, List<ProductPresentation>> clearFavoritesResult = const Right(
    [],
  );

  @override
  Future<Either<Failure, List<ProductPresentation>>> getMyFavorites() {
    getMyFavoritesCalls++;
    final completer = Completer<Either<Failure, List<ProductPresentation>>>();
    pending.add(completer);
    return completer.future;
  }

  void completeRequest(
    int index,
    Either<Failure, List<ProductPresentation>> result,
  ) {
    pending[index].complete(result);
  }

  @override
  Future<Either<Failure, List<ProductPresentation>>> clearFavorites() async {
    return clearFavoritesResult;
  }
}

CartItem cartItemForTest({int id = 1, int quantity = 1}) {
  return CartItem(
    product: Product(
      id: id,
      sellerId: 9,
      name: 'منتج $id',
      price: 25,
      isAvailable: true,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
    sellerName: 'أسرة $id',
    quantity: quantity,
  );
}

ProductPresentation productPresentationForTest({int id = 1}) {
  return ProductPresentation(
    product: Product(
      id: id,
      sellerId: 1,
      name: 'منتج $id',
      price: 10,
      isAvailable: true,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
    sellerName: 'بائع $id',
  );
}
