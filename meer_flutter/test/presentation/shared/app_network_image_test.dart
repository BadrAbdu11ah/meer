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
    // AppNetworkImage always resolves a finite memCacheWidth, so the
    // framework cache key is the ResizeImage wrapper OctoImage builds.
    // The parent constraint is the full test-surface width.
    final view = tester.view;
    final dpr = view.devicePixelRatio;
    final logicalWidth = view.physicalSize.width / dpr;
    final memCacheWidthPx = (logicalWidth * dpr).round();
    final provider = ResizeImage.resizeIfNeeded(
      memCacheWidthPx,
      null,
      CachedNetworkImageProvider(url),
    );
    // ResizeImage resolves to a ResizeImageKey cache key, not the provider.
    final cacheKey = await provider.obtainKey(const ImageConfiguration());
    final completer = OneFrameImageStreamCompleter(
      Future<ImageInfo>.value(imageInfo),
    );
    PaintingBinding.instance.imageCache.putIfAbsent(
      cacheKey,
      () => completer,
    );
    addTearDown(
      () => PaintingBinding.instance.imageCache.evict(cacheKey),
    );

    await tester.pumpWidget(
      wrap(const AppNetworkImage(imageUrl: url)),
    );
    await tester.pump();

    expect(find.byType(AppImagePlaceholder), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });

  // The test surface is 800x600 logical px at devicePixelRatio 3.0.
  group('memCacheWidth resolution', () {
    int cachedWidth(WidgetTester tester) {
      return tester
          .widget<CachedNetworkImage>(find.byType(CachedNetworkImage))
          .memCacheWidth!;
    }

    testWidgets('explicit memCacheWidth wins and converts to physical px', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 500,
            height: 300,
            child: AppNetworkImage(
              imageUrl: 'https://example.com/a.png',
              memCacheWidth: 100,
            ),
          ),
        ),
      );

      // 100 logical px * dpr 3.0 = 300 physical px.
      expect(cachedWidth(tester), 300);
    });

    testWidgets('width: double.infinity resolves to finite parent width', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 200,
            height: 200,
            child: AppNetworkImage(
              imageUrl: 'https://example.com/a.png',
              width: double.infinity,
            ),
          ),
        ),
      );

      // Parent maxWidth 200 * dpr 3.0 = 600 physical px.
      expect(cachedWidth(tester), 600);
    });

    testWidgets('omitted width resolves from finite parent constraints', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 150,
            height: 150,
            child: AppNetworkImage(imageUrl: 'https://example.com/a.png'),
          ),
        ),
      );

      // Parent maxWidth 150 * dpr 3.0 = 450 physical px.
      expect(cachedWidth(tester), 450);
    });

    testWidgets('unbounded parent falls back to screen width', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              height: 100,
              child: AppNetworkImage(imageUrl: 'https://example.com/a.png'),
            ),
          ),
        ),
      );

      // Unbounded width -> MediaQuery width 800 * dpr 3.0 = 2400 px.
      expect(cachedWidth(tester), 2400);
    });

    testWidgets('memCacheWidth: 0 falls back to parent width', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 500,
            height: 300,
            child: AppNetworkImage(
              imageUrl: 'https://example.com/a.png',
              memCacheWidth: 0,
            ),
          ),
        ),
      );

      // Invalid explicit value skipped -> parent 500 * dpr 3.0 = 1500.
      expect(cachedWidth(tester), 1500);
    });

    testWidgets('negative memCacheWidth falls back to width', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 500,
            height: 300,
            child: AppNetworkImage(
              imageUrl: 'https://example.com/a.png',
              width: 200,
              memCacheWidth: -10,
            ),
          ),
        ),
      );

      // Invalid explicit value skipped -> finite width 200 * 3.0 = 600.
      expect(cachedWidth(tester), 600);
    });

    testWidgets('width: 0 falls back to parent constraints', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 150,
            height: 150,
            child: AppNetworkImage(
              imageUrl: 'https://example.com/a.png',
              width: 0,
            ),
          ),
        ),
      );

      // Invalid width skipped -> parent 150 * dpr 3.0 = 450.
      expect(cachedWidth(tester), 450);
    });

    testWidgets('zero parent maxWidth falls back to screen width', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 0,
            height: 100,
            child: AppNetworkImage(imageUrl: 'https://example.com/a.png'),
          ),
        ),
      );

      // Zero parent skipped -> screen width 800 * dpr 3.0 = 2400.
      expect(cachedWidth(tester), 2400);
    });

    testWidgets('no valid positive width resolves memCacheWidth to null', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(0, 600)),
            child: Scaffold(
              body: SizedBox(
                width: 0,
                height: 100,
                child: AppNetworkImage(
                  imageUrl: 'https://example.com/a.png',
                  memCacheWidth: -5,
                ),
              ),
            ),
          ),
        ),
      );

      final widget = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(widget.memCacheWidth, isNull);
    });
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
