import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

class ChatAccessService {
  Future<MeerUserProfile> getCurrentProfile(Session session) async {
    final authUserId = session.authenticated?.authUserId;
    if (authUserId == null) {
      throw Exception('يجب تسجيل الدخول أولاً.');
    }

    final profile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (p) => p.authUserId.equals(authUserId),
    );

    if (profile == null || profile.id == null) {
      throw Exception('لم يتم العثور على ملف المستخدم.');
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
      throw FormatException('رقم الطلب غير صحيح.');
    }

    final order = await OrderInfo.db.findById(
      session,
      orderId,
      lockMode: lock ? LockMode.forUpdate : null,
      transaction: transaction,
    );

    if (order == null) {
      throw Exception('لم يتم العثور على الطلب.');
    }
    if (order.customerId != profile.id && order.sellerId != profile.id) {
      throw Exception('ليست لديك صلاحية الوصول إلى محادثة هذا الطلب.');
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
