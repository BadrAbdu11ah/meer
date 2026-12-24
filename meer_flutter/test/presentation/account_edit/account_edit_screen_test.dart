import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/presentation/account_edit/bloc/account_edit_bloc.dart';
import 'package:meer_flutter/presentation/account_edit/screen/account_edit_screen.dart';
import 'package:meer_flutter/repository/auth_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

MeerUserProfile _profile({
  String fullName = 'مستخدم تجريبي',
  String? address,
  double? latitude,
  double? longitude,
}) {
  return MeerUserProfile(
    id: 7,
    fullName: fullName,
    phone: '966500000001',
    role: 'customer',
    address: address,
    latitude: latitude,
    longitude: longitude,
    createdAt: DateTime.utc(2026),
  );
}

LinkedAuthMethods _methods({
  bool phoneLinked = true,
  bool googleLinked = false,
}) {
  return LinkedAuthMethods(
    phoneLinked: phoneLinked,
    googleLinked: googleLinked,
  );
}

class _FakeSellerRepository extends Fake implements SellerRepository {
  Either<Failure, MeerUserProfile> updateResult = Right(_profile());

  final updateCalls =
      <
        ({
          String fullName,
          String? address,
          double? latitude,
          double? longitude,
        })
      >[];

  @override
  Future<Either<Failure, MeerUserProfile>> updateMyAccountProfile({
    required String fullName,
    String? address,
    double? latitude,
    double? longitude,
  }) async {
    updateCalls.add((
      fullName: fullName,
      address: address,
      latitude: latitude,
      longitude: longitude,
    ));

    return updateResult;
  }
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  Either<Failure, LinkedAuthMethods> methodsResult = Right(_methods());

  GoogleLinkResult linkResult = GoogleLinkSucceeded(
    _methods(googleLinked: true),
  );

  var linkCalls = 0;

  @override
  Future<Either<Failure, LinkedAuthMethods>> getLinkedAuthMethods() async {
    return methodsResult;
  }

  @override
  Future<GoogleLinkResult> linkGoogleAccount() async {
    linkCalls++;
    return linkResult;
  }
}

class _FakeLocationService extends Fake implements LocationService {
  ({double latitude, double longitude})? coordinates;

  Completer<({double latitude, double longitude})?>? coordinatesGate;

  @override
  Future<({double latitude, double longitude})?> currentCoordinates() async {
    final gate = coordinatesGate;

    if (gate != null) {
      return gate.future;
    }

    return coordinates;
  }
}

class _FakeProfileStore extends Fake implements CurrentUserProfileStore {
  Either<Failure, MeerUserProfile> loadResult = Right(_profile());

  MeerUserProfile? storedProfile;

  @override
  Future<Either<Failure, MeerUserProfile>> getOrLoadProfile() async {
    return loadResult;
  }

  @override
  void setProfile(MeerUserProfile profile) {
    storedProfile = profile;
  }
}

void main() {
  late _FakeSellerRepository sellerRepository;
  late _FakeAuthRepository authRepository;
  late _FakeLocationService locationService;
  late _FakeProfileStore profileStore;
  late AccountEditBloc bloc;

  setUp(() {
    sellerRepository = _FakeSellerRepository();
    authRepository = _FakeAuthRepository();
    locationService = _FakeLocationService();
    profileStore = _FakeProfileStore();

    bloc = AccountEditBloc(
      sellerRepository,
      authRepository,
      locationService,
      profileStore,
    );
  });

  tearDown(() => bloc.close());

  // الشاشة تحتوي على حقل الاسم ثم حقل العنوان.
  Finder nameField() => find.byType(TextFormField).at(0);

  Finder addressField() => find.byType(TextFormField).at(1);

  // البحث عن زر Material من خلال النص الموجود داخله.
  Finder buttonForLabel(String label) {
    final textFinder = find.text(label);

    return find.ancestor(
      of: textFinder,
      matching: find.byWidgetPredicate(
        (widget) => widget is ButtonStyleButton,
      ),
    );
  }

  // الحصول على القائمة القابلة للتمرير داخل شاشة تعديل الحساب.
  Finder accountScrollable() {
    return find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
  }

  /// يخفي لوحة المفاتيح، ثم يمرر القائمة حتى يظهر الزر المطلوب.
  Future<Finder> scrollToButton(
    WidgetTester tester,
    String label,
  ) async {
    tester.binding.focusManager.primaryFocus?.unfocus();

    await tester.pump();

    final textFinder = find.text(label);

    await tester.scrollUntilVisible(
      textFinder,
      180,
      scrollable: accountScrollable(),
      maxScrolls: 40,
    );

    await tester.pump();

    final buttonFinder = buttonForLabel(label);

    expect(
      buttonFinder,
      findsOneWidget,
      reason: 'Button "$label" was not found after scrolling.',
    );

    await tester.ensureVisible(buttonFinder);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    return buttonFinder;
  }

  /// ينتظر حالة محددة من BLoC بدل الاعتماد على تأخير زمني عشوائي.
  Future<AccountEditState> pumpUntilBlocState(
    WidgetTester tester,
    Future<AccountEditState> stateFuture, {
    required String reason,
  }) async {
    final state = await tester.runAsync(() => stateFuture);

    expect(
      state,
      isNotNull,
      reason: reason,
    );

    await tester.pump();

    return state!;
  }

  /// إظهار الزر أولاً ثم الضغط عليه.
  Future<void> tapButton(
    WidgetTester tester, {
    required String label,
  }) async {
    final buttonFinder = await scrollToButton(
      tester,
      label,
    );

    await tester.tap(buttonFinder);

    await tester.pump();
  }

  Future<void> pumpAction(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
  }

  /// يفتح الشاشة كمسار ثانٍ حتى يعمل زر الرجوع بعد الحفظ.
  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BlocProvider.value(
                      value: bloc,
                      child: const AccountEditScreen(),
                    ),
                  ),
                ),
                child: const Text('فتح'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('فتح'));

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    // الاشتراك في نتيجة التحميل قبل إرسال الحدث.
    final loadedStateFuture = bloc.stream.firstWhere(
      (state) => state.maybeWhen(
        ready: (_, _) => true,
        loadError: (_) => true,
        orElse: () => false,
      ),
    );

    bloc.add(const AccountEditEvent.started());

    final loadedState = await pumpUntilBlocState(
      tester,
      loadedStateFuture,
      reason: 'AccountEditBloc did not finish loading.',
    );

    expect(
      loadedState.maybeWhen(
        ready: (_, _) => true,
        orElse: () => false,
      ),
      isTrue,
      reason: 'AccountEditBloc failed to load: $loadedState',
    );

    // بناء الحقول وتنفيذ callback الخاص بتهيئة النموذج.
    await tester.pump();
    await tester.pump();

    expect(find.byType(TextFormField), findsNWidgets(2));
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tapButton(
      tester,
      label: 'حفظ التعديلات',
    );

    await pumpAction(tester);
  }

  testWidgets('loads saved name, address and auth method statuses', (
    tester,
  ) async {
    profileStore.loadResult = Right(
      _profile(
        fullName: 'سارة أحمد',
        address: 'حي النرجس، الرياض',
        latitude: 24.7,
        longitude: 46.6,
      ),
    );

    authRepository.methodsResult = Right(_methods());

    await pumpScreen(tester);

    expect(
      tester.widget<TextFormField>(nameField()).controller!.text,
      'سارة أحمد',
    );

    expect(
      tester.widget<TextFormField>(addressField()).controller!.text,
      'حي النرجس، الرياض',
    );

    expect(find.text('رقم الهاتف'), findsOneWidget);
    expect(find.text('حساب Google'), findsOneWidget);
    expect(find.text('ربط حساب Google'), findsOneWidget);

    // الموقع موجود مسبقًا في الملف الشخصي، ولا يحتاج إلى طلب جديد.
    expect(find.text('تم تحديد موقعك الحالي'), findsOneWidget);
  });

  testWidgets('blocks saving when the name is empty', (tester) async {
    await pumpScreen(tester);

    await tester.enterText(nameField(), '   ');

    await tapSave(tester);

    expect(find.text('الاسم الكامل مطلوب.'), findsOneWidget);
    expect(sellerRepository.updateCalls, isEmpty);
  });

  testWidgets('saves edited profile and returns to the account screen', (
    tester,
  ) async {
    locationService.coordinates = (
      latitude: 21.4,
      longitude: 39.8,
    );

    sellerRepository.updateResult = Right(
      _profile(
        fullName: 'اسم جديد',
        address: 'عنوان جديد',
        latitude: 21.4,
        longitude: 39.8,
      ),
    );

    await pumpScreen(tester);

    await tester.enterText(nameField(), '  اسم جديد  ');
    await tester.enterText(addressField(), 'عنوان جديد');

    // الاشتراك في locationFound قبل الضغط حتى لا نفقد الحالة.
    // الاشتراك في الحالتين قبل طلب الموقع.
    final locationFoundFuture = bloc.stream.firstWhere(
      (state) => state.maybeWhen(
        locationFound: (_, _) => true,
        orElse: () => false,
      ),
    );

    final locationReadyFuture = bloc.stream.firstWhere(
      (state) => state.maybeWhen(
        ready: (_, _) => true,
        orElse: () => false,
      ),
    );

    await tapButton(
      tester,
      label: 'استخدام موقعي الحالي',
    );

    // أولاً: التأكد من استلام الإحداثيات.
    await pumpUntilBlocState(
      tester,
      locationFoundFuture,
      reason: 'BLoC did not emit locationFound.',
    );

    // ثانيًا: انتظار انتهاء العملية وعودة BLoC إلى ready.
    await pumpUntilBlocState(
      tester,
      locationReadyFuture,
      reason: 'BLoC did not return to ready after location lookup.',
    );

    expect(
      find.text('تم تحديد موقعك الحالي'),
      findsOneWidget,
    );

    final savedFuture = bloc.stream.firstWhere(
      (state) => state.maybeWhen(
        saved: (_) => true,
        orElse: () => false,
      ),
    );

    await tapSave(tester);

    await pumpUntilBlocState(
      tester,
      savedFuture,
      reason: 'BLoC did not emit saved after updating the profile.',
    );

    expect(sellerRepository.updateCalls, hasLength(1));

    expect(
      sellerRepository.updateCalls.single,
      (
        fullName: '  اسم جديد  ',
        address: 'عنوان جديد',
        latitude: 21.4,
        longitude: 39.8,
      ),
    );

    expect(profileStore.storedProfile?.fullName, 'اسم جديد');

    // بعد نجاح الحفظ يجب العودة إلى الشاشة السابقة.
    expect(find.text('فتح'), findsOneWidget);
  });

  testWidgets('clearing the location sends null address and coordinates', (
    tester,
  ) async {
    profileStore.loadResult = Right(
      _profile(
        address: 'حي قديم',
        latitude: 24.7,
        longitude: 46.6,
      ),
    );

    await pumpScreen(tester);

    await tapButton(
      tester,
      label: 'مسح الموقع',
    );

    await pumpAction(tester);

    await tapSave(tester);

    expect(sellerRepository.updateCalls, hasLength(1));

    expect(
      sellerRepository.updateCalls.single.address,
      isNull,
    );

    expect(sellerRepository.updateCalls.single.latitude, isNull);
    expect(sellerRepository.updateCalls.single.longitude, isNull);
  });

  testWidgets('tapping link Google calls the repository once and updates', (
    tester,
  ) async {
    await pumpScreen(tester);

    // الاشتراك في googleLinked قبل الضغط.
    final googleLinkedFuture = bloc.stream.firstWhere(
      (state) => state.maybeWhen(
        googleLinked: (_) => true,
        orElse: () => false,
      ),
    );

    await tapButton(
      tester,
      label: 'ربط حساب Google',
    );

    await pumpUntilBlocState(
      tester,
      googleLinkedFuture,
      reason: 'BLoC did not emit googleLinked.',
    );

    expect(authRepository.linkCalls, 1);
    expect(find.text('ربط حساب Google'), findsNothing);
    expect(find.text('مرتبط'), findsWidgets);
  });

  testWidgets('linked Google shows as linked with no replace action', (
    tester,
  ) async {
    authRepository.methodsResult = Right(
      _methods(googleLinked: true),
    );

    await pumpScreen(tester);

    expect(find.text('ربط حساب Google'), findsNothing);
    expect(find.text('مرتبط'), findsWidgets);
  });

  testWidgets('unverified phone disables the Google link action', (
    tester,
  ) async {
    authRepository.methodsResult = Right(
      _methods(
        phoneLinked: false,
        googleLinked: false,
      ),
    );

    await pumpScreen(tester);

    expect(find.text('ربط حساب Google'), findsNothing);

    expect(
      find.text('يجب توثيق رقم الهاتف أولاً قبل ربط حساب Google.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'clear location action appears after typing into an initially empty address',
    (tester) async {
      profileStore.loadResult = Right(_profile());

      await pumpScreen(tester);

      expect(find.text('مسح الموقع'), findsNothing);

      await tester.enterText(addressField(), 'عنوان يدوي');
      await tester.pump();

      expect(find.text('مسح الموقع'), findsOneWidget);

      await tapButton(
        tester,
        label: 'مسح الموقع',
      );

      await tester.pump();

      expect(
        tester.widget<TextFormField>(addressField()).controller!.text,
        '',
      );

      expect(find.text('مسح الموقع'), findsNothing);

      await tapSave(tester);

      expect(sellerRepository.updateCalls, hasLength(1));
      expect(sellerRepository.updateCalls.single.address, isNull);
      expect(sellerRepository.updateCalls.single.latitude, isNull);
      expect(sellerRepository.updateCalls.single.longitude, isNull);
    },
  );

  testWidgets('all account edit controls are disabled while locating', (
    tester,
  ) async {
    profileStore.loadResult = Right(
      _profile(
        address: 'عنوان محفوظ',
        latitude: 24.7,
        longitude: 46.6,
      ),
    );

    // إبقاء طلب تحديد الموقع معلقًا حتى نفحص تعطيل العناصر.
    locationService.coordinatesGate = Completer();

    await pumpScreen(tester);

    // الاشتراك في locating قبل الضغط على الزر.
    final locatingFuture = bloc.stream.firstWhere(
      (state) => state.maybeWhen(
        locating: () => true,
        orElse: () => false,
      ),
    );

    await tapButton(
      tester,
      label: 'استخدام موقعي الحالي',
    );

    await pumpUntilBlocState(
      tester,
      locatingFuture,
      reason: 'BLoC did not enter locating state.',
    );

    // إعادة بناء الواجهة وفق حالة locating.
    await tester.pump();

    // تعطيل حقول الإدخال.
    expect(
      tester.widget<TextFormField>(nameField()).enabled,
      isFalse,
    );

    expect(
      tester.widget<TextFormField>(addressField()).enabled,
      isFalse,
    );

    // تعطيل زر تحديد الموقع.
    final locationFinder = await scrollToButton(
      tester,
      'استخدام موقعي الحالي',
    );

    final location = tester.widget<ButtonStyleButton>(
      locationFinder,
    );

    expect(location.onPressed, isNull);

    // تعطيل زر الحفظ.
    final saveFinder = await scrollToButton(
      tester,
      'حفظ التعديلات',
    );

    final save = tester.widget<ButtonStyleButton>(
      saveFinder,
    );

    expect(save.onPressed, isNull);

    // تعطيل ربط Google.
    final googleFinder = await scrollToButton(
      tester,
      'ربط حساب Google',
    );

    final google = tester.widget<ButtonStyleButton>(
      googleFinder,
    );

    expect(google.onPressed, isNull);

    // تعطيل مسح الموقع.
    final clearFinder = await scrollToButton(
      tester,
      'مسح الموقع',
    );

    final clear = tester.widget<ButtonStyleButton>(
      clearFinder,
    );

    expect(clear.onPressed, isNull);

    // إنهاء العملية المعلقة وتنظيف حالة BLoC.
    locationService.coordinatesGate!.complete(
      (
        latitude: 21.4,
        longitude: 39.8,
      ),
    );

    // ننتظر عودة BLoC إلى ready.
    final readyFuture = bloc.stream.firstWhere(
      (state) => state.maybeWhen(
        ready: (_, _) => true,
        orElse: () => false,
      ),
    );

    await pumpUntilBlocState(
      tester,
      readyFuture,
      reason: 'BLoC did not return to ready after location lookup.',
    );

    expect(
      bloc.state.maybeWhen(
        ready: (_, _) => true,
        orElse: () => false,
      ),
      isTrue,
    );
  });
}
