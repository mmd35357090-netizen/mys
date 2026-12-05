import 'package:flutter/material.dart';
import 'package:foap/model/shop_model/ad_model.dart';
import 'cart_checkout_screen.dart';

/// Buy now for one product. It uses the same checkout as the cart
/// (saved addresses, coupon, wallet or cash on delivery).
class CheckoutScreen extends StatelessWidget {
  final AdModel ad;
  final Map? variant; // the option the buyer chose, when the product has variants
  const CheckoutScreen(this.ad, {super.key, this.variant});

  @override
  Widget build(BuildContext context) {
    final v = variant;
    final int stock = v != null ? (int.tryParse('${v['stock']}') ?? 0) : ad.stock;
    final int maxQty = stock < 10 ? (stock < 1 ? 1 : stock) : 10;
    return CartCheckoutScreen(
      fromCart: false,
      lines: [
        CheckoutLine(
          adId: ad.id ?? 0,
          variantId: v != null ? (int.tryParse('${v['id']}') ?? 0) : 0,
          title: '${ad.title ?? ''}' + (v != null ? ' (' + '${v['label']}' + ')' : ''),
          imageUrl: (v != null && '${v['image_url'] ?? ''}'.isNotEmpty) ? '${v['image_url']}' : (ad.images.isNotEmpty ? ad.images.first : null),
          price: v != null ? (double.tryParse('${v['price']}') ?? 0) : (double.tryParse('${ad.price ?? 0}') ?? 0),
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
