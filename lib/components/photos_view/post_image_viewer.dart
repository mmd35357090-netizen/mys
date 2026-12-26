import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:gallery_saver_plus/gallery_saver.dart';

/// Full screen viewer for the photos of a post: swipe between photos, pinch to zoom, save to the gallery.
class PostImageViewer extends StatefulWidget {
  final List<String> urls;
  final int initialIndex;

  const PostImageViewer({super.key, required this.urls, this.initialIndex = 0});

  @override
  State<PostImageViewer> createState() => _PostImageViewerState();
}

class _PostImageViewerState extends State<PostImageViewer> {
  late final PageController _pc = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  bool _saving = false;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _download() async {
    if (_saving || widget.urls.isEmpty) return;
    setState(() => _saving = true);
    bool ok = false;
    try {
      ok = (await GallerySaver.saveImage(widget.urls[_index])) == true;
    } catch (_) {}
    if (!mounted) return;
    setState(() => _saving = false);
    AppUtil.showToast(message: ok ? 'Saved to your gallery' : 'Could not save the photo', isSuccess: ok);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PageView.builder(
            controller: _pc,
            itemCount: widget.urls.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Center(
                    child: CachedNetworkImage(
                        imageUrl: widget.urls[i],
                        fit: BoxFit.contain,
                        placeholder: (c, u) => const CircularProgressIndicator(color: Colors.white),
                        errorWidget: (c, u, e) => const Icon(Icons.broken_image_outlined, size: 48, color: Colors.white54))))),
        SafeArea(
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(children: [
                  IconButton(onPressed: () => Get.back(), icon: const Icon(Icons.close, color: Colors.white, size: 28)),
                  const Spacer(),
                  if (widget.urls.length > 1)
                    Text('${_index + 1} / ${widget.urls.length}', style: const TextStyle(color: Colors.white, fontSize: 14)),
                  const Spacer(),
                  _saving
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)))
                      : IconButton(onPressed: _download, icon: const Icon(Icons.download_rounded, color: Colors.white, size: 28)),
                ]))),
      ]),
    );
  }
}
