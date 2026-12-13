import 'package:flutter/services.dart';
import 'package:foap/controllers/shop/shop_controller.dart';
import 'package:foap/helper/imports/chat_imports.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/helper/imports/profile_imports.dart';
import '../../../model/shop_model/ad_model.dart';
import 'enlarge_imageview.dart';
import '../../marketplace/checkout_screen.dart';
import '../../marketplace/ecom_widgets.dart';
import '../../marketplace/mp_widgets.dart';
import '../../marketplace/store_screen.dart';
import '../../marketplace/shop_assistant_chat.dart';
import '../../../api_handler/apis/ai_shop_api.dart';
import '../../marketplace/cart_screen.dart';
import '../../../api_handler/apis/ecom_api.dart';

class AdDetailScreen extends StatefulWidget {
  final AdModel adModel;

  const AdDetailScreen(this.adModel, {super.key});

  @override
  AdDetailState createState() => AdDetailState();
}

class AdDetailState extends State<AdDetailScreen> {
  ShopController shopController = Get.find();
  final ChatDetailController _chatDetailController = Get.find();

  int _current = 0;
  Map? _quote; // what the seller offers for the buyer's default address

  List<Map> _vOptions = []; // [{name, values[]}]
  List<Map> _variants = []; // [{id, label, options{}, price, stock, image_url}]
  final Map<String, String> _picked = {};
  String _sizeGuide = '';
  List<Map> _coupons = [];

  @override
  void initState() {
    super.initState();
    _loadVariants().then((_) => _loadQuote());
    _loadCoupons();
  }

  bool get _hasVariants => _variants.isNotEmpty;

  /// The variant matching every chosen option, or null while something is not chosen.
  Map? get _selVariant {
    if (!_hasVariants || _picked.length < _vOptions.length) return null;
    for (final v in _variants) {
      final o = v['options'];
      if (o is! Map) continue;
      bool ok = true;
      for (final e in _picked.entries) {
        if ('${o[e.key]}' != e.value) ok = false;
      }
      if (ok) return v;
    }
    return null;
  }

  Future<void> _loadVariants() async {
    final a = widget.adModel;
    if (!a.isShopProduct || (a.id ?? 0) == 0 || _notLive(a)) return;
    final r = await EcomApi.variants(a.id ?? 0);
    if (!mounted || r == null) return;
    setState(() {
      _vOptions = (r['options'] as List? ?? []).whereType<Map>().toList();
      _variants = (r['variants'] as List? ?? []).whereType<Map>().toList();
      _sizeGuide = '${r['size_guide'] ?? ''}'.trim();
    });
    _preselectDefault();
  }

  /// Buyer asks the seller about this product: the first chat message carries the product name, price and number,
  /// so the seller knows which product the buyer is asking about.
  Future<void> _askSeller(dynamic u, [String aiSummary = '']) async {
    final a = widget.adModel;
    final sv = _selVariant;
    final price = sv != null ? '\$${mpNum(sv['price']).toStringAsFixed(2)}' : (a.hasRange ? a.priceRangeString : a.finalPriceString);
    final opt = sv != null ? ' (${sv['label']})' : '';
    final aiQs = aiSummary.trim().split('\n').where((e) => e.trim().isNotEmpty).toList();
    final c = TextEditingController(text: aiQs.isNotEmpty ? aiQs.last : 'Hi, is this still available?');
    final img = a.images.isNotEmpty ? a.images.first : '';
    final go = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (sheet) => Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(sheet).viewInsets.bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Message the seller', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(aiQs.isNotEmpty ? 'The seller will see this product, your message and what you asked the shop assistant.' : 'The seller will see this product with your message.', style: const TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: _theme.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                          width: 56,
                          height: 56,
                          child: img.isEmpty ? const Icon(Icons.image_outlined) : CachedNetworkImage(imageUrl: img, fit: BoxFit.cover))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${a.title ?? ''}$opt', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(price, style: TextStyle(color: _theme, fontWeight: FontWeight.w800)),
                  ])),
                ]),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (final t in ['Is this still available?', 'Can you give a discount?', 'How soon can you deliver?'])
                  ActionChip(label: Text(t, style: const TextStyle(fontSize: 12)), onPressed: () => c.text = t),
              ]),
              const SizedBox(height: 8),
              TextField(
                  controller: c,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 300,
                  decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), hintText: 'Write your message')),
              const SizedBox(height: 4),
              SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: _theme, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: () => Navigator.of(sheet).pop(true),
                      child: const Text('Send & open chat', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)))),
            ])));
    if (go != true) return;
    final ai = aiQs.isEmpty ? '' : '\n\n\u{1F916} Asked the shop assistant first:\n${aiQs.map((e) => '\u2022 $e').join('\n')}\n(The assistant could not fully answer, please reply.)';
    final text = '\u{1F4E6} ${a.title ?? 'Product'}$opt \u2022 $price\nProduct #${a.id}\n\n${c.text.trim()}$ai';
    _chatDetailController.getChatRoomWithUser(
        userId: u.id,
        callback: (room) {
          Get.to(() => ChatDetail(chatRoom: room));
          Future.delayed(const Duration(milliseconds: 900), () {
            try {
              _chatDetailController.sendTextMessage(messageText: text, mode: ChatMessageActionMode.none, room: room);
              EcomApi.adsTrack('chat', adId: a.id ?? 0);
            } catch (_) {}
          });
        });
  }

  Future<void> _loadCoupons() async {
    if (!widget.adModel.isShopProduct) return;
    final l = await EcomApi.publicCoupons();
    final sid = widget.adModel.sellerId;
    final mine = l.where((c) => mpInt(c['seller_id']) == 0 || mpInt(c['seller_id']) == sid).toList();
    if (mounted && mine.isNotEmpty) setState(() => _coupons = mine);
  }

  void _showSizeGuide() {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (_) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.straighten, color: _theme),
                const SizedBox(width: 8),
                const Text('Size guide', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 12),
              Flexible(child: SingleChildScrollView(child: Text(_sizeGuide, style: const TextStyle(fontSize: 14.5, height: 1.5)))),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close'))),
            ])));
  }

  Widget _couponCard() {
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.local_activity_outlined, color: Colors.pink),
        const SizedBox(width: 8),
        const Text('Coupons', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ]),
      const SizedBox(height: 10),
      for (final c in _coupons)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
              color: Colors.pink.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.pink.withValues(alpha: 0.35))),
          child: Row(children: [
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${c['code']}  •  ${c['label']}', style: const TextStyle(fontWeight: FontWeight.w700)),
              if (mpNum(c['min_subtotal']) > 0)
                Text('On orders of ${mpMoney(c['min_subtotal'])} or more', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ])),
            TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: '${c['code']}'));
                  AppUtil.showToast(message: 'Code copied. Paste it at checkout.', isSuccess: true);
                },
                child: const Text('Copy')),
          ]),
        ),
    ]));
  }

  /// Opens the page on the seller's default option, or the one with the most stock.
  void _preselectDefault() {
    if (_variants.isEmpty || _picked.isNotEmpty) return;
    Map? best;
    for (final v in _variants) {
      if (mpInt(v['stock']) < 1) continue;
      if (mpInt(v['is_default']) == 1) {
        best = v;
        break;
      }
      if (best == null || mpInt(v['stock']) > mpInt(best['stock'])) best = v;
    }
    final o = best?['options'];
    if (o is! Map) return;
    setState(() => o.forEach((k, val) => _picked['$k'] = '$val'));
  }

  Future<void> _loadQuote() async {
    final a = widget.adModel;
    if (a.stock < 1 || (a.id ?? 0) == 0 || _notLive(a)) return;
    final sv = _selVariant;
    if (_hasVariants && sv == null) return;
    final r = await EcomApi.quote({'ad_id': a.id, 'qty': 1, 'variant_id': sv != null ? mpInt(sv['id']) : 0}, toast: false);
    if (mounted && r != null) setState(() => _quote = r);
  }

  /// Shop product that the admin has not approved (yet).
  bool _notLive(AdModel a) => a.isShopProduct && a.status != null && a.status != 10;

  Widget _reviewBanner(AdModel a) {
    final rejected = a.status == 2;
    final c = rejected ? Colors.red : Colors.orange;
    final note = (a.reviewNote ?? '').trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: c.withValues(alpha: 0.12),
          border: Border.all(color: c),
          borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(rejected ? 'Not approved' : 'Under review',
            style: TextStyle(fontWeight: FontWeight.bold, color: c)),
        const SizedBox(height: 4),
        Text(rejected
            ? (note.isNotEmpty ? note : 'Please edit the product and submit it again.')
            : 'This product is waiting for admin approval. It will appear in the marketplace once approved.'),
      ]),
    );
  }

  // ------------------------------------------------------------ view helpers
  Color get _theme => AppColorConstants.themeColor;

  List<String> get _gallery {
    final sv = _selVariant;
    final u = sv == null ? '' : '${sv['image_url'] ?? ''}';
    final l = <String>[...widget.adModel.images];
    if (u.isNotEmpty && !l.contains(u)) l.insert(0, u);
    return l;
  }

  Widget _card(Widget child, {EdgeInsets? margin}) => Container(
        width: double.infinity,
        margin: margin ?? const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: AppColorConstants.cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2))
            ]),
        child: child,
      );

  Widget _roundBtn(IconData i, VoidCallback f, {Color? color}) => Material(
        color: Colors.white.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        elevation: 2,
        child: InkWell(
            customBorder: const CircleBorder(),
            onTap: f,
            child: Padding(
                padding: const EdgeInsets.all(10),
                child: Icon(i, size: 22, color: color ?? Colors.black87))),
      );

  Widget _gallerySection() {
    final imgs = _gallery;
    final top = MediaQuery.of(context).padding.top;
    return SizedBox(
      height: 360,
      child: Stack(children: [
        Positioned.fill(
          child: imgs.isEmpty
              ? Container(
                  color: Colors.grey.withValues(alpha: 0.15),
                  child: const Icon(Icons.shopping_bag_outlined, size: 60, color: Colors.grey))
              : PageView.builder(
                  key: ValueKey(imgs.first),
                  itemCount: imgs.length,
                  onPageChanged: (i) => setState(() => _current = i),
                  itemBuilder: (_, i) => InkWell(
                    onTap: () => Get.to(() => EnlargeImageViewScreen(imgs[i])),
                    child: CachedNetworkImage(
                      imageUrl: imgs[i],
                      fit: BoxFit.cover,
                      width: double.infinity,
                      placeholder: (c, u) => AppUtil.addProgressIndicator(),
                      errorWidget: (c, u, e) => const Icon(Icons.broken_image),
                    ),
                  ),
                ),
        ),
        Positioned(
            top: top + 8,
            left: 12,
            child: _roundBtn(Icons.arrow_back_ios_new, () => Get.back())),
        Positioned(
            top: top + 8,
            right: 12,
            child: _roundBtn(
                widget.adModel.isFavorite == 1 ? Icons.favorite : Icons.favorite_border,
                favBtnClicked,
                color: widget.adModel.isFavorite == 1 ? Colors.red : Colors.black87)),
        if (imgs.length > 1)
          Positioned(
            bottom: 14,
            left: 0,
            right: 0,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (int i = 0; i < imgs.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: _current == i ? 18 : 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: _current == i ? _theme : Colors.white.withValues(alpha: 0.8)),
                ),
            ]),
          ),
      ]),
    );
  }

  Widget _pill(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
      );

  Widget _titleBlock() {
    final a = widget.adModel;
    final sv = _selVariant;
    final base = double.tryParse('${a.price ?? 0}') ?? 0;
    final deal = a.isDeal == 1 && a.dealPrice != null && base > 0;
    final off = deal ? (((base - a.dealPrice!) / base) * 100).round() : 0;
    final cur = a.currency ?? '\$';
    final priceText = sv != null ? '\$${mpNum(sv['price']).toStringAsFixed(2)}' : a.finalPriceString;
    final hv = _hasVariants;
    final int stock = hv ? (sv != null ? mpInt(sv['stock']) : a.stock) : a.stock;
    final out = a.isShopProduct && (hv ? (sv != null && stock < 1) : stock < 1);
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 6, runSpacing: 6, children: [
        if ((a.categoryName ?? '').isNotEmpty) _pill(a.categoryName!, _theme),
        if (a.featured == 1) _pill('Featured', Colors.amber.shade800),
        if (a.isShopProduct && a.freeDelivery) _pill('Free delivery', Colors.green),
        if (a.bestSeller) _pill('Best seller', Colors.purple) else if (a.isNew) _pill('New', Colors.blue),
        if (a.soldLabel != null) _pill(a.soldLabel!, Colors.blueGrey),
        if (off > 0) _pill('-$off%', Colors.red),
        if (a.isShopProduct && _notLive(a) == false)
          _pill(out ? 'Out of stock' : (hv && sv == null ? 'Choose options' : (stock <= 5 ? 'Only $stock left' : 'In stock')),
              out ? Colors.red : (stock <= 5 && !(hv && sv == null) ? Colors.orange : Colors.green)),
      ]),
      const SizedBox(height: 10),
      Text((a.title ?? '').trim(), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold, height: 1.25)),
      if (a.isShopProduct && a.ratingCount > 0) ...[
        const SizedBox(height: 6),
        Row(children: [
          RatingStars(a.ratingAvg, size: 16),
          Text('  ${a.ratingAvg.toStringAsFixed(1)} (${a.ratingCount})',
              style: const TextStyle(fontSize: 13, color: Colors.grey)),
        ]),
      ],
      const SizedBox(height: 10),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(priceText, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: _theme)),
        if (deal && sv == null) ...[
          const SizedBox(width: 10),
          Text('$cur ${base.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 15, color: Colors.grey, decoration: TextDecoration.lineThrough)),
        ],
      ]),
      if (a.dealCountdown != null)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.deepOrange.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.timer_outlined, size: 16, color: Colors.deepOrange),
                const SizedBox(width: 6),
                Text('Discount: ${a.dealCountdown}', style: const TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.w700)),
              ]),
            )),
      if (_hasVariants && _priceRange() != null)
        Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [
              const Icon(Icons.swap_vert, size: 16, color: Colors.grey),
              const SizedBox(width: 4),
              Text('Price range: ${_priceRange()}', style: const TextStyle(fontSize: 13, color: Colors.grey)),
            ])),
    ]));
  }

  String? _priceRange() {
    final p = _variants.where((v) => mpInt(v['stock']) > 0).map((v) => mpNum(v['price']).toDouble()).toList();
    if (p.length < 2) return null;
    p.sort();
    if ((p.last - p.first).abs() < 0.005) return null;
    return '\$${p.first.toStringAsFixed(2)} – \$${p.last.toStringAsFixed(2)}';
  }

  Widget _optionsCard() {
    final sv = _selVariant;
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final o in _vOptions) ...[
        Text('${o['name']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final v in (o['values'] as List? ?? []))
            ChoiceChip(
                label: Text('$v'),
                selected: _picked['${o['name']}'] == '$v',
                selectedColor: _theme.withValues(alpha: 0.18),
                labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _picked['${o['name']}'] == '$v' ? _theme : null),
                onSelected: (_) {
                  setState(() {
                    _picked['${o['name']}'] = '$v';
                    _quote = null;
                    _current = 0;
                  });
                  _loadQuote();
                }),
        ]),
        const SizedBox(height: 14),
      ],
      if (_sizeGuide.isNotEmpty)
        Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: OutlinedButton.icon(
                onPressed: _showSizeGuide,
                icon: const Icon(Icons.straighten, size: 18),
                label: const Text('Size guide'))),
      if (sv == null)
        Row(children: [
          const Icon(Icons.info_outline, size: 16, color: Colors.grey),
          const SizedBox(width: 6),
          const Expanded(child: Text('Choose your options to continue.', style: TextStyle(color: Colors.grey))),
        ])
      else
        Row(children: [
          const Icon(Icons.check_circle, size: 18, color: Colors.green),
          const SizedBox(width: 6),
          Expanded(
              child: Text(
                  mpInt(sv['stock']) <= 5
                      ? '${sv['label'] ?? 'Selected'}  •  only ${mpInt(sv['stock'])} left'
                      : '${sv['label'] ?? 'Selected'}  •  ${mpInt(sv['stock'])} in stock',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: mpInt(sv['stock']) <= 5 ? Colors.deepOrange : null))),
        ]),
    ]));
  }

  Widget _infoRow(IconData i, String title, String text, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: (color ?? _theme).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(i, size: 20, color: color ?? _theme)),
          const SizedBox(width: 12),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 2),
            Text(text, style: TextStyle(fontSize: 13, color: color ?? Colors.grey.shade600)),
          ])),
        ]),
      );

  /// Delivery + payment lines, taken from the seller's offer when known.
  Map<String, dynamic> _shipInfo() {
    final a = widget.adModel;
    final q = _quote;
    final groups = (q?['groups'] as List?)?.whereType<Map>().toList() ?? [];
    final g = groups.isNotEmpty ? groups.first : null;
    final blocked = q != null && (q['deliverable'] == 0 || q['deliverable'] == false);
    final pays = <String>[];
    if (q != null) {
      final p = ((q['payments'] as List?) ?? []).map((e) => '$e').toList();
      if (p.contains('1')) pays.add('Wallet');
      if (p.contains('2')) pays.add('Cash on delivery');
    } else {
      if (a.allowWallet) pays.add('Wallet');
      if (a.allowCod) pays.add('Cash on delivery');
    }
    String delivery;
    final opts = (g?['delivery'] as List?)?.whereType<Map>().toList() ?? [];
    if (q != null && g != null && !blocked) {
      if (opts.isNotEmpty) {
        final fees = opts.map((o) => double.tryParse('${o['fee']}') ?? 0).toList()..sort();
        delivery = opts.map((o) => '${o['name']}').join(' · ') + ' (from \$${fees.first.toStringAsFixed(2)})';
      } else {
        delivery = '\$${(double.tryParse('${g['legacy_fee']}') ?? 0).toStringAsFixed(2)}';
      }
    } else {
      delivery = '\$${a.deliveryFeeInside.toStringAsFixed(2)} inside city  •  \$${a.deliveryFeeOutside.toStringAsFixed(2)} outside';
    }
    return {
      'blocked': blocked,
      'reason': '${g?['reason'] ?? 'This product can not be delivered to your address.'}',
      'pays': pays,
      'delivery': delivery,
      'free_over': mpNum(g?['free_over']),
      'free_applied': mpInt(g?['free_applied']) == 1,
    };
  }

  Widget _shipCard() {
    final s = _shipInfo();
    final pays = (s['pays'] as List).cast<String>();
    return _card(Column(children: [
      if (s['blocked'] == true)
        _infoRow(Icons.block, 'Not deliverable', '${s['reason']}', color: Colors.red)
      else ...[
        _infoRow(Icons.local_shipping_outlined, 'Delivery', '${s['delivery']}'),
        if (mpNum(s['free_over']) > 0)
          _infoRow(Icons.local_offer_outlined, 'Free delivery',
              s['free_applied'] == true ? 'Free delivery on this order' : 'Free on orders of ${mpMoney(s['free_over'])} or more',
              color: Colors.green),
        _infoRow(Icons.payments_outlined, 'Pay with', pays.isEmpty ? 'Ask the seller' : pays.join(' · ')),
      ],
      _infoRow(Icons.shield_outlined, 'Buyer protection', 'Wallet payments are held safely until your order arrives.'),
    ]));
  }

  Widget _aboutCard() {
    final a = widget.adModel;
    final addr = a.locations?.customLocation ?? '';
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(aboutString.tr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Text((a.description ?? '').trim(), style: const TextStyle(fontSize: 14, height: 1.5)),
      if (!a.isShopProduct && addr.isNotEmpty) ...[
        const SizedBox(height: 14),
        Text(addressString.tr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text(addr),
      ],
    ]));
  }

  Widget _sellerCard() {
    final a = widget.adModel;
    final u = a.user;
    final name = (u?.name ?? '').trim();
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        CircleAvatar(
            radius: 24,
            backgroundColor: _theme.withValues(alpha: 0.15),
            child: Text(name.isEmpty ? 'S' : name[0].toUpperCase(),
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: _theme))),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name.isEmpty ? sellerString.tr : name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          if (a.isShopProduct)
            const Row(children: [
              Icon(Icons.verified, size: 15, color: Colors.green),
              SizedBox(width: 4),
              Text('Verified seller', style: TextStyle(fontSize: 12.5, color: Colors.green)),
            ])
          else
            Text(viewProfileString.tr, style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
        ])),
        if (u != null)
          IconButton(
              onPressed: () => a.isShopProduct ? _askSeller(u) : _chatDetailController.getChatRoomWithUser(
                  userId: u.id, callback: (room) => Get.to(() => ChatDetail(chatRoom: room))),
              icon: Icon(Icons.chat_bubble_outline, color: _theme)),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        if (a.isShopProduct && a.sellerId > 0)
          Expanded(
              child: OutlinedButton.icon(
                  onPressed: () => Get.to(() => StoreScreen(a.sellerId)),
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('Visit store'))),
        if (a.isShopProduct && a.sellerId > 0 && u != null) const SizedBox(width: 10),
        if (u != null)
          Expanded(
              child: OutlinedButton.icon(
                  onPressed: () => Get.to(() => OtherUserProfile(user: u, userId: u.id)),
                  icon: const Icon(Icons.person_outline),
                  label: Text(viewProfileString.tr))),
      ]),
      if (a.isShopProduct && a.sellerId > 0) _shopAssistantButton(a, u),
    ]));
  }

  /// "Ask the shop assistant": only shown when this seller turned the assistant on.
  Widget _shopAssistantButton(AdModel a, dynamic u) {
    return FutureBuilder<Map<String, dynamic>?>(
        future: AiShopApi.info(a.sellerId),
        builder: (ctx, snap) {
          final r = snap.data;
          if (r == null || r['available'] != true) return const SizedBox.shrink();
          return Padding(
              padding: const EdgeInsets.only(top: 10),
              child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                      onPressed: () => ShopAssistantChat.open(context,
                          sellerId: a.sellerId,
                          adId: a.id ?? 0,
                          shopName: '${r['name'] ?? ''}',
                          greeting: '${r['greeting'] ?? ''}',
                          onMessageSeller: u == null ? null : (summary) => _askSeller(u, summary)),
                      icon: const Icon(Icons.smart_toy_outlined),
                      label: const Text('Ask the shop assistant'))));
        });
  }

  Widget _bottomBar() {
    final a = widget.adModel;
    final sv = _selVariant;
    final hv = _hasVariants;
    final out = hv ? (sv != null ? mpInt(sv['stock']) < 1 : a.stock < 1) : a.stock < 1;
    final blocked = _shipInfo()['blocked'] == true;
    final disabled = out || blocked || (hv && sv == null);
    final priceText = sv != null ? '\$${mpNum(sv['price']).toStringAsFixed(2)}' : a.finalPriceString;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(color: AppColorConstants.cardColor, boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, -3))
      ]),
      child: SafeArea(
        top: false,
        child: Row(children: [
          Expanded(
              flex: 4,
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: disabled
                      ? null
                      : () async {
                          final ok = await EcomApi.cartAdd(a.id ?? 0, variantId: sv != null ? mpInt(sv['id']) : 0);
                          if (ok) {
                            AppUtil.showToast(message: 'Added to cart', isSuccess: true);
                            Get.to(() => const CartScreen());
                          }
                        },
                  icon: const Icon(Icons.add_shopping_cart, size: 20),
                  label: const Text('Add to cart'),
                  style: OutlinedButton.styleFrom(
                      side: BorderSide(color: disabled ? Colors.grey : _theme),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              )),
          const SizedBox(width: 10),
          Expanded(
              flex: 5,
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: disabled ? null : () => Get.to(() => CheckoutScreen(a, variant: sv)),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _theme,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: Text(
                      out ? 'Out of stock' : (hv && sv == null ? 'Choose options' : 'Buy now  •  $priceText'),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
              )),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.adModel;
    final live = a.isShopProduct && !_notLive(a);
    return Scaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      bottomNavigationBar: live ? _bottomBar() : null,
      body: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _gallerySection(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (a.isShopProduct && _notLive(a)) _reviewBanner(a),
              _titleBlock(),
              if (live && _hasVariants) _optionsCard(),
              if (live) _shipCard(),
              if (live && _coupons.isNotEmpty) _couponCard(),
              _aboutCard(),
              _sellerCard(),
              if (a.isShopProduct && a.id != null) ReviewsBlock(adId: a.id!),
            ]),
          ),
        ]),
      ),
    );
  }

  favBtnClicked() {
    if (widget.adModel.isFavorite == 1) {
      widget.adModel.isFavorite = 0;
    } else {
      widget.adModel.isFavorite = 1;
    }
    setState(() {});
    shopController.favUnfavAd(widget.adModel);
  }
}
