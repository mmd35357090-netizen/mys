import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'package:foap/model/shop_model/ad_model.dart';
import 'mp_widgets.dart';
import 'order_detail.dart';

/// Buy now: quantity, delivery area, address and payment method (wallet or cash on delivery).
class CheckoutScreen extends StatefulWidget {
  final AdModel ad;
  const CheckoutScreen(this.ad, {super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  int qty = 1;
  String area = 'inside';
  int method = 0; // 1 wallet, 2 cod
  double wallet = 0;

  @override
  void initState() {
    super.initState();
    if (widget.ad.allowWallet) method = 1;
    if (!widget.ad.allowWallet && widget.ad.allowCod) method = 2;
    MarketplaceApi.sellerMe().then((r) {
      if (mounted && r != null) setState(() => wallet = mpNum(r['wallet_balance']));
    });
  }

  double get unit => double.tryParse(widget.ad.price ?? '') ?? 0;
  double get fee =>
      area == 'outside' ? widget.ad.deliveryFeeOutside : widget.ad.deliveryFeeInside;
  double get total => unit * qty + fee;

  Future<void> place() async {
    if (name.text.trim().isEmpty ||
        phone.text.trim().isEmpty ||
        address.text.trim().isEmpty) {
      AppUtil.showToast(
          message: 'Enter your name, phone and delivery address.',
          isSuccess: false);
      return;
    }
    if (method == 1 && wallet + 0.005 < total) {
      AppUtil.showToast(
          message: 'Not enough wallet balance (${mpMoney(wallet)}).',
          isSuccess: false);
      return;
    }
    final msg = method == 1
        ? '${mpMoney(total)} will be taken from your wallet and held safely until you receive the product.'
        : 'You will pay ${mpMoney(total)} in cash when the product arrives.';
    if (!await mpConfirm('Place order?', msg)) return;
    final r = await MarketplaceApi.checkout({
      'ad_id': widget.ad.id,
      'qty': qty,
      'payment_method': method,
      'area': area,
      'ship_name': name.text.trim(),
      'ship_phone': phone.text.trim(),
      'ship_address': address.text.trim(),
    });
    if (r != null) {
      AppUtil.showToast(message: '${r['message'] ?? 'Order placed'}', isSuccess: true);
      Get.off(() => OrderDetailScreen(mpInt(r['order_id'])));
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.ad;
    final maxQty = a.stock < 10 ? a.stock : 10;
    return mpPage(
        'Checkout',
        ListView(padding: const EdgeInsets.all(16), children: [
          mpCard(
              child: Row(children: [
            if (a.images.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(a.images.first,
                          width: 64, height: 64, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox(width: 64, height: 64)))),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${a.title}', maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(mpMoney(unit), style: TextStyle(color: AppColorConstants.themeColor, fontWeight: FontWeight.bold)),
            ])),
            Row(children: [
              IconButton(onPressed: qty > 1 ? () => setState(() => qty--) : null, icon: const Icon(Icons.remove_circle_outline)),
              Text('$qty', style: const TextStyle(fontSize: 16)),
              IconButton(onPressed: qty < maxQty ? () => setState(() => qty++) : null, icon: const Icon(Icons.add_circle_outline)),
            ]),
          ])),
          const Text('Delivery area', style: TextStyle(fontWeight: FontWeight.bold)),
          RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              value: 'inside',
              groupValue: area,
              onChanged: (v) => setState(() => area = v!),
              title: Text('Inside seller\'s city (${mpMoney(a.deliveryFeeInside)})')),
          RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              value: 'outside',
              groupValue: area,
              onChanged: (v) => setState(() => area = v!),
              title: Text('Outside the city (${mpMoney(a.deliveryFeeOutside)})')),
          const SizedBox(height: 8),
          mpField(name, 'Your name'),
          mpField(phone, 'Phone', type: TextInputType.phone),
          mpField(address, 'Full delivery address', maxLines: 3),
          const Text('Payment', style: TextStyle(fontWeight: FontWeight.bold)),
          if (a.allowWallet)
            RadioListTile<int>(
                contentPadding: EdgeInsets.zero,
                value: 1,
                groupValue: method,
                onChanged: (v) => setState(() => method = v!),
                title: const Text('Wallet'),
                subtitle: Text('Balance ${mpMoney(wallet)} · money is held until you confirm delivery')),
          if (a.allowCod)
            RadioListTile<int>(
                contentPadding: EdgeInsets.zero,
                value: 2,
                groupValue: method,
                onChanged: (v) => setState(() => method = v!),
                title: const Text('Cash on delivery')),
          const SizedBox(height: 8),
          mpCard(
              child: Column(children: [
            mpRow('Items', mpMoney(unit * qty)),
            mpRow('Delivery', mpMoney(fee)),
            mpRow('Total', mpMoney(total), bold: true),
          ])),
          mpButton('Place order', method == 0 ? null : place),
          const SizedBox(height: 30),
        ]));
  }
}
