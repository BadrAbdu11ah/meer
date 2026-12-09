import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';

void main() {
  group('mapErrorToFailure', () {
    test('preserves a structured server message and code', () {
      final failure = mapErrorToFailure(
        MeerException(
          code: 'ORDER_PRODUCT_UNAVAILABLE',
          message: 'المنتج غير متاح.',
        ),
      );

      expect(failure, isA<ServerFailure>());
      expect(failure.message, 'المنتج غير متاح.');
      expect(failure.code, 'ORDER_PRODUCT_UNAVAILABLE');
    });

    test('uses the operation fallback for an empty server message', () {
      final failure = mapErrorToFailure(
        MeerException(code: 'CHAT_CLOSED', message: ' \t '),
        fallbackMessage: 'تعذر إرسال الرسالة.',
      );

      expect(failure.message, 'تعذر إرسال الرسالة.');
      expect(failure.code, 'CHAT_CLOSED');
    });

    test('maps typed connection failures to a safe offline failure', () {
      final errors = <Object>[
        const ServerpodClientNetworkException('socket refused'),
        const SocketException('socket refused'),
        TimeoutException('request timed out'),
        const HttpException('connection failed'),
        const HandshakeException('TLS handshake failed'),
      ];

      for (final error in errors) {
        final failure = mapErrorToFailure(error);

        expect(failure, isA<OfflineFailure>(), reason: '$error');
        expect(failure.message, offlineErrorMessage, reason: '$error');
      }
    });

    test('hides unknown exception details behind an Arabic fallback', () {
      const secret = 'PostgreSQL at 10.0.0.5:5432';
      final failure = mapErrorToFailure(
        StateError(secret),
        fallbackMessage: 'تعذر تحميل البيانات.',
      );

      expect(failure, isA<ServerFailure>());
      expect(failure.message, 'تعذر تحميل البيانات.');
      expect(failure.message, isNot(contains('PostgreSQL')));
      expect(failure.message, isNot(contains('10.0.0.5')));
    });

    test('preserves an existing failure including its code', () {
      const existing = AuthFailure('انتهت صلاحية الرمز.', code: 'OTP_EXPIRED');

      expect(mapErrorToFailure(existing), same(existing));
      expect(
        const ServerFailure('message', code: 'FIRST'),
        isNot(const ServerFailure('message', code: 'SECOND')),
      );
    });
  });
}
