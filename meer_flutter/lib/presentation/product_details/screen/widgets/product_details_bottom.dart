import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';
import 'package:meer_flutter/presentation/cart/bloc/cart_bloc.dart';
import 'package:meer_flutter/presentation/product_details/bloc/product_details_bloc.dart';

class ProductDetailsBottom extends StatelessWidget {
  final Product product;
  const ProductDetailsBottom({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProductDetailsBloc, ProductDetailsState>(
      builder: (context, state) {
        return state.maybeWhen(
          loaded: (isOwnProduct) {
            if (isOwnProduct) {
              return _buildOwnProductButton(context);
            }

            return _buildCartBottomBar(context);
          },
          error: (message) {
            return _buildOwnershipError(context, message);
          },
          orElse: () {
            return _buildOwnershipLoading();
          },
        );
      },
    );
  }

  Widget _buildOwnProductButton(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              disabledBackgroundColor: colors.primary.withValues(alpha: 0.1),
              disabledForegroundColor: colors.primary,
            ),
            icon: const Icon(Icons.storefront_outlined),
            label: const Text('هذا منتجك'),
          ),
        ),
      ),
    );
  }

  Widget _buildOwnershipError(
    BuildContext context,
    String message,
  ) {
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.error,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                context.read<ProductDetailsBloc>().add(
                  ProductDetailsEvent.ownershipCheckRequested(
                    sellerId: product.sellerId,
                  ),
                );
              },
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOwnershipLoading() {
    return const SafeArea(
      top: false,
      child: SizedBox(
        height: 70,
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCartBottomBar(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, cartState) {
        final matchingItems = cartState.items.where(
          (item) => item.product.id == product.id,
        );

        final cartItem = matchingItems.isEmpty ? null : matchingItems.first;

        final isAvailable = product.isAvailable;

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (cartItem == null)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: isAvailable
                          ? () {
                              context.read<CartBloc>().add(
                                CartEvent.productAdded(
                                  product: product,
                                ),
                              );
                            }
                          : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      icon: Icon(
                        isAvailable
                            ? Icons.add_shopping_cart
                            : Icons.block_outlined,
                      ),
                      label: Text(
                        isAvailable ? 'أضف إلى السلة' : 'غير متاح للبيع حاليًا',
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).pushNamed(
                              AppRoute.cartScreen,
                            );
                          },
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                          icon: const Icon(
                            Icons.shopping_bag_outlined,
                          ),
                          label: const Text('عرض السلة'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                context.read<CartBloc>().add(
                                  CartEvent.quantityDecreased(
                                    productId: product.id!,
                                  ),
                                );
                              },
                              icon: const Icon(Icons.remove),
                            ),
                            Text(
                              '${cartItem.quantity}',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            IconButton(
                              onPressed: isAvailable
                                  ? () {
                                      context.read<CartBloc>().add(
                                        CartEvent.quantityIncreased(
                                          productId: product.id!,
                                        ),
                                      );
                                    }
                                  : null,
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                if (!isAvailable && cartItem != null)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'هذا المنتج لم يعد متاحًا للبيع. '
                      'يمكنك إزالة الكمية من السلة.',
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
