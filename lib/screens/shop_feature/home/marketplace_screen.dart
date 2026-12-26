import 'dart:async';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/screens/marketplace/checkout_screen.dart';
import 'package:foap/screens/marketplace/my_orders.dart';
import 'package:foap/screens/marketplace/seller_hub.dart';
import 'package:foap/screens/marketplace/cart_screen.dart';
import 'package:foap/screens/marketplace/ecom_widgets.dart';
import 'package:foap/screens/marketplace/mp_widgets.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import '../../../model/shop_model/ad_model.dart';
import 'package:foap/controllers/shop/shop_controller.dart';
import 'ad_detail_screen.dart';

/// E-commerce style shop home: search, categories, sort & filters,
/// trust strip and a product grid with price / discount / stock / buy button.
class Marketplace extends StatefulWidget {
  const Marketplace({super.key});

  @override
  State<Marketplace> createState() => _MarketplaceState();
}

class _MarketplaceState extends State<Marketplace> {
  final ShopController shopController = Get.find();
  final RefreshController refreshController =
      RefreshController(initialRefresh: false);

  int? _category; // null = all
  String _sort = 'new'; // new | low | high
  bool _shopOnly = false;
  bool _inStock = false;
  List<Map> _coupons = [];
  List<AdModel> _sponsored = []; // paid campaigns, shown inside the grid with a Sponsored tag
  String _spKey = '';
  int _spAt = 0;
  Worker? _spWorker;

  /// Loads the sponsored products for the category / search that is open now.
  Future<void> _syncSponsored({bool force = false}) async {
    final key = '${shopController.model.categoryId}|${shopController.model.title}';
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force && key == _spKey && now - _spAt < 60000) return;
    _spKey = key;
    _spAt = now;
    final l = await EcomApi.adsSponsored(categoryId: shopController.model.categoryId, q: shopController.model.title);
    if (mounted) setState(() => _sponsored = l);
  }

  @override
  void dispose() {
    _spWorker?.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _sentImp.clear();
    _spWorker = ever(shopController.ads, (_) => _syncSponsored());
    _syncSponsored(force: true);
    shopController.getCategories(() {});
    shopController.loadAds(() {});
    EcomApi.refreshCartCount();
    EcomApi.publicCoupons().then((l) {
      if (mounted && l.isNotEmpty) setState(() => _coupons = l);
    });
  }

  bool _hasCoupon(AdModel a) => a.isShopProduct && _coupons.any((c) => mpInt(c['seller_id']) == 0 || mpInt(c['seller_id']) == a.sellerId);

  double _price(AdModel a) {
    final double d = a.isDeal == 1 && a.dealPrice != null
        ? a.dealPrice!
        : (double.tryParse('${a.price ?? 0}') ?? 0);
    return d;
  }

  List<AdModel> _visible() {
    var list = shopController.ads.toList();
    if (_shopOnly) list = list.where((a) => a.isShopProduct).toList();
    if (_inStock) {
      list = list.where((a) => !a.isShopProduct || a.stock > 0).toList();
    }
    if (_sort == 'low') {
      list.sort((a, b) => _price(a).compareTo(_price(b)));
    } else if (_sort == 'high') {
      list.sort((a, b) => _price(b).compareTo(_price(a)));
    }
    if (_sponsored.isNotEmpty) {
      // a sponsored product appears once (not also as a normal card), then one every 6 products
      final ids = _sponsored.map((s) => s.id).toSet();
      list = list.where((a) => !ids.contains(a.id)).toList();
      // inside a category or a search the sponsored products go to the very top, otherwise one every 6 products
      final focused = shopController.model.categoryId != null || (shopController.model.title ?? '').trim().isNotEmpty;
      for (int k = 0; k < _sponsored.length; k++) {
        final at = focused ? k : 1 + k * 6;
        list.insert(at > list.length ? list.length : at, _sponsored[k]);
      }
    }
    return list;
  }

  bool _autoLoading = false;

  /// Loads the next products by itself when the buyer scrolls close to the end.
  bool _autoLoadMore(ScrollNotification n) {
    if (_autoLoading || n.metrics.axis != Axis.vertical) return false;
    if (n.metrics.maxScrollExtent <= 0) return false;
    if (n.metrics.pixels < n.metrics.maxScrollExtent - 400) return false;
    if (!shopController.adsDataWrapper.haveMoreData.value) return false;
    _autoLoading = true;
    shopController.loadMoreAds(() {
      _autoLoading = false;
    });
    // never stay locked if a request fails
    Future.delayed(const Duration(seconds: 20), () => _autoLoading = false);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: Column(
        children: [
          backNavigationBar(title: shopString.tr),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: _autoLoadMore,
              child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SFSearchBar(
                      onSearchCompleted: (value) {},
                      onSearchChanged: (value) {
                        if (value.length > 2) {
                          shopController.setSearchText(value);
                        } else {
                          shopController.setSearchText(null);
                        }
                      }).round(10).p(DesignConstants.horizontalPadding),
                  _quickActions(),
                  _trustStrip(),
                  Obx(() => shopController.categories.isNotEmpty
                      ? _categoryChips()
                      : const SizedBox.shrink()),
                  _sortFilterBar(),
                  Obx(() {
                    final items = _visible();
                    if (items.isEmpty) {
                      return Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(minHeight: 280),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                          alignment: Alignment.center,
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.search_off_rounded, size: 72, color: Colors.grey.shade400),
                            const SizedBox(height: 14),
                            Text(noProductFoundString.tr,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 6),
                            Text(pleaseModifyYourSearch.tr,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 13.5, color: Colors.grey)),
                          ]));
                    }
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.all(DesignConstants.horizontalPadding),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.56,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 12),
                      itemCount: items.length,
                      itemBuilder: (ctx, i) {
                        final card = _ProductCard(
                          ad: items[i],
                          coupon: _hasCoupon(items[i]),
                          onFav: () => shopController.favUnfavAd(items[i]),
                        );
                        return items[i].campaignId > 0
                            ? _ImpressionTracker(key: ValueKey('sp${items[i].campaignId}'), campaignId: items[i].campaignId, child: card)
                            : card;
                      },
                    );
                  }),
                  const SizedBox(height: 40),
                ],
              ),
            ).addPullToRefresh(
                refreshController: refreshController,
                onRefresh: () {
                  shopController.refreshAds(() {
                    refreshController.refreshCompleted();
                  });
                },
                onLoading: () {
                  shopController.loadMoreAds(() {
                    refreshController.loadComplete();
                  });
                },
                enablePullUp: false,
                enablePullDown: true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickActions() {
    final Color c = AppColorConstants.themeColor;
    Widget chip(IconData i, String t, VoidCallback f) => Expanded(
          child: Material(
            color: c.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: f,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(i, size: 20, color: c),
                  const SizedBox(width: 8),
                  Text(t,
                      style: TextStyle(
                          fontWeight: FontWeight.w600, color: c, fontSize: 13)),
                ]),
              ),
            ),
          ),
        );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: DesignConstants.horizontalPadding),
      child: Row(children: [
        chip(Icons.shopping_bag_outlined, 'My orders',
            () => Get.to(() => const MyOrdersScreen())),
        const SizedBox(width: 10),
        Expanded(
          child: Obx(() => Material(
                color: c.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Get.to(() => const CartScreen())?.then((_) => EcomApi.refreshCartCount()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.shopping_cart_outlined, size: 20, color: c),
                      const SizedBox(width: 8),
                      Text(ecomCartCount.value > 0 ? 'Cart (${ecomCartCount.value})' : 'Cart',
                          style: TextStyle(fontWeight: FontWeight.w600, color: c, fontSize: 13)),
                    ]),
                  ),
                ),
              )),
        ),
        const SizedBox(width: 10),
        chip(Icons.storefront_outlined, 'Sell',
            () => Get.to(() => const SellerHub(standalone: true))),
      ]),
    );
  }

  Widget _trustStrip() {
    Widget item(IconData i, String t) => Expanded(
            child: Column(children: [
          Icon(i, size: 20, color: Colors.green),
          const SizedBox(height: 4),
          Text(t,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10.5,
                  color: AppColorConstants.subHeadingTextColor)),
        ]));
    return Container(
      margin: EdgeInsets.fromLTRB(DesignConstants.horizontalPadding, 12,
          DesignConstants.horizontalPadding, 4),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
          color: AppColorConstants.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: AppColorConstants.dividerColor.withValues(alpha: 0.5),
              width: 0.6)),
      child: Row(children: [
        item(Icons.verified_outlined, 'Verified\nsellers'),
        item(Icons.lock_outline, 'Escrow\nprotection'),
        item(Icons.payments_outlined, 'Wallet or\nCash on delivery'),
      ]),
    );
  }

  Widget _chip(String label, bool on, VoidCallback f) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label,
              style: TextStyle(
                  color: on ? Colors.white : AppColorConstants.mainTextColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 13)),
          selected: on,
          selectedColor: AppColorConstants.themeColor,
          onSelected: (_) => f(),
        ),
      );

  Widget _categoryChips() {
    return Obx(() => SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.fromLTRB(DesignConstants.horizontalPadding, 8,
                DesignConstants.horizontalPadding, 0),
            children: [
              _chip('All', _category == null, () {
                setState(() => _category = null);
                shopController.setCategoryId(null);
              }),
              for (final c in shopController.categories)
                _chip(c.name, _category == c.id, () {
                  setState(() => _category = c.id);
                  shopController.setCategoryId(c.id);
                }),
            ],
          ),
        ));
  }

  Widget _sortFilterBar() {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(DesignConstants.horizontalPadding, 4,
            DesignConstants.horizontalPadding, 0),
        children: [
          _chip('Newest', _sort == 'new', () => setState(() => _sort = 'new')),
          _chip('Price: low to high', _sort == 'low',
              () => setState(() => _sort = 'low')),
          _chip('Price: high to low', _sort == 'high',
              () => setState(() => _sort = 'high')),
          _chip('Shop products', _shopOnly,
              () => setState(() => _shopOnly = !_shopOnly)),
          _chip('In stock', _inStock, () => setState(() => _inStock = !_inStock)),
        ],
      ),
    );
  }
}

/// Impressions already counted while this shop screen is open.
final Set<int> _sentImp = <int>{};

/// Counts one impression when a sponsored card stays on screen for a second.
class _ImpressionTracker extends StatefulWidget {
  final int campaignId;
  final Widget child;
  const _ImpressionTracker({super.key, required this.campaignId, required this.child});

  @override
  State<_ImpressionTracker> createState() => _ImpressionTrackerState();
}

class _ImpressionTrackerState extends State<_ImpressionTracker> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    if (!_sentImp.contains(widget.campaignId)) {
      _t = Timer(const Duration(seconds: 1), () {
        _sentImp.add(widget.campaignId);
        EcomApi.adsTrack('imp', campaignId: widget.campaignId);
      });
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _ProductCard extends StatefulWidget {
  final AdModel ad;
  final VoidCallback onFav;
  final bool coupon;
  const _ProductCard({required this.ad, required this.onFav, this.coupon = false});

  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard> {
  /// A tap on a sponsored card is a click for its campaign.
  void _clk() {
    if (widget.ad.campaignId > 0) EcomApi.adsTrack('click', campaignId: widget.ad.campaignId);
  }

  @override
  Widget build(BuildContext context) {
    final AdModel a = widget.ad;
    final bool sold = a.isSold;
    final bool out = a.isShopProduct && a.stock < 1;
    final bool canBuy = !sold && !out;
    final double base = double.tryParse('${a.price ?? 0}') ?? 0;
    final bool deal = a.isDeal == 1 && a.dealPrice != null && base > 0;
    final int off = deal ? (((base - a.dealPrice!) / base) * 100).round() : 0;
    final String cur = a.currency ?? '\$';
    final Color theme = AppColorConstants.themeColor;

    return GestureDetector(
      onTap: () {
        _clk();
        Get.to(() => AdDetailScreen(a));
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColorConstants.cardColor,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.07),
                blurRadius: 10,
                offset: const Offset(0, 3))
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(
            aspectRatio: 1.05,
            child: Stack(fit: StackFit.expand, children: [
              a.images.isEmpty
                  ? Container(
                      color: Colors.grey.withValues(alpha: 0.15),
                      child: const Icon(Icons.shopping_bag_outlined, size: 36))
                  : CachedNetworkImage(
                      imageUrl: a.images.first,
                      fit: BoxFit.cover,
                      errorWidget: (c, u, e) => const Icon(Icons.broken_image),
                    ),
              Positioned(
                top: 8,
                left: 8,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (a.campaignId > 0) _tag('Sponsored', Colors.blueGrey),
                  if (off > 0) _tag('-$off%', Colors.red),
                  if (a.freeDelivery && canBuy) _tag('Free delivery', Colors.green),
                  if (widget.coupon && canBuy) _tag('Coupon', Colors.pink),
                  if (a.bestSeller) _tag('Best seller', Colors.purple) else if (a.isNew) _tag('New', Colors.blue),
                  if (a.featured == 1) _tag('Featured', Colors.amber, dark: true),
                  if (sold || out) _tag(sold ? 'Sold' : 'Out of stock', Colors.black87),
                ]),
              ),
              if (a.dealCountdown != null && canBuy)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    color: Colors.deepOrange.withValues(alpha: 0.92),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.timer_outlined, size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(a.dealCountdown!,
                          style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
              Positioned(
                top: 6,
                right: 6,
                child: GestureDetector(
                  onTap: () {
                    setState(() => a.isFavorite = a.isFavorite == 1 ? 0 : 1);
                    widget.onFav();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.9),
                        shape: BoxShape.circle),
                    child: Icon(
                        a.isFavorite == 1 ? Icons.favorite : Icons.favorite_border,
                        size: 18,
                        color: a.isFavorite == 1 ? Colors.red : Colors.grey[700]),
                  ),
                ),
              ),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text((a.title ?? '').trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600, height: 1.25)),
                const SizedBox(height: 5),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Flexible(
                      child: Text(a.hasRange ? a.priceRangeString : a.finalPriceString,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: a.hasRange ? 14 : 16,
                          fontWeight: FontWeight.w800,
                          color: theme))),
                  if (deal && !a.hasRange) ...[
                    const SizedBox(width: 6),
                    Text('$cur ${base.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                            decoration: TextDecoration.lineThrough)),
                  ],
                ]),
                if (a.ratingCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(children: [
                      RatingStars(a.ratingAvg, size: 12),
                      Text(' (${a.ratingCount})', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ]),
                  ),
                if (a.soldLabel != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(a.soldLabel!, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ),
                if (a.isShopProduct && canBuy && a.stock <= 5)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('Only ${a.stock} left',
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.deepOrange)),
                  ),
                const Spacer(),
                Row(children: [
                  if (a.isShopProduct && canBuy)
                    Container(
                      width: 34,
                      height: 34,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                          color: theme.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10)),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: Icon(Icons.add_shopping_cart, size: 18, color: theme),
                        onPressed: () async {
                          if (await EcomApi.cartAdd(a.id ?? 0)) {
                            AppUtil.showToast(message: 'Added to cart', isSuccess: true);
                          }
                        },
                      ),
                    ),
                  Expanded(
                    child: SizedBox(
                      height: 34,
                      child: ElevatedButton(
                        onPressed: !canBuy
                            ? null
                            : () {
                                _clk();
                                a.isShopProduct ? Get.to(() => CheckoutScreen(a)) : Get.to(() => AdDetailScreen(a));
                              },
                        style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor: theme,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                        child: Text(
                            !canBuy ? 'Unavailable' : a.isShopProduct ? 'Buy now' : 'View',
                            style: const TextStyle(color: Colors.white, fontSize: 13)),
                      ),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _tag(String t, Color c, {bool dark = false}) => Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(6)),
        child: Text(t,
            style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: dark ? Colors.black : Colors.white)),
      );
}
