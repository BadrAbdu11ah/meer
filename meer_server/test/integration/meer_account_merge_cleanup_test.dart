import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/meer_account_merge_service.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given Meer account merge cleanup', (sessionBuilder, _) {
    test(
      'when deleting orders and chats then only related data is deleted',
      () async {
        final session = sessionBuilder.build();
        final now = DateTime.now().toUtc();

        Future<MeerUserProfile> createProfile(
          String name, {
          bool isSeller = false,
        }) async {
          final authUser = await const AuthUsers().create(session);

          return MeerUserProfile.db.insertRow(
            session,
            MeerUserProfile(
              authUserId: authUser.id,
              fullName: name,
              phone: '',
              role: isSeller ? 'seller' : 'customer',
              isSeller: isSeller,
              createdAt: now,
            ),
          );
        }

        final primaryProfile = await createProfile('Primary');
        final secondaryProfile = await createProfile(
          'Secondary',
          isSeller: true,
        );
        final otherCustomer = await createProfile('Other customer');
        final otherSeller = await createProfile(
          'Other seller',
          isSeller: true,
        );

        final otherProduct = await Product.db.insertRow(
          session,
          Product(
            sellerId: otherSeller.id!,
            name: 'Other seller product',
            description: 'Cleanup test product',
            price: 20,
            isAvailable: true,
            createdAt: now,
          ),
        );

        final secondaryProduct = await Product.db.insertRow(
          session,
          Product(
            sellerId: secondaryProfile.id!,
            name: 'Secondary seller product',
            description: 'Cleanup test product',
            price: 20,
            isAvailable: true,
            createdAt: now,
          ),
        );

        Future<OrderInfo> createOrder({
          required int customerId,
          required int sellerId,
          required int productId,
          required int senderId,
          int? driverId,
        }) async {
          final order = await OrderInfo.db.insertRow(
            session,
            OrderInfo(
              customerId: customerId,
              sellerId: sellerId,
              driverId: driverId,
              status: 'completed',
              totalAmount: 20,
              fulfillmentMethod: 'pickup',
              productsSubtotal: 20,
              deliveryFee: 0,
              paymentMethod: 'manual',
              paymentStatus: 'paid',
              createdAt: now,
            ),
          );

          await OrderItem.db.insertRow(
            session,
            OrderItem(
              orderId: order.id!,
              productId: productId,
              quantity: 1,
              price: 20,
            ),
          );

          final conversation = await OrderConversation.db.insertRow(
            session,
            OrderConversation(
              orderId: order.id!,
              status: 'closed',
              createdAt: now,
            ),
          );

          await ChatMessage.db.insertRow(
            session,
            ChatMessage(
              conversationId: conversation.id!,
              senderId: senderId,
              message: 'Cleanup test message',
              createdAt: now,
            ),
          );

          return order;
        }

        Future<void> createNotification({
          required int recipientProfileId,
          required int orderId,
          required String dedupeKey,
        }) async {
          await NotificationOutbox.db.insertRow(
            session,
            NotificationOutbox(
              recipientProfileId: recipientProfileId,
              installationId: 'cleanup-test-device',
              orderId: orderId,
              event: 'new_order',
              title: 'Test notification',
              body: 'Cleanup test notification',
              data: {
                'type': 'order',
                'orderId': '$orderId',
              },
              status: 'pending',
              attemptCount: 0,
              nextAttemptAt: now,
              createdAt: now,
              dedupeKey: dedupeKey,
            ),
          );
        }

        // الطلب الأول: الحساب الأساسي هو العميل.
        final primaryOrder = await createOrder(
          customerId: primaryProfile.id!,
          sellerId: otherSeller.id!,
          productId: otherProduct.id!,
          senderId: primaryProfile.id!,
        );

        // الطلب الثاني: الحساب الثانوي هو البائع.
        final secondaryOrder = await createOrder(
          customerId: otherCustomer.id!,
          sellerId: secondaryProfile.id!,
          productId: secondaryProduct.id!,
          senderId: secondaryProfile.id!,
        );

        // الطلب الثالث: الحساب الأساسي هو السائق.
        final driverOrder = await createOrder(
          customerId: otherCustomer.id!,
          sellerId: otherSeller.id!,
          productId: otherProduct.id!,
          senderId: otherCustomer.id!,
          driverId: primaryProfile.id!,
        );

        // طلب مستقل لا علاقة له بالحسابين.
        final unrelatedOrder = await createOrder(
          customerId: otherCustomer.id!,
          sellerId: otherSeller.id!,
          productId: otherProduct.id!,
          senderId: otherCustomer.id!,
        );

        final unrelatedConversation = await OrderConversation.db.findFirstRow(
          session,
          where: (t) => t.orderId.equals(unrelatedOrder.id!),
        );

        // رسائل من الحسابين داخل محادثة الطلب المستقل.
        // يجب حذف رسائلهما حتى لو بقيت المحادثة.
        await ChatMessage.db.insertRow(
          session,
          ChatMessage(
            conversationId: unrelatedConversation!.id!,
            senderId: primaryProfile.id!,
            message: 'Primary message',
            createdAt: now,
          ),
        );

        await ChatMessage.db.insertRow(
          session,
          ChatMessage(
            conversationId: unrelatedConversation.id!,
            senderId: secondaryProfile.id!,
            message: 'Secondary message',
            createdAt: now,
          ),
        );

        // إشعارات للطلبات المستهدفة.
        await createNotification(
          recipientProfileId: primaryProfile.id!,
          orderId: primaryOrder.id!,
          dedupeKey: 'primary-order',
        );

        await createNotification(
          recipientProfileId: secondaryProfile.id!,
          orderId: secondaryOrder.id!,
          dedupeKey: 'secondary-order',
        );

        await createNotification(
          recipientProfileId: otherCustomer.id!,
          orderId: driverOrder.id!,
          dedupeKey: 'driver-order',
        );

        // إشعار لطلب مستقل، لكنه موجّه للحساب الثانوي.
        // يجب حذفه بسبب recipientProfileId.
        await createNotification(
          recipientProfileId: secondaryProfile.id!,
          orderId: unrelatedOrder.id!,
          dedupeKey: 'secondary-recipient',
        );

        // إشعار الطلب المستقل الموجّه لصاحبه يجب أن يبقى.
        await createNotification(
          recipientProfileId: otherCustomer.id!,
          orderId: unrelatedOrder.id!,
          dedupeKey: 'unrelated-order',
        );

        await session.db.transaction((transaction) async {
          await MeerAccountMergeService().deleteOrdersAndChats(
            session,
            userToKeepId: primaryProfile.authUserId!,
            userToRemoveId: secondaryProfile.authUserId!,
            transaction: transaction,
          );
        });

        // لا تبقى إلا الطلبات المستقلة.
        final remainingOrders = await OrderInfo.db.find(session);

        expect(remainingOrders, hasLength(1));
        expect(remainingOrders.single.id, unrelatedOrder.id);

        // لا تبقى إلا عناصر الطلب المستقل.
        final remainingItems = await OrderItem.db.find(session);

        expect(remainingItems, hasLength(1));
        expect(remainingItems.single.orderId, unrelatedOrder.id);

        // المحادثة المستقلة تبقى.
        final remainingConversations = await OrderConversation.db.find(session);

        expect(remainingConversations, hasLength(1));
        expect(
          remainingConversations.single.id,
          unrelatedConversation.id,
        );

        // رسائل الحسابين حذفت، ورسالة المستخدم الآخر بقيت.
        final remainingMessages = await ChatMessage.db.find(session);

        expect(remainingMessages, hasLength(1));
        expect(
          remainingMessages.single.conversationId,
          unrelatedConversation.id,
        );
        expect(
          remainingMessages.single.senderId,
          otherCustomer.id,
        );

        // لا تبقى إشعارات الطلبات المحذوفة،
        // ولا الإشعارات الموجهة للحساب الثانوي.
        final remainingNotifications = await NotificationOutbox.db.find(
          session,
        );

        expect(remainingNotifications, hasLength(1));
        expect(
          remainingNotifications.single.dedupeKey,
          'unrelated-order',
        );
      },
    );
  });
}
