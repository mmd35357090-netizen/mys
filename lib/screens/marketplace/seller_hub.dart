import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'package:foap/model/shop_model/ad_model.dart';
import 'package:foap/screens/shop_feature/my_ads/my_ads.dart';
import 'package:foap/screens/shop_feature/post_ad/choose_category.dart';
import 'package:foap/screens/settings_menu/withdraw_screen.dart';
import 'ads_manager.dart';
import 'shop_assistant_screen.dart';
import 'mp_widgets.dart';
import 'my_orders.dart';
import 'cart_screen.dart';
import 'address_screens.dart';
import 'seller_apply.dart';
import 'seller_orders.dart';
import 'seller_plans.dart';
import 'selling_setup_screen.dart';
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

/// My marketplace: the seller dashboard (earnings, orders, product health, alerts, shortcuts)
/// and the buyer tools (purchases, cart, addresses) in one place.
class SellerHub extends StatefulWidget {
  final bool standalone;
  const SellerHub({super.key, this.standalone = false});

  @override
  State<SellerHub> createState() => _SellerHubState();
}

class _SellerHubState extends State<SellerHub> {
  Map<String, dynamic>? data; // sellers/me
  Map<String, dynamic>? dash; // shop-extra/dashboard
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
    final st = r?['seller'];
    if (st is Map && mpInt(st['status']) == 10) {
      final d = await EcomApi.dashboard();
      if (mounted) setState(() => dash = d);
    }
  }

  Future<void> _go(Widget page) async {
    await Get.to(() => page);
    load();
  }

  Color get _c => AppColorConstants.themeColor;

  // ---------------------------------------------------------------- pieces
  Widget _header(Map seller, int status) {
    const names = {1: 'Under review', 10: 'Approved', 3: 'Rejected', 5: 'Suspended'};
    const colors = {1: Colors.orange, 10: Colors.green, 3: Colors.red, 5: Colors.red};
    final planActive = mpInt(seller['plan_active']) == 1;
    final plan = dash?['plan'];
    final days = plan is Map ? mpInt(plan['days_left']) : 0;
    final wallet = mpNum(data?['wallet_balance']);
    final sc = colors[status] ?? Colors.grey;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          gradient: LinearGradient(
              colors: [_c, _c.withValues(alpha: 0.75)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text('${seller['business_name']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold))),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Text(names[status] ?? '$status',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sc))),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Wallet balance', style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 2),
            Text(mpMoney(wallet),
                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            if (status == 10) ...[
              const SizedBox(height: 6),
              InkWell(
                  onTap: () => _go(const WithdrawScreen()),
                  child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.north_east, size: 14, color: Colors.white),
                        SizedBox(width: 4),
                        Text('Withdraw', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ]))),
            ],
          ])),
          if (status == 10)
            InkWell(
                onTap: () async {
                  final me = data?['seller'];
                  await _go(SellerPlansScreen(walletBalance: wallet, currentPlanId: me is Map ? mpInt(me['plan_id']) : null));
                },
                child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(12)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(planActive ? '${seller['plan']?['name'] ?? 'Plan'}' : 'No plan',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      Text(planActive ? '$days days left' : 'Choose a plan',
                          style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    ]))),
        ]),
        if (status == 10) ...[
          const SizedBox(height: 12),
          Text('Products ${seller['products_used']} / ${seller['product_limit']}  ·  Commission ${mpNum(seller['commission_percent'])}%',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ]),
    );
  }

  Widget _kpi(String label, String value, String sub, IconData icon, Color color) => Expanded(
          child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColorConstants.cardColor, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 18, color: color)),
          const SizedBox(height: 10),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          if (sub.isNotEmpty) Text(sub, style: TextStyle(fontSize: 11, color: color)),
        ]),
      ));

  Widget _title(String t) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)));

  Widget _alert(IconData icon, Color color, String text, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withValues(alpha: 0.35))),
              child: Row(children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 10),
                Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
                Icon(Icons.chevron_right, size: 20, color: color),
              ]))));

  List<Widget> _alerts() {
    final d = dash;
    if (d == null) return [];
    final out = <Widget>[];
    final o = d['orders'] is Map ? d['orders'] as Map : {};
    final p = d['products'] is Map ? d['products'] as Map : {};
    final plan = d['plan'] is Map ? d['plan'] as Map : {};
    final v = d['verify'] is Map ? d['verify'] as Map : {};
    if (mpInt(plan['active']) != 1) {
      out.add(_alert(Icons.workspace_premium_outlined, Colors.red,
          'Your plan is not active. Products are hidden from buyers until you choose a plan.', () async {
        final me = data?['seller'];
        await _go(SellerPlansScreen(
            walletBalance: mpNum(data?['wallet_balance']), currentPlanId: me is Map ? mpInt(me['plan_id']) : null));
      }));
    } else if (mpInt(plan['days_left']) <= 5) {
      out.add(_alert(Icons.timer_outlined, Colors.orange, 'Your plan ends in ${mpInt(plan['days_left'])} days. Renew to stay listed.', () async {
        final me = data?['seller'];
        await _go(SellerPlansScreen(
            walletBalance: mpNum(data?['wallet_balance']), currentPlanId: me is Map ? mpInt(me['plan_id']) : null));
      }));
    }
    if (mpInt(d['setup_done']) != 1) {
      out.add(_alert(Icons.tune_outlined, Colors.orange,
          'Finish your selling setup: payment methods, delivery countries and delivery methods.', () => _go(const SellingSetupScreen())));
    }
    if (mpInt(o['to_fulfil']) > 0) {
      out.add(_alert(Icons.local_shipping_outlined, _c, '${mpInt(o['to_fulfil'])} order(s) waiting for you to confirm or ship.',
          () => _go(const SellerOrdersScreen())));
    }
    if (mpInt(o['disputed']) > 0) {
      out.add(_alert(Icons.report_gmailerrorred_outlined, Colors.red, '${mpInt(o['disputed'])} disputed order(s) need attention.',
          () => _go(const SellerOrdersScreen())));
    }
    if (mpInt(p['rejected']) > 0) {
      out.add(_alert(Icons.cancel_outlined, Colors.red, '${mpInt(p['rejected'])} product(s) were not approved. Open them to see why.',
          () => _go(const MyAds())));
    }
    if (mpInt(p['pending']) > 0) {
      out.add(_alert(Icons.hourglass_top, Colors.orange, '${mpInt(p['pending'])} product(s) waiting for admin approval.',
          () => _go(const MyAds())));
    }
    if (mpInt(p['out_of_stock']) > 0 || mpInt(p['low_stock']) > 0) {
      out.add(_alert(Icons.inventory_2_outlined, Colors.orange,
          '${mpInt(p['out_of_stock'])} out of stock, ${mpInt(p['low_stock'])} running low.', () => _go(const MyAds())));
    }
    if (mpNum(d['commission_due']) > 0) {
      out.add(_alert(Icons.payments_outlined, Colors.orange, 'Commission due on cash orders: ${mpMoney(d['commission_due'])}. It is taken from your main balance when money is available.',
          () => _go(const SellerOrdersScreen())));
    }
    if (mpInt(v['status']) == 3) {
      out.add(_alert(Icons.public, Colors.red, 'International verification was not approved. Tap to fix and resubmit.',
          () => _go(const VerificationScreen())));
    }
    return out;
  }

  Widget _chart() {
    final days = ((dash?['days'] as List?) ?? []).whereType<Map>().toList();
    if (days.isEmpty) return const SizedBox();
    double mx = 0;
    for (final d in days) {
      mx = mpNum(d['sales']) > mx ? mpNum(d['sales']) : mx;
    }
    final total = days.fold<double>(0, (a, d) => a + mpNum(d['sales']));
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColorConstants.cardColor, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Last 7 days', style: TextStyle(fontWeight: FontWeight.w600)),
          Text(mpMoney(total), style: TextStyle(fontWeight: FontWeight.bold, color: _c)),
        ]),
        const SizedBox(height: 14),
        SizedBox(
            height: 110,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final d in days)
                Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  if (mpNum(d['sales']) > 0)
                    Text('${mpInt(d['orders'])}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  const SizedBox(height: 2),
                  Container(
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      height: mx <= 0 ? 4 : (4 + 70 * (mpNum(d['sales']) / mx)),
                      decoration: BoxDecoration(
                          color: mpNum(d['sales']) > 0 ? _c : Colors.grey.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(6))),
                  const SizedBox(height: 6),
                  Text('${d['label']}', style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
                ])),
            ])),
        const SizedBox(height: 4),
        const Text('Bars show sales per day. The small number is the order count.', style: TextStyle(fontSize: 11, color: Colors.grey)),
      ]),
    );
  }

  Widget _count(String label, int n, IconData icon, Color color, VoidCallback onTap) => Expanded(
          child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(color: AppColorConstants.cardColor, borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text('$n', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ]),
        ),
      ));

  Widget _action(IconData icon, String label, VoidCallback onTap, {bool primary = false, String? badge}) => Expanded(
          child: Material(
        color: primary ? _c : AppColorConstants.cardColor,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Column(children: [
              Icon(icon, size: 26, color: primary ? Colors.white : _c),
              const SizedBox(height: 8),
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: primary ? Colors.white : null)),
              if (badge != null) Text(badge, style: TextStyle(fontSize: 11, color: primary ? Colors.white70 : Colors.grey)),
            ]),
          ),
        ),
      ));

  Widget _row2(Widget a, Widget b) => Padding(
      padding: const EdgeInsets.only(bottom: 10), child: Row(children: [a, const SizedBox(width: 10), b]));

  List<Widget> _shopping() => [
        _title('My shopping'),
        _row2(_action(Icons.shopping_bag_outlined, 'My purchases', () => _go(const MyOrdersScreen())),
            _action(Icons.shopping_cart_outlined, 'My cart', () => _go(const CartScreen()))),
        _row2(_action(Icons.location_on_outlined, 'Saved addresses', () => _go(const AddressListScreen())),
            const Expanded(child: SizedBox())),
      ];

  List<Widget> _sellerDashboard(Map seller) {
    final d = dash;
    final e = d?['earnings'] is Map ? d!['earnings'] as Map : {};
    final t = d?['today'] is Map ? d!['today'] as Map : {};
    final o = d?['orders'] is Map ? d!['orders'] as Map : {};
    final p = d?['products'] is Map ? d!['products'] as Map : {};
    final v = d?['verify'] is Map ? d!['verify'] as Map : {};
    final vs = mpInt(v['status']);
    final vBadge = mpInt(v['plan_allows']) != 1
        ? 'Not in plan'
        : (vs == 2 ? 'Verified' : vs == 1 ? 'Under review' : vs == 3 ? 'Rejected' : 'Not started');
    final alerts = _alerts();
    final split = e['wallet_total'] != null; // newer server: wallet and cash (COD) sales are shown separately
    return [
      const SizedBox(height: 14),
      if (d == null)
        const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()))
      else ...[
        Row(children: [
          _kpi("Today's sales", mpMoney(t['sales']), '${mpInt(t['orders'])} order(s)', Icons.today_outlined, _c),
          const SizedBox(width: 10),
          split
              ? _kpi('Completed orders', '${mpInt(o['completed'])}', 'wallet + COD', Icons.check_circle_outline, Colors.green)
              : _kpi('Last 30 days', mpMoney(e['last30']), 'earned', Icons.trending_up, Colors.green),
        ]),
        const SizedBox(height: 10),
        if (split) ...[
          Row(children: [
            _kpi('Wallet sales', mpMoney(e['wallet_total']), 'after commission, withdrawable', Icons.account_balance_wallet_outlined, Colors.purple),
            const SizedBox(width: 10),
            _kpi('COD sales', mpMoney(e['cod_total']), 'total, received in cash', Icons.payments_outlined, Colors.teal),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            _kpi('Wallet orders pending', mpMoney(e['wallet_pending']), 'after commission', Icons.hourglass_bottom, Colors.orange),
            const SizedBox(width: 10),
            _kpi('COD orders pending', mpMoney(e['cod_pending']), 'total, cash on delivery', Icons.local_shipping_outlined, Colors.blue),
          ]),
          const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                  'Wallet sales are shown after commission and are added to your main balance, where you can withdraw them. COD sales are paid to you in cash, so they are shown in full and never appear in the wallet. The commission on COD orders is taken from your main balance. Pending amounts move into the sales totals when the order is completed.',
                  style: TextStyle(color: Colors.grey, fontSize: 12))),
        ] else
          Row(children: [
            _kpi('Pending payout', mpMoney(e['pending']), 'in open orders', Icons.hourglass_bottom, Colors.orange),
            const SizedBox(width: 10),
            _kpi('Total earned', mpMoney(e['total']), '${mpInt(o['completed'])} completed', Icons.account_balance_wallet_outlined, Colors.purple),
          ]),
        if (alerts.isNotEmpty) ...[_title('Needs your attention'), ...alerts],
        _title('Sales'),
        _chart(),
        _title('Orders'),
        Row(children: [
          _count('To fulfil', mpInt(o['to_fulfil']), Icons.inbox_outlined, _c, () => _go(const SellerOrdersScreen())),
          const SizedBox(width: 8),
          _count('Shipped', mpInt(o['shipped']), Icons.local_shipping_outlined, Colors.blue, () => _go(const SellerOrdersScreen())),
          const SizedBox(width: 8),
          _count('Delivered', mpInt(o['delivered']), Icons.check_circle_outline, Colors.green, () => _go(const SellerOrdersScreen())),
          const SizedBox(width: 8),
          _count('Disputes', mpInt(o['disputed']), Icons.report_gmailerrorred_outlined, Colors.red, () => _go(const SellerOrdersScreen())),
        ]),
        _title('Products'),
        Row(children: [
          _count('Live', mpInt(p['live']), Icons.storefront_outlined, Colors.green, () => _go(const MyAds())),
          const SizedBox(width: 8),
          _count('In review', mpInt(p['pending']), Icons.hourglass_top, Colors.orange, () => _go(const MyAds())),
          const SizedBox(width: 8),
          _count('Rejected', mpInt(p['rejected']), Icons.cancel_outlined, Colors.red, () => _go(const MyAds())),
          const SizedBox(width: 8),
          _count('Sold out', mpInt(p['sold']), Icons.sell_outlined, Colors.grey, () => _go(const MyAds())),
        ]),
      ],
      _title('Manage'),
      _row2(_action(Icons.add_box_outlined, 'Add product', () => mpStartAddProduct(), primary: true),
          _action(Icons.inventory_2_outlined, 'My products', () => _go(const MyAds()))),
      _row2(_action(Icons.local_shipping_outlined, 'Orders to fulfil', () => _go(const SellerOrdersScreen())),
          _action(Icons.workspace_premium_outlined, mpInt(seller['plan_active']) == 1 ? 'Change / renew plan' : 'Choose a plan', () async {
            await _go(SellerPlansScreen(walletBalance: mpNum(data?['wallet_balance']), currentPlanId: mpInt(seller['plan_id'])));
          })),
      _row2(_action(Icons.tune_outlined, 'Selling setup', () => _go(const SellingSetupScreen())),
          _action(Icons.public, 'International verification', () => _go(const VerificationScreen()), badge: d == null ? null : vBadge)),
      _row2(_action(Icons.campaign_outlined, 'Ads Manager', () => _go(const AdsManagerScreen())),
          _action(Icons.smart_toy_outlined, 'Shop assistant', () => _go(const ShopAssistantScreen()))),
      ..._shopping(),
    ];
  }

  Widget body() {
    if (loading) return const Center(child: CircularProgressIndicator());
    final seller = data?['seller'] as Map?;
    final status = seller == null ? 0 : mpInt(seller['status']);
    final List<Widget> items = [];

    if (seller == null) {
      items.addAll([
        mpCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Sell on Connect to Friends', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Verify your business, pick a monthly plan and start listing products. Buyers can pay by wallet or cash on delivery.',
              style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 14),
          mpButton('Become a seller', () => _go(const SellerApplyScreen())),
        ])),
        ..._shopping(),
      ]);
    } else {
      items.add(_header(seller, status));
      if (status == 10) {
        items.addAll(_sellerDashboard(seller));
      } else {
        items.add(const SizedBox(height: 12));
        if ('${seller['admin_message'] ?? ''}'.isNotEmpty && (status == 3 || status == 5)) {
          items.add(mpCard(child: Text('${seller['admin_message']}', style: const TextStyle(color: Colors.red))));
        }
        if (status == 1) {
          items.add(const Text('We are checking your documents. You will get a notification when it is done.',
              style: TextStyle(color: Colors.grey)));
        }
        if (status == 3 && data?['can_apply'] == true) {
          items.add(const SizedBox(height: 10));
          items.add(mpButton('Apply again', () => _go(const SellerApplyScreen())));
        }
        items.addAll(_shopping());
      }
    }
    items.add(const SizedBox(height: 30));
    return RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(16), children: items));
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
                  child: Text('My marketplace', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)))),
          Expanded(child: body()),
        ])));
  }
}
