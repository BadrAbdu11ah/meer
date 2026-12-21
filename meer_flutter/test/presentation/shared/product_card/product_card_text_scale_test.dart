import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/product_card.dart';

Product _product({
  int id = 1,
  String name = 'كبسة دجاج بالبهارات',
  String? description = 'طبق كبسة دجاج تحفة من الجدة، مع لوز وزبيب وصوص خاص.',
  double price = 45,
}) {
  return Product(
    id: id,
    sellerId: 2,
    name: name,
    description: description,
    price: price,
    isAvailable: true,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

void _useSurface(WidgetTester tester, Size logicalSize) {
  tester.view.physicalSize = logicalSize;
  tester.view.devicePixelRatio = 1.0;

  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _scaledApp({
  required Widget child,
  TextDirection direction = TextDirection.rtl,
  TextScaler? textScaler,
}) {
  return MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: textScaler ?? const TextScaler.linear(1.5),
        ),
        child: Directionality(
          textDirection: direction,
          child: Scaffold(body: child),
        ),
      ),
    ),
  );
}

SliverGridDelegateWithMaxCrossAxisExtent _maxCrossAxisDelegate(
  BuildContext context,
) {
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 240,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: productCardAspectRatioFor(context),
  );
}

Widget _homeStyleGrid(List<Product> products) {
  return Builder(
    builder: (context) => Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        itemCount: products.length,
        gridDelegate: _maxCrossAxisDelegate(context),
        itemBuilder: (context, index) => ProductCard(
          product: products[index],
          sellerName: 'أسرة النور للطبخ المنزلي',
          isFavorite: index.isEven,
          onFavoriteTap: () {},
          onTap: () {},
          onSellerTap: () {},
        ),
      ),
    ),
  );
}

Widget _searchStyleGrid(List<Product> products) {
  return Builder(
    builder: (context) => Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        itemCount: products.length,
        gridDelegate: _maxCrossAxisDelegate(context),
        itemBuilder: (context, index) => ProductCard(
          product: products[index],
          sellerName: 'أسرة النور للطبخ المنزلي',
          onTap: () {},
          onSellerTap: () {},
        ),
      ),
    ),
  );
}

Widget _sellerDetailsStyleGrid(List<Product> products) {
  return SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('منتجات الأسرة', style: TextStyle(fontSize: 18)),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 650 ? 3 : 2;

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: productCardAspectRatioFor(context),
              ),
              itemBuilder: (context, index) => ProductCard(
                product: products[index],
                onTap: () {},
              ),
            );
          },
        ),
      ],
    ),
  );
}

/// Approximates Android 14's nonlinear font scaling: the effective scale
/// ratio is highest for small fonts and decreases as the font size grows
/// (large text is compressed), never exceeding 200%.
///
/// Effective ratios produced by [scale]:
/// - 1px  -> ~1.99
/// - 12px -> 1.85  (ProductCard description / seller button label)
/// - 14px -> 1.825 (ProductCard title / inherited price style)
/// - 32px+ -> 1.6
class _AndroidLikeTextScaler extends TextScaler {
  const _AndroidLikeTextScaler();

  @override
  double get textScaleFactor => 2.0;

  @override
  double scale(double fontSize) {
    final decay = (fontSize / 32).clamp(0.0, 1.0);
    return fontSize * (2.0 - 0.4 * decay);
  }
}

void main() {
  group('productCardAspectRatioFor', () {
    Future<double> ratioAt(
      WidgetTester tester,
      TextScaler textScaler,
    ) async {
      var result = -1.0;

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: textScaler),
            child: Builder(
              builder: (context) {
                result = productCardAspectRatioFor(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );

      return result;
    }

    testWidgets('keeps the default ratio at normal text scale', (
      tester,
    ) async {
      expect(
        await ratioAt(tester, const TextScaler.linear(1.0)),
        productCardAspectRatio,
      );
      expect(
        await ratioAt(tester, const TextScaler.linear(0.8)),
        productCardAspectRatio,
      );
      expect(
        await ratioAt(tester, TextScaler.noScaling),
        productCardAspectRatio,
      );
    });

    testWidgets('shrinks the ratio so cards grow taller at 1.5x', (
      tester,
    ) async {
      final ratio = await ratioAt(tester, const TextScaler.linear(1.5));

      expect(ratio, lessThan(productCardAspectRatio));
      expect(ratio, closeTo(productCardAspectRatio / 1.5, 0.001));
    });

    testWidgets(
      'uses the scale of the card font sizes, not scale(1.0), for '
      'nonlinear scalers',
      (tester) async {
        const scaler = _AndroidLikeTextScaler();
        // The curve is nonlinear: scale(1.0) reports ~1.99 while the card's
        // real font sizes scale less (12px -> 1.85, 14px -> 1.825). The
        // largest effective ratio among the card's fonts is at 12px.
        expect(scaler.scale(1.0), closeTo(1.9875, 0.0001));
        expect(scaler.scale(12) / 12, closeTo(1.85, 0.0001));
        expect(scaler.scale(14) / 14, closeTo(1.825, 0.0001));

        final ratio = await ratioAt(tester, scaler);

        expect(ratio, closeTo(productCardAspectRatio / 1.85, 0.001));
      },
    );
  });

  group('ProductCard at text scale 1.5', () {
    testWidgets(
      'home grid delegate lays out Arabic cards without overflow on a '
      'narrow RTL screen',
      (tester) async {
        _useSurface(tester, const Size(360, 800));

        await tester.pumpWidget(
          _scaledApp(
            child: _homeStyleGrid([
              _product(
                name: 'كبسة دجاج بالبهارات لذيذة تقليدية من الجدة',
                description:
                    'طبق كبسة دجاج تحفة من الجدة، مع لوز وزبيب وصوص حار اختياري.',
                price: 1234.56,
              ),
              _product(
                id: 2,
                name: 'منسف أردني أصيل',
                description: null,
                price: 89,
              ),
            ]),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.byType(ProductCard), findsNWidgets(2));
        expect(find.text('أسرة النور للطبخ المنزلي'), findsWidgets);
      },
    );

    testWidgets(
      'home grid delegate lays out cards on a standard-width RTL screen',
      (tester) async {
        _useSurface(tester, const Size(800, 600));

        await tester.pumpWidget(
          _scaledApp(
            child: _homeStyleGrid([
              for (var i = 0; i < 6; i++) _product(id: i + 1),
            ]),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.byType(ProductCard), findsNWidgets(6));
      },
    );

    testWidgets(
      'search grid (no favorite button) lays out without overflow on a '
      'very narrow RTL screen',
      (tester) async {
        _useSurface(tester, const Size(320, 640));

        await tester.pumpWidget(
          _scaledApp(child: _searchStyleGrid([_product()])),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.byType(ProductCard), findsOneWidget);
      },
    );

    testWidgets(
      'seller details fixed-column grid lays out without overflow on a '
      'narrow RTL screen',
      (tester) async {
        _useSurface(tester, const Size(360, 800));

        await tester.pumpWidget(
          _scaledApp(
            child: _sellerDetailsStyleGrid([
              _product(
                name: 'كبسة دجاج بالبهارات ومكسرات',
                description:
                    'طبق كبسة دجاج تحفة من الجدة، مع لوز وزبيب وصوص حار.',
              ),
              _product(id: 2, name: 'شوربة عدس', description: null),
              _product(id: 3, name: 'قهوة عربية', description: 'قهوة سوداء'),
            ]),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.byType(ProductCard), findsNWidgets(3));
      },
    );

    testWidgets(
      'cards lay out with long English text in LTR at text scale 1.5',
      (tester) async {
        _useSurface(tester, const Size(360, 800));

        await tester.pumpWidget(
          _scaledApp(
            direction: TextDirection.ltr,
            child: _homeStyleGrid([
              _product(
                name:
                    'Extra long artisanal chocolate cake with seasonal '
                    'fruits',
                description:
                    'A very long description that keeps going and going '
                    'to exercise the two-line ellipsis path.',
                price: 9999.99,
              ),
            ]),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.byType(ProductCard), findsOneWidget);
      },
    );

    testWidgets(
      'cards lay out without overflow under a nonlinear text scaler',
      (tester) async {
        _useSurface(tester, const Size(360, 800));

        await tester.pumpWidget(
          _scaledApp(
            textScaler: const _AndroidLikeTextScaler(),
            child: _homeStyleGrid([
              _product(
                name: 'كبسة دجاج بالبهارات لذيذة تقليدية من الجدة',
                description:
                    'طبق كبسة دجاج تحفة من الجدة، مع لوز وزبيب وصوص حار.',
                price: 1234.56,
              ),
              _product(id: 2, name: 'منسف أردني أصيل', description: null),
            ]),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.byType(ProductCard), findsNWidgets(2));
      },
    );
  });
}
