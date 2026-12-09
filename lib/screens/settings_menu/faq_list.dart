import 'package:foap/helper/imports/common_import.dart';
import '../../controllers/misc/faq_controller.dart';
import 'help_screen.dart';

class FaqList extends StatefulWidget {
  const FaqList({super.key});

  @override
  State<FaqList> createState() => _FaqListState();
}

class _FaqListState extends State<FaqList> {
  final FAQController _faqController = FAQController();

  @override
  void initState() {
    _faqController.loadFAQs();
    super.initState();
  }

  Widget _tile(int index, dynamic f) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColorConstants.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: AppColorConstants.dividerColor.withValues(alpha: 0.5),
            width: 0.6),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          iconColor: AppColorConstants.themeColor,
          title: BodyLargeText(f.question, weight: TextWeight.semiBold),
          children: <Widget>[
            SelectableText(f.answer,
                style: TextStyle(
                    fontSize: 14.5,
                    height: 1.45,
                    color: AppColorConstants.subHeadingTextColor)),
          ],
        ),
      ),
    );
  }

  Widget _contactCard() => Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColorConstants.themeColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(children: [
          Icon(Icons.support_agent, size: 30, color: AppColorConstants.themeColor),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Still need help?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              SizedBox(height: 2),
              Text('Send us a message and our team will reply.',
                  style: TextStyle(fontSize: 12.5, color: Colors.black54)),
            ]),
          ),
          TextButton(
            onPressed: () => Get.to(() => const HelpScreen()),
            child: const Text('Contact us'),
          ),
        ]),
      );

  Widget _empty(bool searching) => ListView(children: [
        SizedBox(height: Get.height * 0.12),
        Icon(searching ? Icons.search_off : Icons.help_outline, size: 60, color: Colors.black26),
        const SizedBox(height: 12),
        Center(
          child: Text(searching ? 'No answer found' : 'No questions available right now',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Text(
              searching
                  ? 'Try different words, or contact us and we will help.'
                  : 'Check your internet connection and pull down to try again.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Colors.black54)),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(DesignConstants.horizontalPadding, 20, DesignConstants.horizontalPadding, 0),
          child: _contactCard(),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: Column(
        children: [
          backNavigationBar(title: faqString.tr),
          Padding(
            padding: EdgeInsets.fromLTRB(DesignConstants.horizontalPadding, 12, DesignConstants.horizontalPadding, 4),
            child: TextField(
              onChanged: (v) => _faqController.query.value = v,
              decoration: InputDecoration(
                hintText: 'Search questions',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColorConstants.cardColor,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (_faqController.loading.value && _faqController.faqs.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              final list = _faqController.filtered;
              return RefreshIndicator(
                onRefresh: () async => _faqController.loadFAQs(),
                child: list.isEmpty
                    ? _empty(_faqController.query.value.trim().isNotEmpty)
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(DesignConstants.horizontalPadding, 8, DesignConstants.horizontalPadding, 50),
                        itemCount: list.length + 1,
                        itemBuilder: (ctx, i) => i == list.length ? _contactCard() : _tile(i, list[i]),
                      ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
