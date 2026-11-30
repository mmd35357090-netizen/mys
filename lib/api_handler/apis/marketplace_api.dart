import 'package:foap/api_handler/api_wrapper.dart';
import 'package:foap/helper/imports/common_import.dart';

/// Marketplace (seller + buyer) calls. Every method returns the response data map, or null after
/// showing the server's message as a toast.
class MarketplaceApi {
  static String _message(ApiResponse? r) {
    try {
      if (r?.message != null && r!.message!.isNotEmpty) return r.message!;
      final d = r?.data;
      if (d is Map && d['errors'] is Map) {
        final m = d['errors']['message'];
        if (m is List && m.isNotEmpty) return '${m.first}';
        final first = (d['errors'] as Map).values.first;
        if (first is List && first.isNotEmpty) return '${first.first}';
      }
    } catch (_) {}
    return 'Something went wrong. Please try again.';
  }

  static Future<Map<String, dynamic>?> _get(String url,
      {bool toastOnError = true}) async {
    try {
      final r = await ApiWrapper().getApi(url: url);
      if (r?.success == true && r!.data is Map) {
        return Map<String, dynamic>.from(r.data);
      }
      if (toastOnError) {
        AppUtil.showToast(message: _message(r), isSuccess: false);
      }
    } catch (e) {
      if (toastOnError) {
        AppUtil.showToast(message: 'Network error', isSuccess: false);
      }
    }
    return null;
  }

  static Future<Map<String, dynamic>?> _post(String url, Map param) async {
    Loader.show();
    try {
      final r = await ApiWrapper().postApi(url: url, param: param);
      Loader.dismiss();
      if (r?.success == true && r!.data is Map) {
        return Map<String, dynamic>.from(r.data);
      }
      AppUtil.showToast(message: _message(r), isSuccess: false);
    } catch (e) {
      Loader.dismiss();
      AppUtil.showToast(message: 'Network error', isSuccess: false);
    }
    return null;
  }

  // ---------------------------------------------------------------- seller
  static Future<Map<String, dynamic>?> sellerMe() => _get('sellers/me');

  static Future<Map<String, dynamic>?> plans() => _get('sellers/plans');

  static Future<Map<String, dynamic>?> apply(Map param) =>
      _post('sellers/apply', param);

  static Future<Map<String, dynamic>?> subscribe(int planId) =>
      _post('sellers/subscribe', {'plan_id': planId});

  static Future<Map<String, dynamic>?> sellerProducts(int page) =>
      _get('sellers/products?page=$page');

  static Future<Map<String, dynamic>?> sellerOrders(int status, int page) =>
      _get('sellers/orders?status=$status&page=$page');

  static Future<Map<String, dynamic>?> sellerOrderAction(
          int orderId, String action,
          {String? courier, String? trackingNo, String? reason}) =>
      _post('sellers/order-action', {
        'order_id': orderId,
        'action': action,
        'courier': courier ?? '',
        'tracking_no': trackingNo ?? '',
        'reason': reason ?? '',
      });

  // ---------------------------------------------------------------- buyer
  static Future<Map<String, dynamic>?> checkout(Map param) =>
      _post('shop-orders/checkout', param);

  static Future<Map<String, dynamic>?> myOrders(int page) =>
      _get('shop-orders/my?page=$page');

  static Future<Map<String, dynamic>?> orderDetail(int id) =>
      _get('shop-orders/detail?id=$id');

  static Future<Map<String, dynamic>?> buyerAction(int orderId, String action,
          {String? reason}) =>
      _post('shop-orders/buyer-action',
          {'order_id': orderId, 'action': action, 'reason': reason ?? ''});
}
