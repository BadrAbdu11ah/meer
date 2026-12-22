import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/presentation/cart/bloc/cart_bloc.dart';
import 'package:meer_flutter/presentation/favorites/bloc/favorites_bloc.dart';

import '../support/cart_favorites_test_fakes.dart';
import '../support/chat_test_fakes.dart';

void main() {
  group('CartBloc reset', () {
    test('clears items, message, and loading state', () async {
      final repository = FakeCartRepository()
        ..clearCartResult = const Left(ServerFailure('فشل إفراغ السلة.'));
      final bloc = CartBloc(repository);

      final loaded = waitForState(
        bloc.stream,
        (state) => state.items.isNotEmpty,
      );
      bloc.add(const CartEvent.loadRequested());
      await _until(() => repository.getMyCartCalls == 1);
      repository.completeRequest(0, Right([cartItemForTest()]));
      await loaded;

      final messaged = waitForState(
        bloc.stream,
        (state) => state.message != null,
      );
      bloc.add(const CartEvent.cleared());
      await messaged;
      expect(bloc.state.items, hasLength(1));
      expect(bloc.state.message, isNotNull);

      final reset = waitForState(
        bloc.stream,
        (state) =>
            state.items.isEmpty && state.message == null && !state.isLoading,
      );
      bloc.add(const CartEvent.reset());
      await reset;

      expect(bloc.state.items, isEmpty);
      expect(bloc.state.message, isNull);
      expect(bloc.state.isLoading, isFalse);
      await bloc.close();
    });

    test('ignores a pending result from the previous generation', () async {
      final repository = FakeCartRepository();
      final bloc = CartBloc(repository);

      bloc.add(const CartEvent.loadRequested());
      await _until(() => repository.getMyCartCalls == 1);

      final reset = waitForState(
        bloc.stream,
        (state) => !state.isLoading,
      );
      bloc.add(const CartEvent.reset());
      await reset;

      repository.completeRequest(
        0,
        Right([cartItemForTest(id: 7)]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(bloc.state.items, isEmpty);
      expect(bloc.state.isLoading, isFalse);
      await bloc.close();
    });

    test(
      'a new load after reset succeeds while the old request is pending',
      () async {
        final repository = FakeCartRepository();
        final bloc = CartBloc(repository);

        bloc.add(const CartEvent.loadRequested());
        await _until(() => repository.getMyCartCalls == 1);

        final reset = waitForState(
          bloc.stream,
          (state) => !state.isLoading && state.items.isEmpty,
        );
        bloc.add(const CartEvent.reset());
        await reset;

        bloc.add(const CartEvent.loadRequested());
        await _until(() => repository.getMyCartCalls == 2);

        repository.completeRequest(
          1,
          Right([cartItemForTest(id: 2)]),
        );
        final loaded = waitForState(
          bloc.stream,
          (state) => state.items.isNotEmpty && !state.isLoading,
        );
        await loaded;
        expect(bloc.state.items.single.product.id, 2);

        // نتيجة الطلب الأول (الحساب السابق) يجب ألا تستبدل الحالة.
        repository.completeRequest(
          0,
          Right([cartItemForTest(id: 1)]),
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));

        expect(bloc.state.items.single.product.id, 2);
        await bloc.close();
      },
    );
  });

  group('FavoritesBloc reset', () {
    test('clears products, message, and loading state', () async {
      final repository = FakeFavoritesRepository()
        ..clearFavoritesResult = const Left(
          ServerFailure('فشل إفراغ المفضلة.'),
        );
      final bloc = FavoritesBloc(repository);

      final loaded = waitForState(
        bloc.stream,
        (state) => state.products.isNotEmpty,
      );
      bloc.add(const FavoritesEvent.loadRequested());
      await _until(() => repository.getMyFavoritesCalls == 1);
      repository.completeRequest(
        0,
        Right([productPresentationForTest()]),
      );
      await loaded;

      final messaged = waitForState(
        bloc.stream,
        (state) => state.message != null,
      );
      bloc.add(const FavoritesEvent.cleared());
      await messaged;
      expect(bloc.state.products, hasLength(1));
      expect(bloc.state.message, isNotNull);

      final reset = waitForState(
        bloc.stream,
        (state) =>
            state.products.isEmpty && state.message == null && !state.isLoading,
      );
      bloc.add(const FavoritesEvent.reset());
      await reset;

      expect(bloc.state.products, isEmpty);
      expect(bloc.state.message, isNull);
      expect(bloc.state.isLoading, isFalse);
      await bloc.close();
    });

    test('ignores a pending result from the previous generation', () async {
      final repository = FakeFavoritesRepository();
      final bloc = FavoritesBloc(repository);

      bloc.add(const FavoritesEvent.loadRequested());
      await _until(() => repository.getMyFavoritesCalls == 1);

      final reset = waitForState(
        bloc.stream,
        (state) => !state.isLoading,
      );
      bloc.add(const FavoritesEvent.reset());
      await reset;

      repository.completeRequest(
        0,
        Right([productPresentationForTest(id: 7)]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(bloc.state.products, isEmpty);
      expect(bloc.state.isLoading, isFalse);
      await bloc.close();
    });

    test(
      'a new load after reset succeeds while the old request is pending',
      () async {
        final repository = FakeFavoritesRepository();
        final bloc = FavoritesBloc(repository);

        bloc.add(const FavoritesEvent.loadRequested());
        await _until(() => repository.getMyFavoritesCalls == 1);

        final reset = waitForState(
          bloc.stream,
          (state) => !state.isLoading && state.products.isEmpty,
        );
        bloc.add(const FavoritesEvent.reset());
        await reset;

        bloc.add(const FavoritesEvent.loadRequested());
        await _until(() => repository.getMyFavoritesCalls == 2);

        repository.completeRequest(
          1,
          Right([productPresentationForTest(id: 2)]),
        );
        final loaded = waitForState(
          bloc.stream,
          (state) => state.products.isNotEmpty && !state.isLoading,
        );
        await loaded;
        expect(bloc.state.products.single.product.id, 2);

        // نتيجة الطلب الأول (الحساب السابق) يجب ألا تستبدل الحالة.
        repository.completeRequest(
          0,
          Right([productPresentationForTest(id: 1)]),
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));

        expect(bloc.state.products.single.product.id, 2);
        await bloc.close();
      },
    );
  });
}

/// ينتظر حتى يتحقق الشرط أو تنتهي مهلة قصيرة.
Future<void> _until(bool Function() condition) async {
  for (var i = 0; i < 200 && !condition(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
}
