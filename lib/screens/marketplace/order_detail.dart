import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'mp_widgets.dart';
import 'ecom_widgets.dart';
import 'store_screen.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';

/// One order, for the buyer or the seller. Shows the actions that are allowed right now.
class OrderDetailScreen extends StatefulWidget {
  final int orderId;
  const OrderDetailScreen(this.orderId, {super.key});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  Map? o;
  Map? info; // timeline + review state
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await MarketplaceApi.orderDetail(widget.orderId);
    if (!mounted) return;
    setState(() {
      loading = false;
      o = r?['order'] as Map?;
    });
    final i = await EcomApi.orderInfo(widget.orderId);
    if (mounted && i != null) setState(() => info = i);
  }

  Future<void> run(Future<Map<String, dynamic>?> call) async {
    final r = await call;
    if (r != null) {
      if (r['order'] is Map) {
        setState(() => o = r['order'] as Map);
        // detail endpoint adds fields the action response lacks
        load();
      }
    }
  }

  Future<void> sellerAct(String action) async {
    if (action == 'ship') {
      final courier = TextEditingController();
      final track = TextEditingController();
      final go = await Get.dialog<bool>(AlertDialog(
        title: const Text('Mark as shipped'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: courier, decoration: const InputDecoration(labelText: 'Courier')),
          TextField(controller: track, decoration: const InputDecoration(labelText: 'Tracking no.')),
        ]),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(onPressed: () => Get.back(result: true), child: const Text('Ship')),
        ],
      ));
      if (go != true) return;
      return run(MarketplaceApi.sellerOrderAction(widget.orderId, 'ship',
          courier: courier.text.trim(), trackingNo: track.text.trim()));
    }
    if (action == 'cancel') {
      final reason = await mpAskText('Cancel order', 'Reason (the buyer will see it)', required: true);
      if (reason == null) return;
      return run(MarketplaceApi.sellerOrderAction(widget.orderId, 'cancel', reason: reason));
    }
    return run(MarketplaceApi.sellerOrderAction(widget.orderId, action));
  }

  Future<void> buyerAct(String action) async {
    if (action == 'cancel') {
      if (!await mpConfirm('Cancel order?', 'Your money (if paid by wallet) will be refunded.')) return;
      return run(MarketplaceApi.buyerAction(widget.orderId, 'cancel'));
    }
    if (action == 'received') {
      if (!await mpConfirm('Received the product?', 'The seller will be paid. You cannot undo this.')) return;
      return run(MarketplaceApi.buyerAction(widget.orderId, 'received'));
    }
    if (action == 'dispute') {
      final reason = await mpAskText('Report a problem', 'What went wrong?', required: true);
      if (reason == null) return;
      return run(MarketplaceApi.buyerAction(widget.orderId, 'dispute', reason: reason));
    }
  }

  List<Widget> actions() {
    final s = mpInt(o!['status']);
    final isBuyer = mpInt(o!['is_buyer']) == 1;
    final List<Widget> a = [];
    Widget b(String t, VoidCallback f, {Color? c, bool out = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: mpButton(t, f, color: c, outlined: out));
    if (isBuyer) {
      if (s == 1) a.add(b('Cancel order', () => buyerAct('cancel'), c: Colors.red, out: true));
      if (s == 3 || s == 4) {
        a.add(b('I received the product', () => buyerAct('received')));
        a.add(b('Report a problem', () => buyerAct('dispute'), c: Colors.red, out: true));
      }
    } else {
      if (s == 1) a.add(b('Confirm order', () => sellerAct('confirm')));
      if (s == 2) a.add(b('Mark as shipped', () => sellerAct('ship')));
      if (s == 3) a.add(b('Mark as delivered', () => sellerAct('deliver'), out: true));
      if (s == 1 || s == 2) a.add(b('Cancel order', () => sellerAct('cancel'), c: Colors.red, out: true));
    }
    return a;
  }

  Widget timelineCard(Map x, int s, bool isBuyer) {
    final steps = (info?['steps'] as List?)?.whereType<Map>().toList();
    if (steps == null) {
      return mpCard(
          child: Column(children: [
        mpRow('Placed', mpDate(x['created_at'])),
        if (mpInt(x['shipped_at']) > 0) mpRow('Shipped', mpDate(x['shipped_at'])),
        if (mpInt(x['completed_at']) > 0) mpRow('Completed', mpDate(x['completed_at'])),
      ]));
    }
    return mpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Order progress', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      for (int i = 0; i < steps.length; i++)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(children: [
            Icon(mpInt(steps[i]['done']) == 1 ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 22,
                color: mpInt(steps[i]['done']) != 1
                    ? Colors.grey
                    : (mpInt(steps[i]['key']) >= 6 ? Colors.red : Colors.green)),
            if (i < steps.length - 1)
              Container(width: 2, height: 26, color: mpInt(steps[i + 1]['done']) == 1 ? Colors.green : Colors.grey.withValues(alpha: 0.4)),
          ]),
          const SizedBox(width: 10),
          Expanded(
              child: Padding(
                  padding: const EdgeInsets.only(top: 1, bottom: 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${steps[i]['label']}',
                        style: TextStyle(fontWeight: mpInt(steps[i]['done']) == 1 ? FontWeight.w600 : FontWeight.normal)),
                    if (steps[i]['at'] != null)
                      Text(mpDate(steps[i]['at']), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    if ('${steps[i]['note'] ?? ''}'.isNotEmpty)
                      Text('${steps[i]['note']}', style: const TextStyle(color: Colors.red, fontSize: 12)),
                  ]))),
        ]),
      if ((s == 3 || s == 4) && mpInt(x['auto_release_at']) > 0 && isBuyer)
        Text('Auto-confirm on ${mpDate(x['auto_release_at'])}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
    ]));
  }

  Widget reviewCard(Map x, bool isBuyer) {
    if (info == null) return const SizedBox.shrink();
    final rv = info!['review'] as Map?;
    if (rv != null) {
      return mpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Your review', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        RatingStars(mpNum(rv['rating']), size: 20),
        if ('${rv['comment'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${rv['comment']}')),
      ]));
    }
    if (mpInt(info!['can_review']) == 1) {
      return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: mpButton('Rate this product', () async {
            if (await showReviewDialog(widget.orderId)) {
              AppUtil.showToast(message: 'Thank you for your review.', isSuccess: true);
              load();
            }
          }));
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return mpPage(
        'Order',
        loading
            ? const Center(child: CircularProgressIndicator())
            : o == null
                ? const Center(child: Text('Order not found'))
                : buildBody());
  }

  Widget buildBody() {
    final x = o!;
    final s = mpInt(x['status']);
    final isBuyer = mpInt(x['is_buyer']) == 1;
    final cod = mpInt(x['payment_method']) == 2;
    final ps = mpInt(x['payment_status']);
    final payText = cod
        ? 'Cash on delivery'
        : (ps == 1 ? 'Wallet (held until delivery)' : ps == 2 ? 'Wallet (paid to seller)' : ps == 3 ? 'Wallet (refunded)' : 'Wallet');
    return ListView(padding: const EdgeInsets.all(16), children: [
      mpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('#${x['order_no']}', style: const TextStyle(fontWeight: FontWeight.bold)),
          mpChip(mpOrderStatus[s] ?? '$s', mpStatusColor(s)),
        ]),
        const SizedBox(height: 10),
        Text('${x['title']}', style: const TextStyle(fontSize: 16)),
        mpRow('Unit price × qty', '${mpMoney(x['unit_price'])} × ${mpInt(x['qty'])}'),
        if (mpNum(x['discount']) > 0)
          mpRow('Coupon ${x['coupon_code'] ?? ''}', '-${mpMoney(x['discount'])}'),
        mpRow('Delivery', mpMoney(x['delivery_fee'])),
        mpRow('Total', mpMoney(x['total']), bold: true),
        mpRow('Payment', payText),
        if (!isBuyer) ...[
          mpRow('Commission', '-${mpMoney(x['commission_amount'])}'),
          mpRow('You receive', mpMoney(x['seller_amount']), bold: true),
        ] else
          GestureDetector(
              onTap: () => Get.to(() => StoreScreen(mpInt(x['seller_id']))),
              child: mpRow('Seller (view store)', '${x['seller_name'] ?? ''}')),
      ])),
      mpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Deliver to', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text('${x['ship_name']}\n${x['ship_phone']}\n${x['ship_address']}'),
        if ('${x['courier'] ?? ''}${x['tracking_no'] ?? ''}'.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Courier: ${x['courier'] ?? ''}  ${x['tracking_no'] ?? ''}'),
        ],
        if ('${x['cancel_reason'] ?? ''}'.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Reason: ${x['cancel_reason']}', style: const TextStyle(color: Colors.red)),
        ],
      ])),
      timelineCard(x, s, isBuyer),
      reviewCard(x, isBuyer),
      if (s == 7)
        const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('A problem was reported. Our team will review it and decide.',
                style: TextStyle(color: Colors.red))),
      ...actions(),
      const SizedBox(height: 30),
    ]);
  }
}
