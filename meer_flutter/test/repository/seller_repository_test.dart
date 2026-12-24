import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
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

void main() {
  group('SellerRepository.updateMyAccountProfile', () {
    test('forwards name, address and coordinates unchanged', () async {
      final calls = <(String, String?, double?, double?)>[];
      final updated = _profile(
        fullName: 'اسم جديد',
        address: 'حي النرجس',
        latitude: 24.7,
        longitude: 46.6,
      );

      final repository = SellerRepository(
        updateMyAccountProfileCall: (fullName, address, latitude, longitude) {
          calls.add((fullName, address, latitude, longitude));
          return Future.value(updated);
        },
      );

      final result = await repository.updateMyAccountProfile(
        fullName: '  اسم جديد  ',
        address: 'حي النرجس',
        latitude: 24.7,
        longitude: 46.6,
      );

      expect(calls, [('  اسم جديد  ', 'حي النرجس', 24.7, 46.6)]);
      expect(result, Right<Failure, MeerUserProfile>(updated));
    });

    test('passes nulls through so the location can be cleared', () async {
      final calls = <(String, String?, double?, double?)>[];
      final repository = SellerRepository(
        updateMyAccountProfileCall: (fullName, address, latitude, longitude) {
          calls.add((fullName, address, latitude, longitude));
          return Future.value(_profile());
        },
      );

      await repository.updateMyAccountProfile(
        fullName: 'مستخدم تجريبي',
        address: null,
        latitude: null,
        longitude: null,
      );

      expect(calls, [('مستخدم تجريبي', null, null, null)]);
    });

    test('accepts a manual address without coordinates', () async {
      final calls = <(String, String?, double?, double?)>[];
      final repository = SellerRepository(
        updateMyAccountProfileCall: (fullName, address, latitude, longitude) {
          calls.add((fullName, address, latitude, longitude));
          return Future.value(_profile(address: 'عنوان يدوي'));
        },
      );

      final result = await repository.updateMyAccountProfile(
        fullName: 'مستخدم تجريبي',
        address: 'عنوان يدوي',
      );

      expect(calls, [('مستخدم تجريبي', 'عنوان يدوي', null, null)]);
      expect(result.isRight(), isTrue);
    });

    test('maps server failures to a safe Failure', () async {
      final repository = SellerRepository(
        updateMyAccountProfileCall: (_, _, _, _) async =>
            throw Exception('raw server error'),
      );

      final result = await repository.updateMyAccountProfile(
        fullName: 'اسم',
      );

      expect(result.isLeft(), isTrue);
      final failure = result.fold((value) => value, (_) => null);
      expect(failure, isA<Failure>());
      expect(failure?.message, isNot(contains('raw server error')));
    });
  });
}
