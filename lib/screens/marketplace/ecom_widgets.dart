import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'mp_widgets.dart';

class RatingStars extends StatelessWidget {
  final double value;
  final double size;
  const RatingStars(this.value, {super.key, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (int i = 1; i <= 5; i++)
        Icon(
            value >= i
                ? Icons.star
                : (value >= i - 0.5 ? Icons.star_half : Icons.star_border),
            size: size,
            color: Colors.amber),
    ]);
  }
}

/// Network image with a neutral box when missing or broken.
Widget ecomImage(String? url, {double? w, double? h, BoxFit fit = BoxFit.cover, double radius = 8}) {
  final Widget box = Container(
      width: w,
      height: h,
      color: Colors.grey.withValues(alpha: 0.15),
      child: const Icon(Icons.shopping_bag_outlined, color: Colors.grey));
  if (url == null || url.isEmpty) return ClipRRect(borderRadius: BorderRadius.circular(radius), child: box);
  return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(url, width: w, height: h, fit: fit, errorBuilder: (_, __, ___) => box));
}

String ecomDate(dynamic ts) => mpDate(ts).split(' ').first;

/// Dialog to rate a completed order. Returns true when a review was sent.
Future<bool> showReviewDialog(int orderId) async {
  int stars = 0;
  final c = TextEditingController();
  final ok = await Get.dialog<bool>(StatefulBuilder(builder: (ctx, setD) {
    return AlertDialog(
      title: const Text('Rate this product'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (int i = 1; i <= 5; i++)
            IconButton(
                padding: EdgeInsets.zero,
                onPressed: () => setD(() => stars = i),
                icon: Icon(i <= stars ? Icons.star : Icons.star_border, size: 34, color: Colors.amber)),
        ]),
        TextField(
            controller: c,
            maxLines: 3,
            maxLength: 500,
            decoration: const InputDecoration(hintText: 'Write a short review (optional)')),
      ]),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
        TextButton(
            onPressed: stars == 0 ? null : () => Get.back(result: true),
            child: const Text('Submit')),
      ],
    );
  }));
  if (ok != true) return false;
  return EcomApi.review(orderId, stars, c.text.trim());
}

/// Rating summary + latest reviews of a product (or a seller when sellerId is given).
class ReviewsBlock extends StatefulWidget {
  final int adId;
  final int sellerId;
  const ReviewsBlock({super.key, this.adId = 0, this.sellerId = 0});

  @override
  State<ReviewsBlock> createState() => _ReviewsBlockState();
}

class _ReviewsBlockState extends State<ReviewsBlock> {
  Map<String, dynamic>? data;

  @override
  void initState() {
    super.initState();
    EcomApi.reviews(adId: widget.adId, sellerId: widget.sellerId).then((r) {
      if (mounted) setState(() => data = r);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = data?['summary'] as Map?;
    final items = (data?['items'] as List?) ?? [];
    final count = mpInt(s?['count']);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 25, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('Ratings & reviews', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const Spacer(),
          if (count > 3)
            GestureDetector(
                onTap: () => Get.to(() => AllReviewsScreen(adId: widget.adId, sellerId: widget.sellerId)),
                child: Text('See all', style: TextStyle(color: AppColorConstants.themeColor))),
        ]),
        const SizedBox(height: 8),
        if (count == 0)
          const Text('No reviews yet.', style: TextStyle(color: Colors.grey))
        else ...[
          Row(children: [
            Text('${mpNum(s?['avg']).toStringAsFixed(1)}',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              RatingStars(mpNum(s?['avg'])),
              Text('$count review${count == 1 ? '' : 's'}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ]),
          ]),
          const SizedBox(height: 8),
          for (final r in items.take(3)) reviewTile(r as Map),
        ],
      ]),
    );
  }
}

Widget reviewTile(Map r) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('${r['name'] ?? r['username'] ?? 'Buyer'}', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(width: 8),
          RatingStars(mpNum(r['rating']), size: 14),
          const Spacer(),
          Text(ecomDate(r['created_at']), style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ]),
        if ('${r['comment'] ?? ''}'.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 3), child: Text('${r['comment']}')),
      ]),
    );

class AllReviewsScreen extends StatefulWidget {
  final int adId;
  final int sellerId;
  const AllReviewsScreen({super.key, this.adId = 0, this.sellerId = 0});

  @override
  State<AllReviewsScreen> createState() => _AllReviewsScreenState();
}

class _AllReviewsScreenState extends State<AllReviewsScreen> {
  final List<Map> items = [];
  Map? summary;
  int page = 1;
  bool loading = false, more = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (loading || !more) return;
    setState(() => loading = true);
    final r = await EcomApi.reviews(adId: widget.adId, sellerId: widget.sellerId, page: page, toast: true);
    if (!mounted) return;
    setState(() {
      loading = false;
      if (r != null) {
        summary = r['summary'] as Map?;
        final l = (r['items'] as List?) ?? [];
        items.addAll(l.whereType<Map>());
        more = l.length >= 20;
        page++;
      } else {
        more = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return mpPage(
        'Reviews',
        ListView(padding: const EdgeInsets.all(16), children: [
          if (summary != null)
            mpCard(
                child: Row(children: [
              Text(mpNum(summary!['avg']).toStringAsFixed(1),
                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(children: [
                for (final b in (summary!['breakdown'] as List? ?? []))
                  Row(children: [
                    Text('${b['stars']}★ ', style: const TextStyle(fontSize: 12)),
                    Expanded(
                        child: LinearProgressIndicator(
                            value: mpInt(summary!['count']) == 0 ? 0 : mpInt(b['count']) / mpInt(summary!['count']),
                            color: Colors.amber,
                            backgroundColor: Colors.grey.withValues(alpha: 0.2))),
                    SizedBox(width: 28, child: Text('${b['count']}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12))),
                  ]),
              ])),
            ])),
          for (final r in items) mpCard(child: reviewTile(r)),
          if (items.isEmpty && !loading) const Center(child: Text('No reviews yet.')),
          if (more && !loading) mpButton('Load more', load, outlined: true),
          if (loading) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
        ]));
  }
}
