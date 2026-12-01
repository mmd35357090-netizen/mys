import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/marketplace_api.dart';
import 'package:foap/api_handler/apis/misc_api.dart';
import 'mp_widgets.dart';

/// Seller verification form: business details + proof documents (licence, NID, shop photo...).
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

class _SellerApplyScreenState extends State<SellerApplyScreen> {
  final name = TextEditingController();
  final type = TextEditingController();
  final license = TextEditingController();
  final nid = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final city = TextEditingController();
  final List<_Doc> docs = [];
  bool uploading = false;
  bool checking = true;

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

  Future<void> addDoc() async {
    final title = await mpAskText(
        'What is this document?', 'e.g. NID front, Trade licence, Shop photo',
        required: true);
    if (title == null || title.isEmpty) return;
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (x == null) return;
    setState(() => uploading = true);
    await MiscApi.uploadFile(x.path,
        type: UploadMediaType.verification,
        mediaType: GalleryMediaType.photo, resultCallback: (file, url) {
      docs.add(_Doc(title, file, url));
    });
    if (mounted) setState(() => uploading = false);
  }

  Future<void> submit() async {
    if (name.text.trim().isEmpty ||
        phone.text.trim().isEmpty ||
        address.text.trim().isEmpty) {
      AppUtil.showToast(
          message: 'Business name, phone and address are required.',
          isSuccess: false);
      return;
    }
    if (docs.isEmpty) {
      AppUtil.showToast(
          message: 'Add at least one proof document.', isSuccess: false);
      return;
    }
    final r = await MarketplaceApi.apply({
      'business_name': name.text.trim(),
      'business_type': type.text.trim(),
      'trade_license_no': license.text.trim(),
      'nid_no': nid.text.trim(),
      'phone': phone.text.trim(),
      'address': address.text.trim(),
      'city': city.text.trim(),
      'document': docs
          .map((d) => {'filename': d.file, 'media_type': 1, 'title': d.title})
          .toList(),
    });
    if (r != null) {
      AppUtil.showToast(
          message: '${r['message'] ?? 'Submitted'}', isSuccess: true);
      if (mounted) Navigator.of(context).pop(true);
    } else {
      // e.g. "already being reviewed": go back so the status card is shown
      final again = await MarketplaceApi.sellerMe();
      if (again?['seller'] != null && again?['can_apply'] != true && mounted) {
        Navigator.of(context).pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (checking) {
      return mpPage('Become a seller',
          const Center(child: CircularProgressIndicator()));
    }
    return mpPage(
        'Become a seller',
        ListView(padding: const EdgeInsets.all(16), children: [
          const Text(
              'Tell us about your business. An admin will check your documents. Once approved you can choose a monthly plan and list products.',
              style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),
          mpField(name, 'Business / shop name *'),
          mpField(type, 'Business type', hint: 'e.g. Retail, Fashion'),
          mpField(license, 'Trade licence no.'),
          mpField(nid, 'NID / ID number'),
          mpField(phone, 'Phone *', type: TextInputType.phone),
          mpField(address, 'Address *', maxLines: 2),
          mpField(city, 'City'),
          const Text('Proof documents *',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (int i = 0; i < docs.length; i++)
              Stack(children: [
                Column(children: [
                  ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(docs[i].url,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                              width: 100,
                              height: 100,
                              color: Colors.grey.shade300,
                              child: const Icon(Icons.image)))),
                  SizedBox(
                      width: 100,
                      child: Text(docs[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12))),
                ]),
                Positioned(
                    right: 0,
                    top: 0,
                    child: InkWell(
                        onTap: () => setState(() => docs.removeAt(i)),
                        child: const CircleAvatar(
                            radius: 11,
                            backgroundColor: Colors.red,
                            child: Icon(Icons.close,
                                size: 14, color: Colors.white)))),
              ]),
            InkWell(
              onTap: uploading ? null : addDoc,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8)),
                child: uploading
                    ? const Center(child: CircularProgressIndicator())
                    : const Icon(Icons.add_a_photo_outlined),
              ),
            ),
          ]),
          const SizedBox(height: 24),
          mpButton('Submit application', uploading ? null : submit),
          const SizedBox(height: 30),
        ]));
  }
}
