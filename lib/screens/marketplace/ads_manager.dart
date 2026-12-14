import 'dart:async';
import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'package:foap/api_handler/apis/shop_api.dart';
import 'package:foap/model/shop_model/ad_model.dart';
import 'mp_widgets.dart';

const Map<int, String> _goalName = {1: 'Impressions', 2: 'Clicks', 3: 'Chats', 4: 'Orders'};
const Map<String, String> _targetName = {'city': 'My city', 'region': 'My region', 'country': 'My country', 'all': 'Everywhere'};
const Map<int, String> _goalOne = {1: 'impression', 2: 'click', 3: 'chat', 4: 'order'};
const Map<int, String> _goalHint = {
  1: 'More people see your product',
  2: 'More people open your product page',
  3: 'More buyers message you about it',
  4: 'More completed orders',
};
const Map<int, IconData> _goalIcon = {
  1: Icons.visibility_outlined,
  2: Icons.ads_click,
  3: Icons.chat_bubble_outline,
  4: Icons.shopping_bag_outlined,
};
const Map<int, String> _statusName = {1: 'Active', 2: 'Paused', 3: 'Ended', 4: 'Out of balance'};
const Map<int, Color> _statusColor = {1: Colors.green, 2: Colors.orange, 3: Colors.grey, 4: Colors.red};

/// Live refresh only while this page is really in front, the app is open, and (when asked) something is running.
bool _pollOk(BuildContext c, [bool needed = true]) {
  if (!needed) return false;
  final st = WidgetsBinding.instance.lifecycleState;
  if (st != null && st != AppLifecycleState.resumed) return false;
  return ModalRoute.of(c)?.isCurrent ?? true;
}

bool _anyActive(Map? d) => ((d?['items'] as List?) ?? const []).any((e) => e is Map && mpInt(e['status']) == 1);

/// The price the seller pays for one result of a goal, from the live rates the server sent.
double _unit(Map rates, int goal) {
  switch (goal) {
    case 1:
      return mpNum(rates['impression_per_1000']) / 1000;
    case 2:
      return mpNum(rates['click']);
    case 3:
      return mpNum(rates['chat']);
    default:
      return mpNum(rates['order']);
  }
}

/// "$0.50 per 1000 impressions" / "$0.02 per click" ...
String _rateText(Map rates, int goal) {
  if (goal == 1) return '${_money4(rates['impression_per_1000'])} per 1000 impressions';
  return '${_money4(_unit(rates, goal))} per ${_goalOne[goal]}';
}

String _money4(dynamic v) {
  final n = mpNum(v);
  final two = n.toStringAsFixed(2);
  return '\$${(double.tryParse(two) ?? 0) == n ? two : n.toStringAsFixed(3)}';
}

String _cost(dynamic v) {
  final n = mpNum(v);
  return n >= 1 ? '\$${n.toStringAsFixed(2)}' : '\$${n.toStringAsFixed(n < 0.1 ? 3 : 2)}';
}

String _count(int n) => n >= 10000 ? '${(n / 1000).toStringAsFixed(1)}k' : '$n';

int _resultOf(Map c, int goal) => mpInt(c[const {1: 'imps', 2: 'clicks', 3: 'chats', 4: 'orders'}[goal]]);

Widget _ratesCard(Map rates, double balance, [double credit = 0]) {
  Widget cell(String t, String v) => Expanded(
          child: Column(children: [
        Text(v, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        const SizedBox(height: 2),
        Text(t, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 11)),
      ]));
  return mpCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      const Icon(Icons.account_balance_wallet_outlined, size: 20),
      const SizedBox(width: 8),
      const Text('Wallet', style: TextStyle(fontWeight: FontWeight.w600)),
      const Spacer(),
      Text(mpMoney(balance), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
    ]),
    if (credit > 0)
      Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(children: [
            const Icon(Icons.card_giftcard, size: 20, color: Colors.green),
            const SizedBox(width: 8),
            const Text('Free ad credit (used first)', style: TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(mpMoney(credit), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.green)),
          ])),
    const Divider(height: 22),
    Row(children: [
      Text('Current prices', style: TextStyle(fontWeight: FontWeight.w600, color: AppColorConstants.themeColor)),
      const SizedBox(width: 6),
      const Text('(live)', style: TextStyle(color: Colors.grey, fontSize: 12)),
    ]),
    const SizedBox(height: 8),
    Row(children: [
      cell('per 1000\nimpressions', _money4(rates['impression_per_1000'])),
      cell('per\nclick', _money4(rates['click'])),
      cell('per new\nchat', _money4(rates['chat'])),
      cell('per completed\norder', _money4(rates['order'])),
    ]),
  ]));
}

// =============================================================================== list
class AdsManagerScreen extends StatefulWidget {
  const AdsManagerScreen({super.key});

  @override
  State<AdsManagerScreen> createState() => _AdsManagerScreenState();
}

class _AdsManagerScreenState extends State<AdsManagerScreen> {
  Map? data;
  bool loading = true;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _pollOk(context, _anyActive(data))) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final r = await EcomApi.adsCampaigns(toast: !silent);
    if (!mounted) return;
    setState(() {
      if (r != null) data = r;
      loading = false;
    });
  }

  Future<void> _open(Widget page) async {
    try {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    } catch (e) {
      AppUtil.showToast(message: 'Could not open: $e', isSuccess: false);
    }
    _load(silent: true);
  }

  void _new(Map d, Map rates, bool enabled, bool sellerOk) {
    if (!enabled) {
      AppUtil.showToast(message: 'Ads are switched off right now.', isSuccess: false);
      return;
    }
    if (!sellerOk) {
      AppUtil.showToast(message: 'Only approved sellers with an active plan can run ads.', isSuccess: false);
      return;
    }
    _open(CampaignCreateScreen(rates: rates, balance: mpNum(d['balance']), credit: mpNum(d['credit'])));
  }

  Widget _stat(String t, String v) => Expanded(
          child: Column(children: [
        Text(v, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 2),
        Text(t, style: const TextStyle(color: Colors.grey, fontSize: 11)),
      ]));

  Widget _card(Map c, Map rates) {
    final goal = mpInt(c['goal']);
    final status = mpInt(c['status']);
    final budget = mpNum(c['daily_budget']);
    final spent = mpNum(c['today_spent']);
    final frac = budget <= 0 ? 0.0 : (spent / budget).clamp(0.0, 1.0);
    final note = '${c['note'] ?? ''}';
    return mpCard(
        onTap: () => _open(CampaignDetailScreen(id: mpInt(c['id']))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                    width: 54,
                    height: 54,
                    child: '${c['image'] ?? ''}'.isEmpty
                        ? const Icon(Icons.image_outlined)
                        : CachedNetworkImage(imageUrl: '${c['image']}', fit: BoxFit.cover))),
            const SizedBox(width: 10),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${c['title']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Wrap(spacing: 6, runSpacing: 4, children: [
                mpChip(_statusName[status] ?? '', _statusColor[status] ?? Colors.grey),
                mpChip('Goal: ${_goalName[goal]}', AppColorConstants.themeColor),
              ]),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(_count(_resultOf(c, goal)), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: AppColorConstants.themeColor)),
              Text(_goalName[goal]!.toLowerCase(), style: const TextStyle(color: Colors.grey, fontSize: 11)),
            ]),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: frac, minHeight: 6, backgroundColor: Colors.grey.withValues(alpha: 0.2), color: AppColorConstants.themeColor)),
          const SizedBox(height: 4),
          Row(children: [
            Text('Today ${_cost(spent)} of ${mpMoney(budget)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const Spacer(),
            Text('Total ${_cost(c['total_spent'])}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ]),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(note, style: const TextStyle(fontSize: 12, color: Colors.orange)),
          ],
        ]));
  }

  Widget _body() {
    if (loading) return const Center(child: CircularProgressIndicator());
    final d = data;
    if (d == null) {
      return Center(child: mpButton('Try again', () => _load()));
    }
    final rates = (d['rates'] as Map?) ?? {};
    final sum = (d['summary'] as Map?) ?? {};
    final items = (d['items'] as List?)?.whereType<Map>().toList() ?? <Map>[];
    final enabled = rates['enabled'] == true;
    final sellerOk = d['seller_ok'] == true;
    return RefreshIndicator(
        onRefresh: () => _load(silent: true),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (!enabled)
            mpCard(child: const Text('Ads are switched off right now. Your campaigns are not shown until they are back on.', style: TextStyle(color: Colors.red))),
          if (!sellerOk)
            mpCard(child: const Text('Only approved sellers with an active plan can run ads.', style: TextStyle(color: Colors.orange))),
          _ratesCard(rates, mpNum(d['balance']), mpNum(d['credit'])),
          mpCard(
              child: Column(children: [
            Row(children: [
              _stat('Spent today', mpMoney(sum['today_spent'])),
              _stat('Total spent', mpMoney(sum['spent'])),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _stat('Impressions', _count(mpInt(sum['imps']))),
              _stat('Clicks', _count(mpInt(sum['clicks']))),
              _stat('Chats', _count(mpInt(sum['chats']))),
              _stat('Orders', _count(mpInt(sum['orders']))),
            ]),
          ])),
          mpButton('New campaign', () => _new(d, rates, enabled, sellerOk)),
          const SizedBox(height: 16),
          if (items.isEmpty)
            mpCard(
                child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Column(children: [
                      Icon(Icons.campaign_outlined, size: 40, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('No campaigns yet', style: TextStyle(fontWeight: FontWeight.w700)),
                      SizedBox(height: 4),
                      Text('Pick a product, choose what you want (views, clicks, chats or orders) and pay only for that result.',
                          textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                    ])))
          else
            for (final c in items) _card(c, rates),
        ]));
  }

  @override
  Widget build(BuildContext context) => mpPage('Ads Manager', _body());
}

// =============================================================================== create
class CampaignCreateScreen extends StatefulWidget {
  final Map rates;
  final double balance;
  final double credit;
  const CampaignCreateScreen({super.key, required this.rates, required this.balance, this.credit = 0});

  @override
  State<CampaignCreateScreen> createState() => _CampaignCreateScreenState();
}

class _CampaignCreateScreenState extends State<CampaignCreateScreen> {
  List<AdModel> products = [];
  bool loadingProducts = true;
  AdModel? picked;
  int goal = 2;
  int days = 7;
  String target = 'country';
  final budget = TextEditingController(text: '1');
  late Map rates = widget.rates;
  late double balance = widget.balance;
  late double credit = widget.credit;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _loadProducts();
    // prices can change in the admin panel at any moment: keep them fresh while this page is open
    _t = Timer.periodic(const Duration(seconds: 60), (_) async {
      if (!mounted || !_pollOk(context)) return;
      final r = await EcomApi.adsCampaigns(toast: false);
      if (r != null && mounted) {
        setState(() {
          rates = (r['rates'] as Map?) ?? rates;
          balance = mpNum(r['balance']);
          credit = mpNum(r['credit']);
        });
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    budget.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    final all = <AdModel>[];
    try {
      for (int page = 1; page <= 5; page++) {
        bool more = false;
        await ShopApi.searchShopMyAds(
            page: page,
            status: 10,
            resultCallback: (list, meta) {
              all.addAll(list);
              more = meta.currentPage < meta.pageCount;
            });
        if (!more) break;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      products = all.where((a) => a.isShopProduct && a.stock > 0).toList();
      loadingProducts = false;
    });
  }

  double get _b => double.tryParse(budget.text.trim()) ?? 0;

  Widget _step(int n, String t) => Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Row(children: [
        CircleAvatar(radius: 12, backgroundColor: AppColorConstants.themeColor, child: Text('$n', style: const TextStyle(color: Colors.white, fontSize: 13))),
        const SizedBox(width: 8),
        Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ]));

  Widget _productTile(AdModel a) {
    final sel = picked?.id == a.id;
    return mpCard(
        margin: const EdgeInsets.only(bottom: 8),
        onTap: () => setState(() => picked = a),
        child: Row(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                  width: 44,
                  height: 44,
                  child: a.images.isEmpty ? const Icon(Icons.image_outlined) : CachedNetworkImage(imageUrl: a.images.first, fit: BoxFit.cover))),
          const SizedBox(width: 10),
          Expanded(child: Text('${a.title ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
          Icon(sel ? Icons.radio_button_checked : Icons.radio_button_off, color: sel ? AppColorConstants.themeColor : Colors.grey),
        ]));
  }

  Widget _goalTile(int g) {
    final sel = goal == g;
    final c = AppColorConstants.themeColor;
    return GestureDetector(
        onTap: () => setState(() => goal = g),
        child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: sel ? c.withValues(alpha: 0.1) : AppColorConstants.cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: sel ? c : Colors.transparent, width: 1.5)),
            child: Row(children: [
              Icon(_goalIcon[g], color: c),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_goalName[g]!, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(_goalHint[g]!, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ])),
              Text(_rateText(rates, g), textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: c)),
            ])));
  }

  Future<void> _start() async {
    final a = picked;
    if (a == null) {
      AppUtil.showToast(message: 'Choose a product first.', isSuccess: false);
      return;
    }
    final r = await EcomApi.adsCreate({'ad_id': a.id, 'goal': goal, 'daily_budget': _b, 'days': days, 'target': target});
    if (r != null && mounted) {
      AppUtil.showToast(message: 'Campaign started.', isSuccess: true);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final minB = mpNum(rates['min_budget']);
    final unit = _unit(rates, goal);
    final est = unit > 0 ? (_b / unit).floor() : 0;
    final enough = balance + credit >= _b;
    final unitName = goal == 1 ? 'impressions' : _goalName[goal]!.toLowerCase();
    return mpPage(
        'New campaign',
        ListView(padding: const EdgeInsets.all(16), children: [
          _step(1, 'Choose a product'),
          if (loadingProducts)
            const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()))
          else if (products.isEmpty)
            mpCard(child: const Text('You have no live products in stock to promote.', style: TextStyle(color: Colors.grey)))
          else
            for (final a in products) _productTile(a),
          _step(2, 'What do you want?'),
          for (final g in [1, 2, 3, 4]) _goalTile(g),
          const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Text('You pay only for the result you choose. Other numbers are still shown in your report for free.', style: TextStyle(color: Colors.grey, fontSize: 12))),
          _step(3, 'Who should see it?'),
          Wrap(spacing: 8, children: [
            for (final t in _targetName.entries) ChoiceChip(label: Text(t.value), selected: target == t.key, onSelected: (_) => setState(() => target = t.key)),
          ]),
          const Padding(
              padding: EdgeInsets.only(top: 6, bottom: 6),
              child: Text('Showing it near you reaches buyers who can really order, so your budget is not wasted. Your place comes from your profile (country, region, city).', style: TextStyle(color: Colors.grey, fontSize: 12))),
          _step(4, 'Daily budget'),
          mpField(budget, 'Budget per day (\$)', type: const TextInputType.numberWithOptions(decimal: true), hint: 'Minimum ${mpMoney(minB)}'),
          Wrap(spacing: 8, children: [
            for (final v in [1, 2, 5, 10])
              ActionChip(label: Text('\$$v'), onPressed: () => setState(() => budget.text = '$v')),
          ]),
          const SizedBox(height: 8),
          mpCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('About ${_count(est)} $unitName per day', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 2),
            Text('at ${_rateText(rates, goal)}. Ads stop for the day when the budget is used.', style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ])),
          _step(5, 'How long?'),
          Wrap(spacing: 8, children: [
            for (final v in [3, 7, 14, 30, 0])
              ChoiceChip(label: Text(v == 0 ? 'Until I stop' : '$v days'), selected: days == v, onSelected: (_) => setState(() => days = v)),
          ]),
          const SizedBox(height: 14),
          mpCard(
              child: Column(children: [
            mpRow('Wallet balance', mpMoney(balance)),
            if (credit > 0) mpRow('Free ad credit', mpMoney(credit)),
            mpRow('Daily budget', mpMoney(_b), bold: true),
            if (!enough)
              const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('Your wallet and ad credit need to cover at least the daily budget. Add funds to your wallet first.', style: TextStyle(color: Colors.red, fontSize: 12))),
          ])),
          mpButton('Start campaign', picked != null && enough && _b >= minB ? _start : null),
          const SizedBox(height: 30),
        ]));
  }
}

// =============================================================================== detail
class CampaignDetailScreen extends StatefulWidget {
  final int id;
  const CampaignDetailScreen({super.key, required this.id});

  @override
  State<CampaignDetailScreen> createState() => _CampaignDetailScreenState();
}

class _CampaignDetailScreenState extends State<CampaignDetailScreen> {
  Map? data;
  bool loading = true;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 20), (_) {
      final running = data == null || mpInt((data?['campaign'] as Map?)?['status']) == 1;
      if (mounted && _pollOk(context, running)) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final r = await EcomApi.adsCampaign(widget.id, toast: !silent);
    if (!mounted) return;
    setState(() {
      if (r != null) data = r;
      loading = false;
    });
  }

  Future<void> _do(Map<String, dynamic> p) async {
    final r = await EcomApi.adsUpdate({'id': widget.id, ...p});
    if (r != null) {
      AppUtil.showToast(message: '${r['message'] ?? 'Done'}', isSuccess: true);
      _load(silent: true);
    }
  }

  Future<void> _budget(double current, double minB) async {
    final v = await mpAskText('Daily budget (\$)', 'At least ${mpMoney(minB)}', required: true);
    if (v == null) return;
    final n = double.tryParse(v.trim());
    if (n == null) {
      AppUtil.showToast(message: 'Enter a number.', isSuccess: false);
      return;
    }
    _do({'action': 'budget', 'daily_budget': n});
  }

  Future<void> _audience() async {
    final t = await showModalBottomSheet<String>(
        context: context,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (sheet) => SafeArea(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Who should see it?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const Text('Based on your profile place. Takes effect at once.', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  for (final e in _targetName.entries)
                    ListTile(
                        title: Text(e.value),
                        trailing: '${(data?['campaign'] as Map?)?['target'] ?? 'all'}' == e.key ? const Icon(Icons.check, color: Colors.green) : null,
                        onTap: () => Navigator.of(sheet).pop(e.key)),
                ]))));
    if (t != null) _do({'action': 'target', 'target': t});
  }

  Future<void> _goal(int current, Map rates) async {
    final g = await showModalBottomSheet<int>(
        context: context,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (sheet) => SafeArea(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Change goal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const Text('The new goal starts tomorrow.', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  for (final g in [1, 2, 3, 4])
                    ListTile(
                        leading: Icon(_goalIcon[g], color: AppColorConstants.themeColor),
                        title: Text(_goalName[g]!),
                        subtitle: Text(_rateText(rates, g)),
                        trailing: g == current ? const Icon(Icons.check, color: Colors.green) : null,
                        onTap: () => Navigator.of(sheet).pop(g)),
                ]))));
    if (g != null) _do({'action': 'goal', 'goal': g});
  }

  Widget _metric(String t, String v, {bool big = false}) => Expanded(
          child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
            color: big ? AppColorConstants.themeColor.withValues(alpha: 0.12) : AppColorConstants.cardColor, borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          Text(v, style: TextStyle(fontWeight: FontWeight.w900, fontSize: big ? 22 : 18, color: big ? AppColorConstants.themeColor : null)),
          const SizedBox(height: 2),
          Text(t, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ]),
      ));

  Widget _chart(List days, int goal) {
    if (days.isEmpty) return const SizedBox.shrink();
    final key = const {1: 'imps', 2: 'clicks', 3: 'chats', 4: 'orders'}[goal]!;
    double mx = 1;
    for (final d in days) {
      mx = mx < mpNum(d[key]) ? mpNum(d[key]) : mx;
    }
    return mpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Daily ${_goalName[goal]!.toLowerCase()}', style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      SizedBox(
          height: 90,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final d in days)
              Expanded(
                  child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Container(
                          height: 4 + 82 * (mpNum(d[key]) / mx),
                          decoration: BoxDecoration(color: AppColorConstants.themeColor.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(4))))),
          ])),
      const SizedBox(height: 4),
      Row(children: [
        Text('${mpInt(days.first['d']) % 100}/${(mpInt(days.first['d']) ~/ 100) % 100}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
        const Spacer(),
        Text('${mpInt(days.last['d']) % 100}/${(mpInt(days.last['d']) ~/ 100) % 100}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ]),
    ]));
  }

  Widget _body() {
    if (loading) return const Center(child: CircularProgressIndicator());
    final d = data;
    final c = d?['campaign'] as Map?;
    if (d == null || c == null) return Center(child: mpButton('Try again', () => _load()));
    final rates = (d['rates'] as Map?) ?? {};
    final goal = mpInt(c['goal']);
    final next = c['next_goal'] == null ? null : mpInt(c['next_goal']);
    final status = mpInt(c['status']);
    final budget = mpNum(c['daily_budget']);
    final spent = mpNum(c['today_spent']);
    final frac = budget <= 0 ? 0.0 : (spent / budget).clamp(0.0, 1.0);
    final today = (c['today'] as Map?) ?? {};
    final days = (d['days'] as List?) ?? [];
    final cpr = c['cost_per_result'];
    final note = '${c['note'] ?? ''}';
    final ended = status == 3;
    return RefreshIndicator(
        onRefresh: () => _load(silent: true),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          mpCard(
              child: Row(children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                    width: 60,
                    height: 60,
                    child: '${c['image'] ?? ''}'.isEmpty ? const Icon(Icons.image_outlined) : CachedNetworkImage(imageUrl: '${c['image']}', fit: BoxFit.cover))),
            const SizedBox(width: 12),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${c['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, children: [
                mpChip(_statusName[status] ?? '', _statusColor[status] ?? Colors.grey),
                mpChip(c['serving'] == true ? 'Showing now' : 'Not showing', c['serving'] == true ? Colors.green : Colors.grey),
              ]),
            ])),
          ])),
          if (note.isNotEmpty) mpCard(child: Text(note, style: const TextStyle(color: Colors.orange))),
          mpCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(_goalIcon[goal], color: AppColorConstants.themeColor),
              const SizedBox(width: 8),
              Text('Goal: ${_goalName[goal]}', style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 4),
            Text('You are charged ${_rateText(rates, goal)} (live price).', style: const TextStyle(color: Colors.grey, fontSize: 12)),
            Text('Shown to: ${c['target_label'] ?? 'Everywhere'}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
            if (next != null) Text('From tomorrow: ${_goalName[next]}', style: const TextStyle(color: Colors.orange, fontSize: 12)),
            const SizedBox(height: 10),
            ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(value: frac, minHeight: 8, backgroundColor: Colors.grey.withValues(alpha: 0.2), color: AppColorConstants.themeColor)),
            const SizedBox(height: 4),
            Text('Today ${_cost(spent)} of ${mpMoney(budget)} daily budget', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ])),
          Row(children: [
            _metric('Impressions', _count(mpInt(c['imps'])), big: goal == 1),
            const SizedBox(width: 8),
            _metric('Clicks', _count(mpInt(c['clicks'])), big: goal == 2),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            _metric('Chats', _count(mpInt(c['chats'])), big: goal == 3),
            const SizedBox(width: 8),
            _metric('Orders', _count(mpInt(c['orders'])), big: goal == 4),
          ]),
          const SizedBox(height: 12),
          mpCard(
              child: Column(children: [
            mpRow('Total spent', _cost(c['total_spent']), bold: true),
            mpRow('Cost per ${_goalOne[goal]}', cpr == null ? '-' : _cost(cpr)),
            mpRow('Today', '${mpInt(today['imps'])} views · ${mpInt(today['clicks'])} clicks · ${mpInt(today['chats'])} chats · ${mpInt(today['orders'])} orders'),
            mpRow('Wallet', mpMoney(d['balance'])),
            if (mpNum(d['credit']) > 0) mpRow('Free ad credit', mpMoney(d['credit'])),
            mpRow('Runs until', mpInt(c['end_at']) == 0 ? 'Until you stop' : mpDate(c['end_at'])),
          ])),
          _chart(days, goal),
          if (!ended) ...[
            if (status == 1)
              mpButton('Pause', () => _do({'action': 'pause'}), outlined: true)
            else
              mpButton('Resume', () => _do({'action': 'resume'})),
            const SizedBox(height: 8),
            mpButton('Change daily budget', () => _budget(budget, mpNum(rates['min_budget'])), outlined: true),
            const SizedBox(height: 8),
            mpButton('Change goal', () => _goal(goal, rates), outlined: true),
            const SizedBox(height: 8),
            mpButton('Change audience', _audience, outlined: true),
            const SizedBox(height: 8),
            mpButton('Stop campaign', () async {
              if (await mpConfirm('Stop campaign?', 'It will end now and cannot be restarted. You can create a new one anytime.')) {
                _do({'action': 'stop'});
              }
            }, color: Colors.red, outlined: true),
          ],
          const SizedBox(height: 30),
        ]));
  }

  @override
  Widget build(BuildContext context) => mpPage('Campaign', _body());
}
