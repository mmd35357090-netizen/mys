import 'dart:async';
import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ai_shop_api.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'cart_screen.dart';

/// Buyer side: ask the shop's AI assistant. A separate panel, never mixed into the human chat.
/// When the assistant hands over, the buyer gets a "Message the seller" button.
class ShopAssistantChat extends StatefulWidget {
  final int sellerId;
  final int adId;
  final String shopName;
  final String greeting;
  final void Function(String summary)? onMessageSeller;
  final bool test; // seller trying it out

  const ShopAssistantChat(
      {super.key,
      required this.sellerId,
      required this.adId,
      required this.shopName,
      required this.greeting,
      this.onMessageSeller,
      this.test = false});

  /// Opens the panel as a bottom sheet.
  static Future<void> open(BuildContext context,
      {required int sellerId, required int adId, required String shopName, required String greeting, void Function(String summary)? onMessageSeller, bool test = false}) {
    return showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (_) => FractionallySizedBox(
            heightFactor: 0.85,
            child: ShopAssistantChat(
                sellerId: sellerId, adId: adId, shopName: shopName, greeting: greeting, onMessageSeller: onMessageSeller, test: test)));
  }

  @override
  State<ShopAssistantChat> createState() => _ShopAssistantChatState();
}

class _Msg {
  final String text;
  final bool mine;
  final bool handover;
  final Map? card;
  int shown; // how many characters are revealed (typing effect for assistant replies)
  _Msg(this.text, this.mine, {this.handover = false, this.card, bool animate = false}) : shown = animate ? 0 : text.characters.length;
  bool get done => shown >= text.characters.length;
  String get visible => done ? text : text.characters.take(shown).toString();
}

/// three bouncing dots, like other AI chats while the answer is being prepared
class _TypingDots extends StatefulWidget {
  const _TypingDots();
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();
  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
        animation: _a,
        builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: List.generate(3, (i) {
              final t = ((_a.value - i * 0.18) % 1.0);
              final up = t < 0.5 ? t * 2 : (1 - t) * 2;
              return Container(
                  width: 8,
                  height: 8,
                  margin: EdgeInsets.only(right: i == 2 ? 0 : 5, bottom: 4 * up),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.55 + 0.45 * up), shape: BoxShape.circle));
            })));
  }
}

class _ShopAssistantChatState extends State<ShopAssistantChat> {
  final List<_Msg> _msgs = [];
  final TextEditingController _c = TextEditingController();
  final ScrollController _sc = ScrollController();
  bool _busy = false;
  Timer? _typer;

  @override
  void initState() {
    super.initState();
    _msgs.add(_Msg(widget.greeting, false));
  }

  @override
  void dispose() {
    _typer?.cancel();
    _c.dispose();
    _sc.dispose();
    super.dispose();
  }

  List<Map<String, String>> _history() {
    final real = _msgs.skip(1).toList();
    final tail = real.length > 6 ? real.sublist(real.length - 6) : real;
    return tail.map((m) => {'role': m.mine ? 'user' : 'assistant', 'content': m.text}).toList();
  }

  void _scrollDown() {
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_sc.hasClients) _sc.animateTo(_sc.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    });
  }

  void _finishTyping() {
    _typer?.cancel();
    for (final m in _msgs) {
      m.shown = m.text.characters.length;
    }
  }

  void _startTyping(_Msg m) {
    _typer?.cancel();
    final len = m.text.characters.length;
    final step = len > 240 ? (len / 80).ceil() : 3;
    _typer = Timer.periodic(const Duration(milliseconds: 28), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => m.shown += step);
      _scrollDown();
      if (m.done) t.cancel();
    });
  }

  Future<void> _send() async {
    final t = _c.text.trim();
    if (t.isEmpty || _busy) return;
    _finishTyping();
    final hist = _history();
    setState(() {
      _msgs.add(_Msg(t, true));
      _busy = true;
    });
    _c.clear();
    _scrollDown();
    Map<String, dynamic>? r;
    if (widget.test) {
      r = await AiShopApi.test(t, hist, adId: widget.adId);
    } else {
      r = await AiShopApi.ask(widget.sellerId, widget.adId, t, hist);
    }
    String text = 'Could not reach the assistant. Please try again.';
    bool handover = false;
    Map? card;
    if (r != null) {
      if (r['ok'] == true) {
        text = '${r['reply']}';
        if (r['card'] is Map) card = Map.from(r['card']);
      } else {
        text = '${r['note'] ?? text}';
      }
      handover = r['handover'] == true;
    }
    if (!mounted) return;
    final reply = _Msg(text, false, handover: handover, card: card, animate: true);
    setState(() {
      _msgs.add(reply);
      _busy = false;
    });
    _startTyping(reply);
  }

  /// What the buyer asked the assistant (newest last), so the seller knows where to start.
  String _summary() {
    final qs = <String>[];
    for (final m in _msgs.skip(1)) {
      if (m.mine) {
        final t = m.text.replaceAll('\n', ' ').trim();
        if (t.isNotEmpty) qs.add(t.length > 120 ? '${t.substring(0, 120)}...' : t);
      }
    }
    final last = qs.length > 4 ? qs.sublist(qs.length - 4) : qs;
    return last.join('\n');
  }

  Widget _orderCard(Map c) {
    final opt = '${c['option'] ?? ''}';
    final img = '${c['image_url'] ?? ''}';
    return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: AppColorConstants.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColorConstants.themeColor.withValues(alpha: 0.5))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (img.isNotEmpty && img != 'null')
              Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(img, width: 54, height: 54, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(width: 54, height: 54)))),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${c['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (opt.isNotEmpty) Text(opt, style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
              Text('Qty ${c['qty']} x ${c['unit_price']} ${c['currency']}', style: const TextStyle(fontSize: 12.5)),
            ])),
          ]),
          const SizedBox(height: 6),
          Text('Total ${c['total']} ${c['currency']}', style: const TextStyle(fontWeight: FontWeight.bold)),
          const Text('Price and stock are checked again at checkout. Delivery fee and payment are chosen there.', style: TextStyle(color: Colors.grey, fontSize: 11.5)),
          const SizedBox(height: 8),
          SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                  onPressed: widget.test
                      ? null
                      : () async {
                          final ok = await EcomApi.cartAdd(mpIntOf(c['ad_id']), qty: mpIntOf(c['qty']), variantId: mpIntOf(c['variant_id']));
                          if (ok && mounted) {
                            Navigator.of(context).maybePop();
                            Get.to(() => const CartScreen());
                          }
                        },
                  child: Text(widget.test ? 'Add to cart (buyers see this button)' : 'Add to cart and review'))),
        ]));
  }

  int mpIntOf(dynamic v) => int.tryParse('${v ?? 0}') ?? 0;

  @override
  Widget build(BuildContext context) {
    final showHandover = !widget.test && widget.onMessageSeller != null;
    return Material(
      color: AppColorConstants.backgroundColor,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: Column(children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
            child: Row(children: [
              const Icon(Icons.smart_toy_outlined),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(widget.test ? 'Test: what buyers will see' : '${widget.shopName} assistant',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
              IconButton(onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.close)),
            ])),
        Container(
            width: double.infinity,
            color: AppColorConstants.cardColor,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: const Text('AI assistant. It can make mistakes, cannot take orders or payments, and does not know anyone\'s private details.',
                style: TextStyle(fontSize: 12, color: Colors.grey))),
        Expanded(
            child: ListView.builder(
                controller: _sc,
                padding: const EdgeInsets.all(14),
                itemCount: _msgs.length + (_busy ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == _msgs.length) {
                    return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(color: AppColorConstants.themeColor, borderRadius: BorderRadius.circular(14)),
                            child: const _TypingDots()));
                  }
                  final m = _msgs[i];
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Align(
                        alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                            decoration: BoxDecoration(
                                color: m.mine ? AppColorConstants.cardColor : AppColorConstants.themeColor,
                                borderRadius: BorderRadius.circular(14)),
                            child: Text(m.visible, style: TextStyle(color: m.mine ? AppColorConstants.mainTextColor : Colors.white)))),
                    if (m.card != null && m.done) _orderCard(m.card!),
                    if (m.handover && showHandover && m.done)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: OutlinedButton.icon(
                              onPressed: () {
                                final summary = _summary();
                                Navigator.of(context).maybePop();
                                widget.onMessageSeller!(summary);
                              },
                              icon: const Icon(Icons.chat_bubble_outline),
                              label: const Text('Message the seller'))),
                  ]);
                })),
        SafeArea(
            top: false,
            child: Padding(
                padding: EdgeInsets.fromLTRB(12, 4, 12, 8 + MediaQuery.of(context).viewInsets.bottom),
                child: Row(children: [
                  Expanded(
                      child: TextField(
                          controller: _c,
                          maxLength: 500,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                              counterText: '',
                              hintText: 'Ask about products, price, delivery...',
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24))))),
                  const SizedBox(width: 8),
                  IconButton.filled(onPressed: _busy ? null : _send, icon: const Icon(Icons.send_rounded)),
                ]))),
      ]),
    );
  }
}
