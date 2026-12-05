import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'mp_widgets.dart';
import 'mp_upload.dart';
import 'countries.dart';
import 'country_picker.dart';

const List<List<String>> _profileDocs = [
  ['front', 'ID / Passport (front)', 'Replace your ID front photo'],
  ['back', 'ID (back)', 'Replace your ID back photo'],
  ['selfie', 'Selfie holding your ID', 'Replace your selfie with ID'],
  ['business', 'Trade licence or shop photo', 'Replace your licence or shop photo'],
];

/// Edit the seller profile. Name, about, phone, address and city change at once.
/// Country, ID number and documents are sent to the admin for approval.
class SellerProfileScreen extends StatefulWidget {
  const SellerProfileScreen({super.key});

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> {
  bool loading = true;
  bool saving = false;
  final name = TextEditingController();
  final about = TextEditingController();
  final phone = TextEditingController();
  final city = TextEditingController();
  final address = TextEditingController();
  final nid = TextEditingController();
  final license = TextEditingController();
  String? country;
  Map? pending;
  final Set<String> onFile = {};
  final Map<String, MpUploaded> newDocs = {};
  String? busyKey;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await EcomApi.sellerProfile();
    if (!mounted) return;
    final s = r?['seller'];
    setState(() {
      loading = false;
      if (s is Map) {
        name.text = '${s['business_name'] ?? ''}';
        about.text = '${s['about'] ?? ''}';
        phone.text = '${s['phone'] ?? ''}';
        city.text = '${s['city'] ?? ''}';
        address.text = '${s['address'] ?? ''}';
        nid.text = '${s['nid_no'] ?? ''}';
        license.text = '${s['trade_license_no'] ?? ''}';
        final c = s['country'];
        country = (c == null || '$c'.isEmpty) ? null : '$c';
      }
      pending = r?['pending'] is Map ? r!['pending'] as Map : null;
      onFile.clear();
      final d = r?['documents'];
      if (d is List) {
        for (final x in d.whereType<Map>()) {
          for (final p in _profileDocs) {
            if (p[1] == '${x['title']}') onFile.add(p[0]);
          }
        }
      }
    });
  }

  Future<void> pick(String key) async {
    setState(() => busyKey = key);
    final u = await mpPickAndUpload();
    if (u != null) newDocs[key] = u;
    if (mounted) setState(() => busyKey = null);
  }

  Future<void> save() async {
    if (saving) return;
    if (name.text.trim().length < 2) {
      AppUtil.showToast(message: 'Enter your shop name.', isSuccess: false);
      return;
    }
    setState(() => saving = true);
    final r = await EcomApi.profileSave({
      'business_name': name.text.trim(),
      'about': about.text.trim(),
      'phone': phone.text.trim(),
      'city': city.text.trim(),
      'address': address.text.trim(),
      'country': country ?? '',
      'nid_no': nid.text.trim(),
      'trade_license_no': license.text.trim(),
      'document': [
        for (final p in _profileDocs)
          if (newDocs[p[0]] != null) {'filename': newDocs[p[0]]!.file, 'media_type': 1, 'title': p[1]},
      ],
    });
    if (!mounted) return;
    setState(() => saving = false);
    if (r != null) {
      AppUtil.showToast(message: '${r['message'] ?? 'Saved'}', isSuccess: true);
      newDocs.clear();
      load();
    }
  }

  Widget _h(String t, [String? sub]) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        if (sub != null) Text(sub, style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
      ]));

  @override
  Widget build(BuildContext context) {
    if (loading) return mpPage('Edit seller profile', const Center(child: CircularProgressIndicator()));
    final rejected = pending != null && mpInt(pending!['status']) == 3;
    return mpPage(
        'Edit seller profile',
        ListView(padding: const EdgeInsets.all(16), children: [
          if (pending != null && mpInt(pending!['status']) == 1)
            mpCard(
                child: const Row(children: [
              Icon(Icons.hourglass_top, color: Colors.orange),
              SizedBox(width: 10),
              Expanded(child: Text('Your country / ID / document changes are waiting for admin approval.', style: TextStyle(fontSize: 13))),
            ])),
          if (rejected)
            mpCard(
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.cancel_outlined, color: Colors.red),
              const SizedBox(width: 10),
              Expanded(
                  child: Text('Last change was not approved: ${pending!['note'] ?? ''}', style: const TextStyle(fontSize: 13))),
            ])),
          _h('Shop details', 'These save immediately.'),
          mpField(name, 'Shop / business name *'),
          mpField(about, 'About your shop', maxLines: 3),
          mpField(phone, 'Phone number *', type: TextInputType.phone),
          mpField(city, 'City *'),
          mpField(address, 'Business address *', maxLines: 2),
          _h('Needs admin approval', 'Country, ID and documents are checked before they change.'),
          mpCard(
              onTap: () async {
                final c = await pickCountry(selected: country);
                if (c != null) setState(() => country = c);
              },
              child: Row(children: [
                Text(country == null ? '🌍' : countryFlag(country), style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(country == null ? 'Choose your country' : countryName(country),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                const Icon(Icons.chevron_right),
              ])),
          mpField(nid, 'ID / Passport number'),
          mpField(license, 'Trade licence number (optional)'),
          for (final p in _profileDocs)
            mpDocTile(
                title: p[1],
                hint: p[2],
                icon: Icons.badge_outlined,
                doc: newDocs[p[0]],
                onFile: onFile.contains(p[0]),
                busy: busyKey == p[0],
                onTap: () => pick(p[0]),
                onClear: () => setState(() => newDocs.remove(p[0]))),
          const SizedBox(height: 8),
          mpButton(saving ? 'Saving...' : 'Save changes', saving ? null : save),
          const SizedBox(height: 30),
        ]));
  }
}
