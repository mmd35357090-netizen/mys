import 'package:foap/helper/imports/common_import.dart';
import 'package:image_picker/image_picker.dart';
import '../../../model/shop_model/ad_model.dart';
import 'package:foap/controllers/shop/shop_controller.dart';
import 'product_preview.dart';

class UploadProductImages extends StatefulWidget {
  final AdModel? adModel;

  const UploadProductImages(this.adModel, {super.key});

  @override
  State<UploadProductImages> createState() => _UploadProductImagesState();
}

class _UploadProductImagesState extends State<UploadProductImages> {
  static const int maxImages = 8;
  final picker = ImagePicker();
  final ShopController shopController = Get.find();
  bool uploading = false;

  List<String> get images => widget.adModel!.images;
  Color get _theme => AppColorConstants.themeColor;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: Column(
        children: [
          backNavigationBar(title: uploadPhotoString.tr),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 16), children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: _theme.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.tips_and_updates_outlined, color: _theme),
                  const SizedBox(width: 10),
                  const Expanded(
                      child: Text(
                          'Good photos sell faster. Use bright, clear pictures of the product itself. The first photo is the cover shown in the shop. Tap a photo to make it the cover.',
                          style: TextStyle(fontSize: 13, height: 1.4))),
                ]),
              ),
              const SizedBox(height: 14),
              Row(children: [
                const Text('Photos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const Spacer(),
                Text('${images.length}/$maxImages', style: const TextStyle(color: Colors.grey)),
              ]),
              const SizedBox(height: 10),
              _grid(),
              if (uploading)
                const Padding(
                    padding: EdgeInsets.only(top: 14),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 10),
                      Text('Uploading...'),
                    ])),
            ]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: AppThemeButton(text: nextString.tr, onPress: nextBtnClicked),
            ),
          ),
        ],
      ),
    );
  }

  Widget _grid() {
    final canAdd = images.length < maxImages;
    return GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1),
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: images.length + (canAdd ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == images.length) return _addTile();
          return _photoTile(index);
        });
  }

  Widget _addTile() {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: uploading ? null : openImagePickingPopup,
      child: Container(
        decoration: BoxDecoration(
            color: _theme.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _theme.withValues(alpha: 0.5), width: 1.2)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.add_photo_alternate_outlined, size: 30, color: _theme),
          const SizedBox(height: 4),
          Text(addPhotoString.tr, style: TextStyle(color: _theme, fontWeight: FontWeight.w600, fontSize: 12)),
        ]),
      ),
    );
  }

  Widget _photoTile(int index) {
    final isCover = index == 0;
    return GestureDetector(
      onTap: () {
        if (!isCover) {
          setState(() => images.insert(0, images.removeAt(index)));
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(fit: StackFit.expand, children: [
          CachedNetworkImage(
              imageUrl: images[index],
              fit: BoxFit.cover,
              placeholder: (c, u) => Container(color: Colors.grey.withValues(alpha: 0.15)),
              errorWidget: (c, u, e) => const Icon(Icons.broken_image)),
          if (isCover)
            Positioned(
                left: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _theme, borderRadius: BorderRadius.circular(20)),
                  child: const Text('Cover', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                )),
          Positioned(
              top: 6,
              right: 6,
              child: GestureDetector(
                onTap: () => setState(() => images.removeAt(index)),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                  child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                ),
              )),
        ]),
      ),
    );
  }

  void openImagePickingPopup() {
    showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (sheet) => SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(addPhotoString.tr,
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)))),
                  ListTile(
                      leading: const Icon(Icons.photo_camera_outlined),
                      title: Text(cameraString.tr),
                      onTap: () async {
                        Navigator.of(sheet).pop();
                        final f = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
                        if (f != null) await _uploadAll([f]);
                      }),
                  ListTile(
                      leading: const Icon(Icons.photo_library_outlined),
                      title: Text(galleryString.tr),
                      subtitle: const Text('You can pick several photos at once'),
                      onTap: () async {
                        Navigator.of(sheet).pop();
                        final left = maxImages - images.length;
                        final l = await picker.pickMultiImage(imageQuality: 85);
                        if (l.isNotEmpty) await _uploadAll(l.take(left).toList());
                      }),
                  ListTile(
                      leading: const Icon(Icons.close),
                      title: Text(cancelString.tr),
                      onTap: () => Navigator.of(sheet).pop()),
                ]),
              ),
            ));
  }

  Future<void> _uploadAll(List<XFile> files) async {
    if (uploading) return;
    setState(() => uploading = true);
    try {
      for (final f in files) {
        if (images.length >= maxImages) break;
        await shopController.uploadAdImage(
            pickedFile: f,
            successCallback: (filePath) {
              if (mounted) setState(() => images.add(filePath));
            });
      }
    } catch (error) {
      AppUtil.showToast(message: errorMessageString.tr, isSuccess: false);
    } finally {
      try {
        Loader.dismiss();
      } catch (_) {}
      if (mounted) setState(() => uploading = false);
    }
  }

  nextBtnClicked() {
    if (uploading) return;
    if (images.isEmpty) {
      AppUtil.showToast(message: pleaseUploadImageString.tr, isSuccess: false);
      return;
    }
    final urls = List<String>.from(images); // full addresses, for the preview
    final names = images.map((e) => e.split('/').last).toList();
    widget.adModel?.images = names;

    Get.to(() => ProductPreview(adModel: widget.adModel!, imageUrls: urls));
  }
}
