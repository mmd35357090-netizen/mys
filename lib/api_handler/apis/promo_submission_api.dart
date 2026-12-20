import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/helper/imports/models.dart';
import '../../model/promo_submission_model.dart';
import '../api_wrapper.dart';

/// Promo Credits: creators submit a video that promotes the app.
class PromoSubmissionApi {
  static const String submitUrl = 'promo-submissions/submit';
  static const String myUrl = 'promo-submissions/my';

  /// Returns null on success, otherwise the error message to show.
  static Future<String?> submit({
    required String platform,
    required String videoUrl,
    required String category,
  }) async {
    final response = await ApiWrapper().postApi(url: submitUrl, param: {
      'platform': platform,
      'video_url': videoUrl,
      'category': category,
    });
    if (response == null) {
      return 'Could not reach the server. Please try again.';
    }
    if (response.success == true) return null;
    final String m = (response.message ?? '').trim();
    return m.isEmpty ? 'Could not submit. Please try again.' : m;
  }

  static Future<void> getMine({
    required String type,
    required int page,
    required Function(List<PromoSubmission>, APIMetaData) callback,
  }) async {
    final response =
        await ApiWrapper().getApi(url: '$myUrl?type=$type&page=$page');
    if (response?.success == true && response!.data != null) {
      final dynamic block = response.data['submissions'];
      if (block == null) return;
      final List data = (block['items'] as List?) ?? [];
      final List<PromoSubmission> items = data
          .map((e) => PromoSubmission.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      callback(items, APIMetaData.fromJson(block['_meta']));
    }
  }
}
