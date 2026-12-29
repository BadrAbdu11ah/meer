import 'package:meer_server/src/auth/auth_errors.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

class MeerAccountMergeService {
  Future<void> mergeProfileAndProducts(
    Session session, {
    required UuidValue userToKeepId,
    required UuidValue userToRemoveId,
    required Transaction transaction,
  }) async {
    if (userToKeepId == userToRemoveId) {
      throw ArgumentError('Cannot merge an account into itself.');
    }

    final primaryProfile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(userToKeepId),
      transaction: transaction,
    );

    final secondaryProfile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(userToRemoveId),
      transaction: transaction,
    );

    if (primaryProfile == null ||
        primaryProfile.id == null ||
        secondaryProfile == null ||
        secondaryProfile.id == null) {
      throw AuthErrors.profileNotFound();
    }

    final primaryPhone = primaryProfile.phone.trim();
    final secondaryPhone = secondaryProfile.phone.trim();

    // بعد نقل هويات IDP قد تكون سجلات الهاتف على الحساب الأساسي،
    // لذلك نجمع السجلات المرتبطة بأحد الحسابين داخل المعاملة نفسها.
    final phoneAccounts = await PhoneAuthAccount.db.find(
      session,
      where: (t) =>
          t.authUserId.equals(userToKeepId) |
          t.authUserId.equals(userToRemoveId),
      transaction: transaction,
    );

    String? identityPhone;

    if (phoneAccounts.isNotEmpty) {
      // لا نختار رقمًا عشوائيًا عند وجود أكثر من سجل هاتف أو سجل بلا رقم.
      if (phoneAccounts.length != 1) {
        throw StateError(
          'Cannot merge accounts with ambiguous phone identities.',
        );
      }

      final phone = phoneAccounts.single.phone.trim();

      if (phone.isEmpty) {
        throw StateError(
          'Cannot merge accounts with an empty phone identity.',
        );
      }

      if (!RegExp(r'^9665\d{8}$').hasMatch(phone)) {
        throw AuthErrors.invalidPhoneFormat();
      }

      identityPhone = phone;
    }

    if (identityPhone != null) {
      // رقم الملف يجب أن يطابق هوية الهاتف المنقولة، وإلا نرفض الدمج.
      if ((primaryPhone.isNotEmpty && primaryPhone != identityPhone) ||
          (secondaryPhone.isNotEmpty && secondaryPhone != identityPhone)) {
        throw AuthErrors.accountMergePhoneConflict();
      }

      // نحتفظ برقم الحساب الأساسي، ونأخذ رقم الهوية فقط إن كان الأساسي
      // لا يملك رقمًا. هذا يغطي الحالة التي يكون فيها secondaryProfile.phone
      // فارغًا بينما PhoneAuthAccount يحمل الرقم.
      if (primaryPhone.isEmpty) {
        primaryProfile.phone = identityPhone;
      }
    } else {
      // لا توجد هوية PhoneAuthAccount لأي من الحسابين. رقم الملف
      // وحده لا يثبت التوثيق، لذا أي رقم في ملف الثانوي يُعد
      // ادعاءً لا يمكن إثباته: نعامله كبيانات غير متسقة ونرفض
      // الدمج بأمان بدل نقل رقم غير موثق إلى الحساب الأساسي.
      // رقم الملف الأساسي يبقى كما هو لأنه بيانات الحساب الناجي
      // الأصلية وليس نقلًا جديدًا.
      if (secondaryPhone.isNotEmpty) {
        throw AuthErrors.accountMergePhoneConflict();
      }
    }

    // نتحقق من المنتجات قبل نقل بيانات المتجر.
    final secondaryProducts = await Product.db.find(
      session,
      where: (t) => t.sellerId.equals(secondaryProfile.id!),
      transaction: transaction,
    );

    if (secondaryProducts.isNotEmpty && !secondaryProfile.isSeller) {
      throw StateError(
        'The secondary profile owns products but is not marked as a seller.',
      );
    }

    // لا ندمج متجرين تلقائيًا؛ هذا تعارض يحتاج قرارًا مستقلًا.
    if (primaryProfile.isSeller && secondaryProfile.isSeller) {
      throw AuthErrors.accountMergeSellerConflict();
    }

    // نقل بيانات المتجر من الحساب الثانوي إذا كان بائعًا.
    if (secondaryProfile.isSeller) {
      primaryProfile
        ..isSeller = true
        ..role = secondaryProfile.role
        ..storeName = secondaryProfile.storeName
        ..storeDescription = secondaryProfile.storeDescription
        ..storeAddress = secondaryProfile.storeAddress
        ..storeCity = secondaryProfile.storeCity
        ..storeDistrict = secondaryProfile.storeDistrict
        ..storeLatitude = secondaryProfile.storeLatitude
        ..storeLongitude = secondaryProfile.storeLongitude
        ..offersDelivery = secondaryProfile.offersDelivery
        ..deliveryFee = secondaryProfile.deliveryFee;
    }

    // نقل ملكية المنتجات إلى ملف الحساب الأساسي.
    if (secondaryProducts.isNotEmpty) {
      await Product.db.updateWhere(
        session,
        where: (t) => t.sellerId.equals(secondaryProfile.id!),
        columnValues: (t) => [
          t.sellerId(primaryProfile.id!),
        ],
        transaction: transaction,
      );
    }

    // لا نغير الاسم أو العنوان الشخصي أو الإحداثيات أو البريد
    // الإلكتروني للحساب الأساسي.
    await MeerUserProfile.db.updateRow(
      session,
      primaryProfile,
      transaction: transaction,
    );
  }

  Future<void> mergeFavoritesAndDiscardSecondaryCart(
    Session session, {
    required UuidValue userToKeepId,
    required UuidValue userToRemoveId,
    required Transaction transaction,
  }) async {
    if (userToKeepId == userToRemoveId) {
      throw ArgumentError('Cannot merge an account into itself.');
    }

    final primaryProfile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(userToKeepId),
      transaction: transaction,
    );

    final secondaryProfile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(userToRemoveId),
      transaction: transaction,
    );

    if (primaryProfile?.id == null || secondaryProfile?.id == null) {
      throw AuthErrors.profileNotFound();
    }

    final secondaryFavorites = await FavoriteProduct.db.find(
      session,
      where: (t) => t.userId.equals(secondaryProfile!.id!),
      transaction: transaction,
    );

    for (final favorite in secondaryFavorites) {
      final existingFavorite = await FavoriteProduct.db.findFirstRow(
        session,
        where: (t) =>
            t.userId.equals(primaryProfile!.id!) &
            t.productId.equals(favorite.productId),
        transaction: transaction,
      );

      if (existingFavorite != null) {
        await FavoriteProduct.db.deleteWhere(
          session,
          where: (t) => t.id.equals(favorite.id!),
          transaction: transaction,
        );
      } else {
        await FavoriteProduct.db.updateWhere(
          session,
          where: (t) => t.id.equals(favorite.id!),
          columnValues: (t) => [
            t.userId(primaryProfile!.id!),
          ],
          transaction: transaction,
        );
      }
    }

    // سلة الحساب الأساسي لا تتغير.
    // سلة الحساب الثانوي تُحذف بالكامل ولا تُنقل.
    await CartItemRecord.db.deleteWhere(
      session,
      where: (t) => t.userId.equals(secondaryProfile!.id!),
      transaction: transaction,
    );
  }

  Future<void> deleteOrdersAndChats(
    Session session, {
    required UuidValue userToKeepId,
    required UuidValue userToRemoveId,
    required Transaction transaction,
  }) async {
    if (userToKeepId == userToRemoveId) {
      throw ArgumentError('Cannot merge an account into itself.');
    }

    final primaryProfile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(userToKeepId),
      transaction: transaction,
    );

    final secondaryProfile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(userToRemoveId),
      transaction: transaction,
    );

    if (primaryProfile?.id == null || secondaryProfile?.id == null) {
      throw AuthErrors.profileNotFound();
    }

    final profileIds = {
      primaryProfile!.id!,
      secondaryProfile!.id!,
    };

    // جميع الطلبات التي يرتبط بها أحد الحسابين:
    // عميلًا أو بائعًا أو سائقًا.
    final orders = await OrderInfo.db.find(
      session,
      where: (t) =>
          t.customerId.inSet(profileIds) |
          t.sellerId.inSet(profileIds) |
          t.driverId.inSet(profileIds),
      transaction: transaction,
    );

    final orderIds = orders.map((order) => order.id).whereType<int>().toSet();

    final conversations = orderIds.isEmpty
        ? <OrderConversation>[]
        : await OrderConversation.db.find(
            session,
            where: (t) => t.orderId.inSet(orderIds),
            transaction: transaction,
          );

    final conversationIds = conversations
        .map((conversation) => conversation.id)
        .whereType<int>()
        .toSet();

    // حذف الإشعارات المرتبطة بالطلبات المحذوفة،
    // وكذلك الإشعارات الموجهة إلى الحسابين.
    if (orderIds.isNotEmpty) {
      await NotificationOutbox.db.deleteWhere(
        session,
        where: (t) =>
            t.orderId.inSet(orderIds) | t.recipientProfileId.inSet(profileIds),
        transaction: transaction,
      );
    } else {
      await NotificationOutbox.db.deleteWhere(
        session,
        where: (t) => t.recipientProfileId.inSet(profileIds),
        transaction: transaction,
      );
    }

    // حذف الرسائل التابعة للمحادثات المحذوفة،
    // وأي رسائل أخرى أرسلها أحد الحسابين.
    if (conversationIds.isNotEmpty) {
      await ChatMessage.db.deleteWhere(
        session,
        where: (t) =>
            t.conversationId.inSet(conversationIds) |
            t.senderId.inSet(profileIds),
        transaction: transaction,
      );
    } else {
      await ChatMessage.db.deleteWhere(
        session,
        where: (t) => t.senderId.inSet(profileIds),
        transaction: transaction,
      );
    }

    // المحادثات قبل الطلبات بسبب علاقة المفتاح الأجنبي.
    if (orderIds.isNotEmpty) {
      await OrderConversation.db.deleteWhere(
        session,
        where: (t) => t.orderId.inSet(orderIds),
        transaction: transaction,
      );

      // عناصر الطلبات قبل حذف الطلبات.
      await OrderItem.db.deleteWhere(
        session,
        where: (t) => t.orderId.inSet(orderIds),
        transaction: transaction,
      );

      await OrderInfo.db.deleteWhere(
        session,
        where: (t) => t.id.inSet(orderIds),
        transaction: transaction,
      );
    }
  }

  Future<void> mergeApplicationData(
    Session session, {
    required UuidValue userToKeepId,
    required UuidValue userToRemoveId,
    required Transaction transaction,
  }) async {
    // 1. الحفاظ على الملف الأساسي ونقل بيانات متجر الثانوي ومنتجاته.
    await mergeProfileAndProducts(
      session,
      userToKeepId: userToKeepId,
      userToRemoveId: userToRemoveId,
      transaction: transaction,
    );

    // 2. دمج المفضلة وحذف سلة الحساب الثانوي.
    await mergeFavoritesAndDiscardSecondaryCart(
      session,
      userToKeepId: userToKeepId,
      userToRemoveId: userToRemoveId,
      transaction: transaction,
    );

    // 3. حذف الطلبات والمحادثات والرسائل والإشعارات القديمة.
    await deleteOrdersAndChats(
      session,
      userToKeepId: userToKeepId,
      userToRemoveId: userToRemoveId,
      transaction: transaction,
    );
  }
}
