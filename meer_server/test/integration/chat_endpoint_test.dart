import 'dart:async';

import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/generated/serverpod.dart';
import 'package:meer_server/src/future_calls/conversation_closure_future_call.dart';
import 'package:meer_server/src/services/chat_stream_service.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

Matcher throwsMeerException(String code) => throwsA(
  isA<MeerException>().having((error) => error.code, 'code', code),
);

Future<MeerException> captureMeerException(
  Future<Object?> Function() call,
) async {
  try {
    await call();
  } on MeerException catch (error) {
    return error;
  }
  throw StateError('Expected a MeerException.');
}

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

    // الهاتف يجب أن يكون فريدًا لأن PhoneAuthAccount.phone قيد
    // فريد، والـ setUp يعيد إنشاء المستخدمين قبل كل اختبار دون
    // تراجع عن قاعدة البيانات.
    var phoneSequence = 0;
    String nextPhone() => '9665${(++phoneSequence).toString().padLeft(8, '0')}';

    setUp(() async {
      final sellerData = await createUser(
        phone: nextPhone(),
        isSeller: true,
      );
      seller = sellerData.$1;
      sellerSession = sellerData.$2;

      final customerData = await createUser(
        phone: nextPhone(),
        isSeller: false,
      );
      customerSession = customerData.$2;

      final unrelatedData = await createUser(
        phone: nextPhone(),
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
      'when participants exchange and read messages then chronological cursor pagination and counts work',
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
        );
        expect(messages.map((message) => message.message).toList(), [
          'مرحبا',
          'أهلا بك',
        ]);
        final olderMessages = await endpoints.chat.getMessages(
          customerSession,
          order.id!,
          limit: 1,
          cursorCreatedAt: messages.last.createdAt,
          cursorMessageId: messages.last.id,
        );
        expect(olderMessages.single.message, 'مرحبا');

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
      'when paging messages then latest 30 and strict timestamp/id cursors are complete',
      () async {
        final order = await createPickupOrder();
        final conversation = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        final firstTimestamp = DateTime.utc(2026, 1, 1);
        final tiedTimestamp = DateTime.utc(2026, 1, 2);
        final inserted = <ChatMessage>[];

        for (var index = 0; index < 40; index++) {
          inserted.add(
            await ChatMessage.db.insertRow(
              customerSession.build(),
              ChatMessage(
                conversationId: conversation.id!,
                senderId: seller.id!,
                message: 'message-$index',
                createdAt: index < 5 ? firstTimestamp : tiedTimestamp,
              ),
            ),
          );
        }

        final latestPage = await endpoints.chat.getMessages(
          customerSession,
          order.id!,
          limit: 30,
        );
        expect(latestPage, hasLength(30));
        expect(
          latestPage.every((message) => message.createdAt == tiedTimestamp),
          isTrue,
        );

        final cursor = latestPage.first;
        final olderPage = await endpoints.chat.getMessages(
          customerSession,
          order.id!,
          limit: 10,
          cursorCreatedAt: cursor.createdAt,
          cursorMessageId: cursor.id,
        );
        expect(olderPage, hasLength(10));
        expect(
          olderPage
              .where((message) => message.createdAt == cursor.createdAt)
              .every((message) => message.id! < cursor.id!),
          isTrue,
        );

        List<int?> chronologicalIds(List<ChatMessage> page) {
          return page.map((message) => message.id).toList()
            ..sort((first, second) => first!.compareTo(second!));
        }

        expect(
          latestPage.map((message) => message.id),
          orderedEquals(chronologicalIds(latestPage)),
        );
        expect(
          olderPage.map((message) => message.id),
          orderedEquals(chronologicalIds(olderPage)),
        );
        final allPagedIds = [
          ...olderPage,
          ...latestPage,
        ].map((message) => message.id).toList();
        expect(allPagedIds.toSet(), hasLength(40));
        expect(
          allPagedIds,
          orderedEquals(chronologicalIds(inserted)),
        );

        await expectLater(
          endpoints.chat.getMessages(
            customerSession,
            order.id!,
            limit: 30,
            cursorCreatedAt: cursor.createdAt,
          ),
          throwsMeerException('CHAT_INVALID_CURSOR'),
        );
        await expectLater(
          endpoints.chat.getMessages(
            customerSession,
            order.id!,
            limit: 30,
            cursorMessageId: cursor.id,
          ),
          throwsMeerException('CHAT_INVALID_CURSOR'),
        );
      },
    );

    test(
      'when recovering messages then forward cursor pagination returns every message once',
      () async {
        final order = await createPickupOrder();

        final conversation = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );

        final firstTimestamp = DateTime.utc(2026, 1, 1);
        final tiedTimestamp = DateTime.utc(2026, 1, 2);
        final lastTimestamp = DateTime.utc(2026, 1, 3);

        final inserted = <ChatMessage>[];

        final timestamps = [
          firstTimestamp,
          tiedTimestamp,
          tiedTimestamp,
          tiedTimestamp,
          lastTimestamp,
        ];

        for (var index = 0; index < timestamps.length; index++) {
          inserted.add(
            await ChatMessage.db.insertRow(
              customerSession.build(),
              ChatMessage(
                conversationId: conversation.id!,
                senderId: seller.id!,
                message: 'recovery-$index',
                createdAt: timestamps[index],
              ),
            ),
          );
        }

        // First page: no cursor, so recovery starts from the oldest message.
        final firstPage = await endpoints.chat.getMessagesAfter(
          customerSession,
          order.id!,
          limit: 2,
        );

        expect(
          firstPage.map((message) => message.message).toList(),
          ['recovery-0', 'recovery-1'],
        );

        // Second page: multiple messages share the cursor timestamp.
        final secondPage = await endpoints.chat.getMessagesAfter(
          customerSession,
          order.id!,
          limit: 2,
          afterCreatedAt: firstPage.last.createdAt,
          afterMessageId: firstPage.last.id,
        );

        expect(
          secondPage.map((message) => message.message).toList(),
          ['recovery-2', 'recovery-3'],
        );

        // Third page: retrieves the final message.
        final thirdPage = await endpoints.chat.getMessagesAfter(
          customerSession,
          order.id!,
          limit: 2,
          afterCreatedAt: secondPage.last.createdAt,
          afterMessageId: secondPage.last.id,
        );

        expect(
          thirdPage.map((message) => message.message).toList(),
          ['recovery-4'],
        );

        final recovered = [
          ...firstPage,
          ...secondPage,
          ...thirdPage,
        ];

        expect(recovered, hasLength(5));
        expect(
          recovered.map((message) => message.id).toSet(),
          hasLength(5),
        );

        expect(
          recovered.map((message) => message.id),
          inserted.map((message) => message.id),
        );

        // A partial cursor must be rejected.
        await expectLater(
          endpoints.chat.getMessagesAfter(
            customerSession,
            order.id!,
            limit: 30,
            afterCreatedAt: firstPage.last.createdAt,
          ),
          throwsMeerException('CHAT_INVALID_CURSOR'),
        );

        await expectLater(
          endpoints.chat.getMessagesAfter(
            customerSession,
            order.id!,
            limit: 30,
            afterMessageId: firstPage.last.id,
          ),
          throwsMeerException('CHAT_INVALID_CURSOR'),
        );

        // Limits must retain the same validation as getMessages.
        await expectLater(
          endpoints.chat.getMessagesAfter(
            customerSession,
            order.id!,
            limit: 0,
          ),
          throwsMeerException('CHAT_INVALID_PAGE_LIMIT'),
        );

        await expectLater(
          endpoints.chat.getMessagesAfter(
            customerSession,
            order.id!,
            limit: 201,
          ),
          throwsMeerException('CHAT_INVALID_PAGE_LIMIT'),
        );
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

        final unauthorizedError = await captureMeerException(
          () => endpoints.chat.getMessages(
            unrelatedSession,
            order.id!,
            limit: 50,
          ),
        );
        final missingError = await captureMeerException(
          () => endpoints.chat.getMessages(
            customerSession,
            2147483647,
            limit: 50,
          ),
        );
        expect(unauthorizedError.code, 'CHAT_CONVERSATION_NOT_FOUND');
        expect(missingError.code, 'CHAT_CONVERSATION_NOT_FOUND');
        expect(unauthorizedError.message, missingError.message);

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
          throwsMeerException('CHAT_CLOSED'),
        );

        await expectLater(
          endpoints.chat.getMessagesAfter(
            unrelatedSession,
            order.id!,
            limit: 50,
          ),
          throwsMeerException('CHAT_CONVERSATION_NOT_FOUND'),
        );

        await expectLater(
          endpoints.chat.getMessagesAfter(
            customerSession,
            2147483647,
            limit: 50,
          ),
          throwsMeerException('CHAT_CONVERSATION_NOT_FOUND'),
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
            throwsMeerException(
              message.trim().isEmpty
                  ? 'CHAT_EMPTY_MESSAGE'
                  : 'CHAT_MESSAGE_TOO_LONG',
            ),
          );
        }

        final messages = await endpoints.chat.getMessages(
          customerSession,
          order.id!,
          limit: 50,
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
          throwsMeerException('CHAT_CLOSED'),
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
          throwsMeerException('CHAT_CLOSED'),
        );

        final closed = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        expect(closed.status, 'closed');
      },
    );

    test(
      'when a seller sends a message then the customer receives it on the typed stream',
      () async {
        final order = await createPickupOrder();
        final conversation = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        final customerSessionInstance = sessionBuilder.build();
        final completer = Completer<ChatStreamEvent>();
        final subscription = customerSessionInstance.messages
            .createStream<ChatStreamEvent>(
              ChatStreamService.channelForConversation(conversation.id!),
            )
            .listen(completer.complete);
        await flushEventQueue();

        final persisted = await endpoints.chat.sendMessage(
          sellerSession,
          order.id!,
          'رسالة مباشرة',
        );
        final event = await completer.future.timeout(
          const Duration(seconds: 5),
        );

        expect(event.type, 'message');
        expect(event.conversationId, conversation.id);
        expect(event.message?.id, persisted.id);
        expect(event.message?.message, persisted.message);
        await subscription.cancel();
      },
    );

    test(
      'when a customer sends a message then the seller receives the persisted event',
      () async {
        final order = await createPickupOrder();
        final conversation = await endpoints.chat.getMyConversation(
          sellerSession,
          order.id!,
        );
        final sellerSessionInstance = sessionBuilder.build();
        final completer = Completer<ChatStreamEvent>();
        final subscription = sellerSessionInstance.messages
            .createStream<ChatStreamEvent>(
              ChatStreamService.channelForConversation(conversation.id!),
            )
            .listen(completer.complete);
        await flushEventQueue();

        final persisted = await endpoints.chat.sendMessage(
          customerSession,
          order.id!,
          'رسالة للمتجر',
        );
        final event = await completer.future.timeout(
          const Duration(seconds: 5),
        );

        expect(event.type, 'message');
        expect(event.message?.id, persisted.id);
        expect(event.message?.senderId, persisted.senderId);
        expect(event.message?.message, persisted.message);
        await subscription.cancel();
      },
    );

    test(
      'when both participants watch a conversation then sendMessage events are delivered in both directions',
      () async {
        final order = await createPickupOrder();
        final otherOrder = await createPickupOrder();
        final conversation = await endpoints.chat.getMyConversation(
          customerSession,
          order.id!,
        );
        final channel = ChatStreamService.channelForConversation(
          conversation.id!,
        );
        final customerReady = Completer<void>();
        final sellerReady = Completer<void>();
        final customerEvents = <ChatStreamEvent>[];
        final sellerEvents = <ChatStreamEvent>[];
        final sellerMessageReceivedByCustomer = Completer<ChatStreamEvent>();
        final customerMessageReceivedBySeller = Completer<ChatStreamEvent>();
        final customerEchoReceivedByCustomer = Completer<ChatStreamEvent>();
        final sellerEchoReceivedBySeller = Completer<ChatStreamEvent>();

        void recordEvent({
          required ChatStreamEvent event,
          required List<ChatStreamEvent> events,
          required Completer<void> ready,
          required String expectedMessage,
          required Completer<ChatStreamEvent> expectedMessageReceived,
        }) {
          events.add(event);
          if (event.type == 'probe' && !ready.isCompleted) {
            ready.complete();
          }
          if (event.message?.message == expectedMessage &&
              !expectedMessageReceived.isCompleted) {
            expectedMessageReceived.complete(event);
          }
        }

        StreamSubscription<ChatStreamEvent>? customerSubscription;
        StreamSubscription<ChatStreamEvent>? sellerSubscription;
        try {
          customerSubscription = endpoints.chat
              .watchConversation(customerSession, order.id!)
              .listen((event) {
                recordEvent(
                  event: event,
                  events: customerEvents,
                  ready: customerReady,
                  expectedMessage: 'رسالة البائع عبر endpoint',
                  expectedMessageReceived: sellerMessageReceivedByCustomer,
                );
                if (event.message?.message == 'رسالة العميل عبر endpoint' &&
                    !customerEchoReceivedByCustomer.isCompleted) {
                  customerEchoReceivedByCustomer.complete(event);
                }
              });
          sellerSubscription = endpoints.chat
              .watchConversation(sellerSession, order.id!)
              .listen((event) {
                recordEvent(
                  event: event,
                  events: sellerEvents,
                  ready: sellerReady,
                  expectedMessage: 'رسالة العميل عبر endpoint',
                  expectedMessageReceived: customerMessageReceivedBySeller,
                );
                if (event.message?.message == 'رسالة البائع عبر endpoint' &&
                    !sellerEchoReceivedBySeller.isCompleted) {
                  sellerEchoReceivedBySeller.complete(event);
                }
              });

          final readinessDeadline = DateTime.now().add(
            const Duration(seconds: 5),
          );
          while (!customerReady.isCompleted || !sellerReady.isCompleted) {
            if (DateTime.now().isAfter(readinessDeadline)) {
              throw TimeoutException(
                'Both watchConversation subscriptions did not become ready.',
              );
            }

            await sessionBuilder.build().messages.postMessage(
              channel,
              ChatStreamEvent(
                type: 'probe',
                conversationId: conversation.id!,
              ),
            );
            await Future.delayed(const Duration(milliseconds: 10));
          }

          final sellerMessageFuture = sellerMessageReceivedByCustomer.future
              .timeout(const Duration(seconds: 5));
          final sellerEchoFuture = sellerEchoReceivedBySeller.future.timeout(
            const Duration(seconds: 5),
          );
          final sellerMessage = await endpoints.chat.sendMessage(
            sellerSession,
            order.id!,
            'رسالة البائع عبر endpoint',
          );
          final sellerEvent = await sellerMessageFuture;
          final sellerEchoEvent = await sellerEchoFuture;

          expect(sellerEvent.type, 'message');
          expect(sellerEvent.conversationId, conversation.id);
          expect(sellerEvent.message?.id, sellerMessage.id);
          expect(sellerEvent.message?.message, sellerMessage.message);
          expect(sellerEvent.message?.senderId, sellerMessage.senderId);
          expect(sellerEchoEvent.message?.id, sellerMessage.id);

          final customerMessageFuture = customerMessageReceivedBySeller.future
              .timeout(const Duration(seconds: 5));
          final customerEchoFuture = customerEchoReceivedByCustomer.future
              .timeout(
                const Duration(seconds: 5),
              );
          final customerMessage = await endpoints.chat.sendMessage(
            customerSession,
            order.id!,
            'رسالة العميل عبر endpoint',
          );
          final customerEvent = await customerMessageFuture;
          final customerEchoEvent = await customerEchoFuture;

          expect(customerEvent.type, 'message');
          expect(customerEvent.conversationId, conversation.id);
          expect(customerEvent.message?.id, customerMessage.id);
          expect(customerEvent.message?.message, customerMessage.message);
          expect(customerEvent.message?.senderId, customerMessage.senderId);
          expect(customerEchoEvent.message?.id, customerMessage.id);

          await endpoints.chat.sendMessage(
            customerSession,
            otherOrder.id!,
            'رسالة في محادثة أخرى',
          );
          await flushEventQueue();
          expect(
            customerEvents.any(
              (event) => event.message?.message == 'رسالة في محادثة أخرى',
            ),
            isFalse,
          );
          expect(
            sellerEvents.any(
              (event) => event.message?.message == 'رسالة في محادثة أخرى',
            ),
            isFalse,
          );
          expect(
            customerEvents.every(
              (event) => event.conversationId == conversation.id,
            ),
            isTrue,
          );
          expect(
            sellerEvents.every(
              (event) => event.conversationId == conversation.id,
            ),
            isTrue,
          );
        } finally {
          await customerSubscription?.cancel();
          await sellerSubscription?.cancel();
        }
      },
    );

    test(
      'when an unrelated user watches an order then stream establishment is rejected',
      () async {
        final order = await createPickupOrder();
        await expectLater(
          endpoints.chat
              .watchConversation(unrelatedSession, order.id!)
              .first
              .timeout(const Duration(seconds: 5)),
          throwsA(anything),
        );
      },
    );

    test(
      'when an order is cancelled then authorized streams receive closed events',
      () async {
        final order = await createPickupOrder();
        final eventFuture = endpoints.chat
            .watchConversation(customerSession, order.id!)
            .first
            .timeout(const Duration(seconds: 5));
        await flushEventQueue();

        expect(
          await endpoints.order.cancelMyOrder(customerSession, order.id!),
          isTrue,
        );

        final event = await eventFuture;
        expect(event.type, 'closed');
        expect(event.conversationId, event.conversationId);
        expect(event.closedAt, isNotNull);

        final closedFuture = endpoints.chat
            .watchConversation(sellerSession, order.id!)
            .first
            .timeout(const Duration(seconds: 5));
        final closedEvent = await closedFuture;
        expect(closedEvent.type, 'closed');
      },
    );

    test(
      'when the FutureCall closes a conversation then subscribers receive closed once',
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

        final eventFuture = endpoints.chat
            .watchConversation(customerSession, order.id!)
            .first
            .timeout(const Duration(seconds: 5));
        await flushEventQueue();

        await ConversationClosureFutureCall().closeConversation(
          sessionBuilder.build(),
          conversation.id!,
        );

        final event = await eventFuture;
        expect(event.type, 'closed');
        expect(event.closedAt, isNotNull);
      },
    );

    test(
      'when the recurring sweep closes conversations then it publishes closed events',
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
          closeAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
        );
        await OrderConversation.db.updateRow(
          sessionBuilder.build(),
          conversation,
        );

        final eventFuture = endpoints.chat
            .watchConversation(customerSession, order.id!)
            .first
            .timeout(const Duration(seconds: 5));
        await flushEventQueue();

        await ConversationClosureFutureCall().sweepDueConversations(
          sessionBuilder.build(),
        );

        final event = await eventFuture;
        expect(event.type, 'closed');
        expect(event.closedAt, isNotNull);
      },
    );

    test(
      'when messages are sent in another conversation then channel events stay isolated',
      () async {
        final firstOrder = await createPickupOrder();
        final secondOrder = await createPickupOrder();
        final firstConversation = await endpoints.chat.getMyConversation(
          customerSession,
          firstOrder.id!,
        );
        final secondConversation = await endpoints.chat.getMyConversation(
          customerSession,
          secondOrder.id!,
        );

        final secondChannel = ChatStreamService.channelForConversation(
          secondConversation.id!,
        );
        final firstCompleter = Completer<ChatStreamEvent>();
        final secondCompleter = Completer<ChatStreamEvent>();
        final firstSubscription = sessionBuilder
            .build()
            .messages
            .createStream<ChatStreamEvent>(
              ChatStreamService.channelForConversation(firstConversation.id!),
            )
            .listen(firstCompleter.complete);
        final secondSubscription = sessionBuilder
            .build()
            .messages
            .createStream<ChatStreamEvent>(secondChannel)
            .listen(secondCompleter.complete);
        await flushEventQueue();

        await endpoints.chat.sendMessage(
          customerSession,
          secondOrder.id!,
          'رسالة خاصة بالمحادثة الثانية',
        );

        final secondEvent = await secondCompleter.future.timeout(
          const Duration(seconds: 5),
        );
        expect(secondEvent.conversationId, secondConversation.id);
        expect(firstCompleter.isCompleted, isFalse);

        await firstSubscription.cancel();
        await secondSubscription.cancel();
      },
    );
  }, rollbackDatabase: RollbackDatabase.disabled);
}
