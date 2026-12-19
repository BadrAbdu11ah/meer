import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:meer_flutter/core/services/notification_service.dart';
import 'package:meer_flutter/repository/notification_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationRegistrationService {
  NotificationRegistrationService({
    required this._notificationService,
    required this._notificationRepository,
    required this._preferences,
    required this._isAuthenticated,
    required this._authInfoListenable,
    required this._authenticatedUserId,
  });

  final NotificationRegistrar _notificationService;
  final NotificationRepository _notificationRepository;
  final SharedPreferences _preferences;
  final bool Function() _isAuthenticated;
  final Listenable _authInfoListenable;
  final String? Function() _authenticatedUserId;

  static const _permissionPromptHandledKey =
      'notification_permission_prompt_handled';

  bool _automaticActivationInProgress = false;

  static const _enabledKey = 'notifications_enabled';

  static const _registeredInstallationIdKey =
      'registered_notification_installation_id';

  StreamSubscription<String>? _installationSubscription;

  Future<void> _syncQueue = Future<void>.value();

  bool _initialized = false;
  bool _disposed = false;
  bool _signingOut = false;

  /// الحساب الذي بدأت عملية تسجيل خروجه، لتمييز انتقالات
  /// المصادقة الحقيقية عن تحديثات الجلسة أثناء تسجيل الخروج.
  String? _signingOutUserId;

  /// يصبح true عند رصد حالة خروج، لتمييز إعادة تسجيل الدخول
  /// اللاحقة عن تحديثات الجلسة أثناء تسجيل الخروج.
  bool _authSessionEnded = false;

  /// مفتاح آخر مزامنة ناجحة (معرّف الحساب + معرّف التثبيت)،
  /// لتجنب المزامنة المكررة مع بقاء المزامنة ممكنة عند تغيّر الحساب.
  String? _lastSyncedKey;

  bool get _notificationsEnabled => _preferences.getBool(_enabledKey) ?? false;

  /// بدء مراقبة تغيّر FID وحالة المصادقة.
  Future<void> initialize() async {
    if (_initialized) return;

    // الاستماع إلى تغيّر Firebase Installation ID.
    _installationSubscription = _notificationService.onInstallationIdRegistered
        .listen(
          _handleInstallationRegistered,
          onError: (Object error) {
            if (kDebugMode) {
              debugPrint('Notification registration stream error: $error');
            }
          },
        );

    // الاستماع إلى تسجيل الدخول والخروج في Serverpod.
    _authInfoListenable.addListener(
      _handleAuthChanged,
    );

    _initialized = true;

    // مزامنة الجهاز عند استعادة جلسة المستخدم.
    await _refreshForCurrentSession();
  }

  /// معالجة تفعيل الإشعارات بعد دخول المستخدم إلى التطبيق.
  Future<void> handleAfterLogin() async {
    if (!_initialized) {
      throw StateError(
        'NotificationRegistrationService must be initialized first.',
      );
    }

    if (_disposed ||
        _signingOut ||
        !_isAuthenticated() ||
        _notificationService.supportedPlatform == null ||
        _automaticActivationInProgress) {
      return;
    }

    _automaticActivationInProgress = true;

    try {
      // 1. إذا كان الإذن ممنوحًا مسبقًا، نسجل الجهاز مباشرة.
      final permissionGranted = await _notificationService
          .hasNotificationPermission();

      if (permissionGranted) {
        await _preferences.setBool(_enabledKey, true);

        await _refreshForCurrentSession();
        return;
      }

      // احترام حالة المستخدم إذا سبق أن فعّل الإشعارات ثم عطّلها
      // من إعدادات نظام التشغيل.
      if (_notificationsEnabled) return;

      // 2. عدم تكرار طلب الإذن في كل تسجيل دخول.
      final promptHandled =
          _preferences.getBool(_permissionPromptHandledKey) ?? false;

      if (promptHandled) return;

      // نحفظ الحالة قبل فتح مربع إذن النظام.
      await _preferences.setBool(
        _permissionPromptHandledKey,
        true,
      );

      // 3. طلب الإذن وتسجيل الجهاز.
      await enableNotifications();
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Automatic notification activation failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
    } finally {
      _automaticActivationInProgress = false;
    }
  }

  void _handleInstallationRegistered(String installationId) {
    if (_disposed || _signingOut) return;

    if (!_notificationsEnabled || !_isAuthenticated()) {
      return;
    }

    _enqueueSync(installationId);
  }

  void _handleAuthChanged() {
    if (_disposed) return;

    final userId = _authenticatedUserId();

    if (!_isAuthenticated() || userId == null) {
      // تسجيل انتقال الخروج حتى نميز إعادة الدخول اللاحقة عن
      // تحديثات الجلسة أثناء تسجيل الخروج.
      _authSessionEnded = true;
      return;
    }

    if (_signingOut) {
      // لا نلغي تسجيل الخروج إلا عند انتقال مصادقة حقيقي: حساب
      // مختلف أو خروج فعلي تبعه دخول جديد (حتى لو كان نفس الحساب).
      final isNewLogin = userId != _signingOutUserId || _authSessionEnded;

      if (!isNewLogin) return;

      _signingOut = false;
      _signingOutUserId = null;
      _authSessionEnded = false;
    } else {
      _authSessionEnded = false;
    }

    unawaited(_refreshForCurrentSession());
  }

  /// تحديث التسجيل بعد استعادة الجلسة أو تسجيل الدخول.
  Future<void> _refreshForCurrentSession() async {
    if (_disposed ||
        _signingOut ||
        !_notificationsEnabled ||
        !_isAuthenticated()) {
      return;
    }

    // مزامنة آخر FID معروف، إن كان موجودًا.
    final currentId = _notificationService.latestInstallationId;

    if (currentId != null) {
      _enqueueSync(currentId);
    }

    try {
      // يطلب من Firebase إصدار حدث التسجيل بالمعرّف الحالي.
      await _notificationService.refreshRegistrationIfPermitted();
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Failed to refresh Firebase registration: $error');
      }
    }
  }

  /// إضافة عملية المزامنة إلى طابور حتى لا تتداخل الطلبات.
  void _enqueueSync(String installationId) {
    _syncQueue = _syncQueue.then(
      (_) => _syncInstallation(installationId),
    );
  }

  /// مفتاح المزامنة لمعرّف تثبيت ضمن الحساب الحالي، أو null إذا لم
  /// يتوفر معرّف حساب موثوق.
  String? _syncKey(String installationId) {
    final userId = _authenticatedUserId();
    if (userId == null) return null;

    return '$userId:$installationId';
  }

  Future<void> _registerAndReplaceInstallation({
    required String installationId,
    required String platform,
    required String syncKey,
  }) async {
    final previousInstallationId = _preferences.getString(
      _registeredInstallationIdKey,
    );

    // أولًا: تسجيل المعرّف الجديد بنجاح.
    await _notificationRepository.registerInstallation(
      installationId: installationId,
      platform: platform,
    );

    // ثانيًا: حذف التسجيل السابق إذا تغيّر FID.
    if (previousInstallationId != null &&
        previousInstallationId != installationId) {
      await _notificationRepository.unregisterInstallation(
        previousInstallationId,
      );
    }

    // ثالثًا: حفظ المعرّف الجديد بعد نجاح العمليتين.
    await _preferences.setString(
      _registeredInstallationIdKey,
      installationId,
    );

    _lastSyncedKey = syncKey;
  }

  Future<void> _syncInstallation(String installationId) async {
    if (_disposed ||
        _signingOut ||
        !_notificationsEnabled ||
        !_isAuthenticated()) {
      return;
    }

    final syncKey = _syncKey(installationId);

    if (syncKey == null || syncKey == _lastSyncedKey) return;

    final platform = _notificationService.supportedPlatform;

    if (platform == null) return;

    try {
      await _registerAndReplaceInstallation(
        installationId: installationId,
        platform: platform,
        syncKey: syncKey,
      );
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Failed to sync notification installation: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
    }
  }

  /// تفعيل الإشعارات وتسجيل الجهاز للمستخدم الحالي.
  ///
  /// يرجع true إذا اكتمل التسجيل على الخادم.
  Future<bool> enableNotifications() async {
    if (!_initialized) {
      throw StateError(
        'NotificationRegistrationService must be initialized first.',
      );
    }

    if (_disposed || _signingOut || !_isAuthenticated()) return false;

    final platform = _notificationService.supportedPlatform;

    if (platform == null) return false;

    await _preferences.setBool(
      _permissionPromptHandledKey,
      true,
    );

    final installationId = await _notificationService
        .requestPermissionAndRegister();

    if (installationId == null) return false;

    // تنفيذ التسجيل داخل طابور المزامنة حتى لا يتداخل مع مزامنة
    // جارية بسبب حدث FID أو استعادة جلسة.
    final completer = Completer<bool>();

    _syncQueue = _syncQueue.then((_) async {
      try {
        if (_disposed || _signingOut || !_isAuthenticated()) {
          completer.complete(false);
          return;
        }

        // استخدام نفس مفتاح إزالة التكرار حتى لا يتكرر التسجيل إذا
        // كانت مزامنة نفس معرّف التثبيت للحساب الحالي قد اكتملت للتو.
        final syncKey = _syncKey(installationId);

        if (syncKey != null && syncKey != _lastSyncedKey) {
          await _registerAndReplaceInstallation(
            installationId: installationId,
            platform: platform,
            syncKey: syncKey,
          );
        }

        await _preferences.setBool(_enabledKey, true);

        completer.complete(true);
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });

    final enabled = await completer.future;

    return enabled;
  }

  /// حذف ارتباط الجهاز قبل تسجيل خروج المستخدم.
  Future<void> unregisterCurrentInstallation() async {
    _signingOut = true;
    _signingOutUserId = _authenticatedUserId();

    // انتظار عمليات المزامنة التي بدأت قبل تسجيل الخروج.
    await _syncQueue;

    // قد يختلف المعرّف المحفوظ عن آخر FID معروف إذا فشلت مزامنة سابقة،
    // لذلك نحذف كلا الاحتمالين حتى لا يبقى الجهاز مرتبطًا بالحساب.
    final installationIds = <String>{};

    final storedInstallationId = _preferences.getString(
      _registeredInstallationIdKey,
    );
    if (storedInstallationId != null) {
      installationIds.add(storedInstallationId);
    }

    final latestInstallationId = _notificationService.latestInstallationId;
    if (latestInstallationId != null) {
      installationIds.add(latestInstallationId);
    }

    if (installationIds.isNotEmpty) {
      for (final installationId in installationIds) {
        await _notificationRepository.unregisterInstallation(
          installationId,
        );
      }

      await _preferences.remove(
        _registeredInstallationIdKey,
      );
    }

    // بعد استنزاف طابور المزامنة ونجاح الحذف، نعيد تعيين مفتاح
    // إزالة التكرار حتى لا تتخطى مزامنة لاحقة تسجيل الجهاز للحساب
    // الجديد أو المعاد تسجيل الدخول إليه.
    _lastSyncedKey = null;
  }

  /// إعادة المزامنة إذا فشل تسجيل الخروج وبقي المستخدم مسجلًا.
  void resumeAfterSignOutFailure() {
    _signingOut = false;
    _signingOutUserId = null;
    _authSessionEnded = false;
    _lastSyncedKey = null;

    if (!_notificationsEnabled || !_isAuthenticated()) {
      return;
    }

    final installationId = _notificationService.latestInstallationId;

    if (installationId != null) {
      _enqueueSync(installationId);
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;

    _disposed = true;

    _authInfoListenable.removeListener(
      _handleAuthChanged,
    );

    await _installationSubscription?.cancel();
  }
}
