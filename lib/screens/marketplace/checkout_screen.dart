import 'package:flutter/material.dart';
import 'package:foap/model/shop_model/ad_model.dart';
import 'cart_checkout_screen.dart';

/// Buy now for one product. It uses the same checkout as the cart
/// (saved addresses, coupon, wallet or cash on delivery).
class CheckoutScreen extends StatelessWidget {
  final AdModel ad;
  const CheckoutScreen(this.ad, {super.key});

  @override
  Widget build(BuildContext context) {
    final int maxQty = ad.stock < 10 ? (ad.stock < 1 ? 1 : ad.stock) : 10;
    return CartCheckoutScreen(
      fromCart: false,
      lines: [
        CheckoutLine(
          adId: ad.id ?? 0,
          title: '${ad.title ?? ''}',
          imageUrl: ad.images.isNotEmpty ? ad.images.first : null,
          price: double.tryParse('${ad.price ?? 0}') ?? 0,
          qty: 1,
          maxQty: maxQty,
          feeInside: ad.deliveryFeeInside,
          feeOutside: ad.deliveryFeeOutside,
          allowWallet: ad.allowWallet,
          allowCod: ad.allowCod,
        ),
      ],
    );
  }
}
