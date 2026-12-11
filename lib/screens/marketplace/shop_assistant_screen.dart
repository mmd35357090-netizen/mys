import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ai_shop_api.dart';
import 'mp_widgets.dart';
import 'shop_assistant_chat.dart';

/// Seller hub > Shop assistant: teach it, give it a separate AI budget, test it, see what it answered.
class ShopAssistantScreen extends StatefulWidget {
  const ShopAssistantScreen({super.key});

  @override
  State<ShopAssistantScreen> createState() => _ShopAssistantScreenState();
}

class _ShopAssistantScreenState extends State<ShopAssistantScreen> {
  Map<String, dynamic>? d;
  bool loading = true;
  bool enabled = false;
  String tone = 'friendly';
  final greeting = TextEditingController();
  final about = TextEditingController();
  final rules = TextEditingController();
  final delivery = TextEditingController();
  final place = TextEditingController();
  final hours = TextEditingController();
  final donts = TextEditingController();
  final cap = TextEditingController();
  final amount = TextEditingController(text: '5');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [greeting, about, rules, delivery, place, hours, donts, cap, amount]) {
      c.dispose();
    }
    super.dispose();
  }

  void _apply(Map<String, dynamic> r, {bool fill = true}) {
    d = r;
    if (fill) {
      final s = Map<String, dynamic>.from(r['settings'] ?? {});
      enabled = mpInt(s['enabled']) == 1;
      tone = '${s['tone'] ?? 'friendly'}';
      greeting.text = '${s['greeting'] ?? ''}';
      about.text = '${s['about'] ?? ''}';
      rules.text = '${s['rules'] ?? ''}';
      delivery.text = '${s['delivery_note'] ?? ''}';
      place.text = '${s['public_place'] ?? ''}';
      hours.text = '${s['hours'] ?? ''}';
      donts.text = '${s['donts'] ?? ''}';
      cap.text = mpNum(s['daily_cap']).toStringAsFixed(2);
    }
  }

  Future<void> _load() async {
    final r = await AiShopApi.get();
    if (!mounted) return;
    setState(() {
      loading = false;
      if (r != null && r['ok'] == true) _apply(r);
    });
  }

  Future<void> _save() async {
    final r = await AiShopApi.save({
      'enabled': enabled ? 1 : 0,
      'tone': tone,
      'greeting': greeting.text,
      'about': about.text,
      'rules': rules.text,
      'delivery_note': delivery.text,
      'public_place': place.text,
      'hours': hours.text,
      'donts': donts.text,
      'daily_cap': double.tryParse(cap.text) ?? 1,
    });
    if (r != null && mounted) {
      setState(() => _apply(r, fill: false));
      AppUtil.showToast(message: 'Saved', isSuccess: true);
    }
  }

  Map<String, dynamic> _upd(Map<String, dynamic>? r) {
    if (r != null && r['ok'] == true && mounted) setState(() => _apply(r, fill: false));
    return r ?? {};
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return mpPage('Shop assistant', const Center(child: CircularProgressIndicator()));
    if (d == null) {
      return mpPage('Shop assistant', const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Only approved sellers can use the shop assistant.', textAlign: TextAlign.center))));
    }
    return DefaultTabController(
        length: 4,
        child: AppScaffold(
            backgroundColor: AppColorConstants.backgroundColor,
            body: Column(children: [
              backNavigationBar(title: 'Shop assistant'),
              TabBar(labelColor: AppColorConstants.themeColor, isScrollable: true, tabAlignment: TabAlignment.start, tabs: const [
                Tab(text: 'Teach'),
                Tab(text: 'Answers'),
                Tab(text: 'AI budget'),
                Tab(text: 'Test & activity'),
              ]),
              Expanded(child: TabBarView(children: [_teach(), _answers(), _budget(), _activity()])),
            ])));
  }

  // ------------------------------------------------------------ teach
  Widget _teach() {
    return ListView(padding: const EdgeInsets.all(14), children: [
      mpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Assistant answers my buyers', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text('Buyers see an "Ask the shop assistant" button on your products.'),
            value: enabled,
            onChanged: (v) => setState(() => enabled = v)),
        const SizedBox(height: 6),
        const Text('It already knows your public products, prices, stock, options, delivery and payment settings. Teach it the rest below.',
            style: TextStyle(color: Colors.grey, fontSize: 12.5)),
      ])),
      mpCard(
          child: Row(children: [
        const Icon(Icons.lock_outline, color: Colors.green),
        const SizedBox(width: 10),
        const Expanded(
            child: Text('Privacy: never type phone numbers, emails, bank or ID numbers here. The assistant never sees your documents, wallet, earnings or buyers\' orders.',
                style: TextStyle(fontSize: 12.5))),
      ])),
      const Text('Style', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Wrap(spacing: 8, children: [
        for (final t in const {'friendly': 'Friendly', 'formal': 'Formal', 'short': 'Short'}.entries)
          ChoiceChip(label: Text(t.value), selected: tone == t.key, onSelected: (_) => setState(() => tone = t.key)),
      ]),
      const SizedBox(height: 12),
      mpField(greeting, 'Greeting (first message buyers see)', maxLines: 2, hint: 'Hi! Ask me about our products and delivery.'),
      mpField(about, 'About my shop', maxLines: 3, hint: 'What you sell, how long you have been selling, what makes you special'),
      mpField(rules, 'Return, exchange and warranty rules', maxLines: 4, hint: 'e.g. Exchange within 3 days if unused and in the original box'),
      mpField(delivery, 'Delivery and packing notes', maxLines: 3, hint: 'e.g. Dhaka 1-2 days, outside Dhaka 3-5 days. Packed in a sealed bag.'),
      mpField(place, 'Place buyers may be told', hint: 'e.g. Mehendiganj Bazar, Barishal (area only, not your home)'),
      mpField(hours, 'When you reply / shop hours', hint: 'e.g. 10am to 9pm every day'),
      mpField(donts, 'Never talk about', maxLines: 3, hint: 'e.g. other shops, politics, discounts'),
      const Text('Daily AI spending limit', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      mpField(cap, 'Maximum AI budget used per day (\$)', type: const TextInputType.numberWithOptions(decimal: true)),
      mpButton('Save', _save),
      const SizedBox(height: 20),
    ]);
  }

  // ------------------------------------------------------------ answers
  Widget _answers() {
    final qa = (d!['qa'] as List?) ?? [];
    final un = (d!['unanswered'] as List?) ?? [];
    return ListView(padding: const EdgeInsets.all(14), children: [
      mpButton('Add a question and answer', () => _qaDialog()),
      const SizedBox(height: 14),
      if (un.isNotEmpty) ...[
        const Text('Buyers asked, the assistant could not answer', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        for (final u in un)
          mpCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${u['q']}'),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => _qaDialog(question: '${u['q']}', unansweredId: mpInt(u['id'])), child: const Text('Answer it'))),
              const SizedBox(width: 8),
              TextButton(onPressed: () async => _upd(await AiShopApi.dismiss(mpInt(u['id']))), child: const Text('Dismiss')),
            ]),
          ])),
        const SizedBox(height: 10),
      ],
      Text('Saved answers (${qa.length}/60)', style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      if (qa.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Nothing yet. Add what buyers ask most: sizes, warranty, delivery, packing.', style: TextStyle(color: Colors.grey))),
      for (final x in qa)
        mpCard(
            onTap: () => _qaDialog(id: mpInt(x['id']), question: '${x['q']}', answer: '${x['a']}'),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${x['q']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text('${x['a']}', style: const TextStyle(color: Colors.grey)),
              ])),
              IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async => _upd(await AiShopApi.qaDelete({'id': mpInt(x['id'])}))),
            ])),
    ]);
  }

  Future<void> _qaDialog({int id = 0, String question = '', String answer = '', int unansweredId = 0}) async {
    final q = TextEditingController(text: question);
    final a = TextEditingController(text: answer);
    await Get.dialog(AlertDialog(
      title: Text(id > 0 ? 'Edit answer' : 'New answer'),
      content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: q, maxLength: 300, maxLines: 2, decoration: const InputDecoration(labelText: 'Question')),
        TextField(controller: a, maxLength: 800, maxLines: 4, decoration: const InputDecoration(labelText: 'Answer')),
      ])),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
        TextButton(
            onPressed: () async {
              final r = await AiShopApi.qaSave({'id': id, 'q': q.text, 'a': a.text, 'unanswered_id': unansweredId});
              if (r != null) {
                _upd(r);
                Get.back();
              }
            },
            child: const Text('Save')),
      ],
    ));
  }

  // ------------------------------------------------------------ budget
  Widget _budget() {
    final led = (d!['ledger'] as List?) ?? [];
    final price = mpNum(d!['price_per_reply']);
    return ListView(padding: const EdgeInsets.all(14), children: [
      mpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Your AI budget', style: TextStyle(color: Colors.grey)),
        Text('\$${mpNum(d!['budget']).toStringAsFixed(2)}', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('This money is separate from your wallet. Nothing is taken from your wallet automatically: you move money in yourself, and you can move unused money back any time.',
            style: TextStyle(color: Colors.grey, fontSize: 12.5)),
        const Divider(height: 22),
        mpRow('Price per answered question', '\$${price.toStringAsFixed(price < 0.1 ? 3 : 2)}'),
        mpRow('Free answers this month', '${mpInt(d!['free_left'])} of ${mpInt(d!['free_monthly'])} left'),
        mpRow('Used today / daily limit', '\$${mpNum(d!['day_spent']).toStringAsFixed(2)} / \$${mpNum((d!['settings'] as Map)['daily_cap']).toStringAsFixed(2)}'),
        mpRow('Wallet balance', mpMoney(d!['wallet_balance'])),
        const SizedBox(height: 4),
        const Text('Free answers are used first. When both free answers and budget run out, buyers are asked to message you directly. Handing over to you is always free.',
            style: TextStyle(color: Colors.grey, fontSize: 12.5)),
      ])),
      mpField(amount, 'Amount (\$)', type: const TextInputType.numberWithOptions(decimal: true)),
      mpButton('Add to AI budget from wallet', () async => _upd(await AiShopApi.topup(double.tryParse(amount.text) ?? 0))),
      const SizedBox(height: 8),
      mpButton('Move all unused budget back to wallet', mpNum(d!['budget']) < 0.01 ? null : () async => _upd(await AiShopApi.withdraw(all: true)), outlined: true),
      const SizedBox(height: 16),
      const Text('Spending history', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      if (led.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('No activity yet.', style: TextStyle(color: Colors.grey))),
      for (final l in led)
        mpCard(
            margin: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_kind('${l['kind']}', '${l['buyer'] ?? ''}'), style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(mpDate(l['at']), style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(mpNum(l['amount']) == 0 ? 'free' : '${mpNum(l['amount']) > 0 ? '+' : '-'}\$${mpNum(l['amount']).abs().toStringAsFixed(mpNum(l['amount']).abs() < 0.1 ? 3 : 2)}',
                    style: TextStyle(fontWeight: FontWeight.bold, color: mpNum(l['amount']) > 0 ? Colors.green : null)),
                Text('balance \$${mpNum(l['balance']).toStringAsFixed(2)}', style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ]),
            ])),
    ]);
  }

  String _kind(String k, String buyer) {
    switch (k) {
      case 'topup':
        return 'Added from wallet';
      case 'back':
        return 'Moved back to wallet';
      case 'free':
        return 'Free answer${buyer.isEmpty ? '' : ' to $buyer'}';
      default:
        return 'Answer${buyer.isEmpty ? '' : ' to $buyer'}';
    }
  }

  // ------------------------------------------------------------ test + activity
  Widget _activity() {
    final logs = (d!['log'] as List?) ?? [];
    final products = (d!['products'] as List?) ?? [];
    final name = '${(d!['settings'] as Map)['greeting'] ?? ''}'.isEmpty ? 'Hi! I am the shop assistant. Ask me about products, prices, delivery and payment.' : '${(d!['settings'] as Map)['greeting']}';
    return ListView(padding: const EdgeInsets.all(14), children: [
      mpButton('Test it like a buyer (free)', () => ShopAssistantChat.open(context, sellerId: 0, adId: 0, shopName: 'My shop', greeting: name, test: true)),
      const SizedBox(height: 4),
      const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Text('Save your changes first, then test.', style: TextStyle(color: Colors.grey, fontSize: 12.5))),
      const SizedBox(height: 10),
      const Text('Products the assistant may talk about', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      if (products.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('No active products.', style: TextStyle(color: Colors.grey))),
      for (final p in products)
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${p['title']}', maxLines: 1, overflow: TextOverflow.ellipsis),
            value: mpInt(p['ai_off']) == 0,
            onChanged: (v) async {
              final r = await AiShopApi.productToggle(mpInt(p['id']), !v);
              if (r != null && mounted) setState(() => p['ai_off'] = v ? 0 : 1);
            }),
      const SizedBox(height: 14),
      const Text('Recent buyer questions (buyers are hidden)', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      if (logs.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('No questions yet.', style: TextStyle(color: Colors.grey))),
      for (final l in logs)
        mpCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('${l['buyer']}', style: const TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            if (mpInt(l['handover']) == 1) mpChip('Handed over', Colors.orange),
          ]),
          const SizedBox(height: 4),
          Text('Q: ${l['q']}'),
          const SizedBox(height: 4),
          Text('A: ${l['a']}', style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 4),
          Text(mpDate(l['at']), style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ])),
    ]);
  }
}
