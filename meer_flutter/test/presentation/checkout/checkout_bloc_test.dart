import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/presentation/cart/models/cart_item.dart';
import 'package:meer_flutter/presentation/checkout/bloc/checkout_bloc.dart';
import 'package:meer_flutter/repository/order_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

class _FakeSellerRepository extends Fake implements SellerRepository {
  late SellerPublicInfo seller;
  late MeerUserProfile profile;

  int locationUpdateCalls = 0;

  bool throwLocationUpdateException = false;
  Completer<void>? locationUpdateCompleted;

  Either<Failure, MeerUserProfile> locationUpdateResult = Left(
    ServerFailure('تعذر حفظ الموقع'),
  );

  @override
  Future<Either<Failure, SellerPublicInfo>> getPublicSellerInfo({
    required int sellerId,
  }) async {
    return Right(seller);
  }

  @override
  Future<Either<Failure, MeerUserProfile>> getMyProfile() async {
    return Right(profile);
  }

  @override
  Future<Either<Failure, MeerUserProfile>> updateMyDeliveryLocation({
    required String address,
    required double latitude,
    required double longitude,
  }) async {
    locationUpdateCalls++;

    try {
      if (throwLocationUpdateException) {
        throw Exception('Location update failed');
      }

      return locationUpdateResult;
    } finally {
      locationUpdateCompleted?.complete();
    }
  }
}

class _FakeLocationService extends Fake implements LocationService {}

void main() {
  late _FakeSellerRepository sellerRepository;
  late List<
    ({
      List<OrderItemRequest> items,
      String? address,
      double? latitude,
      double? longitude,
      String method,
    })
  >
  createCalls;
  late bool failOrderCreation;
  late CheckoutBloc bloc;

  setUp(() {
    sellerRepository = _FakeSellerRepository()
      ..seller = SellerPublicInfo(
        sellerId: 9,
        storeName: 'أسرة تجريبية',
        offersDelivery: true,
        deliveryFee: 10,
      )
      ..profile = _profile();

    createCalls = [];
    failOrderCreation = false;

    final orderRepository = OrderRepository(
      createOrderCall:
          (
            items,
            address,
            latitude,
            longitude,
            method,
          ) async {
            createCalls.add((
              items: items,
              address: address,
              latitude: latitude,
              longitude: longitude,
              method: method,
            ));

            if (failOrderCreation) {
              throw Exception('Order creation failed');
            }

            return _createdOrder();
          },
    );

    bloc = CheckoutBloc(
      orderRepository,
      sellerRepository,
      _FakeLocationService(),
    );
  });

  tearDown(() => bloc.close());

  Future<CheckoutReady> startCheckout() async {
    final readyFuture = bloc.stream.firstWhere(
      (state) => state is CheckoutReady,
    );

    bloc.add(const CheckoutEvent.started(sellerId: 9));

    return await readyFuture as CheckoutReady;
  }

  /// يزامن حالة ربط الهاتف كما تفعل الشاشة من PhoneLinkBloc.
  Future<void> syncPhoneLink({
    required bool ready,
    required bool phoneLinked,
  }) async {
    bloc.add(
      CheckoutEvent.phoneLinkStatusChanged(
        ready: ready,
        phoneLinked: phoneLinked,
      ),
    );
    await pumpEventQueue();
  }

  Future<CheckoutState> submit({
    required List<CartItem> items,
    String? address,
    double? latitude,
    double? longitude,
  }) {
    final resultFuture = bloc.stream.firstWhere(
      (state) =>
          state is CheckoutSuccess ||
          (state is CheckoutReady && state.errorMessage != null),
    );

    bloc.add(
      CheckoutEvent.submitted(
        items: items,
        deliveryAddress: address,
        latitude: latitude,
        longitude: longitude,
      ),
    );

    return resultFuture;
  }

  test('unlinked phone prevents order creation', () async {
    await startCheckout();

    // الملف الشخصي يحمل رقمًا بصيغة صحيحة، لكن PhoneLinkBloc
    // لم يزامن بعد أي حالة ربط — الطلب مرفوض.
    await syncPhoneLink(ready: true, phoneLinked: false);

    final state = await submit(items: [_cartItem()]);

    expect(state, isA<CheckoutReady>());
    expect(
      (state as CheckoutReady).errorMessage,
      'يجب توثيق رقم هاتفك قبل تأكيد الطلب.',
    );
    expect(createCalls, isEmpty);
  });

  test('pickup order succeeds without saving delivery location', () async {
    await startCheckout();
    await syncPhoneLink(ready: true, phoneLinked: true);

    final state = await submit(items: [_cartItem()]);

    expect(state, isA<CheckoutSuccess>());
    expect(createCalls, hasLength(1));
    expect(createCalls.single.method, 'pickup');
    expect(createCalls.single.address, isNull);
    expect(createCalls.single.latitude, isNull);
    expect(createCalls.single.longitude, isNull);
    expect(sellerRepository.locationUpdateCalls, 0);

    expect(createCalls.single.items.single.productId, 3);
    expect(createCalls.single.items.single.quantity, 2);
  });

  test(
    'delivery remains successful when saving location returns failure',
    () async {
      await startCheckout();
      await syncPhoneLink(ready: true, phoneLinked: true);

      final methodFuture = bloc.stream.firstWhere(
        (state) =>
            state is CheckoutReady && state.fulfillmentMethod == 'delivery',
      );

      bloc.add(
        const CheckoutEvent.fulfillmentMethodChanged(method: 'delivery'),
      );

      await methodFuture;

      final state = await submit(
        items: [_cartItem()],
        address: 'المدينة المنورة، حي التجربة',
        latitude: 24.47,
        longitude: 39.61,
      );

      expect(state, isA<CheckoutSuccess>());
      expect(createCalls.single.method, 'delivery');
      expect(
        createCalls.single.address,
        'المدينة المنورة، حي التجربة',
      );
      expect(createCalls.single.latitude, 24.47);
      expect(createCalls.single.longitude, 39.61);
      expect(sellerRepository.locationUpdateCalls, 1);
    },
  );

  test('delivery without address prevents order creation', () async {
    await startCheckout();
    await syncPhoneLink(ready: true, phoneLinked: true);

    final methodFuture = bloc.stream.firstWhere(
      (state) =>
          state is CheckoutReady && state.fulfillmentMethod == 'delivery',
    );

    bloc.add(
      const CheckoutEvent.fulfillmentMethodChanged(method: 'delivery'),
    );

    await methodFuture;

    final state = await submit(items: [_cartItem()]);

    expect(state, isA<CheckoutReady>());
    expect(
      (state as CheckoutReady).errorMessage,
      'يرجى إدخال عنوان التوصيل.',
    );
    expect(createCalls, isEmpty);
  });

  test('order creation failure returns ready state with an error', () async {
    failOrderCreation = true;

    await startCheckout();
    await syncPhoneLink(ready: true, phoneLinked: true);

    final state = await submit(items: [_cartItem()]);

    expect(state, isA<CheckoutReady>());
    expect((state as CheckoutReady).errorMessage, isNotNull);
    expect(createCalls, hasLength(1));
    expect(sellerRepository.locationUpdateCalls, 0);
  });

  test(
    'delivery remains successful when saving location throws exception',
    () async {
      await startCheckout();
      await syncPhoneLink(ready: true, phoneLinked: true);

      final methodFuture = bloc.stream.firstWhere(
        (state) =>
            state is CheckoutReady && state.fulfillmentMethod == 'delivery',
      );

      bloc.add(
        const CheckoutEvent.fulfillmentMethodChanged(method: 'delivery'),
      );

      await methodFuture;

      sellerRepository
        ..throwLocationUpdateException = true
        ..locationUpdateCompleted = Completer<void>();

      final state = await submit(
        items: [_cartItem()],
        address: 'المدينة المنورة، حي التجربة',
        latitude: 24.47,
        longitude: 39.61,
      );

      await sellerRepository.locationUpdateCompleted!.future;
      await Future<void>.delayed(Duration.zero);

      expect(state, isA<CheckoutSuccess>());
      expect(bloc.state, isA<CheckoutSuccess>());
      expect(sellerRepository.locationUpdateCalls, 1);
      expect(createCalls, hasLength(1));
    },
  );
}

MeerUserProfile _profile({
  String phone = '966501234567',
}) {
  return MeerUserProfile(
    authUserId: UuidValue.fromString(
      '00000000-0000-4000-8000-000000000001',
    ),
    fullName: 'مستخدم الاختبار',
    phone: phone,
    role: 'customer',
    address: 'عنوان محفوظ',
    latitude: 24.47,
    longitude: 39.61,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

CartItem _cartItem({
  int? productId = 3,
  int quantity = 2,
}) {
  return CartItem(
    product: Product(
      id: productId,
      sellerId: 9,
      name: 'منتج تجريبي',
      price: 25,
      isAvailable: true,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
    sellerName: 'أسرة تجريبية',
    quantity: quantity,
  );
}

OrderInfo _createdOrder() {
  return OrderInfo(
    id: 100,
    customerId: 1,
    sellerId: 9,
    status: 'pending',
    totalAmount: 50,
    fulfillmentMethod: 'pickup',
    createdAt: DateTime.utc(2026, 1, 1),
  );
}
