import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/cart/bloc/cart_bloc.dart';
import 'package:meer_flutter/presentation/cart/models/cart_item.dart';
import 'package:meer_flutter/presentation/favorites/bloc/favorites_bloc.dart';
import 'package:meer_flutter/repository/cart_repository.dart';
import 'package:meer_flutter/repository/favorites_repository.dart';

void main() {
  test(
    'CartBloc displays the mapped repository message and clears loading',
    () async {
      final bloc = CartBloc(
        _FailingCartRepository(
          const ServerFailure(
            'المنتج لم يعد متاحًا.',
            code: 'PRODUCT_UNAVAILABLE',
          ),
        ),
      );
      final failed = bloc.stream.firstWhere((state) => state.message != null);

      bloc.add(const CartEvent.loadRequested());
      final state = await failed;

      expect(state.message, 'المنتج لم يعد متاحًا.');
      expect(state.isLoading, isFalse);
      await bloc.close();
    },
  );

  test(
    'FavoritesBloc displays the mapped repository message and clears loading',
    () async {
      final bloc = FavoritesBloc(
        _FailingFavoritesRepository(
          const ServerFailure('المنتج غير موجود.', code: 'PRODUCT_NOT_FOUND'),
        ),
      );
      final failed = bloc.stream.firstWhere((state) => state.message != null);

      bloc.add(const FavoritesEvent.loadRequested());
      final state = await failed;

      expect(state.message, 'المنتج غير موجود.');
      expect(state.isLoading, isFalse);
      await bloc.close();
    },
  );
}

class _FailingCartRepository extends CartRepository {
  _FailingCartRepository(this.failure);

  final Failure failure;

  @override
  Future<Either<Failure, List<CartItem>>> getMyCart() async {
    return Left(failure);
  }
}

class _FailingFavoritesRepository extends FavoritesRepository {
  _FailingFavoritesRepository(this.failure);

  final Failure failure;

  @override
  Future<Either<Failure, List<ProductPresentation>>> getMyFavorites() async {
    return Left(failure);
  }
}
