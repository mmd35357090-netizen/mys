import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'mp_widgets.dart';
import 'ecom_widgets.dart';
import 'cart_checkout_screen.dart';

/// Shopping cart: change quantity, remove, then check out everything at once.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  Map<String, dynamic>? data;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await EcomApi.cart();
    if (!mounted) return;
    setState(() {
      data = r;
      loading = false;
    });
  }

  List<Map> get items => ((data?['items'] as List?) ?? []).whereType<Map>().toList();

  Future<void> setQty(Map it, int q) async {
    await EcomApi.cartUpdate(mpInt(it['ad_id']), q, variantId: mpInt(it['variant_id']));
    load();
  }

  void checkout() {
    final lines = <CheckoutLine>[];
    for (final it in items) {
      if (mpInt(it['available']) != 1) continue;
      lines.add(CheckoutLine(
        adId: mpInt(it['ad_id']),
        variantId: mpInt(it['variant_id']),
        title: '${it['title']}' + ('${it['variant_label'] ?? ''}'.isEmpty ? '' : ' (' + '${it['variant_label']}' + ')'),
        imageUrl: it['image_url'] as String?,
        price: mpNum(it['price']),
        qty: mpInt(it['qty']),
        maxQty: mpInt(it['max_qty']),
        feeInside: mpNum(it['delivery_fee_inside']),
        feeOutside: mpNum(it['delivery_fee_outside']),
        allowWallet: mpInt(it['allow_wallet']) == 1,
        allowCod: mpInt(it['allow_cod']) == 1,
        sellerName: '${it['seller_name'] ?? ''}',
      ));
    }
    if (lines.isEmpty) {
      AppUtil.showToast(message: 'No available product in your cart.', isSuccess: false);
      return;
    }
    Get.to(() => CartCheckoutScreen(lines: lines, fromCart: true))?.then((_) => load());
  }

  @override
  Widget build(BuildContext context) {
    final list = items;
    final hasAvailable = list.any((e) => mpInt(e['available']) == 1);
    return mpPage(
        'My cart',
        loading
            ? const Center(child: CircularProgressIndicator())
            : list.isEmpty
                ? const Center(child: Text('Your cart is empty.'))
                : Column(children: [
                    Expanded(
                        child: RefreshIndicator(
                            onRefresh: load,
                            child: ListView(padding: const EdgeInsets.all(16), children: [
                              for (final it in list) _row(it),
                            ]))),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                      decoration: BoxDecoration(color: AppColorConstants.cardColor, boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8)
                      ]),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        mpRow('Subtotal (${mpInt(data?['count'])} items)', mpMoney(data?['subtotal']), bold: true),
                        const SizedBox(height: 6),
                        mpButton('Checkout', hasAvailable ? checkout : null),
                      ]),
                    ),
                  ]));
  }

  Widget _row(Map it) {
    final ok = mpInt(it['available']) == 1;
    final q = mpInt(it['qty']);
    final maxQ = mpInt(it['max_qty']);
    return mpCard(
        child: Opacity(
      opacity: ok ? 1 : 0.55,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ecomImage(it['image_url'] as String?, w: 70, h: 70),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${it['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
          if ('${it['variant_label'] ?? ''}'.isNotEmpty)
            Text('${it['variant_label']}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
          if ('${it['seller_name'] ?? ''}'.isNotEmpty)
            Text('by ${it['seller_name']}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(mpMoney(it['price']), style: TextStyle(color: AppColorConstants.themeColor, fontWeight: FontWeight.bold)),
          if (!ok) const Text('Not available now', style: TextStyle(color: Colors.red, fontSize: 12)),
          if (ok)
            Row(children: [
              IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setQty(it, q - 1),
                  icon: const Icon(Icons.remove_circle_outline)),
              Text('$q', style: const TextStyle(fontSize: 16)),
              IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: q < maxQ ? () => setQty(it, q + 1) : null,
                  icon: const Icon(Icons.add_circle_outline)),
              const Spacer(),
              Text(mpMoney(it['line_total']), style: const TextStyle(fontWeight: FontWeight.bold)),
            ]),
        ])),
        IconButton(
            onPressed: () async {
              await EcomApi.cartRemove(mpInt(it['ad_id']), variantId: mpInt(it['variant_id']));
              load();
            },
            icon: const Icon(Icons.close, size: 20)),
      ]),
    ));
  }
}
