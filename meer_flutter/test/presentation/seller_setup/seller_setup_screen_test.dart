import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/presentation/seller_setup/bloc/seller_setup_bloc.dart';
import 'package:meer_flutter/presentation/seller_setup/screen/seller_setup_screen.dart';
import 'package:meer_flutter/presentation/shared/phone_link/bloc/phone_link_bloc.dart';
import 'package:meer_flutter/presentation/shared/phone_link/widgets/phone_link_section.dart';
import 'package:meer_flutter/repository/auth_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

class _FakeSellerRepository extends Fake implements SellerRepository {
  var activateCalls = 0;
  Either<Failure, MeerUserProfile> activateResult = Right(_profile());

  @override
  Future<Either<Failure, MeerUserProfile>> activateSeller({
    required String storeName,
    String? storeDescription,
    required String storeAddress,
    required MeerCity city,
    String? district,
    required double latitude,
    required double longitude,
    required bool offersDelivery,
    required double deliveryFee,
  }) async {
    activateCalls++;
    return activateResult;
  }
}

class _FakeLocationService extends Fake implements LocationService {
  @override
  Future<({double latitude, double longitude})?> currentCoordinates() async {
    return (latitude: 24.5, longitude: 46.6);
  }
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  Either<Failure, LinkedAuthMethods> methodsResult = Right(
    LinkedAuthMethods(phoneLinked: false, googleLinked: true),
  );
  Either<Failure, bool> sendOtpResult = const Right(true);
  PhoneLinkResult verifyResult = PhoneLinkLinked(
    LinkedAuthMethods(phoneLinked: true, googleLinked: true),
  );

  @override
  Future<Either<Failure, LinkedAuthMethods>> getLinkedAuthMethods() async {
    return methodsResult;
  }

  @override
  Future<Either<Failure, bool>> sendOtp({required String phone}) async {
    return sendOtpResult;
  }

  @override
  Future<PhoneLinkResult> verifyPhoneLinkOtp({
    required String phone,
    required String code,
  }) async {
    return verifyResult;
  }

  @override
  Future<PhoneLinkResult> confirmPhoneAccountMerge() async {
    return PhoneLinkMergeCompleted(
      LinkedAuthMethods(phoneLinked: true, googleLinked: true),
    );
  }

  @override
  void cancelPhoneAccountMerge() {}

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
    return Right(_profile());
  }

  @override
  Future<Either<Failure, MeerUserProfile>> refreshProfile() async {
    return Right(_profile());
  }
}

MeerUserProfile _profile({String phone = '966500000001'}) {
  return MeerUserProfile(
    authUserId: UuidValue.fromString('00000000-0000-4000-8000-000000000001'),
    fullName: 'بائع تجريبي',
    phone: phone,
    role: 'seller',
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

void main() {
  late SellerSetupBloc sellerSetupBloc;
  late PhoneLinkBloc phoneLinkBloc;

  late _FakeAuthRepository authRepository;
  late _FakeSellerRepository sellerRepository;

  var blocsCreated = false;

  setUp(() {
    authRepository = _FakeAuthRepository();
    sellerRepository = _FakeSellerRepository();
  });

  tearDown(() async {
    if (!blocsCreated) return;
    await sellerSetupBloc.close();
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

    sellerSetupBloc = SellerSetupBloc(
      sellerRepository,
      _FakeLocationService(),
    );

    phoneLinkBloc = PhoneLinkBloc(authRepository, _FakeProfileStore());
    phoneLinkBloc.add(const PhoneLinkStarted());
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    MeerUserProfile? initialProfile,
  }) async {
    createBlocs();

    await tester.binding.setSurfaceSize(const Size(1400, 3600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        routes: {
          AppRoute.sellerProductsScreen: (_) =>
              const Scaffold(body: Text('صفحة المنتجات')),
        },
        home: MultiBlocProvider(
          providers: [
            BlocProvider<SellerSetupBloc>.value(value: sellerSetupBloc),
            BlocProvider<PhoneLinkBloc>.value(value: phoneLinkBloc),
          ],
          child: SellerSetupScreen(initialProfile: initialProfile),
        ),
      ),
    );

    await pumpUntil(
      tester,
      () => phoneLinkBloc.state.methods != null,
    );
    await tester.pump();
  }

  Finder submitButton() => find.widgetWithText(
    FilledButton,
    'حفظ البيانات وتفعيل البيع',
  );

  Finder editSubmitButton() =>
      find.widgetWithText(FilledButton, 'حفظ التعديلات');

  bool submitEnabled(WidgetTester tester) {
    return tester.widget<FilledButton>(submitButton()).onPressed != null;
  }

  bool editSubmitEnabled(WidgetTester tester) {
    return tester.widget<FilledButton>(editSubmitButton()).onPressed != null;
  }

  testWidgets(
    'shows the shared PhoneLinkSection with the link action and a '
    'disabled submit when the phone is not linked',
    (tester) async {
      await pumpScreen(tester);

      expect(find.byType(PhoneLinkSection), findsOneWidget);
      expect(find.text('ربط رقم هاتف'), findsOneWidget);
      expect(submitEnabled(tester), isFalse);
    },
  );

  testWidgets(
    'shows the verified phone without an OTP form and enables submit '
    'when already linked',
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
    'linking the phone inside the screen enables submit and '
    'activation succeeds without reopening',
    (tester) async {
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
      await tester.pump();

      expect(submitEnabled(tester), isTrue);

      // ملء الحقول الإلزامية ثم التفعيل.
      await tester.enterText(
        find.widgetWithText(TextField, 'اسم الأسرة أو المتجر'),
        'أسرة الاختبار',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'عنوان الاستلام من الأسرة'),
        'شارع الملك فهد',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'خط العرض Latitude'),
        '24.5',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'خط الطول Longitude'),
        '46.6',
      );
      await tester.pump();

      await tester.tap(submitButton());
      await pumpUntil(
        tester,
        () => sellerSetupBloc.state.maybeWhen(
          success: (_) => true,
          orElse: () => false,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(sellerRepository.activateCalls, 1);
      expect(find.text('صفحة المنتجات'), findsOneWidget);
    },
  );

  testWidgets(
    'submit stays disabled when the phone link methods fail to load',
    (tester) async {
      authRepository.methodsResult = const Left(
        ServerFailure('تعذر الاتصال'),
      );

      createBlocs();

      await tester.binding.setSurfaceSize(const Size(1400, 3600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<SellerSetupBloc>.value(value: sellerSetupBloc),
              BlocProvider<PhoneLinkBloc>.value(value: phoneLinkBloc),
            ],
            child: const SellerSetupScreen(),
          ),
        ),
      );

      // امنح PhoneLinkBloc فرصة معالجة النتيجة الفاشلة.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }

      expect(
        find.text('تعذر تحميل حالة ربط رقم الهاتف.'),
        findsOneWidget,
      );
      expect(submitEnabled(tester), isFalse);
    },
  );

  testWidgets(
    'location coordinates entered before linking are preserved '
    'after the phone status changes',
    (tester) async {
      await pumpScreen(tester);

      await tester.enterText(
        find.widgetWithText(TextField, 'خط العرض Latitude'),
        '24.7136',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'خط الطول Longitude'),
        '46.6753',
      );

      // تغيير حالة الهاتف لا يعيد بناء الحقول.
      authRepository.methodsResult = Right(
        LinkedAuthMethods(phoneLinked: true, googleLinked: true),
      );
      phoneLinkBloc.add(const PhoneLinkStarted());
      await pumpUntil(
        tester,
        () => phoneLinkBloc.state.isPhoneLinked == true,
      );
      await tester.pump();

      expect(
        tester
            .widget<TextField>(
              find.widgetWithText(TextField, 'خط العرض Latitude'),
            )
            .controller
            ?.text,
        '24.7136',
      );
      expect(
        tester
            .widget<TextField>(
              find.widgetWithText(TextField, 'خط الطول Longitude'),
            )
            .controller
            ?.text,
        '46.6753',
      );
    },
  );

  group('edit mode (existing seller)', () {
    testWidgets(
      'shows PhoneLinkSection but keeps submit enabled without a '
      'linked phone',
      (tester) async {
        await pumpScreen(tester, initialProfile: _sellerProfile());

        expect(find.byType(PhoneLinkSection), findsOneWidget);
        expect(find.text('ربط رقم هاتف'), findsOneWidget);
        expect(editSubmitEnabled(tester), isTrue);
      },
    );

    testWidgets(
      'saves edits without requiring phone link confirmation',
      (tester) async {
        await pumpScreen(tester, initialProfile: _sellerProfile());

        await tester.tap(editSubmitButton());
        await pumpUntil(
          tester,
          () => sellerSetupBloc.state.maybeWhen(
            success: (_) => true,
            orElse: () => false,
          ),
        );
        await tester.pump();

        expect(sellerRepository.activateCalls, 1);
        expect(find.text('تم حفظ بيانات الأسرة.'), findsOneWidget);
      },
    );
  });
}

MeerUserProfile _sellerProfile() {
  return MeerUserProfile(
    authUserId: UuidValue.fromString('00000000-0000-4000-8000-000000000001'),
    fullName: 'بائع تجريبي',
    phone: '966500000001',
    role: 'seller',
    storeName: 'أسرة موجودة',
    storeAddress: 'شارع التعديل',
    storeCity: MeerCity.madinah,
    storeLatitude: 24.5,
    storeLongitude: 46.6,
    offersDelivery: false,
    deliveryFee: 0,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}
