import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/generated/serverpod.dart';
import 'package:meer_server/src/future_calls/conversation_closure_future_call.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given a customer, seller, and order', (
    sessionBuilder,
    endpoints,
  ) {
    late TestSessionBuilder customerSession;
    late TestSessionBuilder sellerSession;
    late TestSessionBuilder unrelatedSession;
    late MeerUserProfile seller;
    late Product product;

    Future<OrderInfo> createPickupOrder() {
      return endpoints.order.createOrder(
        customerSession,
        [OrderItemRequest(productId: product.id!, quantity: 1)],
        null,
        null,
        null,
        'pickup',
      );
    }

    Future<(MeerUserProfile, TestSessionBuilder)> createUser({
      required String phone,
      required bool isSeller,
    }) async {
      final session = sessionBuilder.build();
      final authUser = await const AuthUsers().create(session);
      final profile = await MeerUserProfile.db.insertRow(
        session,
        MeerUserProfile(
          authUserId: authUser.id,
          fullName: isSeller ? 'بائعة تجريبية' : 'عميلة تجريبية',
          phone: phone,
          role: isSeller ? 'seller' : 'customer',
          isSeller: isSeller,
          storeName: isSeller ? 'أسرة الدردشة' : null,
          storeAddress: isSeller ? 'حي الاختبار' : null,
          storeCity: isSeller ? MeerCity.madinah : null,
          offersDelivery: isSeller,
          deliveryFee: isSeller ? 5 : 0,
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

    setUp(() async {
      final sellerData = await createUser(
        phone: '966500000101',
        isSeller: true,
      );
      seller = sellerData.$1;
      sellerSession = sellerData.$2;

      final customerData = await createUser(
        phone: '966500000102',
        isSeller: false,
      );
      customerSession = customerData.$2;

      final unrelatedData = await createUser(
        phone: '966500000103',
        isSeller: false,
      );
      unrelatedSession = unrelatedData.$2;

      product = await Product.db.insertRow(
        sessionBuilder.build(),
        Product(
          sellerId: seller.id!,
          name: 'تمر',
          price: 20,
          isAvailable: true,
          createdAt: DateTime.now().toUtc(),
        ),
      );
    });

    test(
      'when listing conversations then pagination, activity order, and participant visibility are stable',
      () async {
        final orders = [
          await createPickupOrder(),
          await createPickupOrder(),
          await createPickupOrder(),
        ];
        final session = sessionBuilder.build();
        final conversations = <OrderConversation>[];
        for (final order in orders) {
          conversations.add(
            (await OrderConversation.db.findFirstRow(
              session,
              where: (c) => c.orderId.equals(order.id!),
            ))!,
          );
        }

        final sameActivity = DateTime.utc(2026, 1, 1);
        for (final conversation in conversations) {
          await OrderConversation.db.updateRow(
            session,
            conversation.copyWith(
              createdAt: sameActivity,
              lastMessageAt: sameActivity,
            ),
          );
        }

        final firstPage = await endpoints.chat.getMyConversations(
          customerSession,
          limit: 2,
          offset: 0,
        );
        final secondPage = await endpoints.chat.getMyConversations(
          customerSession,
          limit: 2,
          offset: 2,
        );
        expect(firstPage, hasLength(2));
        expect(secondPage, hasLength(1));
        final pagedIds = [
          ...firstPage.map((item) => item.conversation.id),
          ...secondPage.map((item) => item.conversation.id),
        ];
        expect(pagedIds.toSet(), hasLength(3));
        expect(pagedIds, [
          ...conversations.map((conversation) => conversation.id!).toList()
            ..sort((a, b) => b.compareTo(a)),
        ]);

        final sellerPage = await endpoints.chat.getMyConversations(
          sellerSession,
          limit: 10,
          offset: 0,
        );
        final unrelatedPage = await endpoints.chat.getMyConversations(
          unrelatedSession,
          limit: 10,
          offset: 0,
        );
        expect(sellerPage, hasLength(3));
        expect(unrelatedPage, isEmpty);
      },
    );

    test(
      'when messages change conversation activity then previews and unread counts are accurate',
      () async {
        final olderOrder = await createPickupOrder();
        final newerOrder = await createPickupOrder();

        await endpoints.chat.sendMessage(
          sellerSession,
          olderOrder.id!,
          'معاينة أقدم',
        );
        await endpoints.chat.sendMessage(
          sellerSession,
          newerOrder.id!,
          'المعاينة الأحدث',
        );
        await endpoints.chat.sendMessage(
          sellerSession,
          newerOrder.id!,
          'رسالة غير مقروءة أخرى',
        );

        final list = await endpoints.chat.getMyConversations(
          customerSession,
          limit: 10,
          offset: 0,
        );
        expect(list, hasLength(2));
        expect(list.first.order.id, newerOrder.id);
        expect(list.first.latestMessage?.message, 'رسالة غير مقروءة أخرى');
        expect(list.first.unreadCount, 2);
        expect(list.last.latestMessage?.message, 'معاينة أقدم');

        await endpoints.order.cancelMyOrder(customerSession, olderOrder.id!);
        final withClosed = await endpoints.chat.getMyConversations(
          customerSession,
          limit: 10,
          offset: 0,
        );
        expect(
          withClosed.map((item) => item.conversation.status),
          containsAll(['open', 'closed']),
        );
      },
    );

    test(
      'when creating an order then both participants can access its one conversation',
      () async {
        final order = await endpoints.order.createOrder(
          customerSession,
          [OrderItemRequest(productId: product.id!, quantity: 1)],
          null,
          null,
          null,
          'pickup',
        );

        final customerConversation = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        final sellerConversation = await endpoints.chat.getMyConversation(
          sellerSession,
          order.id!,
        );

        expect(customerConversation.orderId, order.id);
        expect(sellerConversation.orderId, order.id);
        expect(customerConversation.status, 'open');

        final stored = await OrderConversation.db.find(
          sessionBuilder.build(),
          where: (c) => c.orderId.equals(order.id!),
        );
        expect(stored, hasLength(1));
      },
    );

    test(
      'when participants exchange and read messages then counts and chronology work',
      () async {
        final order = await endpoints.order.createOrder(
          customerSession,
          [OrderItemRequest(productId: product.id!, quantity: 1)],
          null,
          null,
          null,
          'pickup',
        );

        await endpoints.chat.sendMessage(
          customerSession,
          order.id!,
          'مرحبا',
        );
        await endpoints.chat.sendMessage(
          sellerSession,
          order.id!,
          'أهلا بك',
        );

        final messages = await endpoints.chat.getMessages(
          customerSession,
          order.id!,
          limit: 50,
          offset: 0,
        );
        expect(messages.map((message) => message.message).toList(), [
          'مرحبا',
          'أهلا بك',
        ]);

        final unreadBefore = await endpoints.chat.getMyConversations(
          customerSession,
          limit: 20,
          offset: 0,
        );
        expect(unreadBefore.single.unreadCount, 1);

        final readCount = await endpoints.chat.markMessagesAsRead(
          customerSession,
          order.id!,
        );
        expect(readCount, 1);

        final unreadAfter = await endpoints.chat.getMyConversations(
          customerSession,
          limit: 20,
          offset: 0,
        );
        expect(unreadAfter.single.unreadCount, 0);
      },
    );

    test(
      'when an order is cancelled or unrelated then chat enforces closure and authorization',
      () async {
        final order = await endpoints.order.createOrder(
          customerSession,
          [OrderItemRequest(productId: product.id!, quantity: 1)],
          null,
          null,
          null,
          'pickup',
        );

        await expectLater(
          endpoints.chat.getMessages(
            unrelatedSession,
            order.id!,
            limit: 50,
            offset: 0,
          ),
          throwsA(isA<Exception>()),
        );

        await endpoints.order.cancelMyOrder(customerSession, order.id!);
        final conversation = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        expect(conversation.status, 'closed');

        await expectLater(
          endpoints.chat.sendMessage(
            customerSession,
            order.id!,
            'رسالة بعد الإغلاق',
          ),
          throwsA(isA<Exception>()),
        );
      },
    );

    test(
      'when sending invalid text then empty, whitespace, and oversized messages are rejected',
      () async {
        final order = await createPickupOrder();

        for (final message in ['', ' \t\n ', 'x' * 2001]) {
          await expectLater(
            endpoints.chat.sendMessage(customerSession, order.id!, message),
            throwsA(isA<Exception>()),
          );
        }

        final messages = await endpoints.chat.getMessages(
          customerSession,
          order.id!,
          limit: 50,
          offset: 0,
        );
        expect(messages, isEmpty);
      },
    );

    test(
      'when seller rejects an order then its closed conversation remains readable to both parties',
      () async {
        final order = await createPickupOrder();
        await endpoints.chat.sendMessage(
          customerSession,
          order.id!,
          'رسالة قبل الرفض',
        );

        expect(
          await endpoints.order.rejectMyOrder(sellerSession, order.id!),
          isTrue,
        );
        final conversation = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        expect(conversation.status, 'closed');

        for (final participant in [customerSession, sellerSession]) {
          final messages = await endpoints.chat.getMessages(
            participant,
            order.id!,
            limit: 50,
            offset: 0,
          );
          expect(messages.map((message) => message.message), [
            'رسالة قبل الرفض',
          ]);
        }
        await expectLater(
          endpoints.chat.sendMessage(
            sellerSession,
            order.id!,
            'رسالة بعد الرفض',
          ),
          throwsA(isA<Exception>()),
        );
      },
    );

    test(
      'when completion is retried then it preserves its deadline and scheduled call',
      () async {
        final order = await createPickupOrder();
        await endpoints.order.acceptMyOrder(sellerSession, order.id!);
        await endpoints.order.markMyOrderReady(sellerSession, order.id!);
        expect(
          await endpoints.order.markMyOrderCompleted(sellerSession, order.id!),
          isTrue,
        );

        final conversation = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        final deadline = conversation.closeAt!;
        final identifier =
            ConversationClosureFutureCall.identifierForConversation(
              conversation.id!,
            );

        expect(
          await endpoints.order.markMyOrderCompleted(sellerSession, order.id!),
          isTrue,
        );

        final retried = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        expect(retried.closeAt, deadline);
        final scheduled = await sessionBuilder.build().db.unsafeQuery(
          'SELECT id, time FROM "serverpod_future_call" '
          'WHERE "identifier" = @identifier',
          parameters: QueryParameters.named({'identifier': identifier}),
        );
        expect(scheduled, hasLength(1));
        expect(scheduled.single[1], deadline);
      },
    );

    test(
      'when the closure FutureCall runs early then it reschedules exactly once at the deadline',
      () async {
        final order = await createPickupOrder();
        await endpoints.order.acceptMyOrder(sellerSession, order.id!);
        await endpoints.order.markMyOrderReady(sellerSession, order.id!);
        await endpoints.order.markMyOrderCompleted(sellerSession, order.id!);

        var conversation = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        final deadline = DateTime.now().toUtc().add(
          const Duration(hours: 8),
        );
        conversation = conversation.copyWith(closeAt: deadline);
        await OrderConversation.db.updateRow(
          sessionBuilder.build(),
          conversation,
        );

        final identifier =
            ConversationClosureFutureCall.identifierForConversation(
              conversation.id!,
            );
        await ConversationClosureFutureCall().closeConversation(
          sessionBuilder.build(),
          conversation.id!,
        );

        final afterCall = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        expect(afterCall.status, 'open');
        final scheduled = await sessionBuilder.build().db.unsafeQuery(
          'SELECT id, time FROM "serverpod_future_call" '
          'WHERE "identifier" = @identifier',
          parameters: QueryParameters.named({'identifier': identifier}),
        );
        expect(scheduled, hasLength(1));
        expect(scheduled.single[1], deadline);
        await sessionBuilder.build().serverpod.futureCalls.cancel(identifier);
      },
    );

    test(
      'when closure is due then the FutureCall closes it and safely ignores repeated execution',
      () async {
        final order = await createPickupOrder();
        await endpoints.order.acceptMyOrder(sellerSession, order.id!);
        await endpoints.order.markMyOrderReady(sellerSession, order.id!);
        await endpoints.order.markMyOrderCompleted(sellerSession, order.id!);

        var conversation = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        conversation = conversation.copyWith(
          closeAt: DateTime.now().toUtc().subtract(const Duration(seconds: 1)),
        );
        await OrderConversation.db.updateRow(
          sessionBuilder.build(),
          conversation,
        );

        final futureCall = ConversationClosureFutureCall();
        final session = sessionBuilder.build();
        await futureCall.closeConversation(session, conversation.id!);
        final closed = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        expect(closed.status, 'closed');
        expect(closed.closedAt, isNotNull);

        await futureCall.closeConversation(session, conversation.id!);
        final stillClosed = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        expect(stillClosed.closedAt, closed.closedAt);
      },
    );

    test(
      'when a scheduled closure is missing then the recurring sweep recovers and closes expired conversations',
      () async {
        final order = await createPickupOrder();
        await endpoints.order.acceptMyOrder(sellerSession, order.id!);
        await endpoints.order.markMyOrderReady(sellerSession, order.id!);
        await endpoints.order.markMyOrderCompleted(sellerSession, order.id!);

        var conversation = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        await sessionBuilder.build().serverpod.futureCalls.cancel(
          ConversationClosureFutureCall.identifierForConversation(
            conversation.id!,
          ),
        );
        conversation = conversation.copyWith(
          closeAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
        );
        await OrderConversation.db.updateRow(
          sessionBuilder.build(),
          conversation,
        );

        await ConversationClosureFutureCall().sweepDueConversations(
          sessionBuilder.build(),
        );

        final recovered = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        expect(recovered.status, 'closed');
        expect(recovered.closedAt, isNotNull);
      },
    );

    test(
      'when the 24-hour deadline passes then sending closes and rejects the message',
      () async {
        final order = await endpoints.order.createOrder(
          customerSession,
          [OrderItemRequest(productId: product.id!, quantity: 1)],
          null,
          null,
          null,
          'pickup',
        );

        await endpoints.order.acceptMyOrder(sellerSession, order.id!);
        await endpoints.order.markMyOrderReady(sellerSession, order.id!);
        await endpoints.order.markMyOrderCompleted(sellerSession, order.id!);

        final conversation = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        expect(conversation.closeAt, isNotNull);

        final closeAt = conversation.closeAt!;
        final closeAtPast = closeAt.subtract(const Duration(hours: 25));
        final updated = conversation.copyWith(closeAt: closeAtPast);
        await OrderConversation.db.updateRow(
          sessionBuilder.build(),
          updated,
        );

        await expectLater(
          endpoints.chat.sendMessage(
            customerSession,
            order.id!,
            'متأخرة',
          ),
          throwsA(isA<Exception>()),
        );

        final closed = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        expect(closed.status, 'closed');
      },
    );
  });
}
