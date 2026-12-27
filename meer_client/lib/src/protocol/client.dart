/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;
import 'package:http/http.dart' as _i85jenna;
import 'package:meer_client/src/protocol/greetings/greeting.dart' as _iqfsds6k;
import 'package:meer_client/src/protocol/model/cart_item_presentation.dart'
    as _illo3ltv;
import 'package:meer_client/src/protocol/model/cart_item_record.dart'
    as _iivmvpvv;
import 'package:meer_client/src/protocol/model/chat_message.dart' as _iblaphoj;
import 'package:meer_client/src/protocol/model/chat_stream_event.dart'
    as _i4vr5gs5;
import 'package:meer_client/src/protocol/model/conversation_presentation.dart'
    as _in1w08gq;
import 'package:meer_client/src/protocol/model/google_account_merge_request_info.dart'
    as _innzny90;
import 'package:meer_client/src/protocol/model/image_upload_description.dart'
    as _i9nqlixc;
import 'package:meer_client/src/protocol/model/linked_auth_methods.dart'
    as _irxajdrr;
import 'package:meer_client/src/protocol/model/meer_city.dart' as _ifagbua2;
import 'package:meer_client/src/protocol/model/MeerUserProfile.dart'
    as _ihcobg5g;
import 'package:meer_client/src/protocol/model/order_conversation.dart'
    as _i1v3vov1;
import 'package:meer_client/src/protocol/model/order_info.dart' as _iiv379dz;
import 'package:meer_client/src/protocol/model/order_item_request.dart'
    as _ix7syfm6;
import 'package:meer_client/src/protocol/model/order_presentation.dart'
    as _izvi99z2;
import 'package:meer_client/src/protocol/model/order_stream_event.dart'
    as _i0bmm5rq;
import 'package:meer_client/src/protocol/model/phone_link_verification_result.dart'
    as _ivqb908m;
import 'package:meer_client/src/protocol/model/product.dart' as _i90cwas4;
import 'package:meer_client/src/protocol/model/product_page.dart' as _ihxijtql;
import 'package:meer_client/src/protocol/model/product_presentation.dart'
    as _ietsoqkp;
import 'package:meer_client/src/protocol/model/product_presentation_page.dart'
    as _iveqs1l3;
import 'package:meer_client/src/protocol/model/seller_public_info.dart'
    as _ioi0o382;
import 'package:serverpod_auth_client/serverpod_auth_client.dart' as _i312scxx;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'protocol.dart' as _il2as5qe;

/// {@category Endpoint}
class EndpointGoogleIdp extends _iaic.EndpointGoogleIdpBase {
  EndpointGoogleIdp(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'googleIdp';

  /// Validates a Google ID token and either logs in the associated user or
  /// creates a new user account if the Google account ID is not yet known.
  ///
  /// If a new user is created an associated [UserProfile] is also created.
  @override
  _ida.Future<_iacc.AuthSuccess> login({
    required String idToken,
    required String? accessToken,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'googleIdp',
    'login',
    {
      'idToken': idToken,
      'accessToken': accessToken,
    },
  );

  /// Validates a Google authorization code from the web OAuth2 PKCE flow and
  /// either logs in the associated user or creates a new account.
  ///
  /// This is the web counterpart of [login], which accepts an ID token directly
  /// (used on native platforms via the `google_sign_in` package).
  ///
  /// If a new user is created an associated [UserProfile] is also created.
  @override
  _ida.Future<_iacc.AuthSuccess> loginWithCode({
    required String code,
    required String codeVerifier,
    required String redirectUri,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'googleIdp',
    'loginWithCode',
    {
      'code': code,
      'codeVerifier': codeVerifier,
      'redirectUri': redirectUri,
    },
  );

  @override
  _ida.Future<bool> hasAccount() => caller.callServerEndpoint<bool>(
    'googleIdp',
    'hasAccount',
    {},
  );
}

/// By extending [RefreshJwtTokensEndpoint], the JWT token refresh endpoint
/// is made available on the server and enables automatic token refresh on the client.
/// {@category Endpoint}
class EndpointJwtRefresh extends _iacc.EndpointRefreshJwtTokens {
  EndpointJwtRefresh(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'jwtRefresh';

  /// Creates a new token pair for the given [refreshToken].
  ///
  /// If [refreshToken] is omitted, cookie-mode web clients fall back to the
  /// configured HttpOnly refresh cookie. When neither source is present this
  /// throws [RefreshTokenNotFoundException], the same public "no usable refresh
  /// credential" exception used for unknown refresh tokens.
  ///
  /// Can throw the following exceptions:
  /// -[RefreshTokenMalformedException]: refresh token is malformed and could
  ///   not be parsed. Not expected to happen for tokens issued by the server.
  /// -[RefreshTokenNotFoundException]: refresh token is unknown to the server.
  ///   Either the token was deleted or generated by a different server.
  /// -[RefreshTokenExpiredException]: refresh token has expired. Will happen
  ///   only if it has not been used within configured `refreshTokenLifetime`.
  /// -[RefreshTokenInvalidSecretException]: refresh token is incorrect, meaning
  ///   it does not refer to the current secret refresh token. This indicates
  ///   either a malfunctioning client or a malicious attempt by someone who has
  ///   obtained the refresh token. In this case the underlying refresh token
  ///   will be deleted, and access to it will expire fully when the last access
  ///   token is elapsed.
  ///
  /// This endpoint is unauthenticated, meaning the client won't include any
  /// authentication information with the call.
  @override
  _ida.Future<_iacc.AuthSuccess> refreshAccessToken({String? refreshToken}) =>
      caller.callServerEndpoint<_iacc.AuthSuccess>(
        'jwtRefresh',
        'refreshAccessToken',
        {'refreshToken': refreshToken},
        authenticated: false,
      );
}

/// {@category Endpoint}
class EndpointAppAuth extends _isc.EndpointRef {
  EndpointAppAuth(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'appAuth';

  _ida.Future<bool> hasAccount() => caller.callServerEndpoint<bool>(
    'appAuth',
    'hasAccount',
    {},
  );

  _ida.Future<bool> sendOtp(String phone) => caller.callServerEndpoint<bool>(
    'appAuth',
    'sendOtp',
    {'phone': phone},
    authenticated: false,
  );

  /// ربط رقم هاتف موثّق بحساب المستخدم الحالي.
  _ida.Future<_ihcobg5g.MeerUserProfile> linkVerifiedPhone(
    String phone,
    String code,
  ) => caller.callServerEndpoint<_ihcobg5g.MeerUserProfile>(
    'appAuth',
    'linkVerifiedPhone',
    {
      'phone': phone,
      'code': code,
    },
  );

  /// يثبت ملكية رقم هاتف عبر OTP لحساب Google الحالي ويصنّف نتيجة الربط.
  ///
  /// هذه العملية لا تنشئ AuthUser ولا تصدر جلسة جديدة ولا تغيّر الجلسة
  /// الحالية: هوية المستخدم تؤخذ حصرًا من `session.authenticated`، ولا
  /// يُستدعى `PhoneOtpIdp.login` أو أي Token Issuer. فحص ملكية الرقم
  /// لا يبدأ إلا بعد نجاح التحقق من OTP، حتى لا يكشفEndpoint ما إذا كان
  /// الرقم مستخدمًا قبل إثبات الملكية.
  ///
  /// النتائج:
  /// - `alreadyLinkedToCurrentAccount`: الرقم مملوك للحساب الحالي، مع
  ///   إصلاح سجلات الربط القديمة الناقصة داخل المعاملة نفسها.
  /// - `linked`: الرقم متاح ورُبط بالحساب الحالي مباشرة.
  /// - `phoneAccountMergeRequired`: الرقم مملوك لحساب هاتف فقط، وأُنشئ
  ///   طلب دمج قصير العمر يُعاد رمزه للعميل مرة واحدة فقط.
  /// - `googleAccountConflict`: مالك الرقم لديه هوية Google أخرى.
  /// - `otherConflict`: بيانات متعارضة أو قديمة لا يمكن إثباتها بأمان.
  _ida.Future<_ivqb908m.PhoneLinkVerificationResult> verifyPhoneLinkOtp(
    String phone,
    String code,
  ) => caller.callServerEndpoint<_ivqb908m.PhoneLinkVerificationResult>(
    'appAuth',
    'verifyPhoneLinkOtp',
    {
      'phone': phone,
      'code': code,
    },
  );

  /// يربط حساب Google الموثّق بالحساب الحالي.
  ///
  /// هذه عملية ربط فقط: لا تنشئ AuthUser جديدًا ولا تصدر جلسة
  /// مصادقة ولا تدمج حسابين. الهوية الحالية تؤخذ حصرًا من
  /// `session.authenticated.authUserId`، وبيانات Google من تحقق
  /// الخادم من الـ ID token — لا يُوثق بأي مدخل من العميل.
  ///
  /// يتطلب الحساب ملف مِيْر برقم هاتف سعودي موثّق، ويُعيد رفضًا
  /// idempotentًا عند تكرار نفس الهوية المرتبطة.
  _ida.Future<_irxajdrr.LinkedAuthMethods> linkGoogleAccount(String idToken) =>
      caller.callServerEndpoint<_irxajdrr.LinkedAuthMethods>(
        'appAuth',
        'linkGoogleAccount',
        {'idToken': idToken},
      );

  _ida.Future<_innzny90.GoogleAccountMergeRequestInfo>
  requestGoogleAccountMerge(String idToken) =>
      caller.callServerEndpoint<_innzny90.GoogleAccountMergeRequestInfo>(
        'appAuth',
        'requestGoogleAccountMerge',
        {'idToken': idToken},
      );

  /// Confirms merging the currently authenticated phone account
  /// into the exact Google account recorded in the user's merge request.
  ///
  /// The request token is one-time and expires after five minutes.
  _ida.Future<void> confirmGoogleAccountMerge(
    String idToken,
    String requestToken,
  ) => caller.callServerEndpoint<void>(
    'appAuth',
    'confirmGoogleAccountMerge',
    {
      'idToken': idToken,
      'requestToken': requestToken,
    },
  );

  /// يؤكد دمج حساب الهاتف الثانوي في حساب Google الحالي.
  ///
  /// على عكس [confirmGoogleAccountMerge]، الحساب الأساسي هو دائمًا
  /// المستخدم المصادق عليه حاليًا (`userToKeepId` في الطلب يجب أن
  /// يطابقه)، والحساب الثانوي هو مالك هوية الهاتف الموثّقة عبر OTP.
  ///
  /// لا تُصدر هذه العملية جلسة جديدة ولا تغيّر جلسة Google الحالية:
  /// `AccountMerger` ينقل الهوية والحساب الثانوي فقط، وإبطال الجلسات
  /// يقتصر على الحساب المحذوف بعد نجاح المعاملة.
  ///
  /// استهلاك الطلب والدمج ذريان داخل معاملة واحدة: إما ينجح الدمج
  /// كاملًا أو تتراجع كل التغييرات بما فيها حذف الطلب، لذا لا يمكن
  /// تنفيذ الطلب نفسه مرتين حتى مع تأكيدين متزامنين.
  _ida.Future<void> confirmPhoneAccountMerge(String requestToken) =>
      caller.callServerEndpoint<void>(
        'appAuth',
        'confirmPhoneAccountMerge',
        {'requestToken': requestToken},
      );

  /// فحص توفر رقم الهاتف للربط بالحساب الحالي قبل إرسال OTP.
  ///
  /// لا يرسل رسائل ولا يستهلك حدود محاولات الإرسال أو التحقق. الفحص
  /// النهائي للملكية يبقى داخل المعاملة في [linkVerifiedPhone].
  _ida.Future<bool> checkPhoneAvailableForLink(String phone) =>
      caller.callServerEndpoint<bool>(
        'appAuth',
        'checkPhoneAvailableForLink',
        {'phone': phone},
      );

  /// يعيد طرق تسجيل الدخول المرتبطة بالحساب الحالي كقيم منطقية فقط،
  /// دون كشف أرقام الهواتف أو البريد الإلكتروني أو معرفات المزودين.
  _ida.Future<_irxajdrr.LinkedAuthMethods> getLinkedAuthMethods() =>
      caller.callServerEndpoint<_irxajdrr.LinkedAuthMethods>(
        'appAuth',
        'getLinkedAuthMethods',
        {},
      );

  _ida.Future<_iacc.AuthSuccess> verifyOtp(
    String phone,
    String code,
  ) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'appAuth',
    'verifyOtp',
    {
      'phone': phone,
      'code': code,
    },
    authenticated: false,
  );

  _ida.Future<_ihcobg5g.MeerUserProfile> syncCurrentUser() =>
      caller.callServerEndpoint<_ihcobg5g.MeerUserProfile>(
        'appAuth',
        'syncCurrentUser',
        {},
      );

  _ida.Future<_ihcobg5g.MeerUserProfile> syncGoogleUser() =>
      caller.callServerEndpoint<_ihcobg5g.MeerUserProfile>(
        'appAuth',
        'syncGoogleUser',
        {},
      );
}

/// {@category Endpoint}
class EndpointCart extends _isc.EndpointRef {
  EndpointCart(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'cart';

  _ida.Future<List<_illo3ltv.CartItemPresentation>> getMyCart() =>
      caller.callServerEndpoint<List<_illo3ltv.CartItemPresentation>>(
        'cart',
        'getMyCart',
        {},
      );

  _ida.Future<_iivmvpvv.CartItemRecord> addItem(
    int productId,
    int quantity,
  ) => caller.callServerEndpoint<_iivmvpvv.CartItemRecord>(
    'cart',
    'addItem',
    {
      'productId': productId,
      'quantity': quantity,
    },
  );

  _ida.Future<bool> updateQuantity(
    int productId,
    int quantity,
  ) => caller.callServerEndpoint<bool>(
    'cart',
    'updateQuantity',
    {
      'productId': productId,
      'quantity': quantity,
    },
  );

  _ida.Future<bool> removeItem(int productId) =>
      caller.callServerEndpoint<bool>(
        'cart',
        'removeItem',
        {'productId': productId},
      );

  _ida.Future<void> clearCart() => caller.callServerEndpoint<void>(
    'cart',
    'clearCart',
    {},
  );
}

/// {@category Endpoint}
class EndpointChat extends _isc.EndpointRef {
  EndpointChat(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'chat';

  _ida.Future<List<_in1w08gq.ConversationPresentation>> getMyConversations({
    required int limit,
    required int offset,
  }) => caller.callServerEndpoint<List<_in1w08gq.ConversationPresentation>>(
    'chat',
    'getMyConversations',
    {
      'limit': limit,
      'offset': offset,
    },
  );

  _ida.Future<_i1v3vov1.OrderConversation> getMyConversation(int orderId) =>
      caller.callServerEndpoint<_i1v3vov1.OrderConversation>(
        'chat',
        'getMyConversation',
        {'orderId': orderId},
      );

  _ida.Future<List<_iblaphoj.ChatMessage>> getMessages(
    int orderId, {
    required int limit,
    DateTime? cursorCreatedAt,
    int? cursorMessageId,
  }) => caller.callServerEndpoint<List<_iblaphoj.ChatMessage>>(
    'chat',
    'getMessages',
    {
      'orderId': orderId,
      'limit': limit,
      'cursorCreatedAt': cursorCreatedAt,
      'cursorMessageId': cursorMessageId,
    },
  );

  _ida.Future<List<_iblaphoj.ChatMessage>> getMessagesAfter(
    int orderId, {
    required int limit,
    DateTime? afterCreatedAt,
    int? afterMessageId,
  }) => caller.callServerEndpoint<List<_iblaphoj.ChatMessage>>(
    'chat',
    'getMessagesAfter',
    {
      'orderId': orderId,
      'limit': limit,
      'afterCreatedAt': afterCreatedAt,
      'afterMessageId': afterMessageId,
    },
  );

  _ida.Future<_iblaphoj.ChatMessage> sendMessage(
    int orderId,
    String message,
  ) => caller.callServerEndpoint<_iblaphoj.ChatMessage>(
    'chat',
    'sendMessage',
    {
      'orderId': orderId,
      'message': message,
    },
  );

  _ida.Stream<_i4vr5gs5.ChatStreamEvent> watchConversation(int orderId) =>
      caller.callStreamingServerEndpoint<
        _ida.Stream<_i4vr5gs5.ChatStreamEvent>,
        _i4vr5gs5.ChatStreamEvent
      >(
        'chat',
        'watchConversation',
        {'orderId': orderId},
        {},
      );

  _ida.Future<int> markMessagesAsRead(int orderId) =>
      caller.callServerEndpoint<int>(
        'chat',
        'markMessagesAsRead',
        {'orderId': orderId},
      );
}

/// {@category Endpoint}
class EndpointFavorite extends _isc.EndpointRef {
  EndpointFavorite(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'favorite';

  /// جلب مفضلة المستخدم الحالي مع بيانات المنتجات.
  /// جلب مفضلة المستخدم مع بيانات المنتجات وأسماء الأسر.
  _ida.Future<List<_ietsoqkp.ProductPresentation>> getMyFavorites() =>
      caller.callServerEndpoint<List<_ietsoqkp.ProductPresentation>>(
        'favorite',
        'getMyFavorites',
        {},
      );

  /// إضافة منتج إلى المفضلة.
  _ida.Future<bool> addFavorite(int productId) =>
      caller.callServerEndpoint<bool>(
        'favorite',
        'addFavorite',
        {'productId': productId},
      );

  /// إزالة منتج من مفضلة المستخدم الحالي.
  _ida.Future<bool> removeFavorite(int productId) =>
      caller.callServerEndpoint<bool>(
        'favorite',
        'removeFavorite',
        {'productId': productId},
      );

  /// إفراغ مفضلة المستخدم الحالي فقط.
  _ida.Future<void> clearMyFavorites() => caller.callServerEndpoint<void>(
    'favorite',
    'clearMyFavorites',
    {},
  );
}

/// رفع صور الأسر المنتجة (صور المنتجات) إلى تخزين Serverpod.
///
/// الرفع على خطوتين:
/// 1. [createProductImageUpload]: الخادم يجهّز مسارًا ووصف رفع.
/// 2. التطبيق يرفع الملف مباشرة إلى التخزين.
/// 3. [verifyProductImageUpload]: الخادم يتأكد من الرفع ويرجع رابط الصورة.
/// {@category Endpoint}
class EndpointImage extends _isc.EndpointRef {
  EndpointImage(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'image';

  _ida.Future<_i9nqlixc.ImageUploadDescription> createProductImageUpload(
    String fileExtension,
  ) => caller.callServerEndpoint<_i9nqlixc.ImageUploadDescription>(
    'image',
    'createProductImageUpload',
    {'fileExtension': fileExtension},
  );

  _ida.Future<String> verifyProductImageUpload(String filePath) =>
      caller.callServerEndpoint<String>(
        'image',
        'verifyProductImageUpload',
        {'filePath': filePath},
      );
}

/// {@category Endpoint}
class EndpointNotification extends _isc.EndpointRef {
  EndpointNotification(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'notification';

  /// تسجيل الجهاز وربطه بالمستخدم الحالي.
  _ida.Future<void> registerInstallation(
    String installationId,
    String platform,
  ) => caller.callServerEndpoint<void>(
    'notification',
    'registerInstallation',
    {
      'installationId': installationId,
      'platform': platform,
    },
  );

  /// حذف تسجيل الجهاز من حساب المستخدم الحالي.
  _ida.Future<void> unregisterInstallation(String installationId) =>
      caller.callServerEndpoint<void>(
        'notification',
        'unregisterInstallation',
        {'installationId': installationId},
      );

  /// إرسال إشعار تجريبي إلى أجهزة المستخدم الحالي فقط.
  /// يحذف تسجيلات الأجهزة التي ألغت Firebase تسجيلها ويتابع بقية الأجهزة.
  _ida.Future<int> sendTestNotificationToMyDevices() =>
      caller.callServerEndpoint<int>(
        'notification',
        'sendTestNotificationToMyDevices',
        {},
      );
}

/// {@category Endpoint}
class EndpointOrder extends _isc.EndpointRef {
  EndpointOrder(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'order';

  _ida.Future<_iiv379dz.OrderInfo> createOrder(
    List<_ix7syfm6.OrderItemRequest> requestedItems,
    String? deliveryAddress,
    double? deliveryLatitude,
    double? deliveryLongitude,
    String fulfillmentMethod,
  ) => caller.callServerEndpoint<_iiv379dz.OrderInfo>(
    'order',
    'createOrder',
    {
      'requestedItems': requestedItems,
      'deliveryAddress': deliveryAddress,
      'deliveryLatitude': deliveryLatitude,
      'deliveryLongitude': deliveryLongitude,
      'fulfillmentMethod': fulfillmentMethod,
    },
  );

  _ida.Future<List<_izvi99z2.OrderPresentation>> getMyCustomerOrders() =>
      caller.callServerEndpoint<List<_izvi99z2.OrderPresentation>>(
        'order',
        'getMyCustomerOrders',
        {},
      );

  _ida.Future<bool> cancelMyOrder(int orderId) =>
      caller.callServerEndpoint<bool>(
        'order',
        'cancelMyOrder',
        {'orderId': orderId},
      );

  _ida.Future<List<_izvi99z2.OrderPresentation>> getMySellerOrders() =>
      caller.callServerEndpoint<List<_izvi99z2.OrderPresentation>>(
        'order',
        'getMySellerOrders',
        {},
      );

  _ida.Future<_izvi99z2.OrderPresentation> getMyOrderDetails(
    int orderId,
    bool isSellerView,
  ) => caller.callServerEndpoint<_izvi99z2.OrderPresentation>(
    'order',
    'getMyOrderDetails',
    {
      'orderId': orderId,
      'isSellerView': isSellerView,
    },
  );

  _ida.Future<bool> acceptMyOrder(int orderId) =>
      caller.callServerEndpoint<bool>(
        'order',
        'acceptMyOrder',
        {'orderId': orderId},
      );

  _ida.Future<bool> rejectMyOrder(int orderId) =>
      caller.callServerEndpoint<bool>(
        'order',
        'rejectMyOrder',
        {'orderId': orderId},
      );

  _ida.Future<bool> markMyOrderReady(int orderId) =>
      caller.callServerEndpoint<bool>(
        'order',
        'markMyOrderReady',
        {'orderId': orderId},
      );

  _ida.Future<bool> markMyOrderCompleted(int orderId) =>
      caller.callServerEndpoint<bool>(
        'order',
        'markMyOrderCompleted',
        {'orderId': orderId},
      );

  _ida.Stream<_i0bmm5rq.OrderStreamEvent> watchMyOrderUpdates() =>
      caller.callStreamingServerEndpoint<
        _ida.Stream<_i0bmm5rq.OrderStreamEvent>,
        _i0bmm5rq.OrderStreamEvent
      >(
        'order',
        'watchMyOrderUpdates',
        {},
        {},
      );
}

/// إدارة منتجات الأسر المنتجة في تطبيق مِيْر.
/// {@category Endpoint}
class EndpointProduct extends _isc.EndpointRef {
  EndpointProduct(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'product';

  _ida.Future<_i90cwas4.Product> addProduct(_i90cwas4.Product product) =>
      caller.callServerEndpoint<_i90cwas4.Product>(
        'product',
        'addProduct',
        {'product': product},
      );

  _ida.Future<_iveqs1l3.ProductPresentationPage> getAllAvailableProducts(
    _ifagbua2.MeerCity city, {
    required int limit,
    required int offset,
  }) => caller.callServerEndpoint<_iveqs1l3.ProductPresentationPage>(
    'product',
    'getAllAvailableProducts',
    {
      'city': city,
      'limit': limit,
      'offset': offset,
    },
  );

  _ida.Future<_ihxijtql.ProductPage> getProductsBySeller(
    int sellerId, {
    required int limit,
    required int offset,
  }) => caller.callServerEndpoint<_ihxijtql.ProductPage>(
    'product',
    'getProductsBySeller',
    {
      'sellerId': sellerId,
      'limit': limit,
      'offset': offset,
    },
  );

  _ida.Future<_ihxijtql.ProductPage> getMyProducts({
    required int limit,
    required int offset,
  }) => caller.callServerEndpoint<_ihxijtql.ProductPage>(
    'product',
    'getMyProducts',
    {
      'limit': limit,
      'offset': offset,
    },
  );

  _ida.Future<bool> toggleProductAvailability(
    int productId,
    bool isAvailable,
  ) => caller.callServerEndpoint<bool>(
    'product',
    'toggleProductAvailability',
    {
      'productId': productId,
      'isAvailable': isAvailable,
    },
  );

  /// البحث في أسماء المنتجات وأوصافها.
  _ida.Future<_iveqs1l3.ProductPresentationPage> searchProducts(
    String search,
    _ifagbua2.MeerCity city, {
    required int limit,
    required int offset,
  }) => caller.callServerEndpoint<_iveqs1l3.ProductPresentationPage>(
    'product',
    'searchProducts',
    {
      'search': search,
      'city': city,
      'limit': limit,
      'offset': offset,
    },
  );

  /// تعديل منتج
  _ida.Future<_i90cwas4.Product> updateProduct(_i90cwas4.Product input) =>
      caller.callServerEndpoint<_i90cwas4.Product>(
        'product',
        'updateProduct',
        {'input': input},
      );

  /// حذف منتج
  _ida.Future<bool> deleteProduct(int productId) =>
      caller.callServerEndpoint<bool>(
        'product',
        'deleteProduct',
        {'productId': productId},
      );
}

/// {@category Endpoint}
class EndpointSeller extends _isc.EndpointRef {
  EndpointSeller(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'seller';

  /// جلب المعلومات العامة لأسرة منتجة.
  _ida.Future<_ioi0o382.SellerPublicInfo> getPublicSellerInfo(int sellerId) =>
      caller.callServerEndpoint<_ioi0o382.SellerPublicInfo>(
        'seller',
        'getPublicSellerInfo',
        {'sellerId': sellerId},
      );

  /// التحقق من وجود بائع واحد على الأقل في المدينة.
  _ida.Future<bool> hasSellersInCity(_ifagbua2.MeerCity city) =>
      caller.callServerEndpoint<bool>(
        'seller',
        'hasSellersInCity',
        {'city': city},
      );

  /// تفعيل البيع وحفظ بيانات المتجر للمستخدم الحالي.
  _ida.Future<_ihcobg5g.MeerUserProfile> activateSeller(
    String storeName,
    String? storeDescription,
    String storeAddress,
    _ifagbua2.MeerCity storeCity,
    String? storeDistrict,
    double latitude,
    double longitude,
    bool offersDelivery,
    double deliveryFee,
  ) => caller.callServerEndpoint<_ihcobg5g.MeerUserProfile>(
    'seller',
    'activateSeller',
    {
      'storeName': storeName,
      'storeDescription': storeDescription,
      'storeAddress': storeAddress,
      'storeCity': storeCity,
      'storeDistrict': storeDistrict,
      'latitude': latitude,
      'longitude': longitude,
      'offersDelivery': offersDelivery,
      'deliveryFee': deliveryFee,
    },
  );

  /// جلب ملف المستخدم الحالي.
  _ida.Future<_ihcobg5g.MeerUserProfile> getMyProfile() =>
      caller.callServerEndpoint<_ihcobg5g.MeerUserProfile>(
        'seller',
        'getMyProfile',
        {},
      );

  /// حفظ موقع التوصيل في ملف المستخدم الحالي لاستخدامه في الطلبات القادمة.
  _ida.Future<_ihcobg5g.MeerUserProfile> updateMyDeliveryLocation(
    String address,
    double latitude,
    double longitude,
  ) => caller.callServerEndpoint<_ihcobg5g.MeerUserProfile>(
    'seller',
    'updateMyDeliveryLocation',
    {
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
    },
  );

  /// تحديث البيانات الشخصية للحساب الحالي: الاسم وعنوان التوصيل
  /// والإحداثيات الاختيارية.
  ///
  /// تُستخدم هذه العملية من شاشة تعديل معلومات الحساب، وهي متاحة
  /// للعملاء والبائعين على حد سواء. لا تمس حقول المتجر
  /// (`store*`) ولا بيانات الدخول (`phone`/`email`/`role`/`isSeller`).
  ///
  /// قواعد التحقق:
  /// - الاسم مطلوب بعد إزالة المسافات الزائدة.
  /// - العنوان الفارغ يُعامل كقيمة null.
  /// - الإحداثيات يجب أن تأتي معًا أو تُرسلا كلتاهما null.
  /// - إرسال عنوان وإحداثيات null معًا يمسح موقع التوصيل المحفوظ.
  /// - العنوان اليدوي مسموح دون إحداثيات.
  _ida.Future<_ihcobg5g.MeerUserProfile> updateMyAccountProfile(
    String fullName,
    String? address,
    double? latitude,
    double? longitude,
  ) => caller.callServerEndpoint<_ihcobg5g.MeerUserProfile>(
    'seller',
    'updateMyAccountProfile',
    {
      'fullName': fullName,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
    },
  );
}

/// This is an example endpoint that returns a greeting message through
/// its [hello] method.
/// {@category Endpoint}
class EndpointGreeting extends _isc.EndpointRef {
  EndpointGreeting(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'greeting';

  /// Returns a personalized greeting message: "Hello {name}".
  _ida.Future<_iqfsds6k.Greeting> hello(String name) =>
      caller.callServerEndpoint<_iqfsds6k.Greeting>(
        'greeting',
        'hello',
        {'name': name},
      );
}

class Modules {
  Modules(Client client) {
    serverpod_auth_idp = _iaic.Caller(client);
    auth = _i312scxx.Caller(client);
    serverpod_auth_core = _iacc.Caller(client);
  }

  late final _iaic.Caller serverpod_auth_idp;

  late final _i312scxx.Caller auth;

  late final _iacc.Caller serverpod_auth_core;
}

class Client extends _isc.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _isc.MethodCallContext,
      Object,
      StackTrace,
    )?
    onFailedCall,
    Function(_isc.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
    _i85jenna.Client? httpClientOverride,
  }) : super(
         host,
         _il2as5qe.Protocol(),
         securityContext: securityContext,
         streamingConnectionTimeout: streamingConnectionTimeout,
         connectionTimeout: connectionTimeout,
         onFailedCall: onFailedCall,
         onSucceededCall: onSucceededCall,
         disconnectStreamsOnLostInternetConnection:
             disconnectStreamsOnLostInternetConnection,
         httpClientOverride: httpClientOverride,
       ) {
    googleIdp = EndpointGoogleIdp(this);
    jwtRefresh = EndpointJwtRefresh(this);
    appAuth = EndpointAppAuth(this);
    cart = EndpointCart(this);
    chat = EndpointChat(this);
    favorite = EndpointFavorite(this);
    image = EndpointImage(this);
    notification = EndpointNotification(this);
    order = EndpointOrder(this);
    product = EndpointProduct(this);
    seller = EndpointSeller(this);
    greeting = EndpointGreeting(this);
    modules = Modules(this);
  }

  late final EndpointGoogleIdp googleIdp;

  late final EndpointJwtRefresh jwtRefresh;

  late final EndpointAppAuth appAuth;

  late final EndpointCart cart;

  late final EndpointChat chat;

  late final EndpointFavorite favorite;

  late final EndpointImage image;

  late final EndpointNotification notification;

  late final EndpointOrder order;

  late final EndpointProduct product;

  late final EndpointSeller seller;

  late final EndpointGreeting greeting;

  late final Modules modules;

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {
    'googleIdp': googleIdp,
    'jwtRefresh': jwtRefresh,
    'appAuth': appAuth,
    'cart': cart,
    'chat': chat,
    'favorite': favorite,
    'image': image,
    'notification': notification,
    'order': order,
    'product': product,
    'seller': seller,
    'greeting': greeting,
  };

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {
    'serverpod_auth_idp': modules.serverpod_auth_idp,
    'auth': modules.auth,
    'serverpod_auth_core': modules.serverpod_auth_core,
  };
}
