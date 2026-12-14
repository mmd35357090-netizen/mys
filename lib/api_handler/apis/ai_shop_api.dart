import 'package:foap/api_handler/api_wrapper.dart';
import 'package:foap/helper/imports/common_import.dart';

/// Shop assistant calls. Every method returns the response data map, or null after toasting the reason.
class AiShopApi {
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

  static Future<Map<String, dynamic>?> _get(String url, {bool toast = true}) async {
    try {
      final r = await ApiWrapper().getApi(url: url);
      if (r?.success == true && r!.data is Map) return Map<String, dynamic>.from(r.data);
      if (toast) AppUtil.showToast(message: _message(r), isSuccess: false);
    } catch (_) {
      if (toast) AppUtil.showToast(message: 'Network error', isSuccess: false);
    }
    return null;
  }

  static Future<Map<String, dynamic>?> _post(String url, Map param,
      {bool loader = true, bool toast = true}) async {
    if (loader) Loader.show();
    try {
      final r = await ApiWrapper().postApi(url: url, param: param);
      if (loader) Loader.dismiss();
      if (r?.success == true && r!.data is Map) return Map<String, dynamic>.from(r.data);
      if (toast) AppUtil.showToast(message: _message(r), isSuccess: false);
    } catch (_) {
      if (loader) Loader.dismiss();
      if (toast) AppUtil.showToast(message: 'Network error', isSuccess: false);
    }
    return null;
  }

  // seller
  static Future<Map<String, dynamic>?> get() => _get('${_b}ai-shop-get');
  static Future<Map<String, dynamic>?> save(Map p) => _post('${_b}ai-shop-save', p);
  static Future<Map<String, dynamic>?> qaSave(Map p) => _post('${_b}ai-shop-qa-save', p);
  static Future<Map<String, dynamic>?> qaDelete(Map p) => _post('${_b}ai-shop-qa-delete', p);
  static Future<Map<String, dynamic>?> dismiss(int id) => _post('${_b}ai-shop-dismiss', {'id': id});
  static Future<Map<String, dynamic>?> productToggle(int adId, bool off) =>
      _post('${_b}ai-shop-product', {'ad_id': adId, 'off': off ? 1 : 0}, loader: false);
  static Future<Map<String, dynamic>?> topup(double amount) => _post('${_b}ai-shop-topup', {'amount': amount});
  static Future<Map<String, dynamic>?> withdraw({double? amount, bool all = false}) =>
      _post('${_b}ai-shop-withdraw', {if (amount != null) 'amount': amount, if (all) 'all': 1});
  static Future<Map<String, dynamic>?> test(String message, List history, {int adId = 0}) =>
      _post('${_b}ai-shop-test', {'message': message, 'history': history, 'ad_id': adId}, loader: false);

  // buyer
  // the same answer is reused for 5 minutes per seller (the page asks again on every rebuild otherwise)
  static final Map<int, Future<Map<String, dynamic>?>> _infoFuture = {};
  static final Map<int, DateTime> _infoAt = {};
  static Future<Map<String, dynamic>?> info(int sellerId) {
    final at = _infoAt[sellerId];
    final old = _infoFuture[sellerId];
    if (old != null && at != null && DateTime.now().difference(at).inMinutes < 5) return old;
    final f = _get('${_b}ai-shop-info?seller_id=$sellerId', toast: false);
    _infoFuture[sellerId] = f;
    _infoAt[sellerId] = DateTime.now();
    f.then((v) {
      if (v == null) {
        _infoFuture.remove(sellerId);
        _infoAt.remove(sellerId);
      }
    }).catchError((_) {
      _infoFuture.remove(sellerId);
      _infoAt.remove(sellerId);
    });
    return f;
  }
  static Future<Map<String, dynamic>?> ask(int sellerId, int adId, String message, List history) =>
      _post('${_b}ai-shop-ask', {'seller_id': sellerId, 'ad_id': adId, 'message': message, 'history': history},
          loader: false, toast: false);
}
