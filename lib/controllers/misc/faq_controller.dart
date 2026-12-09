import 'package:foap/api_handler/apis/misc_api.dart';
import 'package:foap/model/faq_model.dart';
import 'package:get/get.dart';

class FAQController extends GetxController {
  RxList<FAQModel> faqs = <FAQModel>[].obs;
  RxBool loading = true.obs;
  RxString query = ''.obs;

  List<FAQModel> get filtered {
    final q = query.value.trim().toLowerCase();
    if (q.isEmpty) return faqs;
    return faqs
        .where((f) =>
            f.question.toLowerCase().contains(q) ||
            f.answer.toLowerCase().contains(q))
        .toList();
  }

  loadFAQs() {
    loading.value = true;
    MiscApi.getFAQ(resultCallback: (result) {
      faqs.value = result;
      loading.value = false;
      update();
    });
    // if the request fails the callback never runs: stop the spinner anyway
    Future.delayed(const Duration(seconds: 12), () {
      if (loading.value) loading.value = false;
    });
  }
}
