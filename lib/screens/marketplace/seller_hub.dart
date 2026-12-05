import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'package:foap/model/shop_model/ad_model.dart';
import 'package:foap/screens/shop_feature/my_ads/my_ads.dart';
import 'package:foap/screens/shop_feature/post_ad/choose_category.dart';
import 'mp_widgets.dart';
import 'my_orders.dart';
import 'cart_screen.dart';
import 'address_screens.dart';
import 'seller_apply.dart';
import 'seller_orders.dart';
import 'seller_plans.dart';
import 'selling_setup_screen.dart';
import 'seller_profile_screen.dart';
import 'verification_screen.dart';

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
  bool setupDone = true;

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
    final st = r?['seller'];
    if (st is Map && mpInt(st['status']) == 10) {
      final sr = await EcomApi.sellerSetup();
      if (mounted && sr != null) setState(() => setupDone = mpInt(sr['configured']) == 1);
    }
  }

  Widget _stat(String label, String value, String sub) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ]),
      ));

  Widget _tile(IconData icon, String label, VoidCallback onTap,
      {bool primary = false}) {
    final Color c = AppColorConstants.themeColor;
    return Expanded(
        child: Material(
      color: primary ? c : c.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          child: Column(children: [
            Icon(icon, size: 28, color: primary ? Colors.white : c),
            const SizedBox(height: 8),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: primary ? Colors.white : c)),
          ]),
        ),
      ),
    ));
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
      mpCard(
          onTap: () => Get.to(() => const CartScreen()),
          child: const Row(children: [
            Icon(Icons.shopping_cart_outlined),
            SizedBox(width: 10),
            Expanded(child: Text('My cart')),
            Icon(Icons.chevron_right),
          ])),
      mpCard(
          onTap: () => Get.to(() => const AddressListScreen()),
          child: const Row(children: [
            Icon(Icons.location_on_outlined),
            SizedBox(width: 10),
            Expanded(child: Text('Saved addresses')),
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
          await Get.to(() => const SellerApplyScreen());
          load();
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
          const SizedBox(height: 12),
          Row(children: [
            _stat(
                'Plan',
                planActive ? '${seller['plan']?['name']}' : 'None',
                planActive
                    ? 'until ${mpDate(seller['plan_expires_at']).split(' ').first}'
                    : 'Choose a plan'),
            const SizedBox(width: 8),
            _stat('Products', '${seller['products_used']} / ${seller['product_limit']}', 'listed'),
            const SizedBox(width: 8),
            _stat('Commission', '${mpNum(seller['commission_percent'])}%', 'per sale'),
          ]),
          if (mpNum(seller['commission_due']) > 0) ...[
            const SizedBox(height: 8),
            mpRow('Commission due (COD)', mpMoney(seller['commission_due'])),
          ],
        ],
      ])));
      if (status == 3 && data?['can_apply'] == true) {
        items.add(mpButton('Apply again', () async {
          await Get.to(() => const SellerApplyScreen());
          load();
        }));
      }
      if (status == 1) {
        items.add(const Text('We are checking your documents. You will get a notification when it is done.',
            style: TextStyle(color: Colors.grey)));
      }
      if (status == 10) {
        if (!setupDone)
          items.add(mpCard(
              onTap: () async {
                await Get.to(() => const SellingSetupScreen());
                load();
              },
              child: Row(children: [
                const Icon(Icons.info_outline, color: Colors.orange),
                const SizedBox(width: 10),
                const Expanded(
                    child: Text('Finish your selling setup: choose payment methods, the countries you deliver to and your delivery methods.',
                        style: TextStyle(fontSize: 13))),
                const Icon(Icons.chevron_right),
              ])));
        items.addAll([
          const SizedBox(height: 4),
          Row(children: [
            _tile(Icons.add_box_outlined, 'Add product', () => mpStartAddProduct(),
                primary: true),
            const SizedBox(width: 10),
            _tile(Icons.inventory_2_outlined, 'My products',
                () => Get.to(() => const MyAds())),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            _tile(Icons.local_shipping_outlined, 'Orders to fulfil',
                () => Get.to(() => const SellerOrdersScreen())),
            const SizedBox(width: 10),
            _tile(Icons.workspace_premium_outlined,
                planActive ? 'Change / renew plan' : 'Choose a plan', () async {
              await Get.to(() => SellerPlansScreen(
                  walletBalance: wallet, currentPlanId: mpInt(seller['plan_id'])));
              load();
            }),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            _tile(Icons.tune_outlined, 'Selling setup', () async {
              await Get.to(() => const SellingSetupScreen());
              load();
            }),
            const SizedBox(width: 10),
            _tile(Icons.manage_accounts_outlined, 'Edit seller profile', () async {
              await Get.to(() => const SellerProfileScreen());
              load();
            }),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            _tile(Icons.public, 'International verification',
                () => Get.to(() => const VerificationScreen())),
            const SizedBox(width: 10),
            const Expanded(child: SizedBox()),
          ]),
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
