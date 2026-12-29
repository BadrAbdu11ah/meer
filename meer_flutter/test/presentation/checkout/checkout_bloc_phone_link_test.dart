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
  @override
  Future<Either<Failure, SellerPublicInfo>> getPublicSellerInfo({
    required int sellerId,
  }) async {
    return Right(
      SellerPublicInfo(
        sellerId: sellerId,
        storeName: 'أسرة تجريبية',
        offersDelivery: true,
        deliveryFee: 10,
      ),
    );
  }

  @override
  Future<Either<Failure, MeerUserProfile>> getMyProfile() async {
    return Right(
      MeerUserProfile(
        authUserId: UuidValue.fromString(
          '00000000-0000-4000-8000-000000000001',
        ),
        fullName: 'مستخدم الاختبار',
        // رقم صالح في الملف لا يثبت التوثيق؛ يجب أن تأتي الحالة
        // من PhoneLinkBloc فقط.
        phone: '966501234567',
        role: 'customer',
        createdAt: DateTime.utc(2026, 1, 1),
      ),
    );
  }
}

class _FakeLocationService extends Fake implements LocationService {}

void main() {
  late int createCalls;
  late CheckoutBloc bloc;

  setUp(() {
    createCalls = 0;

    final orderRepository = OrderRepository(
      createOrderCall: (items, address, latitude, longitude, method) async {
        createCalls++;
        return OrderInfo(
          id: 100,
          customerId: 1,
          sellerId: 9,
          status: 'pending',
          totalAmount: 50,
          fulfillmentMethod: 'pickup',
          createdAt: DateTime.utc(2026, 1, 1),
        );
      },
    );

    bloc = CheckoutBloc(
      orderRepository,
      _FakeSellerRepository(),
      _FakeLocationService(),
    );
  });

  tearDown(() => bloc.close());

  /// يفتح Checkout حتى يصل ready دون أي مزامنة لحالة الهاتف.
  Future<CheckoutReady> startCheckout() async {
    final readyFuture = bloc.stream.firstWhere(
      (state) => state is CheckoutReady,
    );

    bloc.add(const CheckoutEvent.started(sellerId: 9));

    return await readyFuture as CheckoutReady;
  }

  Future<CheckoutState> submit() {
    final resultFuture = bloc.stream.firstWhere(
      (state) =>
          state is CheckoutSuccess ||
          (state is CheckoutReady && state.errorMessage != null),
    );

    bloc.add(
      CheckoutEvent.submitted(
        items: [_cartItem()],
        deliveryAddress: null,
        latitude: null,
        longitude: null,
      ),
    );

    return resultFuture;
  }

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

  test(
    'order creation is blocked before any phone link status is synced',
    () async {
      final ready = await startCheckout();

      // الافتراضي بعد التهيئة: الحالة غير مؤكدة رغم أن الملف
      // الشخصي يحمل رقمًا سعوديًا صالحًا.
      expect(ready.phoneLinkReady, isFalse);
      expect(ready.isPhoneLinked, isFalse);

      final state = await submit();

      expect(state, isA<CheckoutReady>());
      expect(
        (state as CheckoutReady).errorMessage,
        'يجب توثيق رقم هاتفك قبل تأكيد الطلب.',
      );
      expect(createCalls, 0);
    },
  );

  test(
    'order creation is blocked when phoneLinked is false after sync',
    () async {
      await startCheckout();
      await syncPhoneLink(ready: true, phoneLinked: false);

      final ready = bloc.state as CheckoutReady;
      expect(ready.phoneLinkReady, isTrue);
      expect(ready.isPhoneLinked, isFalse);

      final state = await submit();

      expect(state, isA<CheckoutReady>());
      expect(
        (state as CheckoutReady).errorMessage,
        'يجب توثيق رقم هاتفك قبل تأكيد الطلب.',
      );
      expect(createCalls, 0);
    },
  );

  test(
    'order creation is blocked when the link status is not confirmed '
    '(ready=false), even if phoneLinked was reported true',
    () async {
      await startCheckout();
      await syncPhoneLink(ready: false, phoneLinked: true);

      final state = await submit();

      expect(state, isA<CheckoutReady>());
      expect(createCalls, 0);
    },
  );

  test(
    'order creation proceeds once phoneLinked is confirmed',
    () async {
      await startCheckout();
      await syncPhoneLink(ready: true, phoneLinked: true);

      final state = await submit();

      expect(state, isA<CheckoutSuccess>());
      expect(createCalls, 1);
    },
  );

  test(
    'phone link status updates are reflected in the ready state',
    () async {
      await startCheckout();

      await syncPhoneLink(ready: true, phoneLinked: true);

      var ready = bloc.state as CheckoutReady;
      expect(ready.phoneLinkReady, isTrue);
      expect(ready.isPhoneLinked, isTrue);

      // عودة إلى غير مرتبط (مثلًا بعد استرداد فاشل) تعيد المنع.
      await syncPhoneLink(ready: true, phoneLinked: false);

      ready = bloc.state as CheckoutReady;
      expect(ready.phoneLinkReady, isTrue);
      expect(ready.isPhoneLinked, isFalse);

      final state = await submit();
      expect(state, isA<CheckoutReady>());
      expect(createCalls, 0);
    },
  );

  test(
    'identical phone link status does not emit a duplicate state',
    () async {
      await startCheckout();

      final emissions = <CheckoutState>[];
      final sub = bloc.stream.listen(emissions.add);

      await syncPhoneLink(ready: true, phoneLinked: true);
      await syncPhoneLink(ready: true, phoneLinked: true);

      expect(
        emissions.whereType<CheckoutReady>().where(
          (state) =>
              state.phoneLinkReady &&
              state.isPhoneLinked &&
              state.errorMessage == null,
        ),
        hasLength(1),
      );

      await sub.cancel();
    },
  );

  test(
    'phone link status events are ignored outside ready states',
    () async {
      await startCheckout();
      await syncPhoneLink(ready: true, phoneLinked: true);

      // النجاح ينقل الحالة إلى success؛ مزامنة لاحقة لا تفسدها.
      final successFuture = bloc.stream.firstWhere(
        (state) => state is CheckoutSuccess,
      );

      bloc.add(
        CheckoutEvent.submitted(
          items: [_cartItem()],
          deliveryAddress: null,
          latitude: null,
          longitude: null,
        ),
      );

      await successFuture;
      expect(bloc.state, isA<CheckoutSuccess>());

      bloc.add(
        const CheckoutEvent.phoneLinkStatusChanged(
          ready: false,
          phoneLinked: false,
        ),
      );
      await pumpEventQueue();

      expect(bloc.state, isA<CheckoutSuccess>());
    },
  );
}

CartItem _cartItem() {
  return CartItem(
    product: Product(
      id: 3,
      sellerId: 9,
      name: 'منتج تجريبي',
      price: 25,
      isAvailable: true,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
    sellerName: 'أسرة تجريبية',
    quantity: 1,
  );
}
