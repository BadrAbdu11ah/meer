import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/core/services/notification_registration_service.dart';
import 'package:meer_flutter/core/services/notification_service.dart';
import 'package:meer_flutter/repository/notification_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const enabledKey = 'notifications_enabled';
  const registeredIdKey = 'registered_notification_installation_id';

  late _FakeAuthState auth;
  late _FakeNotificationService notificationService;
  late _FakeNotificationRepository repository;
  late SharedPreferences preferences;
  late NotificationRegistrationService service;

  /// يتيح لطابور المزامنة غير المتزامن إكمال دورته.
  Future<void> flush() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// ينشئ الخدمة مع قيم SharedPreferences مبدئية محددة.
  Future<void> startService([
    Map<String, Object> initialValues = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(initialValues);
    preferences = await SharedPreferences.getInstance();

    service = NotificationRegistrationService(
      notificationService: notificationService,
      notificationRepository: repository,
      preferences: preferences,
      isAuthenticated: () => auth.isAuthenticated,
      authInfoListenable: auth,
      authenticatedUserId: () => auth.userId,
    );

    await service.initialize();
  }

  setUp(() {
    auth = _FakeAuthState();
    notificationService = _FakeNotificationService();
    repository = _FakeNotificationRepository();
  });

  tearDown(() async {
    await service.dispose();
    await notificationService.dispose();
    auth.dispose();
  });

  group('registration after login', () {
    test(
      'registers the device when permission was already granted',
      () async {
        await startService();

        notificationService
          ..permissionGranted = true
          ..latestInstallationId = 'fid-1';

        await service.handleAfterLogin();
        await flush();

        expect(
          repository.calls,
          contains('register:fid-1:android'),
        );
        expect(preferences.getString(registeredIdKey), 'fid-1');
        expect(preferences.getBool(enabledKey), isTrue);
      },
    );

    test(
      'requests permission and registers when it was not granted before',
      () async {
        await startService();

        notificationService
          ..permissionGranted = false
          ..registrationIdToReturn = 'fid-new';

        final enabled = await service.enableNotifications();
        await flush();

        expect(enabled, isTrue);
        expect(notificationService.registerCalls, 1);
        expect(
          repository.calls,
          contains('register:fid-new:android'),
        );
        expect(preferences.getString(registeredIdKey), 'fid-new');
        expect(preferences.getBool(enabledKey), isTrue);
      },
    );

    test('returns false when the user denies permission', () async {
      await startService();

      notificationService
        ..permissionGranted = false
        ..registrationIdToReturn = null;

      final enabled = await service.enableNotifications();

      expect(enabled, isFalse);
      expect(repository.calls, isEmpty);
      expect(preferences.getBool(enabledKey), isNot(isTrue));
    });

    test('does not request permission while signed out', () async {
      auth.isAuthenticated = false;
      await startService();

      notificationService.permissionGranted = false;

      final enabled = await service.enableNotifications();

      expect(enabled, isFalse);
      expect(notificationService.registerCalls, 0);
      expect(repository.calls, isEmpty);
    });
  });

  group('FID changes and session restore', () {
    test(
      'registers the new installation before removing the previous one',
      () async {
        notificationService.registrationIdToEmitOnRefresh = 'fid-new';

        await startService({
          enabledKey: true,
          registeredIdKey: 'fid-old',
        });
        await flush();

        final registerIndex = repository.calls.indexOf(
          'register:fid-new:android',
        );
        final unregisterIndex = repository.calls.indexOf(
          'unregister:fid-old',
        );

        expect(registerIndex, isNonNegative);
        expect(unregisterIndex, isNonNegative);
        expect(registerIndex, lessThan(unregisterIndex));
        expect(preferences.getString(registeredIdKey), 'fid-new');
      },
    );

    test(
      'syncs the latest known installation for a restored session',
      () async {
        notificationService.latestInstallationId = 'fid-restored';

        await startService({enabledKey: true});
        await flush();

        expect(
          repository.calls,
          contains('register:fid-restored:android'),
        );
      },
    );

    test('does not sync while signed out', () async {
      auth.isAuthenticated = false;
      notificationService.latestInstallationId = 'fid-1';

      await startService({enabledKey: true});
      await flush();

      expect(repository.calls, isEmpty);
    });

    test(
      'registers the same FID again when the account changes',
      () async {
        notificationService.latestInstallationId = 'fid-1';

        await startService({enabledKey: true});
        await flush();

        expect(
          repository.registeredIds.where((id) => id == 'fid-1'),
          hasLength(1),
        );

        // تغيّر الحساب أثناء عمل التطبيق بنفس معرّف التثبيت.
        auth.userId = 'user-b';
        auth.notifyListeners();
        await flush();

        expect(
          repository.registeredIds.where((id) => id == 'fid-1'),
          hasLength(2),
        );
      },
    );
  });

  group('sign out', () {
    Future<void> enableAndSync() async {
      notificationService
        ..permissionGranted = true
        ..latestInstallationId = 'fid-1';

      await service.handleAfterLogin();
      await flush();
      expect(repository.calls, isNotEmpty);
    }

    test(
      'unregisters the device and clears the stored id',
      () async {
        await startService();
        await enableAndSync();

        await service.unregisterCurrentInstallation();

        expect(repository.calls, contains('unregister:fid-1'));
        expect(preferences.getString(registeredIdKey), isNull);
      },
    );

    test(
      'unregisters both stored and latest ids when they differ',
      () async {
        await startService();
        await enableAndSync();

        // محاكاة فشل مزامنة حدّث المعرّف دون تحديث القيمة المخزنة.
        await preferences.setString(registeredIdKey, 'fid-stored');
        notificationService.latestInstallationId = 'fid-latest';

        await service.unregisterCurrentInstallation();

        expect(repository.calls, contains('unregister:fid-stored'));
        expect(repository.calls, contains('unregister:fid-latest'));
        expect(preferences.getString(registeredIdKey), isNull);
      },
    );

    test(
      'clears deduplication after a pending sync drains during sign-out',
      () async {
        repository.useRegisterGate = true;

        await startService({enabledKey: true});

        notificationService.emitInstallationId('fid-1');
        await flush();

        // مزامنة قيد التنفيذ تنتظر استجابة الخادم.
        expect(repository.registeredIds, ['fid-1']);

        // يبدأ تسجيل الخروج بينما المزامنة ما زالت معلقة.
        final signOut = service.unregisterCurrentInstallation();
        await flush();

        repository.completeNextRegister();
        await signOut;

        expect(repository.calls, contains('unregister:fid-1'));
        expect(preferences.getString(registeredIdKey), isNull);

        // اكتمال تسجيل الخروج ثم تسجيل دخول حساب جديد بنفس المعرّف
        // يجب أن يعيد تسجيله ولا تتخطاه حالة إزالة التكرار القديمة.
        auth.isAuthenticated = false;
        auth.notifyListeners();
        await flush();

        repository.useRegisterGate = false;
        auth
          ..isAuthenticated = true
          ..userId = 'user-b';
        auth.notifyListeners();
        await flush();

        expect(
          repository.registeredIds.where((id) => id == 'fid-1'),
          hasLength(2),
        );
      },
    );

    test(
      'keeps the sign-out guard until a real auth transition',
      () async {
        repository.useUnregisterGate = true;
        notificationService
          ..latestInstallationId = 'fid-1'
          ..pendingRegistration = Completer<String?>();

        await startService({enabledKey: true});
        await flush();

        // المزامنة الأولية سجلت الجهاز.
        expect(repository.registeredIds, ['fid-1']);

        // تفعيل الإشعارات معلّق على إذن النظام، وتسجيل الخروج
        // معلّق على استجابة الخادم.
        final enable = service.enableNotifications();
        await flush();

        final signOut = service.unregisterCurrentInstallation();
        await flush();

        // إشعار مصادقة لنفس الحساب أثناء تسجيل الخروج (مثل تحديث
        // الجلسة) يجب ألا يلغي الحارس أو يسبب مزامنة جديدة.
        auth.notifyListeners();
        notificationService.emitInstallationId('fid-1');
        await flush();

        expect(repository.registeredIds, hasLength(1));

        // إكمال تسجيل الخروج مع بقاء نفس الحساب مسجلًا لا يرفع
        // الحارس قبل انتقال مصادقة حقيقي.
        repository.completeNextUnregister();
        await signOut;

        auth.notifyListeners();
        await flush();

        expect(repository.registeredIds, hasLength(1));

        // اكتمال طلب الإذن بعد بدء تسجيل الخروج يفشل بدون تسجيل.
        notificationService.pendingRegistration!.complete('fid-1');
        expect(await enable, isFalse);
        await flush();

        expect(repository.registeredIds, hasLength(1));

        // خروج فعلي متبوع بدخول جديد (نفس الحساب ونفس Mعرّف
        // التثبيت) هو انتقال مصادقة حقيقي يسمح بإعادة التسجيل.
        auth.isAuthenticated = false;
        auth.notifyListeners();
        await flush();

        auth.isAuthenticated = true;
        auth.notifyListeners();
        await flush();

        expect(repository.registeredIds, hasLength(2));
        expect(repository.registeredIds.last, 'fid-1');
      },
    );

    test(
      'keeps the association and resumes sync when unregistration fails',
      () async {
        await startService();
        await enableAndSync();

        repository.unregisterError = StateError('offline');

        await expectLater(
          service.unregisterCurrentInstallation(),
          throwsA(isA<StateError>()),
        );

        // تبقى القيمة المخزنة وإعادة المزامنة ممكنة بعد فشل الخروج.
        expect(preferences.getString(registeredIdKey), 'fid-1');

        repository
          ..unregisterError = null
          ..calls.clear()
          ..registeredIds.clear();

        service.resumeAfterSignOutFailure();
        await flush();

        expect(
          repository.calls,
          contains('register:fid-1:android'),
        );
      },
    );
  });

  group('failure handling and serialization', () {
    test(
      'does not store the id when server registration fails, and retries',
      () async {
        notificationService.latestInstallationId = 'fid-1';
        repository.registerError = StateError('server error');

        await startService({enabledKey: true});
        await flush();

        expect(preferences.getString(registeredIdKey), isNull);

        // إعادة إصدار نفس الحدث تعيد محاولة المزامنة.
        repository.registerError = null;
        notificationService.emitInstallationId('fid-1');
        await flush();

        expect(
          repository.calls,
          contains('register:fid-1:android'),
        );
        expect(preferences.getString(registeredIdKey), 'fid-1');
      },
    );

    test(
      'serializes overlapping sync requests instead of interleaving them',
      () async {
        repository.useRegisterGate = true;

        await startService({enabledKey: true});

        notificationService.emitInstallationId('fid-a');
        await flush();

        // المزامنة الأولى بدأت وما زالت تنتظر الخادم.
        expect(repository.registeredIds, ['fid-a']);

        notificationService.emitInstallationId('fid-b');
        await flush();

        // لم تبدأ مزامنة ثانية قبل اكتمال الأولى.
        expect(repository.registeredIds, ['fid-a']);

        // إكمال الأولى يسمح للثانية أن تبدأ.
        repository.completeNextRegister();
        await flush();

        expect(repository.registeredIds, ['fid-a', 'fid-b']);

        repository.completeNextRegister();
        await flush();

        expect(preferences.getString(registeredIdKey), 'fid-b');
      },
    );
  });
}

class _FakeAuthState extends ChangeNotifier {
  bool isAuthenticated = true;
  String? userId = 'user-a';
}

class _FakeNotificationService implements NotificationRegistrar {
  @override
  String? latestInstallationId;

  @override
  String? supportedPlatform = 'android';
  bool permissionGranted = true;
  String? registrationIdToReturn;
  String? registrationIdToEmitOnRefresh;
  Completer<String?>? pendingRegistration;
  int registerCalls = 0;

  final _installationIdsController = StreamController<String>.broadcast();

  @override
  Stream<String> get onInstallationIdRegistered =>
      _installationIdsController.stream;

  @override
  Future<bool> hasNotificationPermission() async => permissionGranted;

  @override
  Future<String?> requestPermissionAndRegister() async {
    registerCalls++;
    permissionGranted = true;

    final pending = pendingRegistration;
    if (pending != null) {
      final id = await pending.future;
      if (id != null) latestInstallationId = id;
      return id;
    }

    final id = registrationIdToReturn;
    if (id != null) {
      emitInstallationId(id);
    }
    return id;
  }

  @override
  Future<void> refreshRegistrationIfPermitted() async {
    final id = registrationIdToEmitOnRefresh;
    if (id != null) emitInstallationId(id);
  }

  void emitInstallationId(String installationId) {
    latestInstallationId = installationId;
    _installationIdsController.add(installationId);
  }

  Future<void> dispose() => _installationIdsController.close();
}

class _FakeNotificationRepository extends NotificationRepository {
  final List<String> calls = [];
  final List<String> registeredIds = [];

  Object? registerError;
  Object? unregisterError;
  bool useRegisterGate = false;
  bool useUnregisterGate = false;

  final List<Completer<void>> _registerGates = [];
  final List<Completer<void>> _unregisterGates = [];

  @override
  Future<void> registerInstallation({
    required String installationId,
    required String platform,
  }) async {
    calls.add('register:$installationId:$platform');
    registeredIds.add(installationId);

    if (registerError != null) throw registerError!;

    if (useRegisterGate) {
      final gate = Completer<void>();
      _registerGates.add(gate);
      await gate.future;
    }
  }

  void completeNextRegister() {
    if (_registerGates.isEmpty) {
      throw StateError('No pending register call.');
    }
    _registerGates.removeAt(0).complete();
  }

  @override
  Future<void> unregisterInstallation(String installationId) async {
    calls.add('unregister:$installationId');

    if (unregisterError != null) throw unregisterError!;

    if (useUnregisterGate) {
      final gate = Completer<void>();
      _unregisterGates.add(gate);
      await gate.future;
    }
  }

  void completeNextUnregister() {
    if (_unregisterGates.isEmpty) {
      throw StateError('No pending unregister call.');
    }
    _unregisterGates.removeAt(0).complete();
  }
}
