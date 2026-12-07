import '../../../api_handler/apis/post_api.dart';
import '../../../controllers/home/home_controller.dart';
import '../../../helper/enum.dart';
import '../../../helper/enum_linking.dart';
import '../../../helper/imports/common_import.dart';
import '../../../api_handler/apis/ecom_api.dart';
import '../../marketplace/variants_screen.dart';

/// Variants filled on the product-detail step; saved right after the product is created.
Map? mpDraftVariants;

class ProductCreatedSuccess extends StatefulWidget {
  final int productId;

  const ProductCreatedSuccess({super.key, required this.productId});

  @override
  State<ProductCreatedSuccess> createState() => _ProductCreatedSuccessState();
}

class _ProductCreatedSuccessState extends State<ProductCreatedSuccess> {
  bool _sharing = false;
  bool _shared = false;
  bool _live = false; // true only when the product is already approved

  @override
  void initState() {
    super.initState();
    _checkStatus();
    if (mpDraftVariants != null) {
      final d = mpDraftVariants!;
      mpDraftVariants = null;
      _saveDraft(d);
    }
  }

  Future<void> _saveDraft(Map d) async {
    try {
      final res = await EcomApi.variantsSave({
        'ad_id': widget.productId,
        'options': d['options'],
        'variants': d['variants'],
        'default_key': d['default_key'] ?? '',
        'size_guide': d['size_guide'] ?? ''
      });
      if (res == null) {
        AppUtil.showToast(
            message: 'Variants were not saved. Tap Add colour / size variants to try again.',
            isSuccess: false);
      }
    } catch (_) {}
  }

  void _openVariants() {
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => VariantsScreen(adId: widget.productId, title: 'Product')));
  }

  Future<void> _checkStatus() async {
    try {
      final st = await EcomApi.adStatus(widget.productId);
      if (mounted && st == 10) setState(() => _live = true);
    } catch (_) {}
  }

  void _goHome() {
    Get.until((route) => route.isFirst);
  }

  /// Posts the product to the feed once, then returns to the home feed.
  Future<void> _share() async {
    if (_sharing || _shared) return; // never post twice
    setState(() => _sharing = true);
    await PostApi.addPost(
        postType: PostCategory.basic,
        postContentType: PostContentType.classified,
        contentRefId: widget.productId,
        isPaidContent: false,
        title: '',
        gallery: [],
        allowComments: true,
        hashTag: '',
        mentions: '',
        location: null,
        competitionId: null,
        clubId: null,
        audioId: null,
        audioStartTime: null,
        audioEndTime: null,
        resultCallback: (postId) {
          if (!mounted) return;
          if (postId != null) {
            _shared = true;
            try {
              final HomeController home = Get.find();
              home.getPosts(callback: () {});
            } catch (_) {}
            AppUtil.showToast(message: postedString.tr, isSuccess: true);
            _goHome();
          } else {
            AppUtil.showToast(
                message: pleaseTryAgainString.tr, isSuccess: false);
          }
        });
    if (mounted) setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          BodyLargeText(_live
              ? productAddedSuccessfullyString.tr
              : 'Submitted for review'),
          if (!_live) ...[
            const SizedBox(height: 10),
            const Text(
                'Your product will go live in the marketplace once the admin approves it. You will get a notification.',
                textAlign: TextAlign.center),
          ],
          const SizedBox(height: 24),
          AppThemeBorderButton(
              text: 'Manage colour / size variants', onPress: _openVariants),
          const SizedBox(height: 24),
          if (_live)
          AppThemeButton(
              text: _shared
                  ? postedString.tr
                  : _sharing
                      ? loadingString.tr
                      : shareToFeedString.tr,
              onPress: (_sharing || _shared) ? () {} : _share),
          if (_live) const SizedBox(height: 20),
          AppThemeBorderButton(
              text: addMoreProductsString.tr,
              onPress: () {
                Get.close(6);
              })
        ],
      ).hp(DesignConstants.horizontalPadding),
    );
  }
}
