import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:meer_flutter/core/constant/app_svg_asset.dart';

import 'seller_setup_section.dart';

class SellerDeliverySection extends StatelessWidget {
  final bool offersDelivery;
  final TextEditingController deliveryFeeController;
  final ValueChanged<bool> onOffersDeliveryChanged;
  final bool isSubmitting;

  const SellerDeliverySection({
    super.key,
    required this.offersDelivery,
    required this.deliveryFeeController,
    required this.onOffersDeliveryChanged,
    required this.isSubmitting,
  });

  String? _validateDeliveryFee(String? value) {
    final number = double.tryParse(value?.trim() ?? '');

    if (number == null || !number.isFinite || number < 0 || number > 500) {
      return 'أدخل رسوم توصيل بين 0 و500 ريال.';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return SellerSetupSection(
      icon: Icons.local_shipping_outlined,
      title: 'خيارات تنفيذ الطلب',
      description:
          'الاستلام من الأسرة متاح دائمًا. ويمكنك أيضًا توفير خدمة التوصيل.',
      child: Column(
        children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'الأسرة توفر خدمة التوصيل',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: const Text(
              'يمكن للعميل اختيار التوصيل بدلًا من الاستلام.',
            ),
            value: offersDelivery,
            onChanged: isSubmitting ? null : onOffersDeliveryChanged,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            child: offersDelivery
                ? Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: TextFormField(
                      controller: deliveryFeeController,
                      enabled: !isSubmitting,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'رسوم التوصيل للعميل',
                        hintText: 'مثال: 15',
                        suffix: SvgPicture.asset(
                          AppSvgAsset.riyal,
                          height: 17,
                          colorFilter: ColorFilter.mode(
                            Theme.of(context).colorScheme.onSurface,
                            BlendMode.srcIn,
                          ),
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.broken_image),
                        ),
                        prefixIcon: Icon(Icons.delivery_dining_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: _validateDeliveryFee,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
