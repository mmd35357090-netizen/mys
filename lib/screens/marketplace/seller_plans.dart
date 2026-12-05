import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'mp_widgets.dart';

/// Monthly plans. Paid from the dollar wallet balance.
class SellerPlansScreen extends StatefulWidget {
  final double walletBalance;
  final int? currentPlanId;
  const SellerPlansScreen(
      {super.key, required this.walletBalance, this.currentPlanId});

  @override
  State<SellerPlansScreen> createState() => _SellerPlansScreenState();
}

class _SellerPlansScreenState extends State<SellerPlansScreen> {
  List plans = [];
  int days = 30;
  bool loading = true;
  bool busy = false; // blocks a second tap while a plan is being activated

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await MarketplaceApi.plans();
    if (!mounted) return;
    setState(() {
      loading = false;
      if (r != null) {
        plans = (r['plans'] as List?) ?? [];
        days = mpInt(r['plan_days']);
      }
    });
  }

  Future<void> buy(Map p) async {
    if (busy) return;
    final fee = mpNum(p['monthly_fee']);
    final ok = await mpConfirm('Activate ${p['name']}?',
        '${mpMoney(fee)} will be taken from your wallet balance for $days days.');
    if (!ok || busy) return;
    setState(() => busy = true);
    final r = await MarketplaceApi.subscribe(mpInt(p['id']));
    if (!mounted) return;
    setState(() => busy = false);
    if (r != null) {
      AppUtil.showToast(
          message: '${r['message'] ?? 'Plan activated'}', isSuccess: true);
      // Navigator, not Get.back: Get.back would only close the toast and leave this page open
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return mpPage(
        'Seller plans',
        loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(16), children: [
                mpCard(
                    child: mpRow('Wallet balance', mpMoney(widget.walletBalance),
                        bold: true)),
                if (plans.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(child: Text('No plans available.'))),
                for (final p in plans)
                  mpCard(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${p['name']}',
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold)),
                              if (mpInt(p['id']) == widget.currentPlanId)
                                mpChip('Current', Colors.green),
                            ]),
                        const SizedBox(height: 6),
                        Text('${mpMoney(p['monthly_fee'])} / $days days',
                            style: TextStyle(
                                fontSize: 20,
                                color: AppColorConstants.themeColor,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        mpRow('Products you can list', '${mpInt(p['product_limit'])}'),
                        mpRow('Commission per sale', p['commission_percent'] == null ? 'Standard rate' : '${mpNum(p['commission_percent'])}%'),
                        if (p['allow_wallet'] != null) mpRow('Wallet payments', mpInt(p['allow_wallet']) == 1 ? 'Included' : 'Not included'),
                        if (p['allow_cod'] != null) mpRow('Cash on delivery', mpInt(p['allow_cod']) == 1 ? 'Included' : 'Not included'),
                        if (p['allow_international'] != null) mpRow('Sell to other countries', mpInt(p['allow_international']) == 1 ? 'Included' : 'Not included'),
                        const SizedBox(height: 10),
                        mpButton(
                            busy
                                ? 'Please wait…'
                                : (mpInt(p['id']) == widget.currentPlanId ? 'Renew' : 'Choose plan'),
                            busy ? null : () => buy(p)),
                      ])),
                const Text(
                    'When a plan ends you cannot add products and your products are hidden until you renew.',
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
              ]));
  }
}
