import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'mp_widgets.dart';
import 'mp_upload.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'seller_plans.dart';

/// International verification: four proofs reviewed by the admin before selling to other countries.
class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  bool loading = true;
  bool submitting = false;
  Map info = {};
  final regNo = TextEditingController();
  final taxId = TextEditingController();
  final Map<String, MpUploaded> docs = {};
  String? busyKey;

  static const _slots = [
    ['biz_reg_file', 'Business registration', 'Company or trade registration certificate', 'business_center_outlined'],
    ['tax_file', 'Tax ID document', 'Tax / VAT registration paper', 'receipt_long_outlined'],
    ['address_file', 'Business address proof', 'Utility bill or lease showing the address', 'home_work_outlined'],
    ['bank_file', 'Business bank proof', 'Bank statement or cheque with the business name', 'account_balance_outlined'],
  ];

  IconData _icon(String n) {
    switch (n) {
      case 'business_center_outlined':
        return Icons.business_center_outlined;
      case 'receipt_long_outlined':
        return Icons.receipt_long_outlined;
      case 'home_work_outlined':
        return Icons.home_work_outlined;
      default:
        return Icons.account_balance_outlined;
    }
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await EcomApi.verifyInfo();
    if (!mounted) return;
    setState(() {
      loading = false;
      info = r ?? {};
      final d = r?['data'];
      if (d is Map) {
        regNo.text = '${d['biz_reg_no'] ?? ''}';
        taxId.text = '${d['tax_id'] ?? ''}';
      }
    });
  }

  int get status => mpInt(info['status']);

  Future<void> pick(String key) async {
    setState(() => busyKey = key);
    final u = await mpPickAndUpload();
    if (u != null) docs[key] = u;
    if (mounted) setState(() => busyKey = null);
  }

  Future<void> submit() async {
    if (submitting) return;
    if (regNo.text.trim().isEmpty || taxId.text.trim().isEmpty) {
      AppUtil.showToast(message: 'Enter the registration number and the tax ID.', isSuccess: false);
      return;
    }
    for (final s in _slots) {
      if (!docs.containsKey(s[0])) {
        AppUtil.showToast(message: 'Upload: ${s[1]}.', isSuccess: false);
        return;
      }
    }
    setState(() => submitting = true);
    final r = await EcomApi.verifySubmit({
      'biz_reg_no': regNo.text.trim(),
      'tax_id': taxId.text.trim(),
      for (final s in _slots) s[0]: docs[s[0]]!.file,
    });
    if (!mounted) return;
    setState(() => submitting = false);
    if (r != null) {
      AppUtil.showToast(message: '${r['message'] ?? 'Submitted'}', isSuccess: true);
      setState(() => loading = true);
      load();
    }
  }

  Widget _banner(IconData icon, Color c, String title, String text) => mpCard(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: c),
        const SizedBox(width: 10),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: c)),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(fontSize: 13)),
        ])),
      ]));

  Widget _form() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('All four proofs are required.', style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 12),
        mpField(regNo, 'Business registration number *'),
        mpField(taxId, 'Tax ID / VAT number *'),
        for (final s in _slots)
          mpDocTile(
              title: '${s[1]} *',
              hint: s[2],
              icon: _icon(s[3]),
              doc: docs[s[0]],
              busy: busyKey == s[0],
              onTap: () => pick(s[0]),
              onClear: () => setState(() => docs.remove(s[0]))),
        const SizedBox(height: 8),
        mpButton(submitting ? 'Submitting...' : 'Submit for review', submitting ? null : submit),
      ]);

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return mpPage('International verification', const Center(child: CircularProgressIndicator()));
    }
    final forced = mpInt(info['forced']) == 1;
    final planOk = info['plan_allows'] == true || forced;
    final approvedSeller = mpInt(info['seller_approved']) == 1;
    final List<Widget> kids = [];
    if (!approvedSeller) {
      kids.add(_banner(Icons.info_outline, Colors.orange, 'Not available yet',
          'Your seller account must be approved first.'));
    } else if (forced) {
      kids.add(_banner(Icons.verified_outlined, Colors.green, 'Enabled by admin',
          'International selling was enabled for your shop. No verification is needed.'));
    } else if (!planOk) {
      kids.add(_banner(Icons.lock_outline, Colors.grey, 'Not in your plan',
          'Selling to other countries is not included in your current plan.'));
      kids.add(mpButton('See plans', () async {
        final r = await MarketplaceApi.sellerMe();
        final me = r?['seller'];
        Get.to(() => SellerPlansScreen(
            walletBalance: mpNum(r?['wallet_balance']),
            currentPlanId: me is Map ? mpInt(me['plan_id']) : null));
      }, outlined: true));
    } else if (status == 2) {
      kids.add(_banner(Icons.verified_outlined, Colors.green, 'Verified',
          'You can now turn on selling to other countries in Selling setup.'));
    } else if (status == 1) {
      kids.add(_banner(Icons.hourglass_top, Colors.orange, 'Under review',
          'We are checking your documents. You will get a notification when it is done.'));
    } else {
      if (status == 3) {
        final n = '${info['note'] ?? ''}'.trim();
        kids.add(_banner(Icons.cancel_outlined, Colors.red, 'Not approved',
            n.isNotEmpty ? n : 'Please correct your documents and submit again.'));
      } else {
        kids.add(_banner(Icons.public, Colors.blue, 'Sell to other countries',
            'Verify your business once. After approval you can deliver outside your country.'));
      }
      kids.add(_form());
    }
    return mpPage('International verification',
        RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(16), children: [...kids, const SizedBox(height: 30)])));
  }
}
