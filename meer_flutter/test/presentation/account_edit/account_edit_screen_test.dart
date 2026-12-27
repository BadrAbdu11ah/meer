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

GoogleMergeConfirmationDetails _mergeDetails() {
  return GoogleMergeConfirmationDetails(
    primaryDisplayName: 'متجر العائلة',
    primaryIsSeller: true,
    expiresAt: DateTime.utc(2026, 12, 26, 13),
  );
}

PhoneMergeConfirmationDetails _phoneMergeDetails() {
  return PhoneMergeConfirmationDetails(
    secondaryDisplayName: 'حساب هاتف قديم',
    secondaryIsSeller: true,
    expiresAt: DateTime.utc(2026, 12, 27, 13),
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

  GoogleLinkResult confirmResult = const GoogleLinkMerged();

  Completer<GoogleLinkResult>? linkGate;

  var confirmCalls = 0;
  var cancelCalls = 0;

  var linkCalls = 0;

  Either<Failure, bool> sendOtpResult = const Right(true);
  Completer<Either<Failure, bool>>? sendOtpGate;
  final sendOtpPhones = <String>[];

  PhoneLinkResult verifyResult = PhoneLinkLinked(
    _methods(phoneLinked: true, googleLinked: true),
  );
  Completer<PhoneLinkResult>? verifyGate;
  final verifyCalls = <({String phone, String code})>[];

  PhoneLinkResult phoneConfirmResult = PhoneLinkMergeCompleted(
    _methods(phoneLinked: true, googleLinked: true),
  );
  var phoneConfirmCalls = 0;
  var phoneCancelCalls = 0;

  LinkedAuthMethods? phoneMergeRefreshResult;
  var phoneMergeRefreshCalls = 0;
  var phoneMergeRefreshPending = false;

  @override
  Future<Either<Failure, LinkedAuthMethods>> getLinkedAuthMethods() async {
    return methodsResult;
  }

  @override
  Future<Either<Failure, bool>> sendOtp({required String phone}) async {
    sendOtpPhones.add(phone);

    final gate = sendOtpGate;
    if (gate != null) return gate.future;

    return sendOtpResult;
  }

  @override
  Future<PhoneLinkResult> verifyPhoneLinkOtp({
    required String phone,
    required String code,
  }) async {
    verifyCalls.add((phone: phone, code: code));

    final gate = verifyGate;
    if (gate != null) return gate.future;

    return verifyResult;
  }

  @override
  Future<PhoneLinkResult> confirmPhoneAccountMerge() async {
    phoneConfirmCalls++;
    return phoneConfirmResult;
  }

  @override
  void cancelPhoneAccountMerge() {
    phoneCancelCalls++;
  }

  @override
  bool get phoneMergeAuthMethodsRefreshPending => phoneMergeRefreshPending;

  @override
  Future<LinkedAuthMethods?> refreshPhoneMergeAuthMethods() async {
    phoneMergeRefreshCalls++;
    final result = phoneMergeRefreshResult;

    if (result != null) phoneMergeRefreshPending = false;

    return result;
  }

  @override
  Future<GoogleLinkResult> linkGoogleAccount() async {
    linkCalls++;

    final gate = linkGate;
    if (gate != null) return gate.future;

    return linkResult;
  }

  @override
  Future<GoogleLinkResult> confirmGoogleAccountMerge() async {
    confirmCalls++;
    return confirmResult;
  }

  @override
  void cancelGoogleAccountMerge() {
    cancelCalls++;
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
  Either<Failure, MeerUserProfile> refreshResult = Right(_profile());

  MeerUserProfile? storedProfile;

  @override
  Future<Either<Failure, MeerUserProfile>> getOrLoadProfile() async {
    return loadResult;
  }

  @override
  Future<Either<Failure, MeerUserProfile>> refreshProfile() async {
    return refreshResult;
  }

  @override
  void setProfile(MeerUserProfile profile) {
    storedProfile = profile;
  }
}

class _RecordingNavigatorObserver extends NavigatorObserver {
  final pushedRoutes = <Route<dynamic>>[];

  @override
  void didPush(
    Route<dynamic> route,
    Route<dynamic>? previousRoute,
  ) {
    pushedRoutes.add(route);
    super.didPush(route, previousRoute);
  }
}

void main() {
  late _FakeSellerRepository sellerRepository;
  late _FakeAuthRepository authRepository;
  late _FakeLocationService locationService;
  late _FakeProfileStore profileStore;
  late _RecordingNavigatorObserver navigatorObserver;
  late AccountEditBloc bloc;

  setUp(() {
    sellerRepository = _FakeSellerRepository();
    authRepository = _FakeAuthRepository();
    locationService = _FakeLocationService();
    profileStore = _FakeProfileStore();
    navigatorObserver = _RecordingNavigatorObserver();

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
    return find.byType(Scrollable).first;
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
        navigatorObservers: [navigatorObserver],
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

  testWidgets('shows merge confirmation after link request', (
    tester,
  ) async {
    authRepository.linkResult = GoogleLinkMergeConfirmationRequired(
      _mergeDetails(),
    );
    authRepository.linkGate = Completer<GoogleLinkResult>();

    await pumpScreen(tester);

    await tapButton(
      tester,
      label: 'ربط حساب Google',
    );

    expect(authRepository.linkCalls, 1);

    // الاشتراك في حالة الدمج قبل إكمال الطلب المعلق حتى لا يفوت
    // الحدث. نبقي نفس نمط بقية الاختبارات: runAsync داخل
    // pumpUntilBlocState يتيح للـ stream إيصال الحالة إلى
    // BlocListener، ثم pump واحد يبني بطاقة المراجعة.
    final mergeStateFuture = bloc.stream.firstWhere(
      (state) => state.maybeWhen(
        googleMergeConfirmationRequired: (_) => true,
        orElse: () => false,
      ),
    );

    authRepository.linkGate!.complete(authRepository.linkResult);

    await pumpUntilBlocState(
      tester,
      mergeStateFuture,
      reason: 'BLoC did not emit googleMergeConfirmationRequired.',
    );

    expect(
      bloc.state.maybeWhen(
        googleMergeConfirmationRequired: (_) => true,
        orElse: () => false,
      ),
      isTrue,
    );

    // التحقق من ظهور بطاقة مراجعة الدمج.
    expect(
      find.text('تم العثور على حساب Google مرتبط بحساب آخر.'),
      findsOneWidget,
    );
    expect(find.text('متجر العائلة'), findsOneWidget);
    expect(find.text('حساب بائع'), findsOneWidget);
    expect(find.text('مراجعة دمج الحسابين'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);

    expect(authRepository.confirmCalls, 0);
    expect(authRepository.cancelCalls, 0);

    // فتح نافذة التأكيد من خلال تفاعل المستخدم.
    // بطاقة الدمج ليست داخل Scrollable، لذا نضغط الزر مباشرة.
    await tester.tap(buttonForLabel('مراجعة دمج الحسابين'));

    await tester.pump();

    // انتظار ظهور نافذة التأكيد.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));

      if (find.byType(AlertDialog).evaluate().isNotEmpty) {
        break;
      }
    }

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('تأكيد دمج الحسابين'), findsOneWidget);

    // الاسم ودور الحساب يظهران أيضًا في البطاقة خلف النافذة،
    // لذا نحصر التحقق داخل الـ AlertDialog.
    final dialogFinder = find.byType(AlertDialog);

    expect(
      find.descendant(
        of: dialogFinder,
        matching: find.text('متجر العائلة'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: dialogFinder,
        matching: find.text('حساب بائع'),
      ),
      findsOneWidget,
    );
    expect(find.text('موافقة ودمج الحسابين'), findsOneWidget);

    // لم تتم الموافقة أو الإلغاء بعد.
    expect(authRepository.confirmCalls, 0);
    expect(authRepository.cancelCalls, 0);
  });

  testWidgets('test navigator can display a dialog', (tester) async {
    await pumpScreen(tester);

    final context = tester.element(
      find.byType(AccountEditScreen),
    );

    final dialogFuture = showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(
        title: Text('Dialog control test'),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Dialog control test'), findsOneWidget);

    Navigator.of(context, rootNavigator: true).pop();

    await tester.pumpAndSettle();
    await dialogFuture;
  });

  group('phone link', () {
    /// سطح أطول حتى تُبنى كل عناصر القائمة الكسولة دفعة واحدة.
    void useTallSurface(WidgetTester tester) {
      tester.view.physicalSize = const Size(1400, 3200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    /// يفتح نموذج ربط الهاتف: يضغط الزر ثم يدخل الرقم ويرسل OTP.
    Future<void> openPhoneLinkFormAndSendOtp(WidgetTester tester) async {
      await tapButton(tester, label: 'ربط رقم هاتف');
      await pumpAction(tester);

      expect(find.text('إرسال رمز التحقق'), findsOneWidget);

      // حقل الهاتف هو TextFormField الثالث (الاسم، العنوان، الهاتف).
      await tester.scrollUntilVisible(
        find.text('رقم سعودي يبدأ بـ 05'),
        180,
        scrollable: accountScrollable(),
        maxScrolls: 40,
      );
      await tester.pump();

      await tester.enterText(
        find.byType(TextFormField).at(2),
        '0500000001',
      );

      final otpSentFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          phoneLinkOtpSent: (_) => true,
          orElse: () => false,
        ),
      );

      final readyFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          ready: (_, _) => true,
          orElse: () => false,
        ),
      );

      await tapButton(tester, label: 'إرسال رمز التحقق');

      await pumpUntilBlocState(
        tester,
        otpSentFuture,
        reason: 'BLoC did not emit phoneLinkOtpSent.',
      );

      // انتظار عودة الحالة العابرة إلى ready قبل فحص الواجهة.
      await pumpUntilBlocState(
        tester,
        readyFuture,
        reason: 'BLoC did not return to ready after sending OTP.',
      );

      await pumpAction(tester);

      expect(find.text('رمز التحقق'), findsWidgets);
      expect(find.text('تأكيد الربط'), findsOneWidget);
    }

    /// يُكمل إدخال الرمز ويضغط «تأكيد الربط».
    Future<void> enterCodeAndConfirm(WidgetTester tester) async {
      // حقل الرمز هو TextFormField الرابع بعد ظهوره؛ قد يحتاج
      // التمرير لأن القائمة تبني العناصر الكسول.
      await tester.scrollUntilVisible(
        find.text('رمز OTP المرسل إلى جوالك'),
        180,
        scrollable: accountScrollable(),
        maxScrolls: 40,
      );
      await tester.pump();

      await tester.enterText(
        find.byType(TextFormField).at(3),
        '123456',
      );

      await tapButton(tester, label: 'تأكيد الربط');
    }

    testWidgets(
      'shows the phone link button only for Google-linked accounts',
      (tester) async {
        useTallSurface(tester);
        authRepository.methodsResult = Right(
          _methods(phoneLinked: false, googleLinked: true),
        );

        await pumpScreen(tester);

        expect(find.text('ربط رقم هاتف'), findsOneWidget);
        expect(find.text('غير مرتبط'), findsWidgets);
      },
    );

    testWidgets('hides the phone link button when phone is linked', (
      tester,
    ) async {
      useTallSurface(tester);
      authRepository.methodsResult = Right(
        _methods(phoneLinked: true, googleLinked: true),
      );

      await pumpScreen(tester);

      expect(find.text('ربط رقم هاتف'), findsNothing);
    });

    testWidgets('hides the phone link button when Google is not linked', (
      tester,
    ) async {
      useTallSurface(tester);
      authRepository.methodsResult = Right(
        _methods(phoneLinked: false, googleLinked: false),
      );

      await pumpScreen(tester);

      expect(find.text('ربط رقم هاتف'), findsNothing);
      expect(find.text('ربط حساب Google'), findsNothing);
    });

    testWidgets('send OTP then verify links the phone directly', (
      tester,
    ) async {
      useTallSurface(tester);
      authRepository.methodsResult = Right(
        _methods(phoneLinked: false, googleLinked: true),
      );

      await pumpScreen(tester);

      await openPhoneLinkFormAndSendOtp(tester);

      expect(authRepository.sendOtpPhones, ['0500000001']);

      final linkedFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          phoneLinkLinked: (_) => true,
          orElse: () => false,
        ),
      );

      final readyFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          ready: (_, _) => true,
          orElse: () => false,
        ),
      );

      await enterCodeAndConfirm(tester);

      await pumpUntilBlocState(
        tester,
        linkedFuture,
        reason: 'BLoC did not emit phoneLinkLinked.',
      );

      await pumpUntilBlocState(
        tester,
        readyFuture,
        reason: 'BLoC did not return to ready after linking.',
      );

      expect(authRepository.verifyCalls, [
        (phone: '0500000001', code: '123456'),
      ]);
      expect(authRepository.phoneConfirmCalls, 0);

      await pumpAction(tester);

      expect(find.text('تم ربط رقم الهاتف بنجاح.'), findsOneWidget);
      expect(find.text('ربط رقم هاتف'), findsNothing);
      expect(find.text('مرتبط'), findsWidgets);
    });

    testWidgets('merge required shows confirmation card and approve merges', (
      tester,
    ) async {
      useTallSurface(tester);
      authRepository.methodsResult = Right(
        _methods(phoneLinked: false, googleLinked: true),
      );
      authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
        _phoneMergeDetails(),
      );

      await pumpScreen(tester);

      await openPhoneLinkFormAndSendOtp(tester);

      final mergeStateFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          phoneMergeConfirmationRequired: (_) => true,
          orElse: () => false,
        ),
      );

      await enterCodeAndConfirm(tester);

      await pumpUntilBlocState(
        tester,
        mergeStateFuture,
        reason: 'BLoC did not emit phoneMergeConfirmationRequired.',
      );

      await pumpAction(tester);

      // بطاقة المراجعة بدل النموذج.
      expect(find.text('رقم الهاتف مرتبط بحساب آخر.'), findsOneWidget);
      expect(find.text('حساب هاتف قديم'), findsOneWidget);
      expect(find.text('حساب بائع'), findsOneWidget);
      expect(find.text('مراجعة دمج الحسابين'), findsOneWidget);
      expect(authRepository.phoneConfirmCalls, 0);

      // فتح نافذة التأكيد والضغط على الموافقة.
      await tester.tap(buttonForLabel('مراجعة دمج الحسابين'));

      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));

        if (find.byType(AlertDialog).evaluate().isNotEmpty) break;
      }

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('تأكيد دمج الحسابين'), findsOneWidget);

      final completedFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          ready: (_, _) => true,
          orElse: () => false,
        ),
      );

      await tester.tap(buttonForLabel('موافقة ودمج الحسابين'));

      await pumpUntilBlocState(
        tester,
        completedFuture,
        reason: 'BLoC did not return to ready after merge.',
      );

      await pumpAction(tester);

      expect(authRepository.phoneConfirmCalls, 1);
      expect(find.text('تم دمج الحساب وربط رقم الهاتف بنجاح.'), findsOneWidget);
    });

    testWidgets('declining the merge card cancels without confirming', (
      tester,
    ) async {
      useTallSurface(tester);
      authRepository.methodsResult = Right(
        _methods(phoneLinked: false, googleLinked: true),
      );
      authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
        _phoneMergeDetails(),
      );

      await pumpScreen(tester);

      await openPhoneLinkFormAndSendOtp(tester);

      final mergeStateFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          phoneMergeConfirmationRequired: (_) => true,
          orElse: () => false,
        ),
      );

      await enterCodeAndConfirm(tester);

      await pumpUntilBlocState(
        tester,
        mergeStateFuture,
        reason: 'BLoC did not emit phoneMergeConfirmationRequired.',
      );

      await pumpAction(tester);

      // زر «إلغاء» في بطاقة المراجعة (النموذج أُخفي).
      final readyFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          ready: (_, _) => true,
          orElse: () => false,
        ),
      );

      await tester.tap(buttonForLabel('إلغاء'));

      await pumpUntilBlocState(
        tester,
        readyFuture,
        reason: 'BLoC did not return to ready after cancelling.',
      );

      await pumpAction(tester);

      expect(authRepository.phoneCancelCalls, 1);
      expect(authRepository.phoneConfirmCalls, 0);
      expect(find.text('تم إلغاء دمج الحساب.'), findsOneWidget);

      // عادت الواجهة إلى النموذج العادي.
      expect(find.text('رقم الهاتف مرتبط بحساب آخر.'), findsNothing);
    });

    testWidgets('declining inside the merge dialog cancels the request', (
      tester,
    ) async {
      useTallSurface(tester);
      authRepository.methodsResult = Right(
        _methods(phoneLinked: false, googleLinked: true),
      );
      authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
        _phoneMergeDetails(),
      );

      await pumpScreen(tester);

      await openPhoneLinkFormAndSendOtp(tester);

      final mergeStateFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          phoneMergeConfirmationRequired: (_) => true,
          orElse: () => false,
        ),
      );

      await enterCodeAndConfirm(tester);

      await pumpUntilBlocState(
        tester,
        mergeStateFuture,
        reason: 'BLoC did not emit phoneMergeConfirmationRequired.',
      );

      await pumpAction(tester);

      await tester.tap(buttonForLabel('مراجعة دمج الحسابين'));

      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));

        if (find.byType(AlertDialog).evaluate().isNotEmpty) break;
      }

      expect(find.byType(AlertDialog), findsOneWidget);

      // «إلغاء» موجود أيضًا في البطاقة خلف النافذة؛ نحصر الضغط
      // داخل الـ AlertDialog.
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('إلغاء'),
        ),
      );
      await pumpAction(tester);

      expect(authRepository.phoneCancelCalls, 1);
      expect(authRepository.phoneConfirmCalls, 0);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('googleAccountConflict shows a safe error message', (
      tester,
    ) async {
      useTallSurface(tester);
      authRepository.methodsResult = Right(
        _methods(phoneLinked: false, googleLinked: true),
      );
      authRepository.verifyResult = const PhoneLinkFailed(
        AuthFailure(
          'رقم الهاتف مرتبط بحساب Google آخر، ولا يمكن دمجه مع حسابك.',
        ),
      );

      await pumpScreen(tester);

      await openPhoneLinkFormAndSendOtp(tester);

      final errorFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          phoneLinkError: (_) => true,
          orElse: () => false,
        ),
      );

      final readyFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          ready: (_, _) => true,
          orElse: () => false,
        ),
      );

      await enterCodeAndConfirm(tester);

      await pumpUntilBlocState(
        tester,
        errorFuture,
        reason: 'BLoC did not emit phoneLinkError.',
      );

      await pumpUntilBlocState(
        tester,
        readyFuture,
        reason: 'BLoC did not return to ready after the error.',
      );

      await pumpAction(tester);

      expect(
        find.text('رقم الهاتف مرتبط بحساب Google آخر، ولا يمكن دمجه مع حسابك.'),
        findsOneWidget,
      );

      // النموذج يبقى مفتوحًا لإعادة المحاولة.
      expect(find.text('تأكيد الربط'), findsOneWidget);
    });

    testWidgets('sendOtp failure shows an error and keeps the form', (
      tester,
    ) async {
      useTallSurface(tester);
      authRepository.methodsResult = Right(
        _methods(phoneLinked: false, googleLinked: true),
      );
      authRepository.sendOtpResult = const Left(
        ServerFailure('تعذر إرسال رمز التحقق حاليًا. يرجى المحاولة بعد قليل.'),
      );

      await pumpScreen(tester);

      await tapButton(tester, label: 'ربط رقم هاتف');
      await pumpAction(tester);

      await tester.enterText(
        find.byType(TextFormField).at(2),
        '0500000001',
      );

      final errorFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          phoneLinkError: (_) => true,
          orElse: () => false,
        ),
      );

      await tapButton(tester, label: 'إرسال رمز التحقق');

      await pumpUntilBlocState(
        tester,
        errorFuture,
        reason: 'BLoC did not emit phoneLinkError.',
      );

      await pumpAction(tester);

      expect(
        find.text('تعذر إرسال رمز التحقق حاليًا. يرجى المحاولة بعد قليل.'),
        findsOneWidget,
      );
      expect(find.text('رمز التحقق'), findsNothing);
      expect(authRepository.verifyCalls, isEmpty);
    });

    testWidgets('verify button is disabled while verification is pending', (
      tester,
    ) async {
      useTallSurface(tester);
      authRepository.methodsResult = Right(
        _methods(phoneLinked: false, googleLinked: true),
      );
      authRepository.verifyGate = Completer<PhoneLinkResult>();

      await pumpScreen(tester);

      await openPhoneLinkFormAndSendOtp(tester);

      final verifyingFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          verifyingPhoneLink: () => true,
          orElse: () => false,
        ),
      );

      await enterCodeAndConfirm(tester);

      await pumpUntilBlocState(
        tester,
        verifyingFuture,
        reason: 'BLoC did not enter verifyingPhoneLink.',
      );

      await tester.pump();

      // أثناء التحقق يستبدل الزر نصه بمؤشر تحميل ويُعطَّل،
      // فيمنع النقر المتكرر على «تأكيد الربط».
      final busyButton = find.ancestor(
        of: find.byType(CircularProgressIndicator),
        matching: find.byType(FilledButton),
      );

      expect(busyButton, findsOneWidget);
      expect(
        tester.widget<FilledButton>(busyButton).onPressed,
        isNull,
      );
      expect(find.text('تأكيد الربط'), findsNothing);

      final readyFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          ready: (_, _) => true,
          orElse: () => false,
        ),
      );

      authRepository.verifyGate!.complete(
        PhoneLinkLinked(_methods(phoneLinked: true, googleLinked: true)),
      );

      await pumpUntilBlocState(
        tester,
        readyFuture,
        reason: 'BLoC did not return to ready.',
      );

      await pumpAction(tester);
    });

    testWidgets('unverified merge completion still shows success', (
      tester,
    ) async {
      useTallSurface(tester);
      authRepository.methodsResult = Right(
        _methods(phoneLinked: false, googleLinked: true),
      );
      authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
        _phoneMergeDetails(),
      );
      authRepository.phoneConfirmResult =
          const PhoneLinkMergeCompletedUnverified();
      // إعادة جلب الطرق المتحقق تفشل؛ الدمج مؤكد على الخادم.
      authRepository.phoneMergeRefreshResult = null;

      await pumpScreen(tester);

      await openPhoneLinkFormAndSendOtp(tester);

      final mergeStateFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          phoneMergeConfirmationRequired: (_) => true,
          orElse: () => false,
        ),
      );

      await enterCodeAndConfirm(tester);

      await pumpUntilBlocState(
        tester,
        mergeStateFuture,
        reason: 'BLoC did not emit phoneMergeConfirmationRequired.',
      );

      await pumpAction(tester);

      await tester.tap(buttonForLabel('مراجعة دمج الحسابين'));

      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));

        if (find.byType(AlertDialog).evaluate().isNotEmpty) break;
      }

      final readyFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          ready: (_, _) => true,
          orElse: () => false,
        ),
      );

      await tester.tap(buttonForLabel('موافقة ودمج الحسابين'));

      await pumpUntilBlocState(
        tester,
        readyFuture,
        reason: 'BLoC did not return to ready after merge.',
      );

      await pumpAction(tester);

      expect(authRepository.phoneConfirmCalls, 1);
      expect(authRepository.phoneMergeRefreshCalls, 1);
      expect(
        find.text('تم دمج الحساب وربط رقم الهاتف بنجاح.'),
        findsOneWidget,
      );

      // الدمج مؤكد على الخادم؛ الحالة المحلية المتفائلة تُبقي
      // الهاتف «مرتبطًا» فلا يعود زر الربط للظهور ببيانات قديمة.
      expect(find.text('ربط رقم هاتف'), findsNothing);
    });

    testWidgets('unknown merge outcome shows a neutral message', (
      tester,
    ) async {
      useTallSurface(tester);
      authRepository.methodsResult = Right(
        _methods(phoneLinked: false, googleLinked: true),
      );
      authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
        _phoneMergeDetails(),
      );
      authRepository.phoneConfirmResult = const PhoneLinkOutcomeUnknown();

      await pumpScreen(tester);

      await openPhoneLinkFormAndSendOtp(tester);

      final mergeStateFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          phoneMergeConfirmationRequired: (_) => true,
          orElse: () => false,
        ),
      );

      await enterCodeAndConfirm(tester);

      await pumpUntilBlocState(
        tester,
        mergeStateFuture,
        reason: 'BLoC did not emit phoneMergeConfirmationRequired.',
      );

      await pumpAction(tester);

      await tester.tap(buttonForLabel('مراجعة دمج الحسابين'));

      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));

        if (find.byType(AlertDialog).evaluate().isNotEmpty) break;
      }

      final readyFuture = bloc.stream.firstWhere(
        (state) => state.maybeWhen(
          ready: (_, _) => true,
          orElse: () => false,
        ),
      );

      await tester.tap(buttonForLabel('موافقة ودمج الحسابين'));

      await pumpUntilBlocState(
        tester,
        readyFuture,
        reason: 'BLoC did not return to ready after merge attempt.',
      );

      await pumpAction(tester);

      expect(authRepository.phoneConfirmCalls, 1);
      expect(authRepository.phoneMergeRefreshCalls, 1);
      expect(
        find.text('تعذر التأكد من نتيجة الدمج. أعد المحاولة لاحقًا.'),
        findsOneWidget,
      );
      // لا ادعاء بالنجاح أو الفشل.
      expect(
        find.text('تم دمج الحساب وربط رقم الهاتف بنجاح.'),
        findsNothing,
      );
    });
  });
}
