import 'package:foap/api_handler/api_wrapper.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/model/shop_model/ad_model.dart';

/// Number shown on the cart badge.
final RxInt ecomCartCount = 0.obs;

/// E-commerce calls (cart, addresses, coupon, checkout, reviews, store, timeline).
/// Every method returns the response data map, or null after toasting the server's message.
class EcomApi {
  static const String _b = 'shop-extra/';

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
    } catch (_) {
      if (toastOnError) {
        AppUtil.showToast(message: 'Network error', isSuccess: false);
      }
    }
    return null;
  }

  static Future<Map<String, dynamic>?> _post(String url, Map param,
      {bool loader = true, bool toast = true}) async {
    if (loader) Loader.show();
    try {
      final r = await ApiWrapper().postApi(url: url, param: param);
      if (loader) Loader.dismiss();
      if (r?.success == true && r!.data is Map) {
        return Map<String, dynamic>.from(r.data);
      }
      if (toast) AppUtil.showToast(message: _message(r), isSuccess: false);
    } catch (_) {
      if (loader) Loader.dismiss();
      if (toast) AppUtil.showToast(message: 'Network error', isSuccess: false);
    }
    return null;
  }

  static void _count(Map<String, dynamic>? r) {
    if (r != null && r['cart_count'] != null) {
      ecomCartCount.value = int.tryParse('${r['cart_count']}') ?? 0;
    }
  }

  // ------------------------------------------------------------ cart
  static Future<void> refreshCartCount() async {
    _count(await _get('${_b}cart-count', toastOnError: false));
  }

  static Future<Map<String, dynamic>?> cart() async {
    final r = await _get('${_b}cart');
    if (r != null) ecomCartCount.value = int.tryParse('${r['count']}') ?? 0;
    return r;
  }

  static Future<bool> cartAdd(int adId, {int qty = 1, int variantId = 0}) async {
    final r = await _post('${_b}cart-add', {'ad_id': adId, 'qty': qty, 'variant_id': variantId});
    _count(r);
    return r != null;
  }

  static Future<bool> cartUpdate(int adId, int qty, {int variantId = 0}) async {
    final r = await _post('${_b}cart-update', {'ad_id': adId, 'qty': qty, 'variant_id': variantId}, loader: false);
    _count(r);
    return r != null;
  }

  static Future<bool> cartRemove(int adId, {int variantId = 0}) async {
    final r = await _post('${_b}cart-remove', {'ad_id': adId, 'variant_id': variantId}, loader: false);
    _count(r);
    return r != null;
  }

  // ------------------------------------------------------------ addresses
  static Future<List<Map>> addresses() async {
    final r = await _get('${_b}addresses');
    final l = r?['items'];
    return l is List ? l.whereType<Map>().toList() : <Map>[];
  }

  static Future<bool> addressSave(Map param) async =>
      (await _post('${_b}address-save', param)) != null;

  static Future<bool> addressDelete(int id) async =>
      (await _post('${_b}address-delete', {'id': id})) != null;

  // ------------------------------------------------------------ coupon + checkout
  static Future<Map<String, dynamic>?> couponCheck(Map param) =>
      _post('${_b}coupon-check', param);

  static Future<Map<String, dynamic>?> checkout(Map param) async {
    final r = await _post('${_b}checkout', param);
    _count(r);
    return r;
  }

  // ------------------------------------------------------------ reviews / store / timeline
  static Future<bool> review(int orderId, int rating, String comment) async =>
      (await _post('${_b}review', {'order_id': orderId, 'rating': rating, 'comment': comment})) != null;

  static Future<Map<String, dynamic>?> reviews(
      {int adId = 0, int sellerId = 0, int page = 1, bool toast = false}) =>
      _get('${_b}reviews?ad_id=$adId&seller_id=$sellerId&page=$page', toastOnError: toast);

  static Future<Map<String, dynamic>?> store(int sellerId, {int page = 1}) =>
      _get('${_b}store?seller_id=$sellerId&page=$page');

  static Future<Map<String, dynamic>?> orderInfo(int orderId) =>
      _get('${_b}order-info?id=$orderId', toastOnError: false);

  /// Seller dashboard numbers (earnings, orders, product health, last 7 days).
  static Future<Map<String, dynamic>?> dashboard() =>
      _get('${_b}seller-dashboard', toastOnError: false);

  /// Puts a sold or expired product back on sale (stock is ignored when the product has variants).
  static Future<Map<String, dynamic>?> relist(int adId, int stock) =>
      _post('${_b}relist', {'ad_id': adId, 'stock': stock});

  // ------------------------------------------------------------ variants
  static Future<Map<String, dynamic>?> variants(int adId, {bool toast = false}) =>
      _get('${_b}variants?ad_id=$adId', toastOnError: toast);

  static Future<Map<String, dynamic>?> variantsSave(Map param) =>
      _post('${_b}variants-save', param);

  /// Coupons the admin shows to buyers.
  static Future<List<Map>> publicCoupons() async {
    final r = await _get('${_b}coupons-public', toastOnError: false);
    return (r?['coupons'] as List?)?.whereType<Map>().toList() ?? [];
  }

  // ------------------------------------------------------------ verification + profile
  static Future<Map<String, dynamic>?> verifyInfo() => _get('${_b}verify-info');

  static Future<Map<String, dynamic>?> verifySubmit(Map param) =>
      _post('${_b}verify-submit', param);

  static Future<Map<String, dynamic>?> sellerProfile() => _get('${_b}profile');

  static Future<Map<String, dynamic>?> profileSave(Map param) =>
      _post('${_b}profile-save', param);

  /// Status number of one product, or null. Never shows an error toast.
  static Future<int?> adStatus(int id) async {
    final r = await _get('ads/$id', toastOnError: false);
    final d = r?['ad'];
    if (d is Map && d['status'] != null) return int.tryParse('${d['status']}');
    return null;
  }

  /// Loads one product (for opening it from a store page).
  static Future<AdModel?> fetchAd(int id) async {
    final r = await _get('ads/$id');
    try {
      final d = r?['ad'] ?? r;
      if (d is Map) return AdModel.fromJson(Map<String, dynamic>.from(d));
    } catch (_) {}
    AppUtil.showToast(message: 'Product not found', isSuccess: false);
    return null;
  }

  // ------------------------------------------------------------ quote + seller setup + order actions
  /// Delivery options, charges and payment methods per seller for an address.
  static Future<Map<String, dynamic>?> quote(Map param, {bool toast = true}) =>
      _post('${_b}quote', param, loader: false, toast: toast);

  static Future<Map<String, dynamic>?> sellerSetup() => _get('${_b}setup');

  static Future<Map<String, dynamic>?> setupSave(Map param) =>
      _post('${_b}setup-save', param);

  static Future<Map<String, dynamic>?> deliverySave(Map param) =>
      _post('${_b}delivery-save', param);

  static Future<Map<String, dynamic>?> deliveryDelete(int id) =>
      _post('${_b}delivery-delete', {'id': id});

  // ------------------------------------------------------------ ads manager
  static Future<Map<String, dynamic>?> adsCampaigns({bool toast = true}) => _get('${_b}ads-campaigns', toastOnError: toast);

  static Future<Map<String, dynamic>?> adsCampaign(int id, {bool toast = true}) => _get('${_b}ads-campaign?id=$id', toastOnError: toast);

  static Future<Map<String, dynamic>?> adsCreate(Map param) => _post('${_b}ads-create', param);

  static Future<Map<String, dynamic>?> adsUpdate(Map param) => _post('${_b}ads-update', param, loader: false);

  /// Sponsored products (normal product format, with campaign_id). Never blocks or toasts.
  static Future<List<AdModel>> adsSponsored({int? categoryId, String? q, int limit = 4}) async {
    try {
      final qs = StringBuffer('${_b}ads-sponsored?expand=user.subscriptionPlanUser,facility&limit=$limit');
      if (categoryId != null && categoryId > 0) qs.write('&category_id=$categoryId');
      if (q != null && q.trim().isNotEmpty) qs.write('&q=${Uri.encodeQueryComponent(q.trim())}');
      final r = await _get(qs.toString(), toastOnError: false);
      final l = r?['items'];
      if (l is! List) return <AdModel>[];
      return l.whereType<Map>().map((x) => AdModel.fromJson(Map<String, dynamic>.from(x))).toList();
    } catch (_) {
      return <AdModel>[];
    }
  }

  /// Fire and forget: 'imp' and 'click' need the campaign id, 'chat' needs the product id.
  static void adsTrack(String type, {int campaignId = 0, int adId = 0}) {
    _post('${_b}ads-track', {
      'events': [
        {'t': type, 'c': campaignId, 'ad_id': adId}
      ]
    }, loader: false, toast: false);
  }

  /// Seller order step: confirm | pack | ship | out | deliver | cancel
  static Future<Map<String, dynamic>?> orderAction(int orderId, String action,
          {Map<String, dynamic>? extra}) =>
      _post('sellers/order-action',
          {'order_id': orderId, 'action': action, if (extra != null) ...extra});
}
