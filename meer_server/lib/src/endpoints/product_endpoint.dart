import 'package:meer_server/src/auth/auth_errors.dart';
import 'package:meer_server/src/errors/product_errors.dart';
import 'package:meer_server/src/errors/seller_errors.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/product_presentation_service.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// إدارة منتجات الأسر المنتجة في تطبيق مِيْر.
class ProductEndpoint extends Endpoint {
  static const defaultPageSize = 20;
  static const maxPageSize = 50;

  /// جميع دوال هذا الـ Endpoint تتطلب تسجيل الدخول.
  @override
  bool get requireLogin => true;

  /// جلب ملف البائع المرتبط بالمستخدم الحالي.
  ///
  /// لا نعتمد على sellerId يرسله تطبيق Flutter،
  /// بل نستخرج هوية المستخدم من جلسة المصادقة.
  Future<MeerUserProfile> _getCurrentSellerProfile(
    Session session,
  ) async {
    final authUserId = session.authenticated?.authUserId;

    if (authUserId == null) {
      throw AuthErrors.loginRequired();
    }

    final profile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (p) => p.authUserId.equals(authUserId),
    );

    if (profile == null || profile.id == null) {
      throw AuthErrors.profileSetupIncomplete();
    }

    if (!profile.isSeller) {
      throw SellerErrors.permissionRequiredForProducts();
    }

    return profile;
  }

  int _validateLimit(int limit) {
    if (limit < 1) {
      throw ProductErrors.invalidPageLimit();
    }
    return limit > maxPageSize ? maxPageSize : limit;
  }

  int _validateOffset(int offset) {
    if (offset < 0) {
      throw ProductErrors.invalidPageOffset();
    }
    return offset;
  }

  ({bool hasMore, int? nextOffset}) _pageMetadata(
    int offset,
    int limit,
    int fetchedLength,
  ) {
    final hasMore = fetchedLength > limit;
    return (
      hasMore: hasMore,
      nextOffset: hasMore ? offset + limit : null,
    );
  }

  // --------------------------------------------------
  // إضافة منتج جديد
  // --------------------------------------------------

  Future<Product> addProduct(
    Session session,
    Product product,
  ) async {
    final sellerProfile = await _getCurrentSellerProfile(session);

    final productName = product.name.trim();

    if (productName.isEmpty) {
      throw ProductErrors.nameRequiredForCreation();
    }

    if (!product.price.isFinite || product.price <= 0) {
      throw ProductErrors.positivePriceRequired();
    }

    // الخادم هو المسؤول عن تحديد هوية صاحب المنتج.
    product.id = null;
    product.sellerId = sellerProfile.id!;
    product.name = productName;
    product.createdAt = DateTime.now().toUtc();

    return await Product.db.insertRow(
      session,
      product,
    );
  }

  // --------------------------------------------------
  // جلب المنتجات المتاحة للمشترين في مدينة محددة
  // --------------------------------------------------

  /// معرّفات الأسر المنتجة المفعّلة في المدينة.
  Future<Set<int>> _sellerIdsInCity(
    Session session,
    MeerCity city,
  ) async {
    final sellers = await MeerUserProfile.db.find(
      session,
      where: (u) => u.isSeller.equals(true) & u.storeCity.equals(city),
    );

    return {
      for (final seller in sellers)
        if (seller.id != null) seller.id!,
    };
  }

  Future<ProductPresentationPage> getAllAvailableProducts(
    Session session,
    MeerCity city, {
    int limit = defaultPageSize,
    int offset = 0,
  }) async {
    limit = _validateLimit(limit);
    offset = _validateOffset(offset);

    final sellerIds = await _sellerIdsInCity(session, city);

    if (sellerIds.isEmpty) {
      return ProductPresentationPage(
        items: [],
        hasMore: false,
        nextOffset: null,
      );
    }

    final fetched = await Product.db.find(
      session,
      where: (p) => p.isAvailable.equals(true) & p.sellerId.inSet(sellerIds),
      orderByList: (p) => [p.createdAt.desc(), p.id.desc()],
      limit: limit + 1,
      offset: offset,
    );

    final metadata = _pageMetadata(offset, limit, fetched.length);
    final products = fetched.take(limit).toList();
    final items = await ProductPresentationService().presentProducts(
      session,
      products,
    );

    return ProductPresentationPage(
      items: items,
      hasMore: metadata.hasMore,
      nextOffset: metadata.nextOffset,
    );
  }

  // --------------------------------------------------
  // جلب المنتجات المتاحة لأسرة معينة
  // --------------------------------------------------

  Future<ProductPage> getProductsBySeller(
    Session session,
    int sellerId, {
    int limit = defaultPageSize,
    int offset = 0,
  }) async {
    limit = _validateLimit(limit);
    offset = _validateOffset(offset);

    final fetched = await Product.db.find(
      session,
      where: (p) => p.sellerId.equals(sellerId) & p.isAvailable.equals(true),
      orderByList: (p) => [p.createdAt.desc(), p.id.desc()],
      limit: limit + 1,
      offset: offset,
    );

    final metadata = _pageMetadata(offset, limit, fetched.length);
    return ProductPage(
      items: fetched.take(limit).toList(),
      hasMore: metadata.hasMore,
      nextOffset: metadata.nextOffset,
    );
  }

  // --------------------------------------------------
  // جلب جميع منتجات البائع الحالي
  // بما فيها المنتجات غير المتاحة
  // --------------------------------------------------

  Future<ProductPage> getMyProducts(
    Session session, {
    int limit = defaultPageSize,
    int offset = 0,
  }) async {
    limit = _validateLimit(limit);
    offset = _validateOffset(offset);

    final sellerProfile = await _getCurrentSellerProfile(session);

    final fetched = await Product.db.find(
      session,
      where: (p) => p.sellerId.equals(sellerProfile.id!),
      orderByList: (p) => [p.createdAt.desc(), p.id.desc()],
      limit: limit + 1,
      offset: offset,
    );

    final metadata = _pageMetadata(offset, limit, fetched.length);
    return ProductPage(
      items: fetched.take(limit).toList(),
      hasMore: metadata.hasMore,
      nextOffset: metadata.nextOffset,
    );
  }

  // --------------------------------------------------
  // تغيير حالة توفر منتج
  // لا يستطيع البائع تعديل منتج بائع آخر
  // --------------------------------------------------

  Future<bool> toggleProductAvailability(
    Session session,
    int productId,
    bool isAvailable,
  ) async {
    final sellerProfile = await _getCurrentSellerProfile(session);

    final product = await Product.db.findById(
      session,
      productId,
    );

    if (product == null) {
      throw ProductErrors.notFound();
    }

    if (product.sellerId != sellerProfile.id) {
      throw ProductErrors.notFound();
    }

    product.isAvailable = isAvailable;

    await Product.db.updateRow(
      session,
      product,
    );

    return true;
  }

  // --------------------------------------------------
  // البحث في أسماء المنتجات وأوصافها.
  // --------------------------------------------------

  /// البحث في أسماء المنتجات وأوصافها.
  Future<ProductPresentationPage> searchProducts(
    Session session,
    String search,
    MeerCity city, {
    int limit = defaultPageSize,
    int offset = 0,
  }) async {
    limit = _validateLimit(limit);
    offset = _validateOffset(offset);

    final query = search.trim();

    if (query.isEmpty) {
      return ProductPresentationPage(
        items: [],
        hasMore: false,
        nextOffset: null,
      );
    }

    final sellerIds = await _sellerIdsInCity(session, city);

    if (sellerIds.isEmpty) {
      return ProductPresentationPage(
        items: [],
        hasMore: false,
        nextOffset: null,
      );
    }

    final pattern = '%$query%';

    final fetched = await Product.db.find(
      session,
      where: (p) =>
          p.isAvailable.equals(true) &
          p.sellerId.inSet(sellerIds) &
          (p.name.ilike(pattern) | p.description.ilike(pattern)),
      orderByList: (p) => [p.createdAt.desc(), p.id.desc()],
      limit: limit + 1,
      offset: offset,
    );

    final metadata = _pageMetadata(offset, limit, fetched.length);
    final products = fetched.take(limit).toList();
    final items = await ProductPresentationService().presentProducts(
      session,
      products,
    );

    return ProductPresentationPage(
      items: items,
      hasMore: metadata.hasMore,
      nextOffset: metadata.nextOffset,
    );
  }

  // --------------------------------------------------
  /// تعديل منتج
  // --------------------------------------------------
  Future<Product> updateProduct(
    Session session,
    Product input,
  ) async {
    final sellerProfile = await _getCurrentSellerProfile(session);

    final productId = input.id;

    if (productId == null) {
      throw ProductErrors.invalidId();
    }

    final name = input.name.trim();
    final price = input.price;

    if (name.isEmpty) {
      throw ProductErrors.nameRequiredForUpdate();
    }

    if (!price.isFinite || price <= 0) {
      throw ProductErrors.positivePriceRequiredForUpdate();
    }

    final product = await Product.db.findById(
      session,
      productId,
    );

    if (product == null) {
      throw ProductErrors.notFound();
    }

    if (product.sellerId != sellerProfile.id) {
      throw ProductErrors.notFound();
    }

    final description = input.description?.trim();
    final imageUrl = input.imageUrl?.trim();

    product.name = name;
    product.description = description == null || description.isEmpty
        ? null
        : description;
    product.price = price;
    product.imageUrl = imageUrl == null || imageUrl.isEmpty ? null : imageUrl;

    // نحافظ على sellerId وcreatedAt وisAvailable الحالية.
    return await Product.db.updateRow(session, product);
  }

  // --------------------------------------------------
  /// حذف منتج
  // --------------------------------------------------
  Future<bool> deleteProduct(
    Session session,
    int productId,
  ) async {
    final sellerProfile = await _getCurrentSellerProfile(session);

    final product = await Product.db.findById(
      session,
      productId,
    );

    if (product == null) {
      throw ProductErrors.notFound();
    }

    if (product.sellerId != sellerProfile.id) {
      throw ProductErrors.notFound();
    }

    final existingOrderItem = await OrderItem.db.findFirstRow(
      session,
      where: (item) => item.productId.equals(productId),
    );

    if (existingOrderItem != null) {
      throw ProductErrors.linkedToOrder();
    }

    await Product.db.deleteRow(session, product);

    return true;
  }
}
