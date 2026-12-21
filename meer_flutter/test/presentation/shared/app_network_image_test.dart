import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file/file.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_image_placeholder.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_network_image.dart';

void main() {
  // 1x1 transparent PNG.
  final pngBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8'
    'z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  );

  Widget wrap(Widget child) {
    return MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets('shows AppImagePlaceholder while the image is loading', (
    tester,
  ) async {
    CachedNetworkImageProvider.defaultCacheManager = _FakeCacheManager(
      hang: true,
    );

    await tester.pumpWidget(
      wrap(const AppNetworkImage(imageUrl: 'https://example.com/a.png')),
    );
    await tester.pump();

    expect(find.byType(AppImagePlaceholder), findsOneWidget);
  });

  testWidgets('shows AppImagePlaceholder when the image fails', (
    tester,
  ) async {
    CachedNetworkImageProvider.defaultCacheManager = _FakeCacheManager(
      failure: const HttpExceptionWithStatus(404, 'gone'),
    );

    await tester.pumpWidget(
      wrap(const AppNetworkImage(imageUrl: 'https://example.com/a.png')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppImagePlaceholder), findsOneWidget);
  });

  testWidgets('renders the image after a successful fetch', (tester) async {
    // Decode a real image and pre-seed the framework image cache so the
    // provider resolves synchronously without network or disk I/O.
    late ImageInfo imageInfo;
    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(pngBytes);
      final frame = await codec.getNextFrame();
      imageInfo = ImageInfo(image: frame.image);
    });

    const url = 'https://example.com/success.png';
    final provider = CachedNetworkImageProvider(url);
    final completer = OneFrameImageStreamCompleter(
      Future<ImageInfo>.value(imageInfo),
    );
    PaintingBinding.instance.imageCache.putIfAbsent(
      provider,
      () => completer,
    );
    addTearDown(
      () => PaintingBinding.instance.imageCache.evict(provider),
    );

    await tester.pumpWidget(
      wrap(const AppNetworkImage(imageUrl: url)),
    );
    await tester.pump();

    expect(find.byType(AppImagePlaceholder), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });
}

class _FakeCacheManager extends BaseCacheManager with ImageCacheManager {
  _FakeCacheManager({this.failure, this.hang = false});

  final Object? failure;
  final bool hang;

  var fetchCount = 0;

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) async* {
    fetchCount++;

    final error = failure;
    if (error != null) throw error;

    if (hang) {
      await Completer<void>().future;
    }

    throw StateError('Unexpected image fetch in test.');
  }

  @override
  Future<FileInfo?> getFileFromCache(
    String key, {
    bool ignoreMemCache = false,
  }) async => null;

  @override
  Future<FileInfo?> getFileFromMemory(String key) async => null;

  @override
  Future<File> getSingleFile(
    String url, {
    String key = '',
    Map<String, String> headers = const {},
  }) => throw UnimplementedError();

  @override
  Stream<FileInfo> getFile(
    String url, {
    String key = '',
    Map<String, String> headers = const {},
  }) => throw UnimplementedError();

  @override
  Future<FileInfo> downloadFile(
    String url, {
    String? key,
    Map<String, String>? authHeaders,
    bool force = false,
  }) => throw UnimplementedError();

  @override
  Future<File> putFile(
    String url,
    Uint8List fileBytes, {
    String? key,
    String? eTag,
    Duration maxAge = const Duration(days: 30),
    String fileExtension = 'file',
  }) => throw UnimplementedError();

  @override
  Future<File> putFileStream(
    String url,
    Stream<List<int>> source, {
    String? key,
    String? eTag,
    Duration maxAge = const Duration(days: 30),
    String fileExtension = 'file',
  }) => throw UnimplementedError();

  @override
  Future<void> removeFile(String key) => throw UnimplementedError();

  @override
  Future<void> emptyCache() => throw UnimplementedError();

  @override
  Future<void> dispose() => throw UnimplementedError();
}
