import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/routes/product_details_route_arguments.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/product_card.dart';

class ListProductsSearch extends StatelessWidget {
  final List<ProductPresentation> products;
  final bool hasMore;
  final bool isLoadingMore;
  final String? error;
  final VoidCallback onLoadMore;

  const ListProductsSearch({
    super.key,
    required this.products,
    required this.hasMore,
    required this.isLoadingMore,
    required this.error,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollUpdateNotification &&
            notification.metrics.pixels >=
                notification.metrics.maxScrollExtent - 400 &&
            hasMore &&
            !isLoadingMore &&
            error == null) {
          onLoadMore();
        }
        return false;
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final presentation = products[index];
                  final product = presentation.product;

                  return ProductCard(
                    product: product,
                    sellerName: presentation.sellerName,
                    onTap: () {
                      Navigator.of(context).pushNamed(
                        AppRoute.productDetailsScreen,
                        arguments: ProductDetailsRouteArguments(
                          product: product,
                          sellerName: presentation.sellerName,
                        ),
                      );
                    },
                    onSellerTap: () {
                      Navigator.of(context).pushNamed(
                        AppRoute.sellerDetailsScreen,
                        arguments: product.sellerId,
                      );
                    },
                  );
                },
                childCount: products.length,
              ),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 240,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: productCardAspectRatioFor(context),
              ),
            ),
          ),
          if (isLoadingMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
          if (error != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  children: [
                    Text(error!, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: onLoadMore,
                      icon: const Icon(Icons.refresh),
                      label: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
