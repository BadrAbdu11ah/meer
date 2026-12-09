import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/repository/image_repository.dart';

const _maxImageBytes = 5 * 1024 * 1024;

void main() {
  test('accepts an image exactly at the server size limit', () async {
    var uploadCalls = 0;
    String? uploadedExtension;
    final repository = ImageRepository(
      upload: (bytes, extension) async {
        uploadCalls++;
        uploadedExtension = extension;
        return 'https://example.test/image.jpg';
      },
    );

    final result = await repository.uploadProductImage(
      bytes: Uint8List(_maxImageBytes),
      extension: ' .JPG ',
    );

    expect(result.isRight(), isTrue);
    expect(uploadCalls, 1);
    expect(uploadedExtension, 'jpg');
  });

  test('accepts each supported image extension after normalization', () async {
    final extensions = <String>[];
    final repository = ImageRepository(
      upload: (_, extension) async {
        extensions.add(extension);
        return 'https://example.test/image';
      },
    );

    for (final extension in ['jpg', 'jpeg', 'png', 'webp']) {
      final result = await repository.uploadProductImage(
        bytes: Uint8List(1),
        extension: extension,
      );
      expect(result.isRight(), isTrue, reason: extension);
    }

    expect(extensions, ['jpg', 'jpeg', 'png', 'webp']);
  });

  test('rejects oversized bytes before invoking the upload flow', () async {
    var uploadCalls = 0;
    final repository = ImageRepository(
      upload: (_, _) async {
        uploadCalls++;
        return 'https://example.test/image';
      },
    );

    final result = await repository.uploadProductImage(
      bytes: Uint8List(_maxImageBytes + 1),
      extension: 'jpg',
    );
    final failure = result.fold((value) => value, (_) => null);

    expect(failure, isA<ServerFailure>());
    expect(failure?.code, 'IMAGE_TOO_LARGE');
    expect(
      failure?.message,
      'حجم الصورة يتجاوز الحد المسموح به وهو 5 ميجابايت.',
    );
    expect(uploadCalls, 0);
  });

  test(
    'rejects unsupported extensions before invoking the upload flow',
    () async {
      var uploadCalls = 0;
      final repository = ImageRepository(
        upload: (_, _) async {
          uploadCalls++;
          return 'https://example.test/image';
        },
      );

      final result = await repository.uploadProductImage(
        bytes: Uint8List(1),
        extension: '.heic',
      );
      final failure = result.fold((value) => value, (_) => null);

      expect(failure, isA<ServerFailure>());
      expect(failure?.code, 'IMAGE_INVALID_TYPE');
      expect(
        failure?.message,
        'صيغة الصورة غير مدعومة. استخدم JPG أو PNG أو WebP.',
      );
      expect(uploadCalls, 0);
    },
  );
}
