import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'package:foap/model/shop_model/ad_model.dart';
import 'package:foap/screens/shop_feature/my_ads/my_ads.dart';
import 'package:foap/screens/shop_feature/post_ad/choose_category.dart';
import 'mp_widgets.dart';
import 'my_orders.dart';
import 'seller_apply.dart';
import 'seller_orders.dart';
import 'seller_plans.dart';

/// Opens the "add product" flow only for approved sellers with an active plan and free slots.
/// Otherwise shows why and sends the user to the seller hub.
Future<void> mpStartAddProduct() async {
  final r = await MarketplaceApi.sellerMe();
  if (r == null) return;
  final blocker = r['blocker'];
  if (blocker == null) {
    Get.to(() => ChooseListingCategory(ad: AdModel(images: [])));
  } else {
    AppUtil.showToast(message: '$blocker', isSuccess: false);
    Get.to(() => const SellerHub(standalone: true));
  }
}

/// Marketplace account tab: purchases for everyone, selling tools for sellers.
class SellerHub extends StatefulWidget {
  final bool standalone;
  const SellerHub({super.key, this.standalone = false});

  @override
  State<SellerHub> createState() => _SellerHubState();
}

class _SellerHubState extends State<SellerHub> {
  Map<String, dynamic>? data;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await MarketplaceApi.sellerMe();
    if (!mounted) return;
    setState(() {
      loading = false;
      data = r;
    });
  }

  Widget body() {
    if (loading) return const Center(child: CircularProgressIndicator());
    final seller = data?['seller'] as Map?;
    final wallet = mpNum(data?['wallet_balance']);
    final status = seller == null ? 0 : mpInt(seller['status']);
    final planActive = seller != null && mpInt(seller['plan_active']) == 1;
    final List<Widget> items = [
      mpCard(
          child: Row(children: [
        const Icon(Icons.account_balance_wallet_outlined),
        const SizedBox(width: 10),
        const Expanded(child: Text('Wallet balance')),
        Text(mpMoney(wallet),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ])),
      mpCard(
          onTap: () => Get.to(() => const MyOrdersScreen()),
          child: const Row(children: [
            Icon(Icons.shopping_bag_outlined),
            SizedBox(width: 10),
            Expanded(child: Text('My purchases')),
            Icon(Icons.chevron_right),
          ])),
      const SizedBox(height: 8),
      const Text('Selling', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
    ];

    if (seller == null) {
      items.addAll([
        const Text(
            'Sell on Connect to Friends. Verify your business, pick a monthly plan and start listing products. Buyers can pay by wallet or cash on delivery.',
            style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 12),
        mpButton('Become a seller', () async {
          final ok = await Get.to(() => const SellerApplyScreen());
          if (ok == true) load();
        }),
      ]);
    } else {
      final names = {1: 'Under review', 10: 'Approved', 3: 'Rejected', 5: 'Suspended'};
      final colors = {1: Colors.orange, 10: Colors.green, 3: Colors.red, 5: Colors.red};
      items.add(mpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(
              child: Text('${seller['business_name']}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
          mpChip(names[status] ?? '$status', colors[status] ?? Colors.grey),
        ]),
        if ('${seller['admin_message'] ?? ''}'.isNotEmpty &&
            (status == 3 || status == 5)) ...[
          const SizedBox(height: 8),
          Text('${seller['admin_message']}', style: const TextStyle(color: Colors.red)),
        ],
        if (status == 10) ...[
          const SizedBox(height: 8),
          mpRow('Plan', planActive ? '${seller['plan']?['name']} until ${mpDate(seller['plan_expires_at']).split(' ').first}' : 'No active plan'),
          mpRow('Products', '${seller['products_used']} / ${seller['product_limit']}'),
          mpRow('Commission', '${mpNum(seller['commission_percent'])}%'),
          if (mpNum(seller['commission_due']) > 0)
            mpRow('Commission due (COD)', mpMoney(seller['commission_due'])),
        ],
      ])));
      if (status == 3 && data?['can_apply'] == true) {
        items.add(mpButton('Apply again', () async {
          final ok = await Get.to(() => const SellerApplyScreen());
          if (ok == true) load();
        }));
      }
      if (status == 1) {
        items.add(const Text('We are checking your documents. You will get a notification when it is done.',
            style: TextStyle(color: Colors.grey)));
      }
      if (status == 10) {
        items.addAll([
          mpButton(planActive ? 'Change / renew plan' : 'Choose a plan', () async {
            final ok = await Get.to(() => SellerPlansScreen(
                walletBalance: wallet, currentPlanId: mpInt(seller['plan_id'])));
            if (ok == true) load();
          }),
          const SizedBox(height: 10),
          mpButton('Add product', () => mpStartAddProduct(), outlined: true),
          const SizedBox(height: 10),
          mpButton('My products', () => Get.to(() => const MyAds()), outlined: true),
          const SizedBox(height: 10),
          mpButton('Orders to fulfil', () => Get.to(() => const SellerOrdersScreen()), outlined: true),
        ]);
      }
    }
    items.add(const SizedBox(height: 30));
    return RefreshIndicator(
        onRefresh: load,
        child: ListView(padding: const EdgeInsets.all(16), children: items));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.standalone) return mpPage('Seller account', body());
    return AppScaffold(
        backgroundColor: AppColorConstants.backgroundColor,
        body: SafeArea(
            child: Column(children: [
          const Padding(
              padding: EdgeInsets.all(16),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('My marketplace',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)))),
          Expanded(child: body()),
        ])));
  }
}
