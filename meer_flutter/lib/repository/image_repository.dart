import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';

class ImageRepository {
  ImageRepository({
    Future<String?> Function(Uint8List bytes, String extension)? upload,
  }) : _upload = upload ?? _uploadWithServerpod;

  static const _maxFileSizeBytes = 5 * 1024 * 1024;
  static const _supportedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  final Future<String?> Function(Uint8List bytes, String extension) _upload;

  /// رفع صورة منتج إلى الخادم، ويرجع رابط الصورة بعد نجاح الرفع.
  Future<Either<Failure, String>> uploadProductImage({
    required Uint8List bytes,
    required String extension,
  }) async {
    final normalizedExtension = _normalizeExtension(extension);
    if (bytes.length > _maxFileSizeBytes) {
      return const Left(
        ServerFailure(
          'حجم الصورة يتجاوز الحد المسموح به وهو 5 ميجابايت.',
          code: 'IMAGE_TOO_LARGE',
        ),
      );
    }

    if (!_supportedExtensions.contains(normalizedExtension)) {
      return const Left(
        ServerFailure(
          'صيغة الصورة غير مدعومة. استخدم JPG أو PNG أو WebP.',
          code: 'IMAGE_INVALID_TYPE',
        ),
      );
    }

    try {
      final url = await _upload(bytes, normalizedExtension);
      if (url == null) {
        return const Left(
          ServerFailure(
            'تعذر رفع الصورة. حاول مرة أخرى.',
            code: 'IMAGE_UPLOAD_FAILED',
          ),
        );
      }

      return Right(url);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر رفع الصورة. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  static String _normalizeExtension(String extension) {
    final normalized = extension.trim().toLowerCase();
    return normalized.startsWith('.') ? normalized.substring(1) : normalized;
  }

  static Future<String?> _uploadWithServerpod(
    Uint8List bytes,
    String extension,
  ) async {
    final description = await client.image.createProductImageUpload(extension);
    final uploader = FileUploader(description.uploadDescription);
    final uploaded = await uploader.uploadByteData(ByteData.sublistView(bytes));
    if (!uploaded) return null;

    return client.image.verifyProductImageUpload(description.filePath);
  }
}
