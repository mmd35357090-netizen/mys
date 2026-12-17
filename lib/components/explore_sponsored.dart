import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:foap/controllers/home/home_controller.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/model/post_model.dart';
import 'package:foap/screens/post/single_post_detail.dart';

/// A compact boosted post shown on the Explore page for boosts whose
/// placement includes "Explore". Hidden when there is none.
class ExploreSponsoredPost extends StatelessWidget {
  const ExploreSponsoredPost({super.key});

  @override
  Widget build(BuildContext context) {
    HomeController? hc;
    try {
      hc = Get.find<HomeController>();
    } catch (_) {
      return const SizedBox.shrink();
    }
    final HomeController home = hc;

    return Obx(() {
      // rebuilds when the list changes
      home.sponsoredPosts.length;
      final List<PostModel> list = home.exploreSponsored;
      if (list.isEmpty) return const SizedBox.shrink();

      // a different boost each hour
      final PostModel post = list[
          (DateTime.now().millisecondsSinceEpoch ~/ 3600000) % list.length];
      String? thumb;
      if (post.gallery.isNotEmpty) {
        try {
          thumb = post.gallery.first.thumbnail;
        } catch (_) {
          thumb = null;
        }
      }
      final String who = (post.user.name ?? '').trim().isNotEmpty
          ? post.user.name!
          : post.user.userName;
      final String text = (post.title ?? '').trim();

      return GestureDetector(
        onTap: () => Get.to(() => SinglePostDetail(postId: post.id)),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColorConstants.cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: AppColorConstants.dividerColor.withValues(alpha: 0.6)),
          ),
          child: Row(children: [
            if (thumb != null && thumb.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: CachedNetworkImage(
                  imageUrl: thumb,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  errorWidget: (c, u, e) => const SizedBox(width: 72, height: 72),
                ),
              ),
            if (thumb != null && thumb.isNotEmpty) const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sponsored',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColorConstants.themeColor)),
                  const SizedBox(height: 2),
                  Text(who,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColorConstants.mainTextColor)),
                  if (text.isNotEmpty)
                    Text(text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 13,
                            color: AppColorConstants.subHeadingTextColor)),
                ],
              ),
            ),
          ]),
        ),
      );
    });
  }
}
