import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/order_notification_service.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

const _customerName = 'عميلة الدردشة';
const _sellerName = 'أسرة الدردشة';

Matcher throwsMeerException(String code) => throwsA(
  isA<MeerException>().having((error) => error.code, 'code', code),
);

void main() {
  withServerpod('Given a customer and a family with registered devices', (
    sessionBuilder,
    endpoints,
  ) {
    late TestSessionBuilder customerSession;
    late TestSessionBuilder sellerSession;
    late MeerUserProfile customer;
    late MeerUserProfile seller;
    late Product product;

    /// ينشئ مستخدم مصادقة وملفًا للتطبيق، ويرجع الملف وجلسته.
    Future<(MeerUserProfile, TestSessionBuilder)> createUser({
      required String phone,
      required String fullName,
      bool isSeller = false,
    }) async {
      final session = sessionBuilder.build();

      final authUser = await const AuthUsers().create(session);

      final profile = await MeerUserProfile.db.insertRow(
        session,
        MeerUserProfile(
          authUserId: authUser.id,
          fullName: fullName,
          phone: phone,
          role: isSeller ? 'seller' : 'customer',
          isSeller: isSeller,
          storeName: isSeller ? fullName : null,
          storeAddress: isSeller ? 'حي الاختبار، المدينة المنورة' : null,
          storeCity: isSeller ? MeerCity.madinah : null,
          offersDelivery: isSeller,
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

    Future<void> registerDevice(
      MeerUserProfile profile,
      String installationId,
    ) async {
      await UserDeviceInstallation.db.insertRow(
        sessionBuilder.build(),
        UserDeviceInstallation(
          authUserId: profile.authUserId!,
          installationId: installationId,
          platform: 'android',
        ),
      );
    }

    Future<OrderInfo> createOrder() {
      return endpoints.order.createOrder(
        customerSession,
        [OrderItemRequest(productId: product.id!, quantity: 1)],
        null,
        null,
        null,
        'pickup',
      );
    }

    Future<List<NotificationOutbox>> chatOutbox() {
      return NotificationOutbox.db.find(
        sessionBuilder.build(),
        where: (t) => t.event.equals('chat_message'),
        orderBy: (t) => t.installationId,
      );
    }

    setUp(() async {
      final createdSeller = await createUser(
        phone: '966500000011',
        fullName: _sellerName,
        isSeller: true,
      );
      seller = createdSeller.$1;
      sellerSession = createdSeller.$2;

      final createdCustomer = await createUser(
        phone: '966500000012',
        fullName: _customerName,
      );
      customer = createdCustomer.$1;
      customerSession = createdCustomer.$2;

      product = await Product.db.insertRow(
        sessionBuilder.build(),
        Product(
          sellerId: seller.id!,
          name: 'منقيات',
          price: 30,
          isAvailable: true,
          createdAt: DateTime.now().toUtc(),
        ),
      );

      await registerDevice(seller, 'seller-phone');
      await registerDevice(seller, 'seller-tablet');
      await registerDevice(customer, 'customer-phone');
    });

    test(
      'when the customer sends a message then one record is stored per seller device only',
      () async {
        final order = await createOrder();

        final sent = await endpoints.chat.sendMessage(
          customerSession,
          order.id!,
          'مرحبًا، هل التمر متوفر؟',
        );

        final records = await chatOutbox();

        expect(records, hasLength(2));
        expect(
          records.map((record) => record.installationId),
          ['seller-phone', 'seller-tablet'],
        );

        for (final record in records) {
          expect(record.recipientProfileId, seller.id);
          expect(record.orderId, order.id);
          expect(record.event, 'chat_message');
          expect(record.title, 'رسالة جديدة من $_customerName');
          expect(
            record.body,
            'لديك رسالة جديدة في محادثة طلبك #${order.id}',
          );
          expect(record.data, {
            'type': 'chat',
            'event': 'chat_message',
            'orderId': '${order.id}',
            'messageId': '${sent.id}',
            'actorName': _customerName,
          });
          expect(record.status, 'pending');
          expect(record.dedupeKey, 'chat:${sent.id}:${record.installationId}');
        }
      },
    );

    test(
      'when the seller sends a message then one record is stored for the customer device only',
      () async {
        final order = await createOrder();

        final sent = await endpoints.chat.sendMessage(
          sellerSession,
          order.id!,
          'نعم، متوفر وبكم.',
        );

        final records = await chatOutbox();

        expect(records, hasLength(1));
        expect(records.single.installationId, 'customer-phone');
        expect(records.single.recipientProfileId, customer.id);
        expect(records.single.orderId, order.id);
        expect(records.single.title, 'رسالة جديدة من $_sellerName');
        expect(records.single.data['type'], 'chat');
        expect(records.single.data['event'], 'chat_message');
        expect(records.single.data['messageId'], '${sent.id}');
        expect(records.single.dedupeKey, 'chat:${sent.id}:customer-phone');
      },
    );

    test(
      'when the sender has multiple devices then none of them receives a record',
      () async {
        final order = await createOrder();

        await endpoints.chat.sendMessage(
          customerSession,
          order.id!,
          'رسالة من العميل',
        );

        final installationIds = (await chatOutbox())
            .map((record) => record.installationId)
            .toSet();

        expect(installationIds, isNot(contains('customer-phone')));
        expect(installationIds, {'seller-phone', 'seller-tablet'});
      },
    );

    test(
      'when the recipient has no registered devices then the message succeeds without records',
      () async {
        await UserDeviceInstallation.db.deleteWhere(
          sessionBuilder.build(),
          where: (t) => t.authUserId.equals(seller.authUserId!),
        );

        final order = await createOrder();

        final sent = await endpoints.chat.sendMessage(
          customerSession,
          order.id!,
          'رسالة بدون أجهزة',
        );

        expect(sent.id, isNotNull);
        expect(await chatOutbox(), isEmpty);
      },
    );

    test(
      'when a message is sent then the notification payload never contains its text',
      () async {
        final order = await createOrder();
        const secret = 'سر-الطلب-الخاص-٧٧٧';

        await endpoints.chat.sendMessage(
          sellerSession,
          order.id!,
          secret,
        );

        final records = await chatOutbox();
        expect(records, hasLength(1));

        final record = records.single;
        expect(record.title.contains(secret), isFalse);
        expect(record.body.contains(secret), isFalse);
        expect(
          record.data.values.any((value) => value.contains(secret)),
          isFalse,
        );
      },
    );

    test(
      'when the same message is enqueued twice for a device then no duplicate record is stored',
      () async {
        final order = await createOrder();

        final sent = await endpoints.chat.sendMessage(
          customerSession,
          order.id!,
          'رسالة مكررة',
        );
        expect(await chatOutbox(), hasLength(2));

        final session = sessionBuilder.build();
        await session.db.transaction((transaction) async {
          await OrderNotificationService().enqueueChatMessage(
            session: session,
            transaction: transaction,
            orderId: order.id!,
            messageId: sent.id!,
            senderProfileId: customer.id!,
            recipientProfileId: seller.id!,
          );
        });

        expect(await chatOutbox(), hasLength(2));
      },
    );

    test(
      'when the message transaction is rolled back then its outbox records are rolled back too',
      () async {
        final order = await createOrder();
        final session = sessionBuilder.build();
        final conversation = await OrderConversation.db.findFirstRow(
          session,
          where: (c) => c.orderId.equals(order.id!),
        );

        await expectLater(
          session.db.transaction((transaction) async {
            final message = await ChatMessage.db.insertRow(
              session,
              ChatMessage(
                conversationId: conversation!.id!,
                senderId: customer.id!,
                message: 'رسالة ستُسترجع',
                createdAt: DateTime.now().toUtc(),
              ),
              transaction: transaction,
            );

            await OrderNotificationService().enqueueChatMessage(
              session: session,
              transaction: transaction,
              orderId: order.id!,
              messageId: message.id!,
              senderProfileId: customer.id!,
              recipientProfileId: seller.id!,
            );

            final enqueued = await NotificationOutbox.db.count(
              session,
              where: (t) => t.event.equals('chat_message'),
              transaction: transaction,
            );
            expect(enqueued, 2);

            throw StateError('message insert failed');
          }),
          throwsStateError,
        );

        expect(await chatOutbox(), isEmpty);

        final messages = await ChatMessage.db.find(
          session,
          where: (m) => m.conversationId.equals(conversation!.id!),
        );
        expect(messages, isEmpty);
      },
    );

    test(
      'when the conversation is closed then sending a message stores no records',
      () async {
        final order = await createOrder();
        await endpoints.chat.sendMessage(
          customerSession,
          order.id!,
          'رسالة قبل الإغلاق',
        );
        expect(await chatOutbox(), hasLength(2));

        expect(
          await endpoints.order.cancelMyOrder(customerSession, order.id!),
          isTrue,
        );

        await expectLater(
          endpoints.chat.sendMessage(
            customerSession,
            order.id!,
            'رسالة بعد الإغلاق',
          ),
          throwsMeerException('CHAT_CLOSED'),
        );

        expect(await chatOutbox(), hasLength(2));
      },
    );

    test(
      'when the reply deadline has passed then sending a message stores no records',
      () async {
        final order = await createOrder();
        final session = sessionBuilder.build();
        final conversation = await OrderConversation.db.findFirstRow(
          session,
          where: (c) => c.orderId.equals(order.id!),
        );

        conversation!
          ..closeAt = DateTime.now().toUtc().subtract(const Duration(hours: 1))
          ..lastMessageAt = DateTime.now().toUtc();
        await OrderConversation.db.updateRow(session, conversation);

        await expectLater(
          endpoints.chat.sendMessage(
            sellerSession,
            order.id!,
            'رسالة بعد الموعد',
          ),
          throwsMeerException('CHAT_CLOSED'),
        );

        expect(await chatOutbox(), isEmpty);
      },
    );
  });
}
