import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/helper/imports/models.dart';
import 'package:foap/model/shop_model/ad_model.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:foap/screens/marketplace/checkout_screen.dart';
import 'package:foap/screens/shop_feature/home/ad_detail_screen.dart';

/// Product shown in the feed as a product card: photo, title, price,
/// stock and an "Order now" button (instead of looking like a plain post).
class ClassifiedProductPostTile extends StatelessWidget {
  final PostModel post;
  final bool isResharedPost;

  const ClassifiedProductPostTile(
      {super.key, required this.post, required this.isResharedPost});

  @override
  Widget build(BuildContext context) {
    final AdModel? p = post.product;
    if (p == null) return const SizedBox.shrink();
    final bool unavailable = p.isSold || p.isDeleted == true;
    final bool out = p.isShopProduct && p.stock < 1;
    final bool canOrder = !unavailable && !out;
    final String title = (p.title ?? '').trim();

    void open() => Get.to(() => AdDetailScreen(p));
    void order() {
      if (p.isShopProduct) {
        Get.to(() => CheckoutScreen(p));
      } else {
        open();
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColorConstants.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColorConstants.dividerColor.withValues(alpha: 0.5),
            width: 0.6),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: open,
            child: Stack(
              children: [
                p.images.isEmpty
                    ? Container(
                        height: 220,
                        width: double.infinity,
                        color: Colors.grey.withValues(alpha: 0.15),
                        child: const Icon(Icons.shopping_bag_outlined,
                            size: 48))
                    : CachedNetworkImage(
                        imageUrl: p.images.first,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 260,
                      ),
                if (unavailable || out)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(8)),
                      child: Text(unavailable ? 'Sold' : 'Out of stock',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title.isNotEmpty)
                  BodyLargeText(title,
                      weight: TextWeight.semiBold, maxLines: 2),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Heading5Text(p.finalPriceString,
                        weight: TextWeight.bold,
                        color: AppColorConstants.themeColor),
                    const Spacer(),
                    if (p.isShopProduct && !out && !unavailable)
                      BodySmallText('In stock: ${p.stock}',
                          color: AppColorConstants.subHeadingTextColor),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: ElevatedButton(
                    onPressed: canOrder ? order : null,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColorConstants.themeColor,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10))),
                    child: Text(canOrder ? 'Order now' : 'Not available',
                        style: const TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
