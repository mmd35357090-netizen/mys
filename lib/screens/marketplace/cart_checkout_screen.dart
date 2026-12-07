import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'mp_widgets.dart';
import 'ecom_widgets.dart';
import 'order_detail.dart';
import 'my_orders.dart';
import 'address_screens.dart';
import 'countries.dart';

class CheckoutLine {
  final int adId;
  final int variantId;
  final String title;
  final String? imageUrl;
  final double price;
  int qty;
  final int maxQty;
  final double feeInside;
  final double feeOutside;
  final bool allowWallet;
  final bool allowCod;
  final String sellerName;

  CheckoutLine({
    required this.adId,
    this.variantId = 0,
    required this.title,
    required this.imageUrl,
    required this.price,
    required this.qty,
    required this.maxQty,
    required this.feeInside,
    required this.feeOutside,
    required this.allowWallet,
    required this.allowCod,
    this.sellerName = '',
  });
}

/// Checkout for the whole cart, or for one product (fromCart = false, quantity can be changed).
/// Saved address, coupon, payment method (wallet or cash on delivery) and a full price summary.
class CartCheckoutScreen extends StatefulWidget {
  final List<CheckoutLine> lines;
  final bool fromCart;
  const CartCheckoutScreen({super.key, required this.lines, required this.fromCart});

  @override
  State<CartCheckoutScreen> createState() => _CartCheckoutScreenState();
}

class _CartCheckoutScreenState extends State<CartCheckoutScreen> {
  final coupon = TextEditingController();
  List<Map> addresses = [];
  Map? address;
  bool loadingAddr = true;
  String? couponCode;
  double discount = 0;
  int method = 0; // 1 wallet, 2 cod
  double wallet = 0;
  bool placing = false;

  Map? quote; // what each seller offers for the chosen address
  bool quoting = false;
  final Map<int, int> deliveryPick = {}; // seller id -> delivery method id

  List<Map> get groups => (quote?['groups'] as List?)?.whereType<Map>().toList() ?? [];
  List<int> get _payments => ((quote?['payments'] as List?) ?? []).map((e) => mpInt(e)).toList();
  bool get canWallet => quote == null ? widget.lines.every((l) => l.allowWallet) : _payments.contains(1);
  bool get canCod => quote == null ? widget.lines.every((l) => l.allowCod) : _payments.contains(2);
  bool get blocked => quote != null && (quote!['deliverable'] == 0 || quote!['deliverable'] == false);
  bool _bad(Map g) => g['deliverable'] == false || g['deliverable'] == 0;
  String? get blockReason {
    for (final g in groups) {
      if (_bad(g)) {
        return '${g['reason'] ?? 'This order can not be delivered to your address.'}';
      }
    }
    return null;
  }

  double get subtotal => widget.lines.fold(0.0, (a, l) => a + l.price * l.qty);
  double get delivery {
    if (quote == null) {
      return widget.lines.fold(0.0, (a, l) => a + l.feeInside);
    }
    double t = 0;
    for (final g in groups) {
      final opts = (g['delivery'] as List?)?.whereType<Map>().toList() ?? [];
      if (opts.isEmpty) {
        t += mpNum(g['legacy_fee']);
      } else {
        final pick = deliveryPick[mpInt(g['seller_id'])];
        final m = opts.firstWhere((o) => mpInt(o['id']) == pick, orElse: () => opts.first);
        t += mpNum(m['fee']);
      }
    }
    return t;
  }
  double get total => (subtotal - discount + delivery).clamp(0, double.infinity).toDouble();

  @override
  void initState() {
    super.initState();
    method = canWallet ? 1 : (canCod ? 2 : 0);
    MarketplaceApi.sellerMe().then((r) {
      if (mounted && r != null) setState(() => wallet = mpNum(r['wallet_balance']));
    });
    loadAddresses();
  }

  Future<void> loadAddresses({int? pick}) async {
    final l = await EcomApi.addresses();
    if (!mounted) return;
    setState(() {
      addresses = l;
      loadingAddr = false;
      if (pick != null) {
        address = l.cast<Map?>().firstWhere((a) => mpInt(a?['id']) == pick, orElse: () => null);
      }
      address ??= l.cast<Map?>().firstWhere((a) => mpInt(a?['is_default']) == 1, orElse: () => l.isNotEmpty ? l.first : null);
    });
    loadQuote();
  }

  Future<void> loadQuote() async {
    if (address == null) {
      if (mounted) setState(() => quote = null);
      return;
    }
    if (mounted) setState(() => quoting = true);
    final r = await EcomApi.quote({'address_id': mpInt(address!['id']), ..._single});
    if (!mounted) return;
    setState(() {
      quoting = false;
      quote = r;
      for (final g in groups) {
        final sid = mpInt(g['seller_id']);
        final opts = (g['delivery'] as List?)?.whereType<Map>().toList() ?? [];
        if (opts.isEmpty) {
          deliveryPick.remove(sid);
        } else if (!opts.any((o) => mpInt(o['id']) == deliveryPick[sid])) {
          deliveryPick[sid] = mpInt(opts.first['id']);
        }
      }
      if ((method == 1 && !canWallet) || (method == 2 && !canCod) || method == 0) {
        method = canWallet ? 1 : (canCod ? 2 : 0);
      }
    });
  }

  Future<void> chooseAddress() async {
    if (addresses.isEmpty) {
      final ok = await Get.to(() => const AddressFormScreen());
      if (ok == true) loadAddresses();
      return;
    }
    final a = await Get.to(() => const AddressListScreen(select: true));
    await loadAddresses(pick: a is Map ? mpInt(a['id']) : null);
  }

  Map get _single => widget.fromCart ? {} : {'ad_id': widget.lines.first.adId, 'variant_id': widget.lines.first.variantId, 'qty': widget.lines.first.qty};

  void resetCoupon() {
    couponCode = null;
    discount = 0;
  }

  Future<void> applyCoupon() async {
    final code = coupon.text.trim();
    if (code.isEmpty) return;
    final r = await EcomApi.couponCheck({'coupon_code': code, ..._single});
    if (r == null || !mounted) return;
    setState(() {
      couponCode = '${r['code']}';
      discount = mpNum(r['discount']);
    });
    AppUtil.showToast(message: 'Coupon applied: -${mpMoney(discount)}', isSuccess: true);
  }

  Future<void> place() async {
    if (placing) return;
    if (address == null) {
      AppUtil.showToast(message: 'Add a delivery address first.', isSuccess: false);
      return;
    }
    if (quote == null) {
      await loadQuote();
    }
    if (blocked) {
      AppUtil.showToast(message: blockReason ?? 'This order can not be delivered to your address.', isSuccess: false);
      return;
    }
    if (method == 1 && wallet + 0.005 < total) {
      AppUtil.showToast(message: 'Not enough wallet balance (${mpMoney(wallet)}). You need ${mpMoney(total)}.', isSuccess: false);
      return;
    }
    final msg = method == 1
        ? '${mpMoney(total)} will be taken from your wallet and held safely until you receive the product.'
        : 'You will pay ${mpMoney(total)} in cash when the product arrives.';
    if (!await mpConfirm('Place order?', msg)) return;
    setState(() => placing = true);
    final r = await EcomApi.checkout({
      'payment_method': method,
      'address_id': mpInt(address!['id']),
      'delivery': {for (final e in deliveryPick.entries) '${e.key}': e.value},
      if (couponCode != null) 'coupon_code': couponCode,
      ..._single,
    });
    if (!mounted) return;
    setState(() => placing = false);
    if (r == null) return;
    AppUtil.showToast(message: '${r['message'] ?? 'Order placed'}', isSuccess: true);
    final orders = (r['orders'] as List?) ?? [];
    if (orders.length > 1) {
      Get.off(() => const MyOrdersScreen());
    } else {
      Get.off(() => OrderDetailScreen(mpInt(r['order_id'])));
    }
  }

  /// Delivery choices of one seller for the chosen address.
  Widget _deliveryCard(Map g) {
    final sid = mpInt(g['seller_id']);
    final opts = (g['delivery'] as List?)?.whereType<Map>().toList() ?? [];
    final bad = _bad(g);
    return mpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Delivery · ${g['seller_name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      if (!bad && mpNum(g['free_over']) > 0)
        Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Icon(Icons.local_shipping_outlined, size: 16, color: mpInt(g['free_applied']) == 1 ? Colors.green : Colors.orange),
              const SizedBox(width: 6),
              Expanded(
                  child: Text(
                      mpInt(g['free_applied']) == 1
                          ? 'Free delivery applied'
                          : 'Add ${mpMoney(g['free_left'])} more to get free delivery',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: mpInt(g['free_applied']) == 1 ? Colors.green : Colors.orange))),
            ])),
      if (bad)
        Text('${g['reason'] ?? 'Not available for your address.'}', style: const TextStyle(color: Colors.red))
      else if (opts.isEmpty)
        Text('Delivery charge ${mpMoney(g['legacy_fee'])}')
      else
        for (final o in opts)
          RadioListTile<int>(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: mpInt(o['id']),
              groupValue: deliveryPick[sid],
              onChanged: (v) => setState(() => deliveryPick[sid] = v!),
              title: Text('${o['name']}'),
              subtitle: '${o['eta'] ?? ''}'.isEmpty ? null : Text('${o['eta']}'),
              secondary: Text(mpNum(o['fee']) == 0 ? 'Free' : mpMoney(o['fee']), style: const TextStyle(fontWeight: FontWeight.w600))),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    return mpPage(
        'Checkout',
        ListView(padding: const EdgeInsets.all(16), children: [
          for (final l in widget.lines)
            mpCard(
                child: Row(children: [
              ecomImage(l.imageUrl, w: 56, h: 56),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(mpMoney(l.price), style: TextStyle(color: AppColorConstants.themeColor, fontWeight: FontWeight.bold)),
              ])),
              if (widget.fromCart)
                Text('× ${l.qty}', style: const TextStyle(fontSize: 15))
              else
                Row(children: [
                  IconButton(
                      onPressed: l.qty > 1 ? () => setState(() { l.qty--; resetCoupon(); }) : null,
                      icon: const Icon(Icons.remove_circle_outline)),
                  Text('${l.qty}', style: const TextStyle(fontSize: 16)),
                  IconButton(
                      onPressed: l.qty < l.maxQty ? () => setState(() { l.qty++; resetCoupon(); }) : null,
                      icon: const Icon(Icons.add_circle_outline)),
                ]),
            ])),
          const Text('Delivery address', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          loadingAddr
              ? const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()))
              : mpCard(
                  onTap: chooseAddress,
                  child: address == null
                      ? Row(children: [
                          const Icon(Icons.add_location_alt_outlined),
                          const SizedBox(width: 10),
                          Expanded(child: Text('Add a delivery address', style: TextStyle(color: AppColorConstants.themeColor, fontWeight: FontWeight.w600))),
                          const Icon(Icons.chevron_right),
                        ])
                      : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Icon(Icons.location_on_outlined),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${address!['name']} · ${address!['phone']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text('${address!['address']}${'${address!['city'] ?? ''}'.isEmpty ? '' : ', ${address!['city']}'}'),
                            Text(
                                '${address!['country'] ?? ''}'.isEmpty
                                    ? 'Country missing: tap to edit this address'
                                    : '${countryFlag('${address!['country']}')} ${countryName('${address!['country']}')}',
                                style: TextStyle(
                                    color: '${address!['country'] ?? ''}'.isEmpty ? Colors.red : Colors.grey, fontSize: 12)),
                          ])),
                          Text('Change', style: TextStyle(color: AppColorConstants.themeColor)),
                        ])),
          if (quoting)
            const Padding(padding: EdgeInsets.only(bottom: 10), child: LinearProgressIndicator()),
          for (final g in groups) _deliveryCard(g),
          const SizedBox(height: 4),
          const Text('Coupon', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          if (couponCode != null)
            mpCard(
                child: Row(children: [
              const Icon(Icons.local_offer_outlined, color: Colors.green),
              const SizedBox(width: 10),
              Expanded(child: Text('$couponCode  (-${mpMoney(discount)})', style: const TextStyle(fontWeight: FontWeight.w600))),
              TextButton(onPressed: () => setState(() { resetCoupon(); coupon.clear(); }), child: const Text('Remove')),
            ]))
          else
            Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  Expanded(
                      child: TextField(
                          controller: coupon,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(hintText: 'Coupon code', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))))),
                  const SizedBox(width: 8),
                  SizedBox(height: 48, child: ElevatedButton(onPressed: applyCoupon, child: const Text('Apply'))),
                ])),
          const Text('Payment', style: TextStyle(fontWeight: FontWeight.bold)),
          if (canWallet)
            RadioListTile<int>(
                contentPadding: EdgeInsets.zero,
                value: 1,
                groupValue: method,
                onChanged: (v) => setState(() => method = v!),
                title: const Text('Wallet'),
                subtitle: Text('Balance ${mpMoney(wallet)} · money is held until you confirm delivery')),
          if (canCod)
            RadioListTile<int>(
                contentPadding: EdgeInsets.zero,
                value: 2,
                groupValue: method,
                onChanged: (v) => setState(() => method = v!),
                title: const Text('Cash on delivery')),
          if (!canWallet && !canCod)
            const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No payment method is available for this order. Try ordering the products separately.', style: TextStyle(color: Colors.red))),
          const SizedBox(height: 8),
          mpCard(
              child: Column(children: [
            mpRow('Items', mpMoney(subtotal)),
            if (discount > 0) mpRow('Coupon discount', '-${mpMoney(discount)}'),
            mpRow('Delivery', mpMoney(delivery)),
            mpRow('Total', mpMoney(total), bold: true),
          ])),
          mpButton(placing ? 'Placing…' : 'Place order', (method == 0 || placing || blocked) ? null : place),
          const SizedBox(height: 30),
        ]));
  }
}
