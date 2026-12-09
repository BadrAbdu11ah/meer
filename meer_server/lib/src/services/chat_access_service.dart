import 'package:meer_server/src/auth/auth_errors.dart';
import 'package:meer_server/src/errors/chat_errors.dart';
import 'package:meer_server/src/errors/order_errors.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

class ChatAccessService {
  Future<MeerUserProfile> getCurrentProfile(Session session) async {
    final authUserId = session.authenticated?.authUserId;
    if (authUserId == null) {
      throw AuthErrors.loginRequired();
    }

    final profile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (p) => p.authUserId.equals(authUserId),
    );

    if (profile == null || profile.id == null) {
      throw AuthErrors.profileNotFound();
    }
    return profile;
  }

  Future<OrderInfo> getAuthorizedOrder(
    Session session,
    MeerUserProfile profile,
    int orderId, {
    required bool lock,
    Transaction? transaction,
  }) async {
    if (orderId <= 0) {
      throw OrderErrors.invalidOrderId();
    }

    final order = await OrderInfo.db.findById(
      session,
      orderId,
      lockMode: lock ? LockMode.forUpdate : null,
      transaction: transaction,
    );

    if (order == null ||
        (order.customerId != profile.id && order.sellerId != profile.id)) {
      throw ChatErrors.conversationNotFound();
    }
    return order;
  }

  Future<OrderConversation?> getConversationForOrder(
    Session session,
    int orderId, {
    bool lock = false,
    Transaction? transaction,
  }) {
    return OrderConversation.db.findFirstRow(
      session,
      where: (c) => c.orderId.equals(orderId),
      lockMode: lock ? LockMode.forUpdate : null,
      transaction: transaction,
    );
  }
}
