import 'package:flutter/cupertino.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/controllers/shop/shop_controller.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import '../../../model/shop_model/ad_model.dart';
import '../../../segmentAndMenu/horizontal_menu.dart';
import '../components/ad_card.dart';
import '../home/ad_detail_screen.dart';
import '../post_ad/choose_category.dart';
import '../../marketplace/seller_hub.dart';
import '../../marketplace/variants_screen.dart';
import '../../marketplace/mp_widgets.dart';
import '../../../api_handler/apis/ecom_api.dart';
import '../post_ad/enter_ad_detail.dart';

class MyAds extends StatefulWidget {
  const MyAds({super.key});

  @override
  State<MyAds> createState() => _MyAdsState();
}

class _MyAdsState extends State<MyAds> {
  ShopController shopController = Get.find();
  RefreshController refreshController = RefreshController(initialRefresh: false);

  @override
  void initState() {
    loadData();
    super.initState();
  }

  void loadData() async {
    // the first open used to load every status (deleted ones too): start on the Active tab with its filter
    shopController.selectSegment.value = 0;
    shopController.clearMyAds();
    shopController.myAdsSearchModel.status = 10;
    shopController.refreshMyAds(() {});
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => mpStartAddProduct(),
        backgroundColor: AppColorConstants.themeColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add product', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          backNavigationBar(title: myProductString.tr),
          const SizedBox(height: 12),
          Obx(() => HorizontalMenuBar(
                menus: [activeString.tr, pendingString.tr, rejectedString.tr, expiredString.tr, soldString.tr],
                selectedIndex: shopController.selectSegment.value,
                onSegmentChange: (selectedMenu) {
                  shopController.handleSegmentChange(selectedMenu);
                },
              )),
          Expanded(
              child: Obx(() {
            // a product the seller deleted is gone for good: never show it
            final items = shopController.myAds.where((a) => a.status != 0).toList();
            if (items.isEmpty) return _empty();
            return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                itemCount: items.length,
                itemBuilder: (BuildContext context, int index) {
                  final ad = items[index];
                  return _ProductTile(
                    ad: ad,
                    onOpen: () => Get.to(() => AdDetailScreen(ad)),
                    onMenu: () => actionOnAd(ad),
                    onEdit: () => Get.to(() => EnterAdDetail(ad)),
                    onVariants: () => Get.to(() => VariantsScreen(adId: ad.id ?? 0, title: '${ad.title ?? ''}')),
                    onRelist: () => relistAd(ad),
                  );
                },
                separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 12)).addPullToRefresh(
                refreshController: refreshController,
                onRefresh: () {},
                onLoading: () {
                  shopController.loadMoreMyAds(() {
                    refreshController.loadComplete();
                  });
                },
                enablePullUp: true,
                enablePullDown: false);
          }))
        ],
      ),
    );
  }

  Widget _empty() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.inventory_2_outlined, size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            const Text('No products here', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('Products in this tab will appear here.', style: TextStyle(color: Colors.grey)),
          ]),
        ),
      );

  Widget _action(BuildContext sheet, IconData icon, String text, VoidCallback f, {Color? color}) => ListTile(
        leading: Icon(icon, color: color),
        title: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
        onTap: () {
          Navigator.of(sheet).pop();
          f();
        },
      );

  actionOnAd(AdModel ad) {
    showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (sheet) => SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text('${ad.title ?? ''}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))),
                  if (ad.status == 10) _action(sheet, Icons.sell_outlined, markAsSoldString.tr, () => updateAdStatus(4, ad)),
                  if (ad.isShopProduct && (ad.status == 4 || ad.status == 3))
                    _action(sheet, Icons.refresh, 'Relist (restock)', () => relistAd(ad)),
                  if (ad.isShopProduct)
                    _action(sheet, Icons.tune, 'Manage variants (colour, size)',
                        () => Get.to(() => VariantsScreen(adId: ad.id ?? 0, title: '${ad.title ?? ''}'))),
                  _action(sheet, Icons.edit_outlined, editString.tr, () => Get.to(() => EnterAdDetail(ad))),
                  _action(sheet, Icons.delete_outline, deleteString.tr, () async {
                    if (await mpConfirm('Delete product', 'Delete "${ad.title ?? ''}"?')) updateAdStatus(0, ad);
                  }, color: Colors.red),
                ]),
              ),
            ));
  }

  Future<void> relistAd(AdModel ad) async {
    final t = await mpAskText('Relist "${ad.title ?? ''}"', 'Stock you have now (a number). Leave as is if the product has variants.', required: true);
    if (t == null) return;
    final n = int.tryParse(t.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final r = await EcomApi.relist(ad.id ?? 0, n);
    if (r != null) {
      AppUtil.showToast(message: '${r['message'] ?? 'Done'}', isSuccess: true);
      loadData();
    }
  }

  updateAdStatus(int status, AdModel ad) {
    shopController.updateStatus(ad: ad, status: status);
  }
}

class _ProductTile extends StatelessWidget {
  final AdModel ad;
  final VoidCallback onOpen, onMenu, onEdit, onVariants, onRelist;
  const _ProductTile(
      {required this.ad, required this.onOpen, required this.onMenu, required this.onEdit, required this.onVariants, required this.onRelist});

  (String, Color) get _status {
    switch (ad.status) {
      case 10:
        return ('Live', Colors.green);
      case 1:
        return ('Under review', Colors.orange);
      case 2:
        return ('Rejected', Colors.red);
      case 3:
        return ('Expired', Colors.grey);
      case 4:
        return ('Sold', Colors.blueGrey);
      default:
        return ('Deleted', Colors.grey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppColorConstants.themeColor;
    final st = _status;
    final price = ad.hasRange ? ad.priceRangeString : ad.finalPriceString;
    final img = ad.images.isNotEmpty ? ad.images.first : '';
    final out = ad.isShopProduct && ad.stock < 1 && ad.status == 10;
    return Container(
      decoration: BoxDecoration(
          color: AppColorConstants.cardColor,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 3))]),
      child: Column(children: [
        InkWell(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                      width: 92,
                      height: 92,
                      child: img.isEmpty
                          ? Container(color: Colors.grey.withValues(alpha: 0.15), child: const Icon(Icons.image_outlined, color: Colors.grey))
                          : CachedNetworkImage(imageUrl: img, fit: BoxFit.cover, errorWidget: (c, u, e) => const Icon(Icons.broken_image)))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(color: st.$2.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(20)),
                      child: Text(out ? 'Out of stock' : st.$1,
                          style: TextStyle(color: out ? Colors.red : st.$2, fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ),
                    const Spacer(),
                    if (ad.canEdit() == true)
                      InkWell(onTap: onMenu, child: const Padding(padding: EdgeInsets.all(2), child: Icon(Icons.more_horiz))),
                  ]),
                  const SizedBox(height: 6),
                  Text('${ad.title ?? ''}',
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.25)),
                  const SizedBox(height: 4),
                  Text(price, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: theme)),
                  if (ad.isShopProduct)
                    Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                            'Stock ${ad.stock}${ad.soldLabel != null ? '  •  ${ad.soldLabel}' : ''}',
                            style: const TextStyle(fontSize: 12, color: Colors.grey))),
                ]),
              ),
            ]),
          ),
        ),
        if (ad.status == 2 && (ad.reviewNote ?? '').trim().isNotEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
            child: Text('Reason: ${ad.reviewNote}', style: const TextStyle(fontSize: 12.5, color: Colors.red)),
          ),
        if (ad.status == 1)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: const Text('Waiting for admin approval. You will get a notification.', style: TextStyle(fontSize: 12.5, color: Colors.orange)),
          ),
        if (ad.canEdit() == true || (ad.isShopProduct && (ad.status == 4 || ad.status == 3)))
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Row(children: [
              if (ad.isShopProduct && (ad.status == 4 || ad.status == 3))
                Expanded(child: OutlinedButton.icon(onPressed: onRelist, icon: const Icon(Icons.refresh, size: 18), label: const Text('Relist')))
              else ...[
                Expanded(child: OutlinedButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_outlined, size: 18), label: const Text('Edit'))),
                if (ad.isShopProduct) ...[
                  const SizedBox(width: 10),
                  Expanded(child: OutlinedButton.icon(onPressed: onVariants, icon: const Icon(Icons.tune, size: 18), label: const Text('Variants'))),
                ],
              ],
            ]),
          ),
      ]),
    );
  }
}
