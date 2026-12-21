import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/routes/product_details_route_arguments.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';
import 'package:meer_flutter/presentation/favorites/bloc/favorites_bloc.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/product_card.dart';
import 'package:meer_flutter/presentation/search/bloc/search_bloc.dart';
import 'package:meer_flutter/presentation/search/view/custom_search_delegate.dart';

class HomeView extends StatelessWidget {
  final Future<void> Function() refreshProducts;
  final ThemeData theme;
  final ColorScheme colors;
  final int? currentSellerId;
  final List<ProductPresentation> products;
  final bool hasMore;
  final bool isLoadingMore;
  final String? error;
  final VoidCallback onLoadMore;

  const HomeView({
    super.key,
    required this.refreshProducts,
    required this.theme,
    required this.colors,
    this.currentSellerId,
    required this.products,
    required this.hasMore,
    required this.isLoadingMore,
    required this.error,
    required this.onLoadMore,
  });

  // فتح شاشة البحث المستقلة.
  void _openSearch(BuildContext context) {
    final searchBloc = context.read<SearchBloc>();

    searchBloc.add(
      const SearchEvent.clearSearch(),
    );

    showSearch(
      context: context,
      delegate: CustomSearchDelegate(
        searchBloc: searchBloc,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: refreshProducts,
      child: NotificationListener<ScrollNotification>(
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
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            // حقل للقراءة فقط يفتح شاشة البحث.
            TextFormField(
              readOnly: true,
              onTap: () => _openSearch(context),
              decoration: InputDecoration(
                hintText: 'ابحث عن طبق أو منتج...',
                hintStyle: const TextStyle(fontSize: 16),
                prefixIcon: IconButton(
                  tooltip: 'البحث',
                  onPressed: () => _openSearch(context),
                  icon: Icon(
                    Icons.search_outlined,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                border: OutlineInputBorder(
                  borderSide: BorderSide.none,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                filled: true,
                fillColor: colors.surfaceContainerHighest,
              ),
            ),

            const SizedBox(height: 24),

            Text(
              'المنتجات المتاحة',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            if (products.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 48,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.restaurant_menu,
                      size: 48,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'لا توجد منتجات متاحة حاليًا.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              BlocBuilder<FavoritesBloc, FavoritesState>(
                builder: (context, favoritesState) {
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: products.length,
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 240,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: productCardAspectRatioFor(
                        context,
                      ),
                    ),
                    itemBuilder: (context, index) {
                      final presentation = products[index];
                      final product = presentation.product;

                      return ProductCard(
                        product: product,
                        sellerName: presentation.sellerName,
                        isFavorite: favoritesState.containsProduct(product.id),
                        isOwnProduct:
                            currentSellerId != null &&
                            product.sellerId == currentSellerId,
                        onFavoriteTap: () {
                          context.read<FavoritesBloc>().add(
                            FavoritesEvent.productToggled(
                              product: product,
                            ),
                          );
                        },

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
                  );
                },
              ),
            if (isLoadingMore)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: TextButton.icon(
                  onPressed: onLoadMore,
                  icon: const Icon(Icons.refresh),
                  label: Text(error!),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
