import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

class CurrentUserProfileStore {
  CurrentUserProfileStore(
    this._sellerRepository,
    this._authChanges,
    this._isAuthenticated, {
    this._authenticatedUserId,
  }) {
    _knownUserId = _authenticatedUserId?.call();
    _authChanges.addListener(_handleAuthChanged);
  }

  final SellerRepository _sellerRepository;
  final Listenable _authChanges;
  final bool Function() _isAuthenticated;
  final String? Function()? _authenticatedUserId;

  MeerUserProfile? _profile;
  Future<Either<Failure, MeerUserProfile>>? _profileLoad;
  var _generation = 0;
  String? _knownUserId;

  MeerUserProfile? get profile => _profile;

  int? get profileId => _profile?.id;

  void setProfile(MeerUserProfile profile) {
    _generation++;
    _profileLoad = null;
    _profile = profile;
  }

  Future<Either<Failure, MeerUserProfile>> getOrLoadProfile() {
    if (!_isAuthenticated()) {
      clear();
      return Future.value(
        const Left(
          AuthFailure('يرجى تسجيل الدخول للوصول إلى بيانات الحساب.'),
        ),
      );
    }

    final profile = _profile;
    if (profile != null) {
      return Future.value(Right(profile));
    }

    return _profileLoad ?? _loadProfile();
  }

  Future<Either<Failure, MeerUserProfile>> refreshProfile() {
    if (!_isAuthenticated()) {
      clear();
      return Future.value(
        const Left(
          AuthFailure('يرجى تسجيل الدخول للوصول إلى بيانات الحساب.'),
        ),
      );
    }

    return _profileLoad ?? _loadProfile();
  }

  void clear() {
    _generation++;
    _profile = null;
    _profileLoad = null;
  }

  Future<Either<Failure, MeerUserProfile>> _loadProfile() {
    final generation = _generation;
    final requestUserId = _authenticatedUserId?.call();
    late final Future<Either<Failure, MeerUserProfile>> request;
    request = _sellerRepository
        .getMyProfile()
        .then<Either<Failure, MeerUserProfile>>((result) {
          return result.fold<Either<Failure, MeerUserProfile>>(
            (failure) => Left(failure),
            (profile) {
              if (generation != _generation ||
                  !_isAuthenticated() ||
                  !_isSameUser(requestUserId)) {
                return const Left(
                  AuthFailure(
                    'انتهت جلسة تسجيل الدخول. يرجى تسجيل الدخول مجددًا.',
                  ),
                );
              }

              _profile = profile;
              return Right<Failure, MeerUserProfile>(profile);
            },
          );
        })
        .whenComplete(() {
          if (identical(_profileLoad, request)) {
            _profileLoad = null;
          }
        });

    _profileLoad = request;
    return request;
  }

  /// هل لا يزال الطلب تابعًا لنفس هوية المستخدم التي بدأ بها؟
  bool _isSameUser(String? requestUserId) {
    final userIdCallback = _authenticatedUserId;
    if (userIdCallback == null || requestUserId == null) return true;
    return userIdCallback() == requestUserId;
  }

  void _handleAuthChanged() {
    if (!_isAuthenticated()) {
      _knownUserId = null;
      clear();
      return;
    }

    final userId = _authenticatedUserId?.call();

    // مسح الملف المخزن عند التبديل المباشر بين حسابين دون المرور
    // بحالة الخروج.
    if (_knownUserId != null && userId != null && _knownUserId != userId) {
      clear();
    }

    // نحتفظ بآخر معرّف معروف في حال كان المعرّف null مؤقتًا.
    if (userId != null) _knownUserId = userId;
  }

  void dispose() {
    _authChanges.removeListener(_handleAuthChanged);
  }
}
