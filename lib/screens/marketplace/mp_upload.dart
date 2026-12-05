import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/misc_api.dart';
import 'mp_widgets.dart';

class MpUploaded {
  final String file;
  final String url;
  const MpUploaded(this.file, this.url);
}

/// Asks camera / gallery, uploads the photo as a verification file and returns its name + url.
Future<MpUploaded?> mpPickAndUpload({UploadMediaType type = UploadMediaType.verification}) async {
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
  if (src == null) return null;
  final x = await ImagePicker().pickImage(source: src, imageQuality: 80);
  if (x == null) return null;
  MpUploaded? out;
  await MiscApi.uploadFile(x.path,
      type: type,
      mediaType: GalleryMediaType.photo, resultCallback: (file, url) {
    out = MpUploaded(file, url);
  });
  return out;
}

/// A tappable document row: thumbnail, title, state and a clear button.
Widget mpDocTile(
    {required String title,
    required String hint,
    required IconData icon,
    MpUploaded? doc,
    bool onFile = false,
    bool busy = false,
    required VoidCallback onTap,
    VoidCallback? onClear}) {
  final has = doc != null;
  return mpCard(
      onTap: busy ? null : onTap,
      child: Row(children: [
        ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: has
                ? Image.network(doc.url,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                        width: 64, height: 64, color: Colors.grey.shade300, child: const Icon(Icons.image)))
                : Container(
                    width: 64,
                    height: 64,
                    color: Colors.grey.withValues(alpha: 0.15),
                    child: busy
                        ? const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(icon, color: onFile ? Colors.green : Colors.grey))),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(has ? 'Uploaded. Tap to replace.' : (onFile ? 'On file. Tap to replace.' : hint),
              style: TextStyle(fontSize: 12.5, color: (has || onFile) ? Colors.green : Colors.grey)),
        ])),
        if (has && onClear != null)
          IconButton(onPressed: onClear, icon: const Icon(Icons.close, size: 20, color: Colors.red))
        else
          const Icon(Icons.add_a_photo_outlined, color: Colors.grey),
      ]));
}
