import 'package:foap/helper/imports/common_import.dart';
import '../../model/support_request_response.dart';
import 'support_requests_screen.dart';
import 'support_subjects.dart';

class SupportRequestView extends StatefulWidget {
  const SupportRequestView({super.key});

  @override
  State<SupportRequestView> createState() => _SupportRequestViewState();
}

class _SupportRequestViewState extends State<SupportRequestView> {
  final item = Get.arguments as SupportRequest;

  Widget _bubble({required String who, required String text, required String time, required bool mine}) {
    final accent = AppColorConstants.themeColor;
    return Column(
      crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4, left: 4, right: 4),
          child: Text(who, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black54)),
        ),
        Container(
          constraints: BoxConstraints(maxWidth: Get.width * 0.84),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: mine ? accent.withOpacity(0.10) : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(mine ? 14 : 3),
              bottomRight: Radius.circular(mine ? 3 : 14),
            ),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
          ),
          child: SelectableText(text, style: const TextStyle(fontSize: 14, height: 1.4, color: Colors.black87)),
        ),
        if (time.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
            child: Text(time, style: const TextStyle(fontSize: 11, color: Colors.black38)),
          ),
      ],
    );
  }

  Widget _info(IconData icon, String text) => text.trim().isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(children: [
            Icon(icon, size: 16, color: Colors.black45),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: Colors.black87))),
          ]),
        );

  @override
  Widget build(BuildContext context) {
    final answered = supportAnswered(item);
    final key = (item.subject ?? '').toString();
    final accent = AppColorConstants.themeColor;
    final vip = (item.priority ?? 0) == 1;
    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: Column(
        children: [
          backNavigationBar(title: 'Ticket #${item.id ?? ''}'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.black.withOpacity(0.06)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 42, height: 42,
                        decoration: BoxDecoration(color: accent.withOpacity(0.10), borderRadius: BorderRadius.circular(11)),
                        child: Icon(supportSubjectIcon(key), color: accent),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(supportSubjectLabel(key),
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text('Sent ${supportDate(item.createdAt)}',
                              style: const TextStyle(fontSize: 12, color: Colors.black45)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 6, children: [
                      SupportStatusChip(answered: answered),
                      if (vip)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(color: const Color(0xFFFFF4D6), borderRadius: BorderRadius.circular(20)),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.workspace_premium_rounded, size: 13, color: Color(0xFFE0A100)),
                            SizedBox(width: 4),
                            Text('VIP priority', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFB07F00))),
                          ]),
                        ),
                    ]),
                    _info(Icons.person_outline, item.name ?? ''),
                    _info(Icons.mail_outline, item.email ?? ''),
                    _info(Icons.phone_outlined, item.phone ?? ''),
                  ]),
                ),
                const SizedBox(height: 20),
                _bubble(who: 'You', text: item.requestMessage ?? '', time: supportDate(item.createdAt), mine: true),
                const SizedBox(height: 16),
                if (answered)
                  _bubble(
                      who: 'Support team',
                      text: item.replyMessage ?? '',
                      time: supportDate(item.updatedAt),
                      mine: false)
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.schedule, size: 20, color: Color(0xFFE08A00)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                            'Our team has received your request and will reply here. VIP members get priority.',
                            style: TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF7A5200))),
                      ),
                    ]),
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
