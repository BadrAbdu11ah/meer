import 'dart:async';

import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/order_stream_service.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given order stream subscriptions for authenticated users', (
    sessionBuilder,
    endpoints,
  ) {
    late MeerUserProfile customer;
    late TestSessionBuilder customerSession;
    late MeerUserProfile seller;
    late TestSessionBuilder sellerSession;
    late MeerUserProfile unrelated;
    late TestSessionBuilder unrelatedSession;
    late Product product;

    Future<(MeerUserProfile, TestSessionBuilder)> createUser({
      required String phone,
      bool isSeller = false,
    }) async {
      final session = sessionBuilder.build();
      final authUser = await const AuthUsers().create(session);

      final profile = await MeerUserProfile.db.insertRow(
        session,
        MeerUserProfile(
          authUserId: authUser.id,
          fullName: isSeller ? 'أسرة بائعة' : 'عميل اختبار',
          phone: phone,
          role: isSeller ? 'seller' : 'customer',
          isSeller: isSeller,
          storeName: isSeller ? 'متجر الاختبار' : null,
          storeAddress: isSeller ? 'حي الاختبار، المدينة المنورة' : null,
          storeCity: isSeller ? MeerCity.madinah : null,
          offersDelivery: false,
          deliveryFee: 0,
          createdAt: DateTime.now().toUtc(),
        ),
      );

      await PhoneAuthAccount.db.insertRow(
        session,
        PhoneAuthAccount(
          authUserId: authUser.id,
          phone: phone.trim(),
          createdAt: DateTime.now().toUtc(),
        ),
      );

      final authenticated = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          authUser.id.toString(),
          {},
        ),
      );

      return (profile, authenticated);
    }

    Future<void> waitUntilSubscribed(
      int profileId,
      Completer<void> probeReceived,
    ) async {
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      final channel = OrderStreamService.channelForProfile(profileId);
      while (!probeReceived.isCompleted) {
        if (DateTime.now().isAfter(deadline)) {
          throw TimeoutException(
            'Order stream subscription for profile $profileId did not become ready.',
          );
        }

        await sessionBuilder.build().messages.postMessage(
          channel,
          OrderStreamEvent(
            type: 'probe',
            orderId: -1,
            status: 'probe',
            updatedAt: DateTime.now().toUtc(),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    }

    // الهاتف يجب أن يكون فريدًا لأن PhoneAuthAccount.phone قيد
    // فريد، والـ setUp يعيد إنشاء المستخدمين قبل كل اختبار دون
    // تراجع عن قاعدة البيانات.
    var phoneSequence = 0;
    String nextPhone() => '9665${(++phoneSequence).toString().padLeft(8, '0')}';

    setUp(() async {
      final createdSeller = await createUser(
        phone: nextPhone(),
        isSeller: true,
      );
      seller = createdSeller.$1;
      sellerSession = createdSeller.$2;

      final createdCustomer = await createUser(phone: nextPhone());
      customer = createdCustomer.$1;
      customerSession = createdCustomer.$2;

      final createdUnrelated = await createUser(phone: nextPhone());
      unrelated = createdUnrelated.$1;
      unrelatedSession = createdUnrelated.$2;

      product = await Product.db.insertRow(
        sessionBuilder.build(),
        Product(
          sellerId: seller.id!,
          name: 'معمول',
          price: 35,
          isAvailable: true,
          createdAt: DateTime.now().toUtc(),
        ),
      );
    });

    tearDown(() async {
      final session = sessionBuilder.build();

      // Find all orders placed by the customer in this test run.
      final orders = await OrderInfo.db.find(
        session,
        where: (t) => t.customerId.equals(customer.id!),
      );
      final orderIds = orders.map((o) => o.id!).toSet();

      if (orderIds.isNotEmpty) {
        // Delete chat messages referencing these orders' conversations.
        final conversations = await OrderConversation.db.find(
          session,
          where: (t) => t.orderId.inSet(orderIds),
        );
        final conversationIds = conversations.map((c) => c.id!).toSet();
        if (conversationIds.isNotEmpty) {
          await ChatMessage.db.deleteWhere(
            session,
            where: (t) => t.conversationId.inSet(conversationIds),
          );
        }

        // Delete order conversations.
        await OrderConversation.db.deleteWhere(
          session,
          where: (t) => t.orderId.inSet(orderIds),
        );

        // Delete order items.
        await OrderItem.db.deleteWhere(
          session,
          where: (t) => t.orderId.inSet(orderIds),
        );

        // Delete orders.
        await OrderInfo.db.deleteWhere(
          session,
          where: (t) => t.customerId.equals(customer.id!),
        );
      }

      // Delete the product.
      await Product.db.deleteRow(session, product);

      // Delete user profiles (order: customer and unrelated first, then seller
      // since product FK to seller is already removed).
      await MeerUserProfile.db.deleteRow(session, customer);
      await MeerUserProfile.db.deleteRow(session, unrelated);
      await MeerUserProfile.db.deleteRow(session, seller);

      // Delete authentication users and their related auth records.
      await const AuthUsers().delete(
        session,
        authUserId: customer.authUserId!,
      );

      await const AuthUsers().delete(
        session,
        authUserId: unrelated.authUserId!,
      );

      await const AuthUsers().delete(
        session,
        authUserId: seller.authUserId!,
      );
    });

    test(
      'when creating an order then customer and seller receive the created event and unrelated profiles receive nothing',
      () async {
        final customerProbe = Completer<void>();
        final sellerProbe = Completer<void>();
        final unrelatedProbe = Completer<void>();
        final customerCreated = Completer<OrderStreamEvent>();
        final sellerCreated = Completer<OrderStreamEvent>();
        final unrelatedEvents = <OrderStreamEvent>[];

        final customerSub = endpoints.order
            .watchMyOrderUpdates(customerSession)
            .listen((event) {
              if (event.type == 'probe' && !customerProbe.isCompleted) {
                customerProbe.complete();
                return;
              }
              if (!customerCreated.isCompleted) {
                customerCreated.complete(event);
              }
            });

        final sellerSub = endpoints.order
            .watchMyOrderUpdates(sellerSession)
            .listen((event) {
              if (event.type == 'probe' && !sellerProbe.isCompleted) {
                sellerProbe.complete();
                return;
              }
              if (!sellerCreated.isCompleted) {
                sellerCreated.complete(event);
              }
            });

        final unrelatedSub = endpoints.order
            .watchMyOrderUpdates(unrelatedSession)
            .listen((event) {
              if (event.type == 'probe' && !unrelatedProbe.isCompleted) {
                unrelatedProbe.complete();
                return;
              }
              unrelatedEvents.add(event);
            });

        try {
          await Future.wait([
            waitUntilSubscribed(customer.id!, customerProbe),
            waitUntilSubscribed(seller.id!, sellerProbe),
            waitUntilSubscribed(unrelated.id!, unrelatedProbe),
          ]);

          final createdOrder = await endpoints.order.createOrder(
            customerSession,
            [OrderItemRequest(productId: product.id!, quantity: 1)],
            null,
            null,
            null,
            'pickup',
          );

          final customerEvent = await customerCreated.future.timeout(
            const Duration(seconds: 5),
          );
          final sellerEvent = await sellerCreated.future.timeout(
            const Duration(seconds: 5),
          );

          expect(customerEvent.type, 'created');
          expect(customerEvent.orderId, createdOrder.id);
          expect(customerEvent.status, 'pending');

          expect(sellerEvent.type, 'created');
          expect(sellerEvent.orderId, createdOrder.id);
          expect(sellerEvent.status, 'pending');

          await flushEventQueue();
          expect(unrelatedEvents, isEmpty);
        } finally {
          await customerSub.cancel();
          await sellerSub.cancel();
          await unrelatedSub.cancel();
        }
      },
    );

    test(
      'when order status transitions occur then both customer and seller receive status_changed events',
      () async {
        final order = await endpoints.order.createOrder(
          customerSession,
          [OrderItemRequest(productId: product.id!, quantity: 1)],
          null,
          null,
          null,
          'pickup',
        );

        final customerProbe = Completer<void>();
        final sellerProbe = Completer<void>();
        final customerEvents = <OrderStreamEvent>[];
        final sellerEvents = <OrderStreamEvent>[];
        final customerCompleted = Completer<void>();
        final sellerCompleted = Completer<void>();

        final customerSub = endpoints.order
            .watchMyOrderUpdates(customerSession)
            .listen((event) {
              if (event.type == 'probe' && !customerProbe.isCompleted) {
                customerProbe.complete();
                return;
              }
              customerEvents.add(event);
              if (customerEvents.length == 3 &&
                  !customerCompleted.isCompleted) {
                customerCompleted.complete();
              }
            });

        final sellerSub = endpoints.order
            .watchMyOrderUpdates(sellerSession)
            .listen((event) {
              if (event.type == 'probe' && !sellerProbe.isCompleted) {
                sellerProbe.complete();
                return;
              }
              sellerEvents.add(event);
              if (sellerEvents.length == 3 && !sellerCompleted.isCompleted) {
                sellerCompleted.complete();
              }
            });

        try {
          await Future.wait([
            waitUntilSubscribed(customer.id!, customerProbe),
            waitUntilSubscribed(seller.id!, sellerProbe),
          ]);

          await endpoints.order.acceptMyOrder(sellerSession, order.id!);
          await endpoints.order.markMyOrderReady(sellerSession, order.id!);
          await endpoints.order.markMyOrderCompleted(sellerSession, order.id!);

          await Future.wait([
            customerCompleted.future.timeout(const Duration(seconds: 5)),
            sellerCompleted.future.timeout(const Duration(seconds: 5)),
          ]);

          expect(
            customerEvents.map((e) => (e.type, e.orderId, e.status)),
            [
              ('status_changed', order.id, 'preparing'),
              ('status_changed', order.id, 'ready'),
              ('status_changed', order.id, 'completed'),
            ],
          );
          expect(
            sellerEvents.map((e) => (e.type, e.orderId, e.status)),
            [
              ('status_changed', order.id, 'preparing'),
              ('status_changed', order.id, 'ready'),
              ('status_changed', order.id, 'completed'),
            ],
          );
        } finally {
          await customerSub.cancel();
          await sellerSub.cancel();
        }
      },
    );

    test(
      'when customer cancels an order then both participants receive cancelled status_changed event',
      () async {
        final order = await endpoints.order.createOrder(
          customerSession,
          [OrderItemRequest(productId: product.id!, quantity: 1)],
          null,
          null,
          null,
          'pickup',
        );

        final customerProbe = Completer<void>();
        final sellerProbe = Completer<void>();
        final customerCancelled = Completer<OrderStreamEvent>();
        final sellerCancelled = Completer<OrderStreamEvent>();

        final customerSub = endpoints.order
            .watchMyOrderUpdates(customerSession)
            .listen((event) {
              if (event.type == 'probe' && !customerProbe.isCompleted) {
                customerProbe.complete();
                return;
              }
              if (!customerCancelled.isCompleted) {
                customerCancelled.complete(event);
              }
            });

        final sellerSub = endpoints.order
            .watchMyOrderUpdates(sellerSession)
            .listen((event) {
              if (event.type == 'probe' && !sellerProbe.isCompleted) {
                sellerProbe.complete();
                return;
              }
              if (!sellerCancelled.isCompleted) {
                sellerCancelled.complete(event);
              }
            });

        try {
          await Future.wait([
            waitUntilSubscribed(customer.id!, customerProbe),
            waitUntilSubscribed(seller.id!, sellerProbe),
          ]);

          await endpoints.order.cancelMyOrder(customerSession, order.id!);

          final customerEvent = await customerCancelled.future.timeout(
            const Duration(seconds: 5),
          );
          final sellerEvent = await sellerCancelled.future.timeout(
            const Duration(seconds: 5),
          );

          expect(customerEvent.type, 'status_changed');
          expect(customerEvent.orderId, order.id);
          expect(customerEvent.status, 'cancelled');

          expect(sellerEvent.type, 'status_changed');
          expect(sellerEvent.orderId, order.id);
          expect(sellerEvent.status, 'cancelled');
        } finally {
          await customerSub.cancel();
          await sellerSub.cancel();
        }
      },
    );

    test(
      'when order creation or status transition fails then no stream events are published',
      () async {
        final customerProbe = Completer<void>();
        final sellerProbe = Completer<void>();
        final customerEvents = <OrderStreamEvent>[];
        final sellerEvents = <OrderStreamEvent>[];

        final customerSub = endpoints.order
            .watchMyOrderUpdates(customerSession)
            .listen((event) {
              if (event.type == 'probe' && !customerProbe.isCompleted) {
                customerProbe.complete();
                return;
              }
              customerEvents.add(event);
            });

        final sellerSub = endpoints.order
            .watchMyOrderUpdates(sellerSession)
            .listen((event) {
              if (event.type == 'probe' && !sellerProbe.isCompleted) {
                sellerProbe.complete();
                return;
              }
              sellerEvents.add(event);
            });

        try {
          await Future.wait([
            waitUntilSubscribed(customer.id!, customerProbe),
            waitUntilSubscribed(seller.id!, sellerProbe),
          ]);

          // Invalid order creation (delivery when seller does not offer delivery)
          await expectLater(
            endpoints.order.createOrder(
              customerSession,
              [OrderItemRequest(productId: product.id!, quantity: 1)],
              'حي الاختبار',
              null,
              null,
              'delivery',
            ),
            throwsA(isA<MeerException>()),
          );

          // Invalid status transition (non-existent order)
          await expectLater(
            endpoints.order.acceptMyOrder(sellerSession, 999999),
            throwsA(isA<MeerException>()),
          );

          await flushEventQueue();
          expect(customerEvents, isEmpty);
          expect(sellerEvents, isEmpty);
        } finally {
          await customerSub.cancel();
          await sellerSub.cancel();
        }
      },
    );

    test(
      'when an unauthenticated user subscribes then watchMyOrderUpdates rejects access',
      () async {
        final unauthenticated = sessionBuilder.copyWith(
          authentication: AuthenticationOverride.unauthenticated(),
        );

        await expectLater(
          endpoints.order.watchMyOrderUpdates(unauthenticated).first,
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
      },
    );

    test(
      'when posting directly to another profile channel then isolated profile receives nothing',
      () async {
        final unrelatedProbe = Completer<void>();
        final unrelatedEvents = <OrderStreamEvent>[];

        final unrelatedSub = endpoints.order
            .watchMyOrderUpdates(unrelatedSession)
            .listen((event) {
              if (event.type == 'probe' && !unrelatedProbe.isCompleted) {
                unrelatedProbe.complete();
                return;
              }
              unrelatedEvents.add(event);
            });

        try {
          await waitUntilSubscribed(unrelated.id!, unrelatedProbe);

          await sessionBuilder.build().messages.postMessage(
            OrderStreamService.channelForProfile(customer.id!),
            OrderStreamEvent(
              type: 'created',
              orderId: 777,
              status: 'pending',
              updatedAt: DateTime.now().toUtc(),
            ),
          );

          await flushEventQueue();
          expect(unrelatedEvents, isEmpty);
        } finally {
          await unrelatedSub.cancel();
        }
      },
    );
  }, rollbackDatabase: RollbackDatabase.disabled);
}
