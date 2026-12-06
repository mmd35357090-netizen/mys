import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/model/shop_model/category.dart';
import 'package:foap/screens/shop_feature/post_ad/upload_product_images.dart';
import '../../../model/shop_model/ad_model.dart';
import '../../marketplace/variants_screen.dart';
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

  Widget numberField(TextEditingController c, String label, String hint,
      ValueChanged<String> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: onChanged,
        decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: GestureDetector(
        onTap: () {
          FocusScope.of(context).requestFocus(FocusNode());
        },
        child: Column(
          children: [
            backNavigationBar(title: enterProductDetailString.tr),
            Expanded(
              child: SingleChildScrollView(
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(
                              height: 25,
                            ),
                            // AppTextField(
                            //   label: 'Brand',
                            //   hintText: 'Enter brand name',
                            //   controller: brandTF,
                            //   onChanged: (value) {
                            //     widget.adModel.brandName = value;
                            //   },
                            // ).bP16,
                            AppTextField(
                              label: titleString.tr,
                              hintText: enterTitleString.tr,
                              controller: title,
                              onChanged: (value) {
                                widget.adModel.title = value;
                              },
                            ).bP16,
                            AppTextField(
                              label: descriptionString.tr,
                              hintText: enterDescriptionString.tr,
                              controller: description,
                              maxLines: 100,
                              onChanged: (value) {
                                widget.adModel.description = value;
                              },
                            ).bP16,
                            BodyExtraSmallText(
                              priceString.tr,
                              color: AppColorConstants.subHeadingTextColor,
                              weight: TextWeight.semiBold,
                            ).bP8,
                            AppPriceTextField(
                              hintText: enterPriceString.tr,
                              controller: price,
                              currency: currency,
                              onChanged: (value) {
                                widget.adModel.price = value;
                              },
                              currencyValueChanged: (value) {
                                currency = value;
                                widget.adModel.currency = value;
                              },
                            ),
                            const SizedBox(height: 16),
                            const Text('Stock & delivery',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<bool>(
                              value: isVariable,
                              decoration: const InputDecoration(
                                  labelText: 'Product type',
                                  border: OutlineInputBorder()),
                              items: const [
                                DropdownMenuItem(
                                    value: false, child: Text('Simple product')),
                                DropdownMenuItem(
                                    value: true,
                                    child: Text('Variable product (colour, size...)')),
                              ],
                              onChanged: (v) {
                                setState(() => isVariable = v ?? false);
                                if (isVariable && mpDraftVariants == null) {
                                  _openDraft();
                                }
                              },
                            ),
                            const SizedBox(height: 10),
                            if (!isVariable)
                              numberField(stock, 'Quantity in stock', '1', (v) {
                                widget.adModel.stock = int.tryParse(v) ?? 0;
                              })
                            else
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                    border: Border.all(color: Colors.grey.shade400),
                                    borderRadius: BorderRadius.circular(10)),
                                child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          mpDraftVariants == null
                                              ? 'No options added yet.'
                                              : '${(mpDraftVariants!['variants'] as List).length} variants, total stock $_draftStock',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 4),
                                      const Text(
                                          'Each colour / size gets its own stock, price and photo. A variant without its own price uses the price above.',
                                          style: TextStyle(fontSize: 12)),
                                      TextButton(
                                          onPressed: _openDraft,
                                          child: Text(mpDraftVariants == null
                                              ? 'Set up options & variants'
                                              : 'Edit options & variants')),
                                    ]),
                              ),
                            numberField(feeInside,
                                'Delivery charge inside your city (\$)', '0',
                                (v) {
                              widget.adModel.deliveryFeeInside =
                                  double.tryParse(v) ?? 0;
                            }),
                            numberField(feeOutside,
                                'Delivery charge outside your city (\$)', '0',
                                (v) {
                              widget.adModel.deliveryFeeOutside =
                                  double.tryParse(v) ?? 0;
                            }),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Accept wallet payment'),
                              value: widget.adModel.allowWallet,
                              onChanged: (v) =>
                                  setState(() => widget.adModel.allowWallet = v),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Accept cash on delivery'),
                              value: widget.adModel.allowCod,
                              onChanged: (v) =>
                                  setState(() => widget.adModel.allowCod = v),
                            ),
                            SizedBox(height: Get.height * 0.2),
                          ]),
                    ),
                    Positioned(
                        bottom: 20,
                        left: 0,
                        right: 0,
                        child: AppThemeButton(
                          text: nextString.tr,
                          onPress: () {
                            nextBtnClicked();
                          },
                        ))
                  ],
                ),
              ).hp(DesignConstants.horizontalPadding),
            ),
          ],
        ),
      ),
    );
  }

  void nextBtnClicked() {
    if (!isVariable) {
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
    } else if (widget.adModel.stock < 1) {
      AppUtil.showToast(
          message: 'Stock must be at least 1', isSuccess: false);
    } else if (!widget.adModel.allowWallet && !widget.adModel.allowCod) {
      AppUtil.showToast(
          message: 'Accept at least one payment method', isSuccess: false);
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
