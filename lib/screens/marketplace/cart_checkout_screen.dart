import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'mp_widgets.dart';
import 'ecom_widgets.dart';
import 'order_detail.dart';
import 'my_orders.dart';
import 'address_screens.dart';

class CheckoutLine {
  final int adId;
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

  bool get canWallet => widget.lines.every((l) => l.allowWallet);
  bool get canCod => widget.lines.every((l) => l.allowCod);
  String get area => address?['area'] == 'outside' ? 'outside' : 'inside';
  double get subtotal => widget.lines.fold(0.0, (a, l) => a + l.price * l.qty);
  double get delivery =>
      widget.lines.fold(0.0, (a, l) => a + (area == 'outside' ? l.feeOutside : l.feeInside));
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

  Map get _single => widget.fromCart ? {} : {'ad_id': widget.lines.first.adId, 'qty': widget.lines.first.qty};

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
                            Text(area == 'outside' ? 'Outside seller\'s city' : 'Inside seller\'s city',
                                style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ])),
                          Text('Change', style: TextStyle(color: AppColorConstants.themeColor)),
                        ])),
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
                child: Text('These products have no common payment method. Order them separately.', style: TextStyle(color: Colors.red))),
          const SizedBox(height: 8),
          mpCard(
              child: Column(children: [
            mpRow('Items', mpMoney(subtotal)),
            if (discount > 0) mpRow('Coupon discount', '-${mpMoney(discount)}'),
            mpRow('Delivery', mpMoney(delivery)),
            mpRow('Total', mpMoney(total), bold: true),
          ])),
          mpButton(placing ? 'Placing…' : 'Place order', (method == 0 || placing) ? null : place),
          const SizedBox(height: 30),
        ]));
  }
}
