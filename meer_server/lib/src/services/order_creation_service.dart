import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/order_access_service.dart';
import 'package:meer_server/src/services/order_notification_service.dart';
import 'package:serverpod/serverpod.dart';

class OrderCreationService {
  final OrderAccessService _accessService = OrderAccessService();

  bool _isValidSaudiPhone(String phone) {
    return RegExp(r'^9665\d{8}$').hasMatch(phone);
  }

  Future<OrderInfo> createOrder(
    Session session,
    List<OrderItemRequest> requestedItems,
    String? deliveryAddress,
    double? deliveryLatitude,
    double? deliveryLongitude,
    String fulfillmentMethod,
  ) async {
    final customer = await _accessService.getCurrentProfile(session);

    if (!_isValidSaudiPhone(customer.phone.trim())) {
      throw FormatException('يجب توثيق رقم جوالك قبل إتمام الطلب.');
    }

    if (requestedItems.isEmpty) {
      throw FormatException('لا يمكن إنشاء طلب بدون منتجات.');
    }

    if (!const {'delivery', 'pickup'}.contains(fulfillmentMethod)) {
      throw FormatException('طريقة تنفيذ الطلب غير صحيحة.');
    }

    String? normalizedAddress;
    double? normalizedLatitude;
    double? normalizedLongitude;

    if (fulfillmentMethod == 'delivery') {
      final address = deliveryAddress?.trim();

      if (address == null || address.isEmpty) {
        throw FormatException('عنوان التوصيل مطلوب.');
      }

      if ((deliveryLatitude == null) != (deliveryLongitude == null)) {
        throw FormatException('يجب تحديد إحداثيات الموقع كاملة.');
      }

      if (deliveryLatitude != null &&
          (!deliveryLatitude.isFinite ||
              deliveryLatitude < -90 ||
              deliveryLatitude > 90)) {
        throw FormatException('خط العرض غير صحيح.');
      }

      if (deliveryLongitude != null &&
          (!deliveryLongitude.isFinite ||
              deliveryLongitude < -180 ||
              deliveryLongitude > 180)) {
        throw FormatException('خط الطول غير صحيح.');
      }

      normalizedAddress = address;
      normalizedLatitude = deliveryLatitude;
      normalizedLongitude = deliveryLongitude;
    }

    final quantities = <int, int>{};

    for (final item in requestedItems) {
      if (item.productId <= 0) {
        throw FormatException('معرّف أحد المنتجات غير صحيح.');
      }

      if (item.quantity <= 0) {
        throw FormatException('يجب أن تكون كمية المنتج أكبر من صفر.');
      }

      final newQuantity = (quantities[item.productId] ?? 0) + item.quantity;

      if (newQuantity > 2147483647) {
        throw FormatException('كمية المنتج غير صحيحة.');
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
            throw Exception('أحد المنتجات لم يعد موجودًا.');
          }

          if (!product.isAvailable) {
            throw Exception(
              'المنتج "${product.name}" غير متاح للبيع حاليًا.',
            );
          }

          if (!product.price.isFinite || product.price <= 0) {
            throw Exception('سعر المنتج "${product.name}" غير صالح.');
          }

          sellerId ??= product.sellerId;

          if (sellerId != product.sellerId) {
            throw FormatException('يجب أن تحتوي السلة على منتجات أسرة واحدة.');
          }

          final quantity = quantities[productId]!;
          final lineTotal = product.price * quantity;

          if (!lineTotal.isFinite) {
            throw FormatException('قيمة أحد عناصر الطلب غير صالحة.');
          }

          productsSubtotal += lineTotal;

          if (!productsSubtotal.isFinite) {
            throw FormatException('إجمالي المنتجات غير صالح.');
          }

          validatedProducts.add(product);
        }

        if (sellerId == null) {
          throw Exception('تعذر تحديد الأسرة المنتجة.');
        }

        final seller = await MeerUserProfile.db.findById(
          session,
          sellerId,
          transaction: transaction,
        );

        if (seller == null || !seller.isSeller) {
          throw Exception('الأسرة المنتجة غير متاحة لاستقبال الطلبات.');
        }

        if (seller.id == customer.id) {
          throw FormatException('لا يمكنك طلب منتجات من متجرك.');
        }

        if (fulfillmentMethod == 'delivery' && !seller.offersDelivery) {
          throw FormatException('هذه الأسرة لا توفر خدمة التوصيل.');
        }

        if (fulfillmentMethod == 'pickup') {
          final pickupAddress = seller.storeAddress?.trim();

          if (pickupAddress == null || pickupAddress.isEmpty) {
            throw Exception('الأسرة لم تحدد عنوان الاستلام بعد.');
          }
        }

        var deliveryFee = 0.0;

        if (fulfillmentMethod == 'delivery') {
          if (!seller.deliveryFee.isFinite || seller.deliveryFee < 0) {
            throw Exception('رسوم التوصيل المحددة من الأسرة غير صالحة.');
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
          throw FormatException('إجمالي الطلب غير صالح.');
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

    return createdOrder;
  }
}
