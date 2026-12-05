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

  @override
  void initState() {
    super.initState();
    _loadVariants().then((_) => _loadQuote());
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
    });
  }

  Future<void> _loadQuote() async {
    final a = widget.adModel;
    if (a.stock < 1 || (a.id ?? 0) == 0 || _notLive(a)) return;
    final sv = _selVariant;
    if (_hasVariants && sv == null) return;
    final r = await EcomApi.quote({'ad_id': a.id, 'qty': 1, 'variant_id': sv != null ? mpInt(sv['id']) : 0}, toast: false);
    if (mounted && r != null) setState(() => _quote = r);
  }

  List<Widget> _variantPicker() {
    final sv = _selVariant;
    return [
      for (final o in _vOptions) ...[
        Text('${o['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final v in (o['values'] as List? ?? []))
            ChoiceChip(
                label: Text('$v'),
                selected: _picked['${o['name']}'] == '$v',
                onSelected: (_) {
                  setState(() {
                    _picked['${o['name']}'] = '$v';
                    _quote = null;
                  });
                  _loadQuote();
                }),
        ]),
        const SizedBox(height: 10),
      ],
      if (sv != null)
        Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              if ('${sv['image_url'] ?? ''}'.isNotEmpty)
                Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network('${sv['image_url']}', width: 52, height: 52, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox(width: 52, height: 52)))),
              Text('\$${mpNum(sv['price']).toStringAsFixed(2)}',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColorConstants.themeColor)),
            ]))
      else
        const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('Choose your options to continue.', style: TextStyle(color: Colors.grey))),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        backgroundColor: AppColorConstants.backgroundColor,
        body: Column(
          children: [
            const SizedBox(
              height: 25,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                    onTap: () => Get.back(),
                    child: Icon(Icons.arrow_back_ios,
                        color: AppColorConstants.themeColor)),
                Row(
                  children: [
                    InkWell(
                        onTap: () => Scaffold.of(context).openDrawer(),
                        child: Container(
                          height: 50,
                          color: Colors.grey.withValues(alpha: 0.1),
                          child: IconButton(
                              onPressed: () {
                                favBtnClicked();
                              },
                              icon: Icon(Icons.favorite,
                                  color: widget.adModel.isFavorite == 1
                                      ? AppColorConstants.themeColor
                                      : Colors.grey.withValues(alpha: 0.5))),
                        ).round(10)),
                  ],
                ),
              ],
            ).p(DesignConstants.horizontalPadding),
            Expanded(
              child: SingleChildScrollView(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    (widget.adModel.images).isNotEmpty
                        ? addCarousalView()
                        : Container(),
                    widget.adModel.isDeal == 1
                        ? Container(
                            color: AppColorConstants.red,
                            width: 170,
                            height: 40,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.local_offer,
                                  color: AppColorConstants.backgroundColor,
                                  size: 20,
                                ).rP4,
                                BodyLargeText(
                                  widget.adModel.actualPriceString,
                                  color: AppColorConstants.subHeadingTextColor,
                                ).rP16,
                                BodyLargeText(
                                  widget.adModel.dealPriceString,
                                  color: AppColorConstants.themeColor,
                                ).rP4
                              ],
                            ).hP16,
                          ).round(5).hP16.tP16
                        : Center(
                            child: BodyLargeText(
                              ' ${widget.adModel.currency!} ${widget.adModel.price!}',
                              weight: TextWeight.bold,
                            ),
                          ),
                    widget.adModel.featured == 1
                        ? Container(
                            width: 120,
                            color: Colors.yellow,
                            child: Center(
                                child: BodyLargeText(
                              'Featured',
                              weight: TextWeight.bold,
                            )).p8,
                          ).hP16.tP16
                        : Container(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BodyLargeText(widget.adModel.title!,
                                weight: TextWeight.bold)
                            .vP16,
                        // Row(
                        //   children: [
                        //     Icon(Icons.location_on,
                        //             color: AppColorConstants.themeColor,
                        //             size: 18)
                        //         .rP4,
                        //     BodySmallText(
                        //       widget.adModel.locations!.customLocation!,
                        //     ),
                        //   ],
                        // ).bp(15),
                        BodyLargeText(
                          aboutString.tr,
                          weight: TextWeight.bold,
                          color: AppColorConstants.mainTextColor,
                        ).vP16,
                        BodySmallText(
                          widget.adModel.description!,
                        ).bp(10),
                        BodyLargeText(
                          addressString.tr,
                          weight: TextWeight.bold,
                          color: AppColorConstants.mainTextColor,
                        ).vP16,
                        BodySmallText(
                          widget.adModel.locations?.customLocation ?? '',
                        ).bp(10)
                      ],
                    ).hp(25),
                    if (widget.adModel.isShopProduct) buyBox(),
                    if (widget.adModel.isShopProduct && widget.adModel.sellerId > 0)
                      Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 25),
                          child: OutlinedButton.icon(
                              onPressed: () => Get.to(() => StoreScreen(widget.adModel.sellerId)),
                              icon: const Icon(Icons.storefront_outlined),
                              label: const Text('Visit seller store'))),
                    if (widget.adModel.isShopProduct && widget.adModel.id != null)
                      ReviewsBlock(adId: widget.adModel.id!),
                    GestureDetector(
                            onTap: () => {
                                  Get.to(() => OtherUserProfile(
                                        user: widget.adModel.user!,
                                        userId: widget.adModel.user!.id,
                                      ))
                                },
                            child: Container(
                              color: Colors.grey.withValues(alpha: 0.1),
                              height: 110,
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                BodyLargeText(
                                                  sellerString.tr,
                                                  weight: TextWeight.bold,
                                                  color: AppColorConstants
                                                      .themeColor,
                                                ),
                                                const SizedBox(height: 15),
                                                BodyLargeText(
                                                  widget.adModel.user!.name!,
                                                  weight: TextWeight.bold,
                                                ),
                                                const SizedBox(height: 5),
                                                BodySmallText(
                                                  viewProfileString.tr,
                                                )
                                              ]),
                                          Container(
                                            height: 50,
                                            color: AppColorConstants.cardColor,
                                            child: Row(
                                              children: [
                                                IconButton(
                                                    onPressed: () {
                                                      _chatDetailController
                                                          .getChatRoomWithUser(
                                                              userId: widget
                                                                  .adModel
                                                                  .user!
                                                                  .id,
                                                              callback: (room) =>
                                                                  Get.to(() =>
                                                                      ChatDetail(
                                                                          chatRoom:
                                                                              room)));
                                                    },
                                                    icon: Icon(Icons.chat,
                                                        color: AppColorConstants
                                                            .themeColor)),
                                              ],
                                            ),
                                          ).round(10)
                                        ],
                                      ).hP16,
                                    )
                                  ]),
                            ).round(10).hp(25))
                        .vp(50),
                  ])),
            ),
          ],
        ));
  }

  addInfoView(String header, String infoValue) {
    return Container(
      color: Colors.grey.withValues(alpha: 0.1),
      height: 65,
      child: Center(
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Icon(Icons.person,
                  color: AppColorConstants.themeColor.withValues(alpha: 0.8))
              .rP8,
          Flexible(child: BodySmallText(infoValue, maxLines: 1)),
        ]),
      ).hP16.vP8,
    ).round(10).bP8;
  }

  addUtilityView(String icon, String header, String infoValue) {
    return Container(
      color: Colors.grey.withValues(alpha: 0.1),
      height: 65,
      child: Center(
        child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.person,
                          color: AppColorConstants.themeColor.withValues(alpha: 0.8))
                      .rP8,
                  BodySmallText(
                    header,
                    maxLines: 1,
                  )
                ],
              ),
              Flexible(
                  child: BodySmallText(
                infoValue,
                maxLines: 1,
                color: AppColorConstants.subHeadingTextColor,
              )),
            ]),
      ).hP16.vP8,
    ).round(10).bP8;
  }

  Widget addCarousalView() {
    return Column(children: [
      WKCarouselSlider(
        items: (widget.adModel.images)
            .map((item) => InkWell(
                  onTap: () async {
                    Get.to(() => EnlargeImageViewScreen(item));
                  },
                  child: SizedBox(
                      width: Get.width,
                      child: CachedNetworkImage(
                        imageUrl: item,
                        fit: BoxFit.fitWidth,
                        width: double.infinity,
                        placeholder: (context, url) =>
                            AppUtil.addProgressIndicator(),
                        errorWidget: (context, url, error) =>
                            const Icon(Icons.error),
                      )).round(15).hP16,
                ))
            .toList(),
          enlargeCenterPage: false,
          enableInfiniteScroll: false,
          viewportFraction: 1,
          height: 180,
          onPageChanged: (index) {
            setState(() {
              _current = index;
            });
          }
      ),
      (widget.adModel.images).length > 1
          ? SizedBox(
              width: Get.width,
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Row(
                    children: (widget.adModel.images)
                        .asMap()
                        .map((index, element) => MapEntry(
                            index,
                            Container(
                              width: 8.0,
                              height: 8.0,
                              margin: const EdgeInsets.symmetric(
                                  vertical: 20.0, horizontal: 2.0),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _current == index
                                    ? AppColorConstants.themeColor
                                    : const Color.fromRGBO(0, 0, 0, 0.2),
                              ),
                            )))
                        .values
                        .toList()),
              ]),
            )
          : const SizedBox(height: 25),
    ]);
  }

  /// Shop product that the admin has not approved (yet).
  bool _notLive(AdModel a) => a.isShopProduct && a.status != null && a.status != 10;

  Widget _reviewBanner(AdModel a) {
    final rejected = a.status == 2;
    final c = rejected ? Colors.red : Colors.orange;
    final note = (a.reviewNote ?? '').trim();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 25, vertical: 12),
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

  Widget buyBox() {
    final a = widget.adModel;
    if (_notLive(a)) return _reviewBanner(a);
    final sv = _selVariant;
    final hv = _hasVariants;
    final out = hv ? (sv != null ? mpInt(sv['stock']) < 1 : a.stock < 1) : a.stock < 1;
    final q = _quote;
    final groups = (q?['groups'] as List?)?.whereType<Map>().toList() ?? [];
    final g = groups.isNotEmpty ? groups.first : null;
    final blocked = q != null && (q['deliverable'] == 0 || q['deliverable'] == false);
    // payment methods: from the seller's offer when known, otherwise from the product flags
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
        delivery = 'Delivery: ' + opts.map((o) => '${o['name']}').join(' · ') + ' (from \$${fees.first.toStringAsFixed(2)})';
      } else {
        delivery = 'Delivery: \$${(double.tryParse('${g['legacy_fee']}') ?? 0).toStringAsFixed(2)}';
      }
    } else {
      delivery = 'Delivery: \$${a.deliveryFeeInside.toStringAsFixed(2)} inside city · \$${a.deliveryFeeOutside.toStringAsFixed(2)} outside';
    }
    final disabled = out || blocked || (hv && sv == null);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 25, vertical: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (hv) ..._variantPicker(),
        Text(out ? 'Out of stock' : 'In stock: ${sv != null ? mpInt(sv['stock']) : a.stock}',
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: out ? Colors.red : Colors.green)),
        const SizedBox(height: 6),
        if (blocked)
          Text('${g?['reason'] ?? 'This product can not be delivered to your address.'}',
              style: const TextStyle(color: Colors.red))
        else ...[
          Text(delivery),
          if (pays.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Pay with: ${pays.join(' · ')}'),
          ],
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton(
            onPressed: disabled ? null : () => Get.to(() => CheckoutScreen(a, variant: sv)),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColorConstants.themeColor,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            child: const Text('Buy now',
                style: TextStyle(color: Colors.white)),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 46,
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
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Add to cart'),
            style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          ),
        ),
      ]),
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
