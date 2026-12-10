import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/seller_products/bloc/seller_products_bloc.dart';
import 'package:meer_flutter/repository/product_repository.dart';

void main() {
  test(
    'availability failure preserves products and clears its busy ID',
    () async {
      final product = Product(
        id: 5,
        sellerId: 9,
        name: 'منتج تجريبي',
        price: 12,
        isAvailable: true,
        createdAt: DateTime.utc(2026),
      );
      final pending = Completer<Either<Failure, bool>>();
      final repository = _ProductRepository(product, pending.future);
      final bloc = SellerProductsBloc(repository);
      final loaded = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          loaded: (_, _, _, _, _, _) => true,
          orElse: () => false,
        ),
      );

      bloc.add(const SellerProductsEvent.started());
      await loaded;

      final updating = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          loaded: (_, updatingIds, _, _, _, _) =>
              updatingIds.contains(product.id),
          orElse: () => false,
        ),
      );
      bloc.add(
        SellerProductsEvent.availabilityChanged(
          productId: product.id!,
          isAvailable: false,
        ),
      );
      final updatingState = await updating;
      expect(
        updatingState.maybeWhen(
          loaded: (products, _, _, _, _, _) => products,
          orElse: () => null,
        ),
        [product],
      );

      final failed = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          loaded: (_, updatingIds, message, _, _, _) =>
              !updatingIds.contains(product.id) && message != null,
          orElse: () => false,
        ),
      );
      pending.complete(
        const Left(
          ServerFailure(
            'لا يمكن تحديث المنتج الآن.',
            code: 'PRODUCT_NOT_FOUND',
          ),
        ),
      );
      final failedState = await failed;

      failedState.maybeWhen(
        loaded: (products, updatingIds, message, _, _, _) {
          expect(products, [product]);
          expect(updatingIds, isEmpty);
          expect(message, 'لا يمكن تحديث المنتج الآن.');
        },
        orElse: () => fail('Expected loaded state after availability failure.'),
      );
      await bloc.close();
    },
  );
}

class _ProductRepository extends ProductRepository {
  _ProductRepository(this.product, this.toggleResult);

  final Product product;
  final Future<Either<Failure, bool>> toggleResult;

  @override
  Future<Either<Failure, ProductPage>> getMyProducts({
    int limit = 20,
    int offset = 0,
  }) async {
    return Right(
      ProductPage(
        items: [product],
        hasMore: false,
        nextOffset: null,
      ),
    );
  }

  @override
  Future<Either<Failure, bool>> toggleProductAvailability({
    required int productId,
    required bool isAvailable,
  }) {
    return toggleResult;
  }
}
