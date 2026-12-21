import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/routes/product_details_route_arguments.dart';
import 'package:meer_flutter/presentation/favorites/bloc/favorites_bloc.dart';
import 'package:meer_flutter/presentation/shared/widgets/product_card/product_card.dart';
import 'package:meer_flutter/presentation/shared/widgets/skeletons/product_card_skeleton.dart';

class FavoritesView extends StatelessWidget {
  const FavoritesView({
    super.key,
    required this.products,
    this.isLoading = false,
  });

  final List<ProductPresentation> products;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (products.isEmpty && isLoading) {
      return const SingleChildScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(16),
        child: ProductGridSkeleton(),
      );
    }

    if (products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.favorite_border,
                size: 64,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'قائمة المفضلة فارغة',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'احفظ المنتجات التي تعجبك لتجدها هنا لاحقًا.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: products.length,
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: productCardAspectRatioFor(context),
      ),
      itemBuilder: (context, index) {
        final presentation = products[index];
        final product = presentation.product;

        return ProductCard(
          product: product,
          sellerName: presentation.sellerName,
          isFavorite: true,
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
  }
}
