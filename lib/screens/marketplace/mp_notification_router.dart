import 'package:foap/helper/imports/common_import.dart';
import 'order_detail.dart';
import 'seller_hub.dart';
import 'store_screen.dart';

/// Opens the right screen for a marketplace notification.
/// 60 = order (reference is the order id), 61 = product (product id), 62 = seller account (seller id).
Future<void> openMarketplaceNotification(int type, int refId) async {
  try {
    if (type == 60 && refId > 0) {
      Get.to(() => OrderDetailScreen(refId));
    } else if (type == 61 && refId > 0) {
      await openProductById(refId);
    } else {
      Get.to(() => const SellerHub(standalone: true));
    }
  } catch (_) {}
}
