import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/presentation/cart/bloc/cart_bloc.dart';
import 'package:meer_flutter/presentation/product_details/screen/widgets/product_details_bottom.dart';
import 'package:meer_flutter/presentation/product_details/view/product_details_view.dart';

class ProductDetailsScreen extends StatelessWidget {
  const ProductDetailsScreen({
    super.key,
    required this.product,
    required this.sellerName,
  });

  final Product product;
  final String sellerName;

  @override
  Widget build(BuildContext context) {
    return BlocListener<CartBloc, CartState>(
      listenWhen: (previous, current) => current.message != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(state.message!),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );

        context.read<CartBloc>().add(
          const CartEvent.messageCleared(),
        );
      },
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: SafeArea(
                child: ProductDetailsView(
                  product: product,
                  sellerName: sellerName,
                  onSellerTap: () {
                    Navigator.of(context).pushReplacementNamed(
                      AppRoute.sellerDetailsScreen,
                      arguments: product.sellerId,
                    );
                  },
                ),
              ),
            ),
          ],
        ),

        bottomNavigationBar: ProductDetailsBottom(
          product: product,
        ),
      ),
    );
  }
}
