import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'package:foap/api_handler/apis/misc_api.dart';
import 'mp_widgets.dart';
import 'countries.dart';
import 'country_picker.dart';

/// Seller application in four short steps: business, location, verification, review.
class SellerApplyScreen extends StatefulWidget {
  const SellerApplyScreen({super.key});

  @override
  State<SellerApplyScreen> createState() => _SellerApplyScreenState();
}

class _Doc {
  final String title;
  final String file;
  final String url;
  _Doc(this.title, this.file, this.url);
}

class _Slot {
  final String key;
  final String title;
  final String hint;
  final bool required;
  final IconData icon;
  const _Slot(this.key, this.title, this.hint, this.required, this.icon);
}

const List<_Slot> _slots = [
  _Slot('front', 'ID / Passport (front)', 'A clear photo of your ID card or passport', true, Icons.badge_outlined),
  _Slot('back', 'ID (back)', 'Back side of the ID card', true, Icons.credit_card_outlined),
  _Slot('selfie', 'Selfie holding your ID', 'Hold your ID next to your face', true, Icons.face_retouching_natural_outlined),
  _Slot('business', 'Trade licence or shop photo', 'Your trade licence, or a photo of your shop', true, Icons.storefront_outlined),
];

const List<String> _types = [
  'Individual seller',
  'Retail shop',
  'Fashion',
  'Electronics',
  'Food & grocery',
  'Home & living',
  'Beauty & health',
  'Other',
];

class _SellerApplyScreenState extends State<SellerApplyScreen> {
  int step = 0;
  final name = TextEditingController();
  final about = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final city = TextEditingController();
  final nid = TextEditingController();
  final license = TextEditingController();
  String? type;
  String? country;
  bool terms = false;
  final Map<String, _Doc> docs = {};
  String? uploadingKey;
  bool checking = true;
  bool submitting = false;

  static const _stepNames = ['Business', 'Location', 'Verify', 'Review'];

  @override
  void initState() {
    super.initState();
    _checkExisting();
  }

  /// An application that is pending/approved/suspended must never show the form again.
  Future<void> _checkExisting() async {
    final r = await MarketplaceApi.sellerMe();
    if (!mounted) return;
    final seller = r?['seller'];
    if (seller != null && r?['can_apply'] != true) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => checking = false);
  }

  void _warn(String m) => AppUtil.showToast(message: m, isSuccess: false);

  bool _validate(int s) {
    if (s == 0) {
      if (name.text.trim().length < 2) {
        _warn('Enter your shop or business name.');
        return false;
      }
      if (type == null) {
        _warn('Choose what kind of seller you are.');
        return false;
      }
    } else if (s == 1) {
      if (country == null) {
        _warn('Choose your country.');
        return false;
      }
      if (city.text.trim().isEmpty) {
        _warn('Enter your city.');
        return false;
      }
      if (address.text.trim().isEmpty) {
        _warn('Enter your business address.');
        return false;
      }
      if (phone.text.replaceAll(RegExp(r'[^0-9]'), '').length < 6) {
        _warn('Enter a valid phone number.');
        return false;
      }
    } else if (s == 2) {
      if (nid.text.trim().isEmpty) {
        _warn('Enter your ID or passport number.');
        return false;
      }
      for (final sl in _slots) {
        if (!docs.containsKey(sl.key)) {
          _warn('Upload: ${sl.title}.');
          return false;
        }
      }
    }
    return true;
  }

  void next() {
    if (!_validate(step)) return;
    FocusScope.of(context).unfocus();
    setState(() => step++);
  }

  Future<void> pickDoc(_Slot s) async {
    final src = await Get.bottomSheet<ImageSource>(Container(
        color: AppColorConstants.backgroundColor,
        child: SafeArea(
            child: Wrap(children: [
          ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Get.back(result: ImageSource.camera)),
          ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Get.back(result: ImageSource.gallery)),
        ]))));
    if (src == null) return;
    final x = await ImagePicker().pickImage(source: src, imageQuality: 80);
    if (x == null) return;
    setState(() => uploadingKey = s.key);
    await MiscApi.uploadFile(x.path,
        type: UploadMediaType.verification,
        mediaType: GalleryMediaType.photo, resultCallback: (file, url) {
      docs[s.key] = _Doc(s.title, file, url);
    });
    if (mounted) setState(() => uploadingKey = null);
  }

  Future<void> submit() async {
    if (submitting) return;
    for (int i = 0; i < 3; i++) {
      if (!_validate(i)) {
        setState(() => step = i);
        return;
      }
    }
    if (!terms) {
      _warn('Please accept the seller terms.');
      return;
    }
    setState(() => submitting = true);
    final r = await MarketplaceApi.apply({
      'business_name': name.text.trim(),
      'business_type': type ?? '',
      'about': about.text.trim(),
      'trade_license_no': license.text.trim(),
      'nid_no': nid.text.trim(),
      'phone': phone.text.trim(),
      'country': country,
      'address': address.text.trim(),
      'city': city.text.trim(),
      'terms': 1,
      'document': [
        for (final s in _slots)
          if (docs[s.key] != null)
            {'filename': docs[s.key]!.file, 'media_type': 1, 'title': docs[s.key]!.title},
      ],
    });
    if (!mounted) return;
    setState(() => submitting = false);
    if (r != null) {
      AppUtil.showToast(message: '${r['message'] ?? 'Submitted'}', isSuccess: true);
      Navigator.of(context).pop(true);
    } else {
      // e.g. "already being reviewed": go back so the status card is shown
      final again = await MarketplaceApi.sellerMe();
      if (again?['seller'] != null && again?['can_apply'] != true && mounted) {
        Navigator.of(context).pop(true);
      }
    }
  }

  // ------------------------------------------------------------ pieces
  Widget _header() {
    final c = AppColorConstants.themeColor;
    return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Column(children: [
          Row(children: [
            for (int i = 0; i < _stepNames.length; i++) ...[
              Expanded(
                  child: Column(children: [
                CircleAvatar(
                    radius: 13,
                    backgroundColor: i <= step ? c : Colors.grey.withValues(alpha: 0.3),
                    child: i < step
                        ? const Icon(Icons.check, size: 15, color: Colors.white)
                        : Text('${i + 1}',
                            style: TextStyle(fontSize: 12, color: i <= step ? Colors.white : Colors.grey))),
                const SizedBox(height: 4),
                Text(_stepNames[i],
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: i == step ? FontWeight.bold : FontWeight.normal,
                        color: i <= step ? c : Colors.grey)),
              ])),
            ],
          ]),
          const SizedBox(height: 8),
          ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                  value: (step + 1) / _stepNames.length, minHeight: 5, color: c,
                  backgroundColor: Colors.grey.withValues(alpha: 0.2))),
        ]));
  }

  Widget _h(String t, String sub) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(sub, style: const TextStyle(color: Colors.grey)),
      ]));

  Widget _stepBusiness() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _h('Tell us about your shop', 'This is what buyers see on your store page.'),
        mpField(name, 'Shop / business name *'),
        const Text('What do you sell? *', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final t in _types)
            ChoiceChip(label: Text(t), selected: type == t, onSelected: (_) => setState(() => type = t)),
        ]),
        const SizedBox(height: 16),
        TextField(
            controller: about,
            maxLines: 3,
            maxLength: 300,
            decoration: InputDecoration(
                labelText: 'About your shop (optional)',
                hintText: 'What makes your products special?',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)))),
      ]);

  Widget _stepLocation() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _h('Where are you based?', 'Your country decides where you can sell and ship from.'),
        mpCard(
            margin: const EdgeInsets.only(bottom: 12),
            onTap: () async {
              final c = await pickCountry(selected: country);
              if (c != null) setState(() => country = c);
            },
            child: Row(children: [
              Text(country == null ? '🌍' : countryFlag(country), style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(country == null ? 'Choose your country *' : countryName(country),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
              const Icon(Icons.chevron_right),
            ])),
        mpField(city, 'City *'),
        mpField(address, 'Business address *', maxLines: 2),
        mpField(phone, 'Phone number *', type: TextInputType.phone, hint: 'Include the country code'),
      ]);

  Widget _docTile(_Slot s) {
    final d = docs[s.key];
    final busy = uploadingKey == s.key;
    return mpCard(
        onTap: busy ? null : () => pickDoc(s),
        child: Row(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: d != null
                  ? Image.network(d.url, width: 64, height: 64, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                          width: 64, height: 64, color: Colors.grey.shade300, child: const Icon(Icons.image)))
                  : Container(
                      width: 64,
                      height: 64,
                      color: Colors.grey.withValues(alpha: 0.15),
                      child: busy
                          ? const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(strokeWidth: 2))
                          : Icon(s.icon, color: Colors.grey))),
          const SizedBox(width: 12),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s.title}${s.required ? ' *' : ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(d != null ? 'Uploaded. Tap to replace.' : s.hint,
                style: TextStyle(fontSize: 12.5, color: d != null ? Colors.green : Colors.grey)),
          ])),
          if (d != null)
            IconButton(
                onPressed: () => setState(() => docs.remove(s.key)),
                icon: const Icon(Icons.close, size: 20, color: Colors.red))
          else
            const Icon(Icons.add_a_photo_outlined, color: Colors.grey),
        ]));
  }

  Widget _stepVerify() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _h('Verify your identity', 'Only our review team can see these documents.'),
        mpField(nid, 'ID / Passport number *'),
        mpField(license, 'Trade licence number (optional)'),
        for (final s in _slots) _docTile(s),
      ]);

  Widget _stepReview() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _h('Review and submit', 'Check your details. An admin will review your application.'),
        mpCard(
            child: Column(children: [
          mpRow('Shop', name.text.trim()),
          mpRow('Type', type ?? '-'),
          mpRow('Country', country == null ? '-' : '${countryFlag(country)} ${countryName(country)}'),
          mpRow('City', city.text.trim()),
          mpRow('Address', address.text.trim()),
          mpRow('Phone', phone.text.trim()),
          mpRow('ID number', nid.text.trim()),
          mpRow('Documents', '${docs.length} uploaded'),
        ])),
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: terms,
            onChanged: (v) => setState(() => terms = v == true),
            title: const Text(
                'I confirm that my information is true and I agree to the seller terms: orders are paid by wallet or cash on delivery, problems are decided by the admin, and fake or prohibited products lead to suspension.',
                style: TextStyle(fontSize: 13))),
        const Text('After approval you choose a monthly plan, set up payments and delivery, and start listing products.',
            style: TextStyle(color: Colors.grey, fontSize: 12.5)),
      ]);

  @override
  Widget build(BuildContext context) {
    if (checking) {
      return mpPage('Become a seller', const Center(child: CircularProgressIndicator()));
    }
    final steps = [_stepBusiness(), _stepLocation(), _stepVerify(), _stepReview()];
    return mpPage(
        'Become a seller',
        Column(children: [
          _header(),
          Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [steps[step]])),
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Row(children: [
                if (step > 0) ...[
                  Expanded(child: mpButton('Back', () => setState(() => step--), outlined: true)),
                  const SizedBox(width: 10),
                ],
                Expanded(
                    flex: 2,
                    child: step < 3
                        ? mpButton('Continue', uploadingKey != null ? null : next)
                        : mpButton(submitting ? 'Submitting…' : 'Submit application', (submitting || uploadingKey != null) ? null : submit)),
              ])),
        ]));
  }
}
