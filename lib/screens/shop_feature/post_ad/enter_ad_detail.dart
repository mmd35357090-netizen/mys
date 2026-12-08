import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/model/shop_model/category.dart';
import 'package:foap/screens/shop_feature/post_ad/upload_product_images.dart';
import '../../../model/shop_model/ad_model.dart';
import '../../../api_handler/apis/ecom_api.dart';
import '../../marketplace/variants_screen.dart';
import '../../marketplace/seller_hub.dart';
import 'product_created_success.dart' show mpDraftVariants;

class EnterAdDetail extends StatefulWidget {
  final AdModel adModel;

  const EnterAdDetail(this.adModel, {super.key});

  @override
  State<EnterAdDetail> createState() => EnterAdDetailState();
}

class EnterAdDetailState extends State<EnterAdDetail> {
  TextEditingController title = TextEditingController();
  TextEditingController description = TextEditingController();
  TextEditingController price = TextEditingController();
  TextEditingController stock = TextEditingController();
  bool isVariable = false;
  bool editHasVariants = false;

  Future<void> _checkEditVariants() async {
    try {
      final r = await EcomApi.variants(widget.adModel.id ?? 0);
      final l = (r?['variants'] as List?) ?? [];
      if (mounted && l.isNotEmpty) setState(() => editHasVariants = true);
    } catch (_) {}
  }
  bool permsLoaded = false;
  bool canWallet = true;
  bool canCod = true;
  bool get isEdit => (widget.adModel.id ?? 0) > 0;

  Future<void> _loadPerms() async {
    try {
      final r = await EcomApi.sellerSetup();
      final p = r?['perms'];
      if (p is Map) {
        canWallet = p['wallet'] == true || p['wallet'] == 1;
        canCod = p['cod'] == true || p['cod'] == 1;
        if (!canWallet) widget.adModel.allowWallet = false;
        if (!canCod) widget.adModel.allowCod = false;
      }
    } catch (_) {}
    if (mounted) setState(() => permsLoaded = true);
  }

  int get _draftStock {
    int t = 0;
    for (final v in (mpDraftVariants?['variants'] as List? ?? []).whereType<Map>()) {
      t += int.tryParse('${v['stock']}') ?? 0;
    }
    return t;
  }

  Future<void> _openDraft() async {
    final r = await Navigator.of(context).push<Map>(MaterialPageRoute(
        builder: (_) => VariantsScreen(
            adId: 0,
            title: 'New product',
            draft: true,
            initial: mpDraftVariants,
            draftPrice: double.tryParse(widget.adModel.price ?? '') ?? 0)));
    if (r != null && mounted) {
      setState(() {
        mpDraftVariants = r;
        final t = _draftStock;
        widget.adModel.stock = t < 1 ? 1 : t;
      });
    }
  }
  TextEditingController feeInside = TextEditingController();
  TextEditingController feeOutside = TextEditingController();

  List<ShopCategoryModel> categories = [];

  String currency = "\$";

  @override
  void initState() {
    super.initState();
    fillForm();
    _loadPerms();
    if (isEdit) _checkEditVariants();
  }

  void fillForm() {
    title.text = widget.adModel.title ?? '';
    description.text = widget.adModel.description ?? '';
    price.text = widget.adModel.price == null ? '' : '${widget.adModel.price}';
    currency = widget.adModel.currency ?? '\$';
    stock.text = '${widget.adModel.stock}';
    mpDraftVariants = null;
    feeInside.text = widget.adModel.deliveryFeeInside == 0
        ? ''
        : '${widget.adModel.deliveryFeeInside}';
    feeOutside.text = widget.adModel.deliveryFeeOutside == 0
        ? ''
        : '${widget.adModel.deliveryFeeOutside}';
  }

  InputDecoration _dec(String label, {String? hint, String? prefix}) => InputDecoration(
        labelText: label,
        hintText: hint,
        prefixText: prefix,
        filled: true,
        fillColor: AppColorConstants.backgroundColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.3))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppColorConstants.themeColor, width: 1.5)),
      );

  Widget numberField(TextEditingController c, String label, String hint,
      ValueChanged<String> onChanged, {String? prefix}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: onChanged,
        decoration: _dec(label, hint: hint, prefix: prefix),
      ),
    );
  }

  Widget _section(String title, IconData icon, String? sub, List<Widget> kids) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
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
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: AppColorConstants.themeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 20, color: AppColorConstants.themeColor)),
          const SizedBox(width: 10),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            if (sub != null)
              Text(sub, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ])),
        ]),
        const SizedBox(height: 14),
        ...kids,
      ]),
    );
  }

  Widget _payTile(String title, String sub, bool allowed, bool value, ValueChanged<bool> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: AppColorConstants.backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.25))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
              if (!allowed) ...[
                const SizedBox(width: 6),
                const Icon(Icons.lock_outline, size: 16, color: Colors.orange),
              ],
            ]),
            Text(sub, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ])),
          Switch(value: allowed && value, onChanged: allowed ? onChanged : null),
        ]),
        if (!allowed) ...[
          const SizedBox(height: 6),
          Text('Not included in your current plan. Upgrade your plan to accept $title.',
              style: const TextStyle(fontSize: 12, color: Colors.orange)),
          TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 30)),
              onPressed: () => Get.to(() => const SellerHub(standalone: true)),
              child: const Text('Upgrade plan')),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).requestFocus(FocusNode()),
        child: Column(children: [
          backNavigationBar(title: isEdit ? 'Edit product' : enterProductDetailString.tr),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
              _section('Basic information', Icons.edit_note, 'Name and describe your product', [
                TextField(
                    controller: title,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (v) => widget.adModel.title = v,
                    decoration: _dec('Title', hint: 'e.g. Cotton T-shirt')),
                const SizedBox(height: 4),
                TextField(
                    controller: description,
                    minLines: 4,
                    maxLines: 8,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (v) => widget.adModel.description = v,
                    decoration: _dec('Description', hint: 'Materials, features, what is included...')),
              ]),
              _section('Price', Icons.sell_outlined, 'Variants without their own price use this', [
                AppPriceTextField(
                  hintText: enterPriceString.tr,
                  controller: price,
                  currency: currency,
                  onChanged: (value) => widget.adModel.price = value,
                  currencyValueChanged: (value) {
                    currency = value;
                    widget.adModel.currency = value;
                  },
                ),
              ]),
              _section('Stock & options', Icons.inventory_2_outlined,
                  isEdit ? 'Update stock or manage variants' : 'Simple product or colour / size variants', [
                if (!isEdit) ...[
                  DropdownButtonFormField<bool>(
                    value: isVariable,
                    decoration: _dec('Product type'),
                    items: const [
                      DropdownMenuItem(value: false, child: Text('Simple product')),
                      DropdownMenuItem(value: true, child: Text('Variable product (colour, size...)')),
                    ],
                    onChanged: (v) {
                      setState(() => isVariable = v ?? false);
                      if (isVariable && mpDraftVariants == null) _openDraft();
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                if (isEdit && editHasVariants)
                  const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text('Stock is set for each colour / size. Use "Manage colour / size variants" below to change it.',
                          style: TextStyle(fontSize: 13, color: Colors.grey)))
                else if (!isVariable)
                  numberField(stock, 'Quantity in stock', '1', (v) {
                    widget.adModel.stock = int.tryParse(v) ?? 0;
                  })
                else
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                        color: AppColorConstants.themeColor.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(12)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                          mpDraftVariants == null
                              ? 'No options added yet'
                              : '${(mpDraftVariants!['variants'] as List).length} variants  •  total stock $_draftStock',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      const Text('Each colour / size gets its own stock, price and photo.',
                          style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 10),
                      SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                              onPressed: _openDraft,
                              icon: const Icon(Icons.tune),
                              label: Text(mpDraftVariants == null
                                  ? 'Set up options & variants'
                                  : 'Edit options & variants'))),
                    ]),
                  ),
                if (isEdit) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => VariantsScreen(
                                  adId: widget.adModel.id ?? 0,
                                  title: widget.adModel.title ?? 'Product'))),
                          icon: const Icon(Icons.tune),
                          label: const Text('Manage colour / size variants'))),
                ],
              ]),
              _section('Delivery charges', Icons.local_shipping_outlined, 'Leave blank for free delivery', [
                numberField(feeInside, 'Inside your city', '0', (v) {
                  widget.adModel.deliveryFeeInside = double.tryParse(v) ?? 0;
                }, prefix: '\$ '),
                numberField(feeOutside, 'Outside your city', '0', (v) {
                  widget.adModel.deliveryFeeOutside = double.tryParse(v) ?? 0;
                }, prefix: '\$ '),
              ]),
              _section('Payment methods', Icons.payments_outlined, 'What buyers can use for this product', [
                if (!permsLoaded)
                  const Padding(
                      padding: EdgeInsets.all(8),
                      child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))))
                else ...[
                  _payTile('Wallet payment', 'Paid from buyer wallet, held safely until delivery', canWallet,
                      widget.adModel.allowWallet, (v) => setState(() => widget.adModel.allowWallet = v)),
                  _payTile('Cash on delivery', 'Buyer pays when the order arrives', canCod,
                      widget.adModel.allowCod, (v) => setState(() => widget.adModel.allowCod = v)),
                ],
              ]),
            ]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: AppThemeButton(text: nextString.tr, onPress: nextBtnClicked),
            ),
          ),
        ]),
      ),
    );
  }

  void nextBtnClicked() {
    if (!isVariable && !isEdit) {
      mpDraftVariants = null;
      widget.adModel.stock = int.tryParse(stock.text.trim()) ?? widget.adModel.stock;
    }
    if (isVariable && (mpDraftVariants == null || _draftStock < 1)) {
      AppUtil.showToast(
          message: 'Add your options and at least 1 item of stock for the variants.',
          isSuccess: false);
    } else if (widget.adModel.categoryId == null) {
      AppUtil.showToast(message: selectAdTypeString, isSuccess: false);
    } else if (widget.adModel.title == null) {
      AppUtil.showToast(message: enterTitleString, isSuccess: false);
    } else if (widget.adModel.description == null) {
      AppUtil.showToast(message: enterDescriptionString, isSuccess: false);
    } else if (widget.adModel.price == null) {
      AppUtil.showToast(message: enterPriceString, isSuccess: false);
    } else if ((double.tryParse(widget.adModel.price ?? '') ?? 0) <= 0) {
      AppUtil.showToast(message: 'Enter a price above 0', isSuccess: false);
    } else if (!(isEdit && editHasVariants) && widget.adModel.stock < 1) {
      AppUtil.showToast(
          message: 'Stock must be at least 1', isSuccess: false);
    } else if (!widget.adModel.allowWallet && !widget.adModel.allowCod) {
      AppUtil.showToast(
          message: (!canWallet && !canCod)
              ? 'Your plan has no payment method. Please upgrade your plan.'
              : 'Accept at least one payment method',
          isSuccess: false);
    } else {
      widget.adModel.currency = currency;
      Get.to(() => UploadProductImages(widget.adModel));
    }
  }

  void openBottomSheet(Widget child) {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(20),
          ),
        ),
        clipBehavior: Clip.antiAliasWithSaveLayer,
        builder: (BuildContext bc) {
          return child;
        });
  }
}
