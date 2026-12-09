import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/controllers/shop/shop_controller.dart';
import '../../../model/shop_model/ad_model.dart';
import '../../marketplace/mp_widgets.dart';

/// Last step of adding / editing a product: the seller sees the product the way a buyer will, then submits.
class ProductPreview extends StatefulWidget {
  final AdModel adModel;
  final List<String> imageUrls;

  const ProductPreview({super.key, required this.adModel, required this.imageUrls});

  @override
  State<ProductPreview> createState() => _ProductPreviewState();
}

class _ProductPreviewState extends State<ProductPreview> {
  final ShopController shopController = Get.find();
  final PageController _pc = PageController();
  int _page = 0;
  bool _busy = false;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Color get _c => AppColorConstants.themeColor;

  void _submit() {
    if (_busy) return;
    setState(() => _busy = true);
    final a = widget.adModel;
    // buyers talk to the seller in chat, so phone and address are optional now
    a.phone ??= '';
    a.address ??= '';
    shopController.postAd(ad: a);
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) setState(() => _busy = false);
    });
  }

  Widget _gallery() {
    final imgs = widget.imageUrls;
    return Stack(children: [
      ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
              height: 260,
              width: double.infinity,
              child: imgs.isEmpty
                  ? Container(color: Colors.grey.withValues(alpha: 0.15), child: const Icon(Icons.image_outlined, size: 48))
                  : PageView.builder(
                      controller: _pc,
                      itemCount: imgs.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (_, i) => CachedNetworkImage(imageUrl: imgs[i], fit: BoxFit.cover)))),
      if (imgs.length > 1)
        Positioned(
            bottom: 10,
            left: 0,
            right: 0,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (int i = 0; i < imgs.length; i++)
                Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(color: i == _page ? _c : Colors.white70, borderRadius: BorderRadius.circular(4))),
            ])),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.adModel;
    final price = double.tryParse(a.price ?? '') ?? 0;
    final pay = [if (a.allowWallet) 'Wallet', if (a.allowCod) 'Cash on delivery'].join(' · ');
    final desc = (a.description ?? '').trim();
    return mpPage(
        'Preview',
        ListView(padding: const EdgeInsets.all(16), children: [
          const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text('This is how buyers will see your product.', style: TextStyle(color: Colors.grey))),
          _gallery(),
          const SizedBox(height: 14),
          Text('${a.title ?? ''}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(mpMoney(price), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: _c)),
          const SizedBox(height: 12),
          mpCard(
              child: Column(children: [
            mpRow('Stock', '${a.stock}'),
            mpRow('Delivery inside', a.deliveryFeeInside <= 0 ? 'Free' : mpMoney(a.deliveryFeeInside)),
            mpRow('Delivery outside', a.deliveryFeeOutside <= 0 ? 'Free' : mpMoney(a.deliveryFeeOutside)),
            mpRow('Payment', pay.isEmpty ? '-' : pay),
          ])),
          if (desc.isNotEmpty)
            mpCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('About this product', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(desc),
            ])),
          mpCard(
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline, size: 18, color: Colors.orange),
            const SizedBox(width: 8),
            const Expanded(
                child: Text('New products and changes to title, price, description or photos are checked by admin before they go live. Changing only the stock needs no review.',
                    style: TextStyle(fontSize: 12.5, color: Colors.orange))),
          ])),
          mpButton(_busy ? 'Please wait...' : 'Submit', _busy ? null : _submit),
          const SizedBox(height: 8),
          mpButton('Back to edit', () => Navigator.of(context).pop(), outlined: true),
          const SizedBox(height: 30),
        ]));
  }
}
