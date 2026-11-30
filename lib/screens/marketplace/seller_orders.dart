import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'mp_widgets.dart';
import 'order_detail.dart';

/// Seller: orders to fulfil, filtered by status.
class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen> {
  final List items = [];
  int status = 0;
  int page = 1;
  bool loading = true;
  bool more = true;
  bool fetching = false;

  @override
  void initState() {
    super.initState();
    load(true);
  }

  Future<void> load(bool refresh) async {
    if (refresh) {
      page = 1;
      more = true;
    }
    if (fetching) return;
    fetching = true;
    final r = await MarketplaceApi.sellerOrders(status, page);
    fetching = false;
    if (!mounted) return;
    setState(() {
      loading = false;
      if (refresh) items.clear();
      final list = (r?['items'] as List?) ?? [];
      items.addAll(list);
      more = list.length >= 20;
      page++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filters = <int, String>{0: 'All', 1: 'New', 2: 'Confirmed', 3: 'Shipped', 4: 'Delivered', 5: 'Completed', 7: 'Dispute', 6: 'Cancelled'};
    return mpPage(
        'Orders',
        Column(children: [
          SizedBox(
              height: 50,
              child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  children: [
                    for (final e in filters.entries)
                      Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                              label: Text(e.value),
                              selected: status == e.key,
                              onSelected: (_) {
                                setState(() {
                                  status = e.key;
                                  loading = true;
                                });
                                load(true);
                              })),
                  ])),
          Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: () => load(true),
                      child: items.isEmpty
                          ? ListView(children: const [
                              SizedBox(height: 120),
                              Center(child: Text('No orders.')),
                            ])
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: items.length + (more ? 1 : 0),
                              itemBuilder: (_, i) {
                                if (i == items.length) {
                                  WidgetsBinding.instance.addPostFrameCallback((_) => load(false));
                                  return const Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Center(child: CircularProgressIndicator()));
                                }
                                final o = items[i] as Map;
                                final s = mpInt(o['status']);
                                return mpCard(
                                    onTap: () async {
                                      await Get.to(() => OrderDetailScreen(mpInt(o['id'])));
                                      load(true);
                                    },
                                    child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text('#${o['order_no']}',
                                                    style: const TextStyle(color: Colors.grey)),
                                                mpChip(mpOrderStatus[s] ?? '$s', mpStatusColor(s)),
                                              ]),
                                          const SizedBox(height: 6),
                                          Text('${o['title']} × ${mpInt(o['qty'])}',
                                              style: const TextStyle(fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 4),
                                          Text(
                                              '${mpMoney(o['total'])} · ${mpInt(o['payment_method']) == 2 ? 'COD' : 'Wallet'} · ${mpDate(o['created_at'])}',
                                              style: const TextStyle(color: Colors.grey)),
                                        ]));
                              }))),
        ]));
  }
}
