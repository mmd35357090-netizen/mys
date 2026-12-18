import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:foap/api_handler/apis/users_api.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/screens/profile/friends_screen.dart';
import 'package:foap/screens/profile/other_user_profile.dart';

/// Horizontal "People you may know" strip shown inside the home feed.
/// Loads the existing suggested-users API once and keeps the list in memory,
/// so scrolling the feed does not reload it. Hides itself when there is
/// nothing to suggest.
class PeopleYouMayKnow extends StatefulWidget {
  const PeopleYouMayKnow({super.key});

  /// Shared between rebuilds of the feed list.
  static List<UserModel>? _cache;
  static DateTime? _cachedAt;

  static void clearCache() {
    _cache = null;
    _cachedAt = null;
  }

  @override
  State<PeopleYouMayKnow> createState() => _PeopleYouMayKnowState();
}

class _PeopleYouMayKnowState extends State<PeopleYouMayKnow> {
  List<UserModel> _users = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final cached = PeopleYouMayKnow._cache;
    final at = PeopleYouMayKnow._cachedAt;
    if (cached != null &&
        at != null &&
        DateTime.now().difference(at).inMinutes < 10) {
      _users = cached;
    } else {
      _load();
    }
  }

  void _load() {
    if (_loading) return;
    _loading = true;
    try {
      UsersApi.getSuggestedUsers(
          page: 1,
          resultCallback: (result) {
            _loading = false;
            final list = result
                .where((u) =>
                    u.followingStatus == FollowingStatus.notFollowing)
                .take(15)
                .toList();
            PeopleYouMayKnow._cache = list;
            PeopleYouMayKnow._cachedAt = DateTime.now();
            if (mounted) setState(() => _users = list);
          });
    } catch (_) {
      _loading = false;
    }
  }

  void _follow(UserModel user) {
    setState(() {
      user.followingStatus = user.isPrivateProfile
          ? FollowingStatus.requested
          : FollowingStatus.following;
    });
    UsersApi.followUnfollowUser(isFollowing: true, user: user);
  }

  void _undo(UserModel user) {
    setState(() => user.followingStatus = FollowingStatus.notFollowing);
    UsersApi.followUnfollowUser(isFollowing: false, user: user);
  }

  void _dismiss(UserModel user) {
    setState(() => _users.removeWhere((u) => u.id == user.id));
  }

  @override
  Widget build(BuildContext context) {
    if (_users.isEmpty) return const SizedBox.shrink();

    return Container(
      color: AppColorConstants.cardColor,
      padding: const EdgeInsets.only(top: 14, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text('People You May Know',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColorConstants.mainTextColor)),
                ),
                GestureDetector(
                  onTap: () => Get.to(() => const FriendsScreen(initialTab: 4)),
                  child: Text(seeAllString.tr,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColorConstants.themeColor)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 250,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _users.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) => _card(_users[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(UserModel user) {
    final String display =
        (user.name != null && user.name!.trim().isNotEmpty)
            ? user.name!
            : user.userName;
    final String initial =
        display.trim().isEmpty ? '?' : display.trim()[0].toUpperCase();
    final bool hasPic = user.picture != null && user.picture!.isNotEmpty;
    final status = user.followingStatus;

    return Container(
      width: 150,
      decoration: BoxDecoration(
        color: AppColorConstants.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColorConstants.dividerColor.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: () => Get.to(
                () => OtherUserProfile(userId: user.id, user: user)),
            child: SizedBox(
              height: 112,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  hasPic
                      ? CachedNetworkImage(
                          imageUrl: user.picture!,
                          fit: BoxFit.cover,
                          errorWidget: (c, u, e) => _initialBox(initial),
                          placeholder: (c, u) => _initialBox(initial),
                        )
                      : _initialBox(initial),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: () => _dismiss(user),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle),
                        child: const Icon(Icons.close,
                            size: 14, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(display,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColorConstants.mainTextColor)),
                const SizedBox(height: 2),
                Text('@${user.userName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12,
                        color: AppColorConstants.subHeadingTextColor)),
              ],
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: SizedBox(
              height: 34,
              child: status == FollowingStatus.notFollowing
                  ? ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        backgroundColor: AppColorConstants.themeColor,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => _follow(user),
                      icon: const Icon(Icons.person_add_alt_1, size: 16),
                      label: Text(
                          user.isFollower == true
                              ? followBackString.tr
                              : followString.tr,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                    )
                  : OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        side: BorderSide(
                            color: AppColorConstants.themeColor
                                .withValues(alpha: 0.5)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => _undo(user),
                      child: Text(
                          status == FollowingStatus.requested
                              ? requestedString.tr
                              : followingString.tr,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColorConstants.themeColor)),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _initialBox(String initial) {
    return Container(
      color: AppColorConstants.themeColor.withValues(alpha: 0.15),
      alignment: Alignment.center,
      child: Text(initial,
          style: TextStyle(
              fontSize: 44,
              fontWeight: FontWeight.w800,
              color: AppColorConstants.themeColor)),
    );
  }
}
