import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/repository/auth_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

part 'account_edit_event.dart';
part 'account_edit_state.dart';
part 'account_edit_bloc.freezed.dart';

class AccountEditBloc extends Bloc<AccountEditEvent, AccountEditState> {
  AccountEditBloc(
    this._sellerRepository,
    this._authRepository,
    this._locationService,
    this._profileStore,
  ) : super(const AccountEditState.loading()) {
    on<_AccountEditStarted>(_onStarted);
    on<_AccountEditSaveRequested>(_onSaveRequested);
    on<_AccountEditCurrentLocationRequested>(_onCurrentLocationRequested);
    on<_AccountEditGoogleLinkRequested>(_onGoogleLinkRequested);
    on<_AccountEditGoogleMergeConfirmationAccepted>(
      _onGoogleMergeConfirmationAccepted,
    );
    on<_AccountEditGoogleMergeConfirmationCancelled>(
      _onGoogleMergeConfirmationCancelled,
    );
    on<_AccountEditPhoneLinkOtpRequested>(_onPhoneLinkOtpRequested);
    on<_AccountEditPhoneLinkVerifyRequested>(_onPhoneLinkVerifyRequested);
    on<_AccountEditPhoneMergeConfirmationAccepted>(
      _onPhoneMergeConfirmationAccepted,
    );
    on<_AccountEditPhoneMergeConfirmationCancelled>(
      _onPhoneMergeConfirmationCancelled,
    );
  }

  final SellerRepository _sellerRepository;
  final AuthRepository _authRepository;
  final LocationService _locationService;
  final CurrentUserProfileStore _profileStore;

  MeerUserProfile? _profile;
  LinkedAuthMethods? _authMethods;

  // يمنع تداخل العمليات المختلفة.
  var _operationInProgress = false;

  AccountEditState _ready() {
    final profile = _profile;
    final authMethods = _authMethods;

    if (profile == null || authMethods == null) {
      return const AccountEditState.loading();
    }

    return AccountEditState.ready(
      profile: profile,
      authMethods: authMethods,
    );
  }

  /// يرسل الحالة العابرة، ثم يتيح معالجة تحديث الواجهة قبل العودة إلى ready.
  Future<void> _emitTransientThenReady(
    Emitter<AccountEditState> emit,
    AccountEditState transient,
  ) async {
    // إرسال حالة النجاح أو الخطأ أولًا حتى تستقبلها الشاشة.
    emit(transient);

    // إتاحة فرصة لمعالجة الحالة العابرة.
    await Future<void>.delayed(Duration.zero);

    if (emit.isDone) return;

    // مهم: تحرير القفل قبل إصدار ready.
    // وصول ready يعني أن استقبال عملية جديدة أصبح مسموحًا.
    _operationInProgress = false;

    emit(_ready());
  }

  Future<void> _onStarted(
    _AccountEditStarted event,
    Emitter<AccountEditState> emit,
  ) async {
    emit(const AccountEditState.loading());

    final profileResult = await _profileStore.getOrLoadProfile();

    late final MeerUserProfile profile;

    final hasProfile = profileResult.fold(
      (failure) {
        emit(AccountEditState.loadError(failure.message));
        return false;
      },
      (value) {
        profile = value;
        return true;
      },
    );

    if (!hasProfile) return;

    final methodsResult = await _authRepository.getLinkedAuthMethods();

    late final LinkedAuthMethods methods;
    String? loadErrorMessage;

    methodsResult.fold(
      (failure) => loadErrorMessage = failure.message,
      (value) => methods = value,
    );

    if (loadErrorMessage != null) {
      emit(AccountEditState.loadError(loadErrorMessage!));
      return;
    }

    _profile = profile;

    var displayMethods = methods;

    // قد يكون هناك دمج هاتف سابق لم تُحسم نتيجته بعد إعادة فتح
    // الشاشة؛ نحاول استردادًا متحققًا من الرقم المستهدف. نجاحه
    // يحدّث الطرق والملف، وفشله لا يمنع فتح الشاشة ولا يُعلن
    // نجاحًا — ويبقى الرقم معلقًا لمحاولة لاحقة.
    if (_authRepository.phoneMergeAuthMethodsRefreshPending) {
      final refreshed = await _authRepository.refreshPhoneMergeAuthMethods();

      if (refreshed != null) {
        displayMethods = refreshed;
        await _refreshProfileQuietly();
      }
    }

    _authMethods = displayMethods;

    emit(_ready());
  }

  Future<void> _onSaveRequested(
    _AccountEditSaveRequested event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress || _profile == null) return;

    _operationInProgress = true;

    try {
      emit(const AccountEditState.saving());

      final result = await _sellerRepository.updateMyAccountProfile(
        fullName: event.fullName,
        address: event.address,
        latitude: event.latitude,
        longitude: event.longitude,
      );

      Future<void>? transition;

      result.fold(
        (failure) {
          transition = _emitTransientThenReady(
            emit,
            AccountEditState.saveError(failure.message),
          );
        },
        (updated) {
          _profileStore.setProfile(updated);
          _profile = updated;

          emit(AccountEditState.saved(updated));
        },
      );

      await transition;
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      await _emitTransientThenReady(
        emit,
        const AccountEditState.saveError(
          'تعذر حفظ بيانات الحساب. حاول مرة أخرى.',
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onCurrentLocationRequested(
    _AccountEditCurrentLocationRequested event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress || _profile == null) return;

    _operationInProgress = true;

    try {
      emit(const AccountEditState.locating());

      final coordinates = await _locationService.currentCoordinates();

      if (coordinates == null) {
        await _emitTransientThenReady(
          emit,
          const AccountEditState.locationError(
            'تعذر تحديد موقعك. تأكد من تفعيل الموقع والسماح للتطبيق بالوصول إليه.',
          ),
        );

        return;
      }

      await _emitTransientThenReady(
        emit,
        AccountEditState.locationFound(
          latitude: coordinates.latitude,
          longitude: coordinates.longitude,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      await _emitTransientThenReady(
        emit,
        const AccountEditState.locationError(
          'تعذر تحديد موقعك. حاول مرة أخرى.',
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onGoogleLinkRequested(
    _AccountEditGoogleLinkRequested event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress || _authMethods == null) return;

    _operationInProgress = true;

    try {
      emit(const AccountEditState.linkingGoogle());

      final result = await _authRepository.linkGoogleAccount();

      switch (result) {
        case GoogleLinkSucceeded(methods: final methods):
          _authMethods = methods;

          await _emitTransientThenReady(
            emit,
            AccountEditState.googleLinked(methods),
          );

        case GoogleLinkMergeConfirmationRequired(details: final details):
          // نبقي الحالة حتى يوافق المستخدم أو يلغي طلب الدمج.
          emit(AccountEditState.googleMergeConfirmationRequired(details));

        case GoogleLinkMerged():
          await _emitTransientThenReady(
            emit,
            const AccountEditState.googleMergeCompleted(),
          );

        case GoogleLinkCancelled():
          await _emitTransientThenReady(
            emit,
            const AccountEditState.googleLinkCancelled(),
          );

        case GoogleLinkFailed(failure: final failure):
          await _emitTransientThenReady(
            emit,
            AccountEditState.googleLinkError(failure.message),
          );
      }
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      await _emitTransientThenReady(
        emit,
        const AccountEditState.googleLinkError(
          'تعذر ربط حساب Google. حاول مرة أخرى.',
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onGoogleMergeConfirmationAccepted(
    _AccountEditGoogleMergeConfirmationAccepted event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress) return;

    _operationInProgress = true;

    try {
      emit(const AccountEditState.linkingGoogle());

      final result = await _authRepository.confirmGoogleAccountMerge();

      switch (result) {
        case GoogleLinkMerged():
          // جلسة الحساب الثانوي حُذفت محليًا.
          // AuthStateCleanupService مسؤول عن تنظيف بيانات المستخدم
          // والتنقل إلى شاشة تسجيل الدخول.
          emit(const AccountEditState.googleMergeCompleted());

        case GoogleLinkFailed(failure: final failure):
          await _emitTransientThenReady(
            emit,
            AccountEditState.googleLinkError(failure.message),
          );

        case GoogleLinkSucceeded(methods: final methods):
          _authMethods = methods;

          await _emitTransientThenReady(
            emit,
            AccountEditState.googleLinked(methods),
          );

        case GoogleLinkCancelled():
          await _emitTransientThenReady(
            emit,
            const AccountEditState.googleLinkCancelled(),
          );

        case GoogleLinkMergeConfirmationRequired():
          await _emitTransientThenReady(
            emit,
            const AccountEditState.googleLinkError(
              'تعذر إتمام طلب دمج الحسابين.',
            ),
          );
      }
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      await _emitTransientThenReady(
        emit,
        const AccountEditState.googleLinkError(
          'تعذر إتمام دمج الحسابين. حاول مرة أخرى.',
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onGoogleMergeConfirmationCancelled(
    _AccountEditGoogleMergeConfirmationCancelled event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress) return;

    _authRepository.cancelGoogleAccountMerge();

    await _emitTransientThenReady(
      emit,
      const AccountEditState.googleLinkCancelled(),
    );
  }

  /// يحدّث الملف الشخصي بعد ربط الهاتف أو الدمج دون إفشال العملية
  /// إذا تعذر التحديث؛ طرق المصادقة هي مصدر الحقيقة للعرض.
  Future<void> _refreshProfileQuietly() async {
    final result = await _profileStore.refreshProfile();

    result.fold((_) {}, (profile) => _profile = profile);
  }

  Future<void> _onPhoneLinkOtpRequested(
    _AccountEditPhoneLinkOtpRequested event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress) return;

    _operationInProgress = true;

    final phone = event.phone.trim();

    try {
      emit(const AccountEditState.sendingPhoneLinkOtp());

      final result = await _authRepository.sendOtp(phone: phone);

      Future<void>? transition;

      result.fold(
        (failure) {
          transition = _emitTransientThenReady(
            emit,
            AccountEditState.phoneLinkError(failure.message),
          );
        },
        (_) {
          transition = _emitTransientThenReady(
            emit,
            AccountEditState.phoneLinkOtpSent(phone),
          );
        },
      );

      await transition;
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      await _emitTransientThenReady(
        emit,
        const AccountEditState.phoneLinkError(
          'تعذر إرسال رمز التحقق. حاول مرة أخرى.',
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onPhoneLinkVerifyRequested(
    _AccountEditPhoneLinkVerifyRequested event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress) return;

    _operationInProgress = true;

    try {
      emit(const AccountEditState.verifyingPhoneLink());

      final result = await _authRepository.verifyPhoneLinkOtp(
        phone: event.phone.trim(),
        code: event.code.trim(),
      );

      switch (result) {
        case PhoneLinkLinked(methods: final methods):
          _authMethods = methods;
          await _refreshProfileQuietly();

          await _emitTransientThenReady(
            emit,
            AccountEditState.phoneLinkLinked(methods),
          );

        case PhoneLinkMergeConfirmationRequired(details: final details):
          // نبقي الحالة حتى يوافق المستخدم أو يلغي طلب الدمج.
          emit(AccountEditState.phoneMergeConfirmationRequired(details));

        case PhoneLinkMergeCompleted(methods: final methods):
          _authMethods = methods;
          await _refreshProfileQuietly();

          await _emitTransientThenReady(
            emit,
            AccountEditState.phoneMergeCompleted(methods),
          );

        case PhoneLinkFailed(failure: final failure):
          await _emitTransientThenReady(
            emit,
            AccountEditState.phoneLinkError(failure.message),
          );

        // لا تنتجها verifyPhoneLinkOtp؛ تُعالج في مسار التأكيد فقط.
        case PhoneLinkMergeCompletedUnverified():
        case PhoneLinkOutcomeUnknown():
          await _emitTransientThenReady(
            emit,
            const AccountEditState.phoneLinkError(
              'تعذر إتمام ربط رقم الهاتف. حاول مرة أخرى.',
            ),
          );
      }
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      await _emitTransientThenReady(
        emit,
        const AccountEditState.phoneLinkError(
          'تعذر إتمام ربط رقم الهاتف. حاول مرة أخرى.',
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onPhoneMergeConfirmationAccepted(
    _AccountEditPhoneMergeConfirmationAccepted event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress) return;

    _operationInProgress = true;

    try {
      emit(const AccountEditState.verifyingPhoneLink());

      final result = await _authRepository.confirmPhoneAccountMerge();

      switch (result) {
        case PhoneLinkMergeCompleted(methods: final methods):
          // الحساب الثانوي حُذف على الخادم والجلسة الحالية بقيت
          // فعالة؛ لا يوجد أي تبديل جلسة أو تسجيل دخول جديد.
          _authMethods = methods;
          await _refreshProfileQuietly();

          await _emitTransientThenReady(
            emit,
            AccountEditState.phoneMergeCompleted(methods),
          );

        case PhoneLinkMergeCompletedUnverified():
          // الخادم أكّد الدمج؛ نحدّث الحالة المحلية فورًا حتى لا
          // تعرض الواجهة الهاتف كغير مربوط، ثم نحاول جلب الطرق
          // المتحقق من رقمها المستهدف.
          await _emitPhoneMergeRefreshedOutcome(
            emit,
            optimisticMethods: true,
          );

        case PhoneLinkOutcomeUnknown():
          // لا نعرف هل اكتمل الدمج؛ نحاول جلبًا متحققًا قد يحسم
          // النتيجة، ودون لمسة تفاؤلية للحالة المحلية.
          await _emitPhoneMergeRefreshedOutcome(
            emit,
            optimisticMethods: false,
          );

        case PhoneLinkFailed(failure: final failure):
          await _emitTransientThenReady(
            emit,
            AccountEditState.phoneLinkError(failure.message),
          );

        case PhoneLinkLinked():
        case PhoneLinkMergeConfirmationRequired():
          await _emitTransientThenReady(
            emit,
            const AccountEditState.phoneLinkError(
              'تعذر إتمام طلب دمج الحسابين.',
            ),
          );
      }
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      await _emitTransientThenReady(
        emit,
        const AccountEditState.phoneLinkError(
          'تعذر إتمام دمج الحسابين. حاول مرة أخرى.',
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  /// يعالج نتيجة دمج مؤكدة على الخادم لكن تحديث طرق المصادقة
  /// متعذر ([optimisticMethods] = true)، أو نتيجة غير محسومة
  /// (= false). عند التفاؤل تُحدَّث [_authMethods] فورًا لأن الخادم
  /// أكّد الدمج، ثم يُعاد جلب الطرق المتحقق من رقمها المستهدف عبر
  /// [AuthRepository.refreshPhoneMergeAuthMethods] — إعادة جلب فقط،
  /// لا إعادة تنفيذ للدمج. عند النجاح تُحدَّث الواجهة بالطرق المؤكدة،
  /// وعند التعذر تبقى الحالة المحلية متسقة مع ما تأكد فعلًا.
  Future<void> _emitPhoneMergeRefreshedOutcome(
    Emitter<AccountEditState> emit, {
    required bool optimisticMethods,
  }) async {
    if (optimisticMethods) {
      _authMethods = LinkedAuthMethods(
        phoneLinked: true,
        googleLinked: _authMethods?.googleLinked ?? true,
      );
    }

    final methods = await _authRepository.refreshPhoneMergeAuthMethods();

    if (methods != null) {
      // اتضح أن الدمج اكتمل والرقم المستهدف هو المرتبط.
      _authMethods = methods;
      await _refreshProfileQuietly();

      await _emitTransientThenReady(
        emit,
        AccountEditState.phoneMergeCompleted(methods),
      );
    } else if (optimisticMethods) {
      await _emitTransientThenReady(
        emit,
        const AccountEditState.phoneMergeCompletedUnverified(),
      );
    } else {
      await _emitTransientThenReady(
        emit,
        const AccountEditState.phoneLinkOutcomeUnknown(),
      );
    }
  }

  Future<void> _onPhoneMergeConfirmationCancelled(
    _AccountEditPhoneMergeConfirmationCancelled event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress) return;

    _authRepository.cancelPhoneAccountMerge();

    await _emitTransientThenReady(
      emit,
      const AccountEditState.phoneLinkCancelled(),
    );
  }
}
