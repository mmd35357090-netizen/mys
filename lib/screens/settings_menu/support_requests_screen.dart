import 'package:foap/screens/settings_menu/help_support_contorller.dart';
import 'package:foap/screens/settings_menu/support_request_view.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'support_subjects.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String supportDate(int? seconds) {
  if (seconds == null || seconds <= 0) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${_months[d.month - 1]} ${d.year}, $h:$m ${d.hour >= 12 ? 'PM' : 'AM'}';
}

bool supportAnswered(dynamic item) =>
    ((item.replyMessage ?? '').toString().trim().isNotEmpty);

class SupportStatusChip extends StatelessWidget {
  final bool answered;
  const SupportStatusChip({super.key, required this.answered});

  @override
  Widget build(BuildContext context) {
    final c = answered ? const Color(0xFF1E9E5A) : const Color(0xFFE08A00);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(answered ? Icons.check_circle : Icons.schedule, size: 13, color: c),
        const SizedBox(width: 4),
        Text(answered ? 'Answered' : 'Waiting for reply',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c)),
      ]),
    );
  }
}

class SupportRequestsScreen extends StatefulWidget {
  const SupportRequestsScreen({super.key});

  @override
  State<SupportRequestsScreen> createState() => _SupportRequestsScreenState();
}

class _SupportRequestsScreenState extends State<SupportRequestsScreen> {
  HelpSupportController helpSupportController = Get.find();

  @override
  void initState() {
    helpSupportController.getSupportRequests();
    super.initState();
  }

  Widget _card(dynamic item) {
    final answered = supportAnswered(item);
    final vip = (item.priority ?? 0) == 1;
    final key = (item.subject ?? '').toString();
    final accent = AppColorConstants.themeColor;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(color: accent.withOpacity(0.10), borderRadius: BorderRadius.circular(10)),
            child: Icon(supportSubjectIcon(key), size: 21, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(supportSubjectLabel(key),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Colors.black87)),
              const SizedBox(height: 2),
              Text('Ticket #${item.id ?? ''}  •  ${supportDate(item.createdAt)}',
                  style: const TextStyle(fontSize: 11.5, color: Colors.black45)),
            ]),
          ),
          if (vip)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFFFFF4D6), borderRadius: BorderRadius.circular(20)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.workspace_premium_rounded, size: 13, color: Color(0xFFE0A100)),
                SizedBox(width: 3),
                Text('VIP', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFB07F00))),
              ]),
            ),
        ]),
        const SizedBox(height: 10),
        Text((item.requestMessage ?? '').toString(),
            maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5, height: 1.35, color: Colors.black87)),
        const SizedBox(height: 10),
        Row(children: [
          SupportStatusChip(answered: answered),
          const Spacer(),
          const Text('View', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.black54)),
          const Icon(Icons.chevron_right, size: 18, color: Colors.black45),
        ]),
      ]),
    ).ripple(() {
      Get.to(() => const SupportRequestView(), arguments: item);
    });
  }

  Widget _empty() => ListView(children: [
        SizedBox(height: Get.height * 0.18),
        const Icon(Icons.support_agent, size: 64, color: Colors.black26),
        const SizedBox(height: 14),
        const Center(child: Text('No support requests yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        const SizedBox(height: 6),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 40),
          child: Text('When you contact us from Help, your request and our reply will appear here.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Colors.black54)),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: Column(
        children: [
          backNavigationBar(title: supportRequestsString.tr),
          Expanded(
            child: Obx(() {
              final list = helpSupportController.list;
              return RefreshIndicator(
                onRefresh: () async => helpSupportController.getSupportRequests(),
                child: list.isEmpty
                    ? _empty()
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(top: 6, bottom: 50),
                        itemCount: list.length,
                        itemBuilder: (ctx, i) => _card(list[i])),
              );
            }),
          ),
        ],
      ),
    );
  }
}
