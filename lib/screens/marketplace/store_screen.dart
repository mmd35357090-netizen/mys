import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'package:foap/screens/shop_feature/home/ad_detail_screen.dart';
import 'mp_widgets.dart';
import 'ecom_widgets.dart';

/// Opens a product by id (used from store pages).
Future<void> openProductById(int id) async {
  Loader.show();
  final ad = await EcomApi.fetchAd(id);
  Loader.dismiss();
  if (ad != null) Get.to(() => AdDetailScreen(ad));
}

/// A seller's own shop page: details, rating and all of their products.
class StoreScreen extends StatefulWidget {
  final int sellerId;
  const StoreScreen(this.sellerId, {super.key});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  Map? store;
  final List<Map> products = [];
  int page = 1;
  bool loading = true, more = false, loadingMore = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool next = false}) async {
    if (next) {
      if (loadingMore) return;
      setState(() => loadingMore = true);
    }
    final r = await EcomApi.store(widget.sellerId, page: next ? page + 1 : 1);
    if (!mounted) return;
    setState(() {
      loading = false;
      loadingMore = false;
      if (r != null) {
        store = r['store'] as Map?;
        final l = ((r['products'] as List?) ?? []).whereType<Map>().toList();
        if (!next) products.clear();
        products.addAll(l);
        more = l.length >= 20;
        page = next ? page + 1 : 1;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return mpPage(
        'Store',
        loading
            ? const Center(child: CircularProgressIndicator())
            : store == null
                ? const Center(child: Text('Store not found'))
                : RefreshIndicator(onRefresh: () => load(), child: body()));
  }

  Widget body() {
    final s = store!;
    final r = (s['rating'] as Map?) ?? {};
    return ListView(padding: const EdgeInsets.all(16), children: [
      mpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
              radius: 28,
              backgroundColor: AppColorConstants.themeColor.withValues(alpha: 0.15),
              backgroundImage: ('${s['owner_image_url'] ?? ''}').isNotEmpty ? NetworkImage('${s['owner_image_url']}') : null,
              child: ('${s['owner_image_url'] ?? ''}').isEmpty ? Icon(Icons.storefront, color: AppColorConstants.themeColor) : null),
          const SizedBox(width: 12),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text('${s['name']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
              const SizedBox(width: 6),
              const Icon(Icons.verified, size: 18, color: Colors.green),
            ]),
            if ('${s['city'] ?? ''}'.isNotEmpty) Text('${s['city']}', style: const TextStyle(color: Colors.grey)),
            Text('Selling since ${ecomDate(s['member_since'])}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ])),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _stat('${mpInt(s['products_count'])}', 'Products'),
          _stat('${mpInt(s['completed_orders'])}', 'Orders done'),
          _stat(mpInt(r['count']) == 0 ? '-' : mpNum(r['avg']).toStringAsFixed(1), '${mpInt(r['count'])} reviews'),
        ]),
        if (mpInt(r['count']) > 0) ...[
          const SizedBox(height: 10),
          Row(children: [
            RatingStars(mpNum(r['avg']), size: 18),
            const Spacer(),
            GestureDetector(
                onTap: () => Get.to(() => AllReviewsScreen(sellerId: mpInt(s['id']))),
                child: Text('See reviews', style: TextStyle(color: AppColorConstants.themeColor))),
          ]),
        ],
      ])),
      const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text('Products', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
      if (products.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('No products right now.'))),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, childAspectRatio: 0.78, mainAxisSpacing: 12, crossAxisSpacing: 12),
        itemCount: products.length,
        itemBuilder: (_, i) {
          final p = products[i];
          return GestureDetector(
            onTap: () => openProductById(mpInt(p['id'])),
            child: Container(
              decoration: BoxDecoration(color: AppColorConstants.cardColor, borderRadius: BorderRadius.circular(12)),
              clipBehavior: Clip.antiAlias,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AspectRatio(aspectRatio: 1.15, child: ecomImage(p['image_url'] as String?, w: double.infinity, radius: 0)),
                Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${p['title']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(mpMoney(p['price']), style: TextStyle(color: AppColorConstants.themeColor, fontWeight: FontWeight.bold)),
                      if (mpInt(p['rating_count']) > 0)
                        Row(children: [
                          RatingStars(mpNum(p['rating_avg']), size: 12),
                          Text(' (${mpInt(p['rating_count'])})', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        ]),
                    ])),
              ]),
            ),
          );
        },
      ),
      if (more) Padding(padding: const EdgeInsets.only(top: 12), child: mpButton(loadingMore ? 'Loading…' : 'Load more', loadingMore ? null : () => load(next: true), outlined: true)),
      const SizedBox(height: 30),
    ]);
  }

  Widget _stat(String v, String l) => Expanded(
          child: Column(children: [
        Text(v, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        Text(l, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ]));
}
