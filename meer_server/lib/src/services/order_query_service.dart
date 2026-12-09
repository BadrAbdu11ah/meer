import 'package:meer_server/src/errors/order_errors.dart';
import 'package:meer_server/src/errors/seller_errors.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/order_access_service.dart';
import 'package:serverpod/serverpod.dart';

class OrderQueryService {
  final OrderAccessService _accessService = OrderAccessService();

  /// Converts orders to presentation data, showing only the counterparty name.
  Future<List<OrderPresentation>> _toOrderPresentations(
    Session session,
    List<OrderInfo> orders, {
    required bool isSellerView,
  }) async {
    if (orders.isEmpty) {
      return [];
    }

    final profileIds = orders
        .map((order) => isSellerView ? order.customerId : order.sellerId)
        .toSet();

    final profiles = await MeerUserProfile.db.find(
      session,
      where: (profile) => profile.id.inSet(profileIds),
    );

    final profilesById = {
      for (final profile in profiles)
        if (profile.id != null) profile.id!: profile,
    };

    return orders.map((order) {
      final counterpartyId = isSellerView ? order.customerId : order.sellerId;
      final profile = profilesById[counterpartyId];

      String counterpartyName;

      if (isSellerView) {
        counterpartyName = profile?.fullName.trim() ?? '';

        if (counterpartyName.isEmpty) {
          counterpartyName = 'عميل';
        }
      } else {
        final storeName = profile?.storeName?.trim() ?? '';

        counterpartyName = storeName.isNotEmpty
            ? storeName
            : profile?.fullName.trim() ?? '';

        if (counterpartyName.isEmpty) {
          counterpartyName = 'أسرة منتجة';
        }
      }

      return OrderPresentation(
        order: order,
        counterpartyName: counterpartyName,
        isSellerView: isSellerView,
      );
    }).toList();
  }

  Future<List<OrderPresentation>> getMyCustomerOrders(
    Session session,
  ) async {
    final customer = await _accessService.getCurrentProfile(session);

    final orders = await OrderInfo.db.find(
      session,
      where: (o) => o.customerId.equals(customer.id!),
      orderBy: (o) => o.createdAt.desc(),
      include: OrderInfo.include(
        items: OrderItem.includeList(
          include: OrderItem.include(
            product: Product.include(),
          ),
        ),
      ),
    );

    return _toOrderPresentations(
      session,
      orders,
      isSellerView: false,
    );
  }

  Future<List<OrderPresentation>> getMySellerOrders(
    Session session,
  ) async {
    final seller = await _accessService.getCurrentProfile(session);

    if (!seller.isSeller) {
      throw SellerErrors.permissionRequiredForOrders();
    }

    final orders = await OrderInfo.db.find(
      session,
      where: (o) => o.sellerId.equals(seller.id!),
      orderBy: (o) => o.createdAt.desc(),
      include: OrderInfo.include(
        items: OrderItem.includeList(
          include: OrderItem.include(
            product: Product.include(),
          ),
        ),
      ),
    );

    return _toOrderPresentations(
      session,
      orders,
      isSellerView: true,
    );
  }

  Future<OrderPresentation> getMyOrderDetails(
    Session session,
    int orderId,
    bool isSellerView,
  ) async {
    final currentProfile = await _accessService.getCurrentProfile(session);

    if (orderId <= 0) {
      throw OrderErrors.invalidOrderId();
    }

    if (isSellerView && !currentProfile.isSeller) {
      throw SellerErrors.permissionRequiredForOrders();
    }

    final order = await OrderInfo.db.findFirstRow(
      session,
      where: (o) => o.id.equals(orderId),
      include: OrderInfo.include(
        items: OrderItem.includeList(
          include: OrderItem.include(
            product: Product.include(),
          ),
        ),
      ),
    );

    if (order == null) {
      throw OrderErrors.notFound();
    }

    if (isSellerView) {
      if (order.sellerId != currentProfile.id) {
        throw OrderErrors.notFound();
      }
    } else {
      if (order.customerId != currentProfile.id) {
        throw OrderErrors.notFound();
      }
    }

    final presentations = await _toOrderPresentations(
      session,
      [order],
      isSellerView: isSellerView,
    );

    return presentations.single;
  }
}
