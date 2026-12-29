import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/presentation/cart/bloc/cart_bloc.dart';
import 'package:meer_flutter/presentation/cart/models/cart_item.dart';
import 'package:meer_flutter/presentation/checkout/bloc/checkout_bloc.dart';
import 'package:meer_flutter/presentation/checkout/screen/checkout_screen.dart';
import 'package:meer_flutter/presentation/shared/phone_link/bloc/phone_link_bloc.dart';
import 'package:meer_flutter/presentation/shared/phone_link/widgets/phone_link_section.dart';
import 'package:meer_flutter/repository/auth_repository.dart';
import 'package:meer_flutter/repository/cart_repository.dart';
import 'package:meer_flutter/repository/order_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

class _FakeSellerRepository extends Fake implements SellerRepository {
  @override
  Future<Either<Failure, SellerPublicInfo>> getPublicSellerInfo({
    required int sellerId,
  }) async {
    return Right(
      SellerPublicInfo(
        sellerId: sellerId,
        storeName: 'أسرة تجريبية',
        offersDelivery: true,
        deliveryFee: 10,
      ),
    );
  }

  @override
  Future<Either<Failure, MeerUserProfile>> getMyProfile() async {
    return Right(_profile);
  }

  @override
  Future<Either<Failure, MeerUserProfile>> updateMyDeliveryLocation({
    required String address,
    required double latitude,
    required double longitude,
  }) async {
    return Right(_profile);
  }
}

class _FakeLocationService extends Fake implements LocationService {}

class _FakeCartRepository extends Fake implements CartRepository {
  @override
  Future<Either<Failure, List<CartItem>>> getMyCart() async {
    return Right([_cartItem()]);
  }

  @override
  Future<Either<Failure, List<CartItem>>> clearCart() async {
    return const Right(<CartItem>[]);
  }
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  Either<Failure, LinkedAuthMethods> methodsResult = Right(
    LinkedAuthMethods(phoneLinked: false, googleLinked: true),
  );
  var sendOtpCalls = 0;
  String? sentOtpPhone;
  Either<Failure, bool> sendOtpResult = const Right(true);
  PhoneLinkResult verifyResult = PhoneLinkLinked(
    LinkedAuthMethods(phoneLinked: true, googleLinked: true),
  );
  var verifyCalls = 0;
  var confirmCalls = 0;
  var cancelCalls = 0;
  PhoneLinkResult confirmResult = PhoneLinkMergeCompleted(
    LinkedAuthMethods(phoneLinked: true, googleLinked: true),
  );

  @override
  Future<Either<Failure, LinkedAuthMethods>> getLinkedAuthMethods() async {
    return methodsResult;
  }

  @override
  Future<Either<Failure, bool>> sendOtp({
    required String phone,
  }) async {
    sendOtpCalls++;
    sentOtpPhone = phone;
    return sendOtpResult;
  }

  @override
  Future<PhoneLinkResult> verifyPhoneLinkOtp({
    required String phone,
    required String code,
  }) async {
    verifyCalls++;
    return verifyResult;
  }

  @override
  Future<PhoneLinkResult> confirmPhoneAccountMerge() async {
    confirmCalls++;
    return confirmResult;
  }

  @override
  void cancelPhoneAccountMerge() {
    cancelCalls++;
  }

  @override
  bool get phoneMergeAuthMethodsRefreshPending => false;

  @override
  Future<LinkedAuthMethods?> refreshPhoneMergeAuthMethods() async {
    return null;
  }
}

class _FakeProfileStore extends Fake implements CurrentUserProfileStore {
  @override
  Future<Either<Failure, MeerUserProfile>> getOrLoadProfile() async {
    return Right(_profile);
  }

  @override
  Future<Either<Failure, MeerUserProfile>> refreshProfile() async {
    return Right(_profile);
  }
}

final _profile = MeerUserProfile(
  authUserId: UuidValue.fromString('00000000-0000-4000-8000-000000000001'),
  fullName: 'مستخدم الاختبار',
  phone: '966500000001',
  role: 'customer',
  createdAt: DateTime.utc(2026, 1, 1),
);

CartItem _cartItem() {
  return CartItem(
    product: Product(
      id: 3,
      sellerId: 9,
      name: 'منتج تجريبي',
      price: 25,
      isAvailable: true,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
    sellerName: 'أسرة تجريبية',
    quantity: 1,
  );
}

void main() {
  late CartBloc cartBloc;
  late CheckoutBloc checkoutBloc;
  late PhoneLinkBloc phoneLinkBloc;
  late int createCalls;
  var blocsCreated = false;

  late _FakeAuthRepository authRepository;

  setUp(() {
    createCalls = 0;
    blocsCreated = false;
    authRepository = _FakeAuthRepository();
  });

  tearDown(() async {
    if (!blocsCreated) return;
    await cartBloc.close();
    await checkoutBloc.close();
    await phoneLinkBloc.close();
  });

  Future<void> pumpUntil(
    WidgetTester tester,
    bool Function() condition, {
    int maxPumps = 100,
  }) async {
    for (var i = 0; i < maxPumps && !condition(); i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(condition(), isTrue, reason: 'timed out waiting for condition');
  }

  /// ينشئ الـ BLoCs داخل جسم الاختبار (منطقة FakeAsync) حتى تصل
  /// مهامها غير المتزامنة عبر `tester.pump`.
  void createBlocs() {
    blocsCreated = true;

    cartBloc = CartBloc(_FakeCartRepository());
    // ignore: invalid_use_of_visible_for_testing_member
    cartBloc.emit(CartState(items: [_cartItem()]));

    checkoutBloc = CheckoutBloc(
      OrderRepository(
        createOrderCall: (items, address, latitude, longitude, method) async {
          createCalls++;
          return OrderInfo(
            id: 100,
            customerId: 1,
            sellerId: 9,
            status: 'pending',
            totalAmount: 25,
            fulfillmentMethod: 'pickup',
            createdAt: DateTime.utc(2026, 1, 1),
          );
        },
      ),
      _FakeSellerRepository(),
      _FakeLocationService(),
    );

    phoneLinkBloc = PhoneLinkBloc(authRepository, _FakeProfileStore());
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    createBlocs();

    await tester.binding.setSurfaceSize(const Size(1400, 3200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    phoneLinkBloc.add(const PhoneLinkStarted());

    await tester.pumpWidget(
      MaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider<CartBloc>.value(value: cartBloc),
            BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
            BlocProvider<PhoneLinkBloc>.value(value: phoneLinkBloc),
          ],
          child: const CheckoutScreen(),
        ),
      ),
    );

    await pumpUntil(
      tester,
      () =>
          checkoutBloc.state is CheckoutReady &&
          phoneLinkBloc.state.methods != null,
    );
    // اسمح للمستمع بمزامنة الحالة إلى CheckoutBloc.
    await tester.pump();
  }

  Finder submitButton() => find.widgetWithText(FilledButton, 'تأكيد الطلب');

  bool submitEnabled(WidgetTester tester) {
    return tester.widget<FilledButton>(submitButton()).onPressed != null;
  }

  testWidgets(
    'shows the shared PhoneLinkSection with the link action when the '
    'phone is not linked',
    (tester) async {
      await pumpScreen(tester);

      expect(find.byType(PhoneLinkSection), findsOneWidget);
      expect(find.text('ربط رقم هاتف'), findsOneWidget);
      expect(submitEnabled(tester), isFalse);
      expect(
        find.text('يجب توثيق رقم هاتفك قبل تأكيد الطلب.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'shows the verified phone without an OTP form when already linked',
    (tester) async {
      authRepository.methodsResult = Right(
        LinkedAuthMethods(phoneLinked: true, googleLinked: true),
      );

      await pumpScreen(tester);

      expect(find.byType(PhoneLinkSection), findsOneWidget);
      expect(find.text('966500000001'), findsOneWidget);
      expect(find.text('تم توثيق رقم هاتفك بنجاح.'), findsOneWidget);
      expect(find.text('إرسال رمز التحقق'), findsNothing);
      expect(submitEnabled(tester), isTrue);
    },
  );

  testWidgets(
    'linking the phone through the shared section enables submit and '
    'creates the order without reopening the screen',
    (tester) async {
      // نجاح الربط المباشر يعيد طرق المصادقة المحدثة.
      authRepository.verifyResult = PhoneLinkLinked(
        LinkedAuthMethods(phoneLinked: true, googleLinked: true),
      );

      await pumpScreen(tester);
      expect(submitEnabled(tester), isFalse);

      // فتح نموذج الربط.
      await tester.tap(find.text('ربط رقم هاتف'));
      await tester.pump();

      await tester.enterText(
        find.descendant(
          of: find.byType(PhoneLinkSection),
          matching: find.byType(TextField),
        ),
        '0500000009',
      );
      await tester.tap(find.text('إرسال رمز التحقق'));
      await pumpUntil(tester, () => phoneLinkBloc.state.isCodeSent);
      await tester.pump();

      // حقل الرمز هو ثاني TextField داخل القسم.
      final codeFields = find.descendant(
        of: find.byType(PhoneLinkSection),
        matching: find.byType(TextField),
      );
      await tester.enterText(codeFields.at(1), '123456');
      await tester.tap(find.text('تأكيد ربط رقم الهاتف'));
      await pumpUntil(
        tester,
        () => phoneLinkBloc.state.isPhoneLinked == true,
      );
      // اسمح بمزامنة PhoneLinkBloc → CheckoutBloc وإعادة البناء.
      await pumpUntil(
        tester,
        () {
          final s = checkoutBloc.state;
          return s is CheckoutReady && s.isPhoneLinked;
        },
      );
      await tester.pump();

      expect(find.text('تم ربط رقم الهاتف بنجاح.'), findsOneWidget);
      expect(submitEnabled(tester), isTrue);

      await tester.tap(submitButton());
      await pumpUntil(tester, () => checkoutBloc.state is CheckoutSuccess);
      await tester.pump();

      expect(createCalls, 1);
      expect(find.text('تم استلام طلبك بنجاح'), findsOneWidget);
    },
  );

  testWidgets(
    'submit stays disabled when the phone link methods fail to load',
    (tester) async {
      authRepository.methodsResult = const Left(
        ServerFailure('تعذر الاتصال'),
      );

      createBlocs();

      await tester.binding.setSurfaceSize(const Size(1400, 3200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      phoneLinkBloc.add(const PhoneLinkStarted());

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<CartBloc>.value(value: cartBloc),
              BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
              BlocProvider<PhoneLinkBloc>.value(value: phoneLinkBloc),
            ],
            child: const CheckoutScreen(),
          ),
        ),
      );

      await pumpUntil(tester, () => checkoutBloc.state is CheckoutReady);
      await tester.pump();
      // امنح PhoneLinkBloc فرصة معالجة النتيجة الفاشلة.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }

      expect(
        find.text('تعذر تحميل حالة ربط رقم الهاتف.'),
        findsOneWidget,
      );
      expect(submitEnabled(tester), isFalse);
    },
  );
}
