import '../../../api_handler/apis/post_api.dart';
import '../../../controllers/home/home_controller.dart';
import '../../../helper/enum.dart';
import '../../../helper/enum_linking.dart';
import '../../../helper/imports/common_import.dart';

class ProductCreatedSuccess extends StatefulWidget {
  final int productId;

  const ProductCreatedSuccess({super.key, required this.productId});

  @override
  State<ProductCreatedSuccess> createState() => _ProductCreatedSuccessState();
}

class _ProductCreatedSuccessState extends State<ProductCreatedSuccess> {
  bool _sharing = false;
  bool _shared = false;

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
          BodyLargeText(productAddedSuccessfullyString.tr),
          const SizedBox(height: 40),
          AppThemeButton(
              text: _shared
                  ? postedString.tr
                  : _sharing
                      ? loadingString.tr
                      : shareToFeedString.tr,
              onPress: (_sharing || _shared) ? () {} : _share),
          const SizedBox(height: 20),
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
