import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/errors/order_errors.dart';
import 'package:meer_server/src/errors/seller_errors.dart';
import 'package:meer_server/src/services/order_access_service.dart';
import 'package:meer_server/src/services/order_notification_service.dart';
import 'package:meer_server/src/services/order_stream_service.dart';
import 'package:meer_server/src/services/phone_identity_service.dart';
import 'package:serverpod/serverpod.dart';

class OrderCreationService {
  final OrderAccessService _accessService = OrderAccessService();

  Future<OrderInfo> createOrder(
    Session session,
    List<OrderItemRequest> requestedItems,
    String? deliveryAddress,
    double? deliveryLatitude,
    double? deliveryLongitude,
    String fulfillmentMethod,
  ) async {
    final customer = await _accessService.getCurrentProfile(session);

    // PhoneAuthAccount هو مصدر الحقيقة الوحيد لإثبات ربط الهاتف؛
    // رقم الملف الشخصي وحده لا يكفي.
    final authUserId = customer.authUserId;
    final phoneAccount = authUserId == null
        ? null
        : await PhoneIdentityService().findVerifiedPhoneAccount(
            session,
            authUserId: authUserId,
          );

    if (phoneAccount == null) {
      throw OrderErrors.phoneNotVerified();
    }

    if (requestedItems.isEmpty) {
      throw OrderErrors.emptyOrder();
    }

    if (!const {'delivery', 'pickup'}.contains(fulfillmentMethod)) {
      throw OrderErrors.invalidFulfillmentMethod();
    }

    String? normalizedAddress;
    double? normalizedLatitude;
    double? normalizedLongitude;

    if (fulfillmentMethod == 'delivery') {
      final address = deliveryAddress?.trim();

      if (address == null || address.isEmpty) {
        throw OrderErrors.deliveryAddressRequired();
      }

      if ((deliveryLatitude == null) != (deliveryLongitude == null)) {
        throw OrderErrors.incompleteCoordinates();
      }

      if (deliveryLatitude != null &&
          (!deliveryLatitude.isFinite ||
              deliveryLatitude < -90 ||
              deliveryLatitude > 90)) {
        throw OrderErrors.invalidLatitude();
      }

      if (deliveryLongitude != null &&
          (!deliveryLongitude.isFinite ||
              deliveryLongitude < -180 ||
              deliveryLongitude > 180)) {
        throw OrderErrors.invalidLongitude();
      }

      normalizedAddress = address;
      normalizedLatitude = deliveryLatitude;
      normalizedLongitude = deliveryLongitude;
    }

    final quantities = <int, int>{};

    for (final item in requestedItems) {
      if (item.productId <= 0) {
        throw OrderErrors.invalidProductId();
      }

      if (item.quantity <= 0) {
        throw OrderErrors.invalidQuantity();
      }

      final newQuantity = (quantities[item.productId] ?? 0) + item.quantity;

      if (newQuantity > 2147483647) {
        throw OrderErrors.quantityOutOfRange();
      }

      quantities[item.productId] = newQuantity;
    }

    final createdOrder = await session.db.transaction(
      (transaction) async {
        final validatedProducts = <Product>[];

        int? sellerId;
        double productsSubtotal = 0;

        for (final productId in quantities.keys) {
          final product = await Product.db.findById(
            session,
            productId,
            transaction: transaction,
          );

          if (product == null) {
            throw OrderErrors.productNotFound();
          }

          if (!product.isAvailable) {
            throw OrderErrors.productUnavailable(product.name);
          }

          if (!product.price.isFinite || product.price <= 0) {
            throw OrderErrors.invalidProductPrice(product.name);
          }

          sellerId ??= product.sellerId;

          if (sellerId != product.sellerId) {
            throw OrderErrors.multipleSellers();
          }

          final quantity = quantities[productId]!;
          final lineTotal = product.price * quantity;

          if (!lineTotal.isFinite) {
            throw OrderErrors.invalidLineTotal();
          }

          productsSubtotal += lineTotal;

          if (!productsSubtotal.isFinite) {
            throw OrderErrors.invalidProductsSubtotal();
          }

          validatedProducts.add(product);
        }

        if (sellerId == null) {
          throw StateError(
            'Expected a seller after validating a non-empty order.',
          );
        }

        final seller = await MeerUserProfile.db.findById(
          session,
          sellerId,
          transaction: transaction,
        );

        if (seller == null || !seller.isSeller) {
          throw SellerErrors.unavailableForOrders();
        }

        if (seller.id == customer.id) {
          throw OrderErrors.ownStoreOrder();
        }

        if (fulfillmentMethod == 'delivery' && !seller.offersDelivery) {
          throw OrderErrors.deliveryNotAvailable();
        }

        if (fulfillmentMethod == 'pickup') {
          final pickupAddress = seller.storeAddress?.trim();

          if (pickupAddress == null || pickupAddress.isEmpty) {
            throw SellerErrors.pickupAddressMissing();
          }
        }

        var deliveryFee = 0.0;

        if (fulfillmentMethod == 'delivery') {
          if (!seller.deliveryFee.isFinite || seller.deliveryFee < 0) {
            throw SellerErrors.deliveryFeeInvalid();
          }

          deliveryFee = seller.deliveryFee;
        }

        productsSubtotal = double.parse(
          productsSubtotal.toStringAsFixed(2),
        );

        deliveryFee = double.parse(deliveryFee.toStringAsFixed(2));

        final totalAmount = double.parse(
          (productsSubtotal + deliveryFee).toStringAsFixed(2),
        );

        if (!totalAmount.isFinite) {
          throw OrderErrors.invalidTotal();
        }

        final order = OrderInfo(
          customerId: customer.id!,
          sellerId: sellerId,
          status: 'pending',
          fulfillmentMethod: fulfillmentMethod,
          productsSubtotal: productsSubtotal,
          deliveryFee: deliveryFee,
          totalAmount: totalAmount,
          deliveryAddress: normalizedAddress,
          deliveryLatitude: normalizedLatitude,
          deliveryLongitude: normalizedLongitude,
          pickupAddress: null,
          commissionBaseAmount: productsSubtotal,
          commissionRate: null,
          commissionAmount: null,
          paymentMethod: 'manual',
          paymentStatus: 'unpaid',
          createdAt: DateTime.now().toUtc(),
        );

        final createdOrder = await OrderInfo.db.insertRow(
          session,
          order,
          transaction: transaction,
        );

        for (final product in validatedProducts) {
          await OrderItem.db.insertRow(
            session,
            OrderItem(
              orderId: createdOrder.id!,
              productId: product.id!,
              quantity: quantities[product.id]!,
              price: product.price,
            ),
            transaction: transaction,
          );
        }

        await OrderConversation.db.insertRow(
          session,
          OrderConversation(
            orderId: createdOrder.id!,
            status: 'open',
            createdAt: DateTime.now().toUtc(),
          ),
          transaction: transaction,
        );

        await OrderNotificationService().enqueueNewOrderForSeller(
          session,
          createdOrder,
          transaction: transaction,
        );

        return createdOrder;
      },
      settings: TransactionSettings(
        isolationLevel: IsolationLevel.serializable,
      ),
    );

    await OrderStreamService().publishOrderCreated(session, createdOrder);

    return createdOrder;
  }
}
