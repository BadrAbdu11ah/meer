import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/constant/otp.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/presentation/shared/phone_link/bloc/phone_link_bloc.dart';
import 'package:meer_flutter/presentation/shared/phone_link/widgets/phone_link_section.dart';
import 'package:meer_flutter/repository/auth_repository.dart';

MeerUserProfile _profile({
  String phone = '966500000001',
}) {
  return MeerUserProfile(
    id: 7,
    fullName: 'مستخدم تجريبي',
    phone: phone,
    role: 'customer',
    createdAt: DateTime.utc(2026),
  );
}

LinkedAuthMethods _methods({
  bool phoneLinked = false,
  bool googleLinked = true,
}) {
  return LinkedAuthMethods(
    phoneLinked: phoneLinked,
    googleLinked: googleLinked,
  );
}

PhoneMergeConfirmationDetails _mergeDetails() {
  return PhoneMergeConfirmationDetails(
    secondaryDisplayName: 'حساب هاتف قديم',
    secondaryIsSeller: true,
    expiresAt: DateTime.utc(2026, 12, 28, 13),
  );
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  Either<Failure, LinkedAuthMethods> methodsResult = Right(_methods());

  Either<Failure, bool> sendOtpResult = const Right(true);
  final sendOtpPhones = <String>[];

  PhoneLinkResult verifyResult = PhoneLinkLinked(
    _methods(phoneLinked: true),
  );

  final verifyCalls = <({String phone, String code})>[];

  PhoneLinkResult confirmResult = PhoneLinkMergeCompleted(
    _methods(phoneLinked: true),
  );

  var confirmCalls = 0;
  var cancelCalls = 0;

  LinkedAuthMethods? mergeRefreshResult;
  var mergeRefreshCalls = 0;
  var mergeRefreshPending = false;

  @override
  Future<Either<Failure, LinkedAuthMethods>> getLinkedAuthMethods() async {
    return methodsResult;
  }

  @override
  Future<Either<Failure, bool>> sendOtp({
    required String phone,
  }) async {
    sendOtpPhones.add(phone);
    return sendOtpResult;
  }

  @override
  Future<PhoneLinkResult> verifyPhoneLinkOtp({
    required String phone,
    required String code,
  }) async {
    verifyCalls.add((phone: phone, code: code));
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
  bool get phoneMergeAuthMethodsRefreshPending => mergeRefreshPending;

  @override
  Future<LinkedAuthMethods?> refreshPhoneMergeAuthMethods() async {
    mergeRefreshCalls++;

    final result = mergeRefreshResult;

    if (result != null) {
      mergeRefreshPending = false;
    }

    return result;
  }
}

class _FakeProfileStore extends Fake implements CurrentUserProfileStore {
  Either<Failure, MeerUserProfile> loadResult = Right(_profile());
  Either<Failure, MeerUserProfile> refreshResult = Right(_profile());

  MeerUserProfile? storedProfile;

  @override
  MeerUserProfile? get profile => storedProfile;

  @override
  Future<Either<Failure, MeerUserProfile>> getOrLoadProfile() async {
    return loadResult.fold(
      (failure) => Left<Failure, MeerUserProfile>(failure),
      (profile) {
        storedProfile = profile;
        return Right<Failure, MeerUserProfile>(profile);
      },
    );
  }

  @override
  Future<Either<Failure, MeerUserProfile>> refreshProfile() async {
    return refreshResult.fold(
      (failure) => Left<Failure, MeerUserProfile>(failure),
      (profile) {
        storedProfile = profile;
        return Right<Failure, MeerUserProfile>(profile);
      },
    );
  }
}

void main() {
  late _FakeAuthRepository authRepository;
  late _FakeProfileStore profileStore;
  // يجب إنشاء الـ BLoC داخل جسم testWidgets (منطقة FakeAsync) لا في
  // setUp: لو أُنشئ خارجه، تُجدول استدعاءات الـ stream/microtask الخاصة
  // به في المنطقة الحقيقية ولا تصلها flushMicrotasks الخاصة بـ
  // tester.pump()، فيبقى الحدث عالقًا عند أول await.
  PhoneLinkBloc? bloc;

  setUp(() {
    authRepository = _FakeAuthRepository();
    profileStore = _FakeProfileStore();
  });

  tearDown(() async {
    await bloc?.close();
    bloc = null;
  });

  Future<void> mount(WidgetTester tester) async {
    bloc = PhoneLinkBloc(
      authRepository,
      profileStore,
      now: () => DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider.value(
            value: bloc!,
            child: const PhoneLinkSection(),
          ),
        ),
      ),
    );

    bloc!.add(const PhoneLinkStarted());

    // pumpEventQueue() لا يصلح داخل testWidgets: يعمل ضمن FakeAsync
    // وتُعلّق Futures التي تُجدول عبر المؤقّتات المزيّفة. tester.pump()
    // يستدعي flushMicrotasks فيعالج أحداث الـ BLoC ثم يرسم الإطار.
    await tester.pump();
    await tester.pump();
  }

  Future<void> openLinkForm(WidgetTester tester) async {
    await tester.tap(find.text('ربط رقم هاتف'));
    await tester.pump();

    expect(find.byType(TextField), findsOneWidget);
  }

  Future<void> sendOtp(WidgetTester tester) async {
    await tester.enterText(
      find.byType(TextField).first,
      '0500000001',
    );

    await tester.tap(find.text('إرسال رمز التحقق'));

    await tester.pump();
    await tester.pump();
  }

  Future<void> submitOtp(WidgetTester tester) async {
    final code = List.filled(otpCodeLength, '1').join();

    await tester.enterText(
      find.byType(TextField).last,
      code,
    );

    await tester.tap(find.text('تأكيد ربط رقم الهاتف'));

    await tester.pump();
    await tester.pump();
  }

  Future<void> requestMerge(WidgetTester tester) async {
    authRepository.verifyResult = PhoneLinkMergeConfirmationRequired(
      _mergeDetails(),
    );

    await openLinkForm(tester);
    await sendOtp(tester);
    await submitOtp(tester);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('تأكيد دمج الحسابين'),
      findsOneWidget,
    );
  }

  group('PhoneLinkSection initial state', () {
    testWidgets('shows linked phone and verified status', (tester) async {
      authRepository.methodsResult = Right(
        _methods(phoneLinked: true),
      );

      await mount(tester);

      expect(find.text('966500000001'), findsOneWidget);
      expect(
        find.text('تم توثيق رقم هاتفك بنجاح.'),
        findsOneWidget,
      );

      expect(find.text('ربط رقم هاتف'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(OutlinedButton), findsNothing);
    });

    testWidgets('shows link button when phone is not linked', (tester) async {
      authRepository.methodsResult = Right(
        _methods(phoneLinked: false, googleLinked: false),
      );

      await mount(tester);

      expect(find.text('ربط رقم هاتف'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('opens phone field when link button is pressed', (
      tester,
    ) async {
      await mount(tester);

      await openLinkForm(tester);

      // «رقم الهاتف» يظهر مرتين: عنوان القسم وlabel الحقل.
      expect(find.text('رقم الهاتف'), findsNWidgets(2));
      expect(find.text('إرسال رمز التحقق'), findsOneWidget);
    });
  });

  group('OTP flow', () {
    testWidgets('rejects invalid Saudi phone before sending OTP', (
      tester,
    ) async {
      await mount(tester);
      await openLinkForm(tester);

      await tester.enterText(
        find.byType(TextField).first,
        '12345',
      );

      await tester.tap(find.text('إرسال رمز التحقق'));
      await tester.pump();

      expect(authRepository.sendOtpPhones, isEmpty);
      expect(
        find.text('أدخل رقم جوال سعودي صحيحًا.'),
        findsOneWidget,
      );
    });

    testWidgets('shows OTP field after successful send', (tester) async {
      await mount(tester);
      await openLinkForm(tester);
      await sendOtp(tester);

      expect(
        authRepository.sendOtpPhones,
        ['0500000001'],
      );

      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text('رمز التحقق'), findsOneWidget);
      expect(
        find.textContaining('إعادة الإرسال بعد'),
        findsOneWidget,
      );
    });

    testWidgets('successful verification shows linked phone', (
      tester,
    ) async {
      authRepository.verifyResult = PhoneLinkLinked(
        _methods(phoneLinked: true),
      );

      profileStore.refreshResult = Right(
        _profile(phone: '966500000001'),
      );

      await mount(tester);
      await openLinkForm(tester);
      await sendOtp(tester);
      await submitOtp(tester);

      expect(
        authRepository.verifyCalls,
        hasLength(1),
      );

      expect(
        authRepository.verifyCalls.single.phone,
        '0500000001',
      );

      expect(bloc!.state.isPhoneLinked, isTrue);
      expect(find.text('966500000001'), findsOneWidget);
      expect(find.text('رمز التحقق'), findsNothing);
      expect(find.text('ربط رقم هاتف'), findsNothing);
    });

    testWidgets('shows error and keeps OTP form after verification failure', (
      tester,
    ) async {
      authRepository.verifyResult = const PhoneLinkFailed(
        ServerFailure('رمز التحقق غير صحيح'),
      );

      await mount(tester);
      await openLinkForm(tester);
      await sendOtp(tester);
      await submitOtp(tester);

      expect(bloc!.state.isPhoneLinked, isFalse);
      expect(bloc!.state.isCodeSent, isTrue);

      expect(find.byType(TextField), findsNWidgets(2));
      expect(
        find.text('رمز التحقق غير صحيح'),
        findsOneWidget,
      );
    });
  });

  group('merge confirmation dialog', () {
    testWidgets('shows secondary account information before merge', (
      tester,
    ) async {
      await mount(tester);
      await requestMerge(tester);

      expect(find.text('حساب هاتف قديم'), findsOneWidget);
      expect(find.text('حساب بائع'), findsOneWidget);
      expect(
        find.text('• سيُحذف الحساب الثانوي نهائيًا.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('ستبقى جلستك الحالية فعالة'),
        findsOneWidget,
      );
      expect(
        find.text('موافقة ودمج الحسابين'),
        findsOneWidget,
      );

      expect(authRepository.confirmCalls, 0);
    });

    testWidgets('cancel button cancels pending merge', (tester) async {
      await mount(tester);
      await requestMerge(tester);

      final cancelButton = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('إلغاء'),
      );

      await tester.tap(cancelButton);
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(authRepository.cancelCalls, 1);
      expect(authRepository.confirmCalls, 0);
      expect(
        bloc!.state.phase,
        PhoneLinkPhase.ready,
      );
      expect(bloc!.state.mergeDetails, isNull);
    });

    testWidgets('confirmation completes merge and shows linked phone', (
      tester,
    ) async {
      authRepository.confirmResult = PhoneLinkMergeCompleted(
        _methods(phoneLinked: true),
      );

      profileStore.refreshResult = Right(
        _profile(phone: '966500000001'),
      );

      await mount(tester);
      await requestMerge(tester);

      await tester.tap(
        find.text('موافقة ودمج الحسابين'),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      await tester.pump();

      expect(authRepository.confirmCalls, 1);
      expect(bloc!.state.isPhoneLinked, isTrue);
      expect(find.text('966500000001'), findsOneWidget);
      expect(find.text('تأكيد دمج الحسابين'), findsNothing);
    });
  });
}
