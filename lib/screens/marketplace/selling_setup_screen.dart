import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'mp_widgets.dart';
import 'countries.dart';
import 'country_picker.dart';
import 'seller_plans.dart';
import 'verification_screen.dart';

const Map<int, String> _kindLabel = {1: 'Own delivery', 2: 'Courier', 3: 'Pickup'};

/// The seller decides here how buyers can pay, where the shop delivers and which delivery methods
/// (own rider, couriers, pickup) it offers. Buyers only see what is switched on here.
class SellingSetupScreen extends StatefulWidget {
  const SellingSetupScreen({super.key});

  @override
  State<SellingSetupScreen> createState() => _SellingSetupScreenState();
}

class _SellingSetupScreenState extends State<SellingSetupScreen> {
  bool loading = true;
  bool saving = false;
  Map perms = {};
  List<Map> methods = [];
  String? country;
  bool payWallet = true;
  bool payCod = false;
  int mode = 1;
  Set<String> countries = {};
  final TextEditingController freeOver = TextEditingController();

  bool get canWallet => perms['wallet'] == true;
  bool get canCod => perms['cod'] == true;
  bool get canIntl => perms['intl'] == true;

  @override
  void initState() {
    super.initState();
    load();
  }

  void _apply(Map r) {
    perms = r['perms'] is Map ? r['perms'] as Map : {};
    methods = (r['methods'] as List?)?.whereType<Map>().toList() ?? [];
    final s = r['setup'];
    if (s is Map) {
      country = '${s['country'] ?? ''}'.isEmpty ? null : '${s['country']}';
      payWallet = mpInt(s['pay_wallet']) == 1;
      payCod = mpInt(s['pay_cod']) == 1;
      mode = mpInt(s['sell_mode']) == 0 ? 1 : mpInt(s['sell_mode']);
      countries = ((s['countries'] as List?) ?? []).map((e) => '$e').toSet();
      final fo = mpNum(s['free_over']);
      freeOver.text = fo > 0 ? '${fo == fo.roundToDouble() ? fo.toInt() : fo}' : '';
    } else {
      final sc = r['seller'] is Map ? (r['seller'] as Map)['country'] : null;
      country = (sc == null || '$sc'.isEmpty) ? null : '$sc';
      payWallet = canWallet;
      payCod = false;
      mode = 1;
    }
  }

  Future<void> load() async {
    final r = await EcomApi.sellerSetup();
    if (!mounted) return;
    if (r != null) _apply(r);
    setState(() => loading = false);
  }

  Future<void> save() async {
    if (saving) return;
    if (country == null) {
      AppUtil.showToast(message: 'Choose the country you sell from.', isSuccess: false);
      return;
    }
    if (!payWallet && !payCod) {
      AppUtil.showToast(message: 'Turn on at least one payment method.', isSuccess: false);
      return;
    }
    if (mode == 2 && countries.isEmpty) {
      AppUtil.showToast(message: 'Choose at least one country you deliver to.', isSuccess: false);
      return;
    }
    setState(() => saving = true);
    final r = await EcomApi.setupSave({
      'country': country,
      'pay_wallet': payWallet ? 1 : 0,
      'pay_cod': payCod ? 1 : 0,
      'sell_mode': mode,
      'countries': countries.toList(),
      'free_over': freeOver.text.trim(),
    });
    if (!mounted) return;
    setState(() => saving = false);
    if (r != null) {
      _apply(r);
      setState(() {});
      AppUtil.showToast(message: 'Selling setup saved.', isSuccess: true);
    }
  }

  Future<void> upgrade() async {
    final r = await MarketplaceApi.sellerMe();
    final me = r?['seller'];
    Get.to(() => SellerPlansScreen(
        walletBalance: mpNum(r?['wallet_balance']),
        currentPlanId: me is Map ? mpInt(me['plan_id']) : null));
  }

  Future<void> editMethod([Map? m]) async {
    final ok = await Get.to(() => DeliveryMethodScreen(method: m));
    if (ok == true) load();
  }

  Widget _title(String t, [String? sub]) => Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        if (sub != null) Text(sub, style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
      ]));

  Widget _locked(String text) => Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 6),
      child: Row(children: [
        const Icon(Icons.lock_outline, size: 14, color: Colors.grey),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: const TextStyle(color: Colors.grey, fontSize: 12.5))),
        TextButton(onPressed: upgrade, child: const Text('Upgrade')),
      ]));

  String _fees(Map m) {
    final parts = <String>[];
    if (m['fee_city'] != null) parts.add('Same city ${mpMoney(m['fee_city'])}');
    if (m['fee_country'] != null) parts.add('Same country ${mpMoney(m['fee_country'])}');
    if (m['fee_intl'] != null) parts.add('International ${mpMoney(m['fee_intl'])}');
    return parts.join('  ·  ');
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return mpPage('Selling setup', const Center(child: CircularProgressIndicator()));
    }
    return mpPage(
        'Selling setup',
        ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Choose how you sell. Buyers only see the options you switch on here.',
              style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 12),
          _title('Where you sell from'),
          mpCard(
              onTap: () async {
                final c = await pickCountry(selected: country);
                if (c != null) setState(() => country = c);
              },
              child: Row(children: [
                Text(country == null ? '🌍' : countryFlag(country), style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(country == null ? 'Choose your country' : countryName(country),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                const Icon(Icons.chevron_right),
              ])),
          _title('How buyers can pay', 'Cash on delivery works only inside your own country.'),
          mpCard(
              child: Column(children: [
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: payWallet && canWallet,
                onChanged: canWallet ? (v) => setState(() => payWallet = v) : null,
                title: const Text('Wallet (money held safely until delivery)')),
            if (!canWallet) _locked('Wallet payment is not included in your plan.'),
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: payCod && canCod,
                onChanged: canCod ? (v) => setState(() => payCod = v) : null,
                title: const Text('Cash on delivery')),
            if (!canCod) _locked('Cash on delivery is not included in your plan.'),
          ])),
          _title('Where you deliver'),
          mpCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            RadioListTile<int>(
                contentPadding: EdgeInsets.zero,
                value: 1,
                groupValue: mode,
                onChanged: (v) => setState(() => mode = v!),
                title: const Text('Only my country')),
            RadioListTile<int>(
                contentPadding: EdgeInsets.zero,
                value: 2,
                groupValue: mode,
                onChanged: canIntl ? (v) => setState(() => mode = v!) : null,
                title: const Text('My country + selected countries')),
            RadioListTile<int>(
                contentPadding: EdgeInsets.zero,
                value: 3,
                groupValue: mode,
                onChanged: canIntl ? (v) => setState(() => mode = v!) : null,
                title: const Text('Worldwide')),
            if (!canIntl && perms['intl_plan'] == true)
              Padding(
                  padding: const EdgeInsets.only(left: 16, bottom: 6),
                  child: Row(children: [
                    const Icon(Icons.lock_outline, size: 14, color: Colors.grey),
                    const SizedBox(width: 6),
                    const Expanded(
                        child: Text('Complete International verification to sell to other countries.',
                            style: TextStyle(color: Colors.grey, fontSize: 12.5))),
                    TextButton(
                        onPressed: () async {
                          await Get.to(() => const VerificationScreen());
                          load();
                        },
                        child: const Text('Verify')),
                  ]))
            else if (!canIntl)
              _locked('Selling to other countries is not included in your plan.'),
            if (mode == 2 && canIntl) ...[
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final c in countries)
                  Chip(
                      label: Text('${countryFlag(c)} ${countryName(c)}'),
                      onDeleted: () => setState(() => countries.remove(c))),
              ]),
              const SizedBox(height: 8),
              mpButton('Add countries', () async {
                final r = await pickCountries(selected: countries, exclude: country);
                if (r != null) setState(() => countries = r.toSet());
              }, outlined: true),
            ],
          ])),
          _title('Free delivery offer', 'Delivery becomes free when a buyer\'s order from you reaches this amount. Leave blank for no offer.'),
          mpCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            mpField(freeOver, 'Free delivery on orders of (\$) or more', type: const TextInputType.numberWithOptions(decimal: true), hint: 'e.g. 50'),
            const Text('Buyers see the offer on your products and at checkout. It encourages bigger orders.',
                style: TextStyle(color: Colors.grey, fontSize: 12.5)),
          ])),
          const SizedBox(height: 4),
          mpButton(saving ? 'Saving…' : 'Save selling setup', saving ? null : save),
          const SizedBox(height: 18),
          _title('Delivery methods', 'Your own riders, couriers (Pathao, DHL, ...) or pickup. Buyers pick one at checkout.'),
          if (methods.isEmpty)
            mpCard(child: const Text('No delivery method yet. Add at least one so buyers can order.', style: TextStyle(color: Colors.grey))),
          for (final m in methods)
            mpCard(
                onTap: () => editMethod(m),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(mpInt(m['kind']) == 2
                      ? Icons.local_shipping_outlined
                      : (mpInt(m['kind']) == 3 ? Icons.storefront_outlined : Icons.two_wheeler_outlined)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(child: Text('${m['name']}', style: const TextStyle(fontWeight: FontWeight.bold))),
                      const SizedBox(width: 8),
                      mpChip(_kindLabel[mpInt(m['kind'])] ?? 'Delivery', Colors.blue),
                    ]),
                    const SizedBox(height: 4),
                    Text(_fees(m), style: const TextStyle(fontSize: 12.5)),
                    if ('${m['eta'] ?? ''}'.isNotEmpty)
                      Text('Time: ${m['eta']}', style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
                  ])),
                  IconButton(
                      onPressed: () async {
                        if (!await mpConfirm('Remove delivery method?', '${m['name']} will no longer be offered.')) return;
                        final r = await EcomApi.deliveryDelete(mpInt(m['id']));
                        if (r != null) load();
                      },
                      icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20)),
                ])),
          mpButton('Add delivery method', () => editMethod(), outlined: true),
          const SizedBox(height: 30),
        ]));
  }
}

/// Add or edit one delivery method. An empty charge means "not offered for that area".
class DeliveryMethodScreen extends StatefulWidget {
  final Map? method;
  const DeliveryMethodScreen({super.key, this.method});

  @override
  State<DeliveryMethodScreen> createState() => _DeliveryMethodScreenState();
}

class _DeliveryMethodScreenState extends State<DeliveryMethodScreen> {
  late final name = TextEditingController(text: '${widget.method?['name'] ?? ''}');
  late final city = TextEditingController(text: _s(widget.method?['fee_city']));
  late final inCountry = TextEditingController(text: _s(widget.method?['fee_country']));
  late final intl = TextEditingController(text: _s(widget.method?['fee_intl']));
  late final eta = TextEditingController(text: '${widget.method?['eta'] ?? ''}');
  late int kind = widget.method == null ? 1 : (mpInt(widget.method!['kind']) == 0 ? 1 : mpInt(widget.method!['kind']));
  bool saving = false;

  static String _s(dynamic v) => v == null ? '' : mpNum(v).toStringAsFixed(2);

  Future<void> save() async {
    if (saving) return;
    if (name.text.trim().isEmpty) {
      AppUtil.showToast(message: 'Enter a name.', isSuccess: false);
      return;
    }
    if (city.text.trim().isEmpty && inCountry.text.trim().isEmpty && intl.text.trim().isEmpty) {
      AppUtil.showToast(message: 'Enter a charge for at least one area (0 = free).', isSuccess: false);
      return;
    }
    setState(() => saving = true);
    final r = await EcomApi.deliverySave({
      if (widget.method != null) 'id': mpInt(widget.method!['id']),
      'kind': kind,
      'name': name.text.trim(),
      'fee_city': city.text.trim(),
      'fee_country': inCountry.text.trim(),
      'fee_intl': intl.text.trim(),
      'eta': eta.text.trim(),
    });
    if (!mounted) return;
    setState(() => saving = false);
    if (r != null) Get.back(result: true);
  }

  Widget _fee(TextEditingController c, String label) => mpField(c, label,
      type: const TextInputType.numberWithOptions(decimal: true), hint: 'Empty = not available');

  @override
  Widget build(BuildContext context) {
    return mpPage(
        widget.method == null ? 'New delivery method' : 'Edit delivery method',
        ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Type', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final e in _kindLabel.entries)
              ChoiceChip(
                  label: Text(e.value),
                  selected: kind == e.key,
                  onSelected: (_) => setState(() => kind = e.key)),
          ]),
          const SizedBox(height: 14),
          mpField(name, 'Name', hint: kind == 2 ? 'e.g. Pathao, Steadfast, DHL' : (kind == 3 ? 'e.g. Pickup from my shop' : 'e.g. My own rider')),
          const Text('Delivery charge (\$)', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _fee(city, 'Same city'),
          _fee(inCountry, 'Same country, other city'),
          _fee(intl, 'Other countries (International)'),
          mpField(eta, 'Delivery time', hint: 'e.g. 2-3 days'),
          const SizedBox(height: 6),
          mpButton(saving ? 'Saving…' : 'Save', saving ? null : save),
        ]));
  }
}
