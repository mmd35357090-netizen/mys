import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import '../../api_handler/apis/friends_api.dart';
import '../../api_handler/apis/misc_api.dart';
import '../../api_handler/apis/users_api.dart';
import '../../components/sm_tab_bar.dart';
import '../../components/user_card.dart';
import '../../controllers/chat_and_call/chat_detail_controller.dart';
import '../../model/api_meta_data.dart';
import '../chat/chat_detail.dart';
import '../settings_menu/settings_controller.dart';
import 'other_user_profile.dart';

/// Friends hub: requests I received, all friends (search + sort), requests I
/// sent, friends who are online now, and suggestions. A friend is somebody who
/// follows me and whom I follow.
class FriendsScreen extends StatefulWidget {
  /// 0 requests, 1 all friends, 2 sent, 3 online, 4 suggestions
  final int initialTab;

  const FriendsScreen({super.key, this.initialTab = 0});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  // lets us reload the requests list when accept / decline fails
  final _requestsKey = GlobalKey<_UserListTabState>();
  // null until the count is known
  int? _requestCount;
  int? _sentCount;

  // all my friends (every page), used by the "All Friends" and "Online" tabs
  final List<UserModel> _friends = [];
  bool _friendsDone = false;
  final TextEditingController _search = TextEditingController();
  int _sort = 0; // 0 default, 1 A-Z, 2 Z-A

  @override
  void initState() {
    super.initState();
    MiscApi.getFollowRequests(
        page: 1,
        resultCallback: (_, meta) => _setCount(requests: meta.totalCount));
    FriendsApi.getSentRequests(
        page: 1,
        resultCallback: (_, meta) => _setCount(sent: meta.totalCount));
    _loadFriends(1);
    // never show the loader for ever if the request fails
    Future.delayed(const Duration(seconds: 12), () {
      if (mounted && !_friendsDone) setState(() => _friendsDone = true);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _loadFriends(int page) {
    FriendsApi.getFriends(
        page: page,
        resultCallback: (result, meta) {
          if (!mounted) return;
          setState(() {
            for (final u in result) {
              if (_friends.indexWhere((e) => e.id == u.id) < 0) _friends.add(u);
            }
          });
          if (meta.currentPage < meta.pageCount && page < 30) {
            _loadFriends(page + 1);
          } else {
            setState(() => _friendsDone = true);
          }
        });
  }

  void _setCount({int? requests, int? sent}) {
    if (!mounted) return;
    setState(() {
      if (requests != null) _requestCount = requests;
      if (sent != null) _sentCount = sent;
    });
  }

  String _label(String title, int? count) =>
      count == null ? title : '$title ($count)';

  List<UserModel> _visibleFriends({required bool onlineOnly}) {
    final q = _search.text.trim().toLowerCase();
    var list = _friends.where((u) {
      if (onlineOnly && !u.isOnline) return false;
      if (q.isEmpty) return true;
      return (u.name ?? '').toLowerCase().contains(q) ||
          u.userName.toLowerCase().contains(q);
    }).toList();
    String key(UserModel u) =>
        ((u.name ?? '').trim().isNotEmpty ? u.name! : u.userName).toLowerCase();
    if (_sort == 1) list.sort((a, b) => key(a).compareTo(key(b)));
    if (_sort == 2) list.sort((a, b) => key(b).compareTo(key(a)));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final int onlineCount = _friends.where((u) => u.isOnline).length;
    final tabs = [
      _label(requestsString.tr, _requestCount),
      _label(friendsString.tr, _friendsDone || _friends.isNotEmpty ? _friends.length : null),
      _label(sentRequestsString.tr, _sentCount),
      onlineCount > 0 ? 'Online ($onlineCount)' : 'Online',
      suggestionsString.tr,
    ];

    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: DefaultTabController(
        length: tabs.length,
        initialIndex: widget.initialTab.clamp(0, tabs.length - 1).toInt(),
        child: Column(
          children: [
            backNavigationBar(title: friendsString.tr),
            SMTabBar(tabs: tabs, canScroll: true),
            Expanded(
              child: TabBarView(
                children: [
                  // 1. requests I received
                  _UserListTab(
                    key: _requestsKey,
                    onTotal: (n) => _setCount(requests: n),
                    onRemoved: () => _setCount(
                        requests: ((_requestCount ?? 1) - 1)
                            .clamp(0, 1 << 30)
                            .toInt()),
                    emptyText: noRequestsString.tr,
                    loader: (page, done) {
                      MiscApi.getFollowRequests(
                          page: page,
                          resultCallback: (result, meta) => done(
                              result.map((e) => e.sender).toList(), meta));
                    },
                    tileBuilder: (user, remove, refresh) => _RequestCard(
                      user: user,
                      acceptCallback: () {
                        remove();
                        MiscApi.acceptFollowRequest(
                            userId: user.id,
                            resultCallback: (ok) {
                              if (!ok) {
                                AppUtil.showToast(
                                    message: 'Could not accept the request',
                                    isSuccess: false);
                                _requestsKey.currentState?._refresh();
                              }
                            },
                            completionHandler: () {
                              Get.find<UserProfileManager>().refreshProfile();
                              _friends.clear();
                              _friendsDone = false;
                              _loadFriends(1);
                            });
                      },
                      declineCallback: () {
                        remove();
                        MiscApi.declineFollowRequest(
                            userId: user.id,
                            resultCallback: (ok) {
                              if (!ok) {
                                AppUtil.showToast(
                                    message: 'Could not delete the request',
                                    isSuccess: false);
                                _requestsKey.currentState?._refresh();
                              }
                            });
                      },
                    ),
                  ),
                  // 2. all friends (search + sort)
                  _friendsTab(onlineOnly: false),
                  // 3. requests I sent
                  _UserListTab(
                    onTotal: (n) => _setCount(sent: n),
                    onRemoved: () => _setCount(
                        sent: ((_sentCount ?? 1) - 1)
                            .clamp(0, 1 << 30)
                            .toInt()),
                    emptyText: noSentRequestsString.tr,
                    loader: (page, done) => FriendsApi.getSentRequests(
                        page: page, resultCallback: done),
                    tileBuilder: (user, remove, refresh) => _SentTile(
                      user: user,
                      cancelCallback: () {
                        remove();
                        FriendsApi.cancelSentRequest(
                            userId: user.id, resultCallback: (_) {});
                      },
                    ),
                  ),
                  // 4. friends online now
                  _friendsTab(onlineOnly: true),
                  // 5. suggestions
                  _UserListTab(
                    emptyText: noSuggestionsString.tr,
                    loader: (page, done) {
                      UsersApi.getSuggestedUsers(
                          page: page,
                          resultCallback: (result) => done(
                              result,
                              APIMetaData(
                                  totalCount: result.length,
                                  pageCount: 1,
                                  currentPage: 1,
                                  perPage: result.length)));
                    },
                    tileBuilder: (user, remove, refresh) => UserTile(
                      profile: user,
                      followCallback: () {
                        user.followingStatus = user.isPrivateProfile
                            ? FollowingStatus.requested
                            : FollowingStatus.following;
                        refresh();
                        UsersApi.followUnfollowUser(
                            isFollowing: true, user: user);
                      },
                      unFollowCallback: () {
                        user.followingStatus = FollowingStatus.notFollowing;
                        refresh();
                        UsersApi.followUnfollowUser(
                            isFollowing: false, user: user);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _friendsTab({required bool onlineOnly}) {
    if (!_friendsDone && _friends.isEmpty) {
      return const ShimmerUsers().hp(DesignConstants.horizontalPadding);
    }
    final list = _visibleFriends(onlineOnly: onlineOnly);
    final String emptyText = onlineOnly
        ? 'No friends are online right now'
        : (_friends.isEmpty ? noFriendsString.tr : 'No friends found');

    return Column(
      children: [
        if (!onlineOnly)
          Container(
            color: AppColorConstants.cardColor,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(children: [
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search here...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() => _search.clear())),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  filled: true,
                  fillColor: AppColorConstants.backgroundColor,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: BorderSide(
                          color: AppColorConstants.dividerColor)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: BorderSide(
                          color: AppColorConstants.dividerColor)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide:
                          BorderSide(color: AppColorConstants.themeColor)),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: Heading6Text('${list.length} ${friendsString.tr}',
                        weight: TextWeight.bold)),
                PopupMenuButton<int>(
                  onSelected: (v) => setState(() => _sort = v),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 0, child: Text('Default')),
                    PopupMenuItem(value: 1, child: Text('Name A - Z')),
                    PopupMenuItem(value: 2, child: Text('Name Z - A')),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border:
                          Border.all(color: AppColorConstants.dividerColor),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.sort_rounded, size: 18),
                      const SizedBox(width: 6),
                      BodyMediumText(
                          _sort == 0
                              ? 'Default'
                              : _sort == 1
                                  ? 'A - Z'
                                  : 'Z - A',
                          weight: TextWeight.medium),
                    ]),
                  ),
                ),
              ]),
            ]),
          ),
        Expanded(
          child: list.isEmpty
              ? ListView(children: [
                  const SizedBox(height: 120),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Center(
                        child: BodyLargeText(emptyText,
                            textAlign: TextAlign.center,
                            color: AppColorConstants.subHeadingTextColor)),
                  ),
                ])
              : ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                      DesignConstants.horizontalPadding,
                      14,
                      DesignConstants.horizontalPadding,
                      60),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _FriendTile(
                    user: list[i],
                    onUnfriended: () => setState(
                        () => _friends.removeWhere((e) => e.id == list[i].id)),
                  ),
                ),
        ),
      ],
    );
  }
}

BoxDecoration _cardDecoration() => BoxDecoration(
      color: AppColorConstants.cardColor,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
          color: AppColorConstants.dividerColor.withValues(alpha: 0.5),
          width: 0.6),
      boxShadow: [
        BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4))
      ],
    );

void _openProfile(UserModel user) {
  Get.to(() => OtherUserProfile(userId: user.id, user: user));
}

/// Friend request I received: avatar and name on the left, Accept / Decline under the name.
class _RequestCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback acceptCallback;
  final VoidCallback declineCallback;

  const _RequestCard(
      {required this.user,
      required this.acceptCallback,
      required this.declineCallback});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        UserAvatarView(
          user: user,
          size: 56,
          hideLiveIndicator: true,
          hideOnlineIndicator: true,
        ).ripple(() => _openProfile(user)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            UserNameLines(profile: user).ripple(() => _openProfile(user)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: AppThemeButton(
                      text: acceptString.tr, onPress: acceptCallback),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: AppThemeBorderButton(
                      backgroundColor: AppColorConstants.cardColor,
                      text: declineString.tr,
                      onPress: declineCallback),
                ),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

/// One friend: avatar, name + @username, chat button and a menu.
class _FriendTile extends StatelessWidget {
  final UserModel user;
  final VoidCallback onUnfriended;

  const _FriendTile({required this.user, required this.onUnfriended});

  void _chat() {
    final ChatDetailController chat = Get.find();
    Loader.show(status: loadingString.tr);
    chat.getChatRoomWithUser(
        userId: user.id,
        callback: (room) {
          Loader.dismiss();
          Get.to(() => ChatDetail(chatRoom: room));
        });
  }

  void _unfriend(BuildContext context) {
    final String who =
        (user.name ?? '').trim().isNotEmpty ? user.name! : user.userName;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Unfriend?'),
        content: Text('You will stop following $who.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(cancelString.tr)),
          TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                user.followingStatus = FollowingStatus.notFollowing;
                UsersApi.followUnfollowUser(isFollowing: false, user: user);
                onUnfriended();
              },
              child: const Text('Unfriend',
                  style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool chatOn = true;
    try {
      chatOn = Get.find<SettingsController>().setting.value!.enableChat;
    } catch (_) {}

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      decoration: _cardDecoration(),
      child: Row(children: [
        Expanded(
          child: Row(children: [
            UserAvatarView(
              user: user,
              size: 52,
              hideLiveIndicator: true,
            ),
            const SizedBox(width: 12),
            Expanded(child: UserNameLines(profile: user)),
          ]).ripple(() => _openProfile(user)),
        ),
        if (chatOn)
          IconButton(
            onPressed: _chat,
            icon: Icon(Icons.chat_bubble_outline_rounded,
                color: AppColorConstants.themeColor),
          ),
        PopupMenuButton<int>(
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (v) {
            if (v == 0) _openProfile(user);
            if (v == 1) _unfriend(context);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 0, child: Text('View profile')),
            PopupMenuItem(value: 1, child: Text('Unfriend')),
          ],
        ),
      ]),
    );
  }
}

/// A request I sent: name, "Request sent - 20h ago" and Cancel Request.
class _SentTile extends StatelessWidget {
  final UserModel user;
  final VoidCallback cancelCallback;

  const _SentTile({required this.user, required this.cancelCallback});

  String? _ago() {
    int? t = FriendsApi.sentAt[user.id];
    if (t == null || t <= 0) return null;
    if (t > 1000000000000) t = t ~/ 1000; // milliseconds
    final d = DateTime.now()
        .difference(DateTime.fromMillisecondsSinceEpoch(t * 1000));
    if (d.isNegative || d.inMinutes < 1) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final String? ago = _ago();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Row(children: [
        Expanded(
          child: Row(children: [
            UserAvatarView(
              user: user,
              size: 52,
              hideLiveIndicator: true,
              hideOnlineIndicator: true,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UserNameLines(profile: user),
                    const SizedBox(height: 4),
                    BodySmallText(
                        ago == null ? 'Request sent' : 'Request sent \u2022 $ago',
                        color: AppColorConstants.subHeadingTextColor),
                  ]),
            ),
          ]).ripple(() => _openProfile(user)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColorConstants.red.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: BodyMediumText('Cancel',
              weight: TextWeight.semiBold, color: AppColorConstants.red),
        ).ripple(cancelCallback),
      ]),
    );
  }
}

typedef _Loader = void Function(
    int page, void Function(List<UserModel>, APIMetaData) done);

/// A pull-to-refresh, infinite scrolling list of users.
class _UserListTab extends StatefulWidget {
  final _Loader loader;
  final Widget Function(
          UserModel user, VoidCallback removeSelf, VoidCallback refresh)
      tileBuilder;
  final String emptyText;
  final void Function(int total)? onTotal;
  final VoidCallback? onRemoved;

  const _UserListTab(
      {super.key,
      required this.loader,
      required this.tileBuilder,
      required this.emptyText,
      this.onTotal,
      this.onRemoved});

  @override
  State<_UserListTab> createState() => _UserListTabState();
}

class _UserListTabState extends State<_UserListTab>
    with AutomaticKeepAliveClientMixin {
  final List<UserModel> _users = [];
  final ScrollController _scrollController = ScrollController();
  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  bool _firstLoadDone = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        _load();
      }
    });
    _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    _users.clear();
    _page = 1;
    _hasMore = true;
    _firstLoadDone = false;
    _loading = false;
    _load();
  }

  void _load() {
    if (_loading || !_hasMore) return;
    _loading = true;
    widget.loader(_page, (result, meta) {
      if (!mounted) return;
      setState(() {
        for (final user in result) {
          if (_users.indexWhere((e) => e.id == user.id) < 0) {
            _users.add(user);
          }
        }
        _hasMore = meta.currentPage < meta.pageCount;
        widget.onTotal?.call(meta.totalCount);
        _page += 1;
        _loading = false;
        _firstLoadDone = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (!_firstLoadDone) {
      return const ShimmerUsers().hp(DesignConstants.horizontalPadding);
    }

    if (_users.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(children: [
          const SizedBox(height: 120),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Center(
                child: BodyLargeText(widget.emptyText,
                    textAlign: TextAlign.center,
                    color: AppColorConstants.subHeadingTextColor)),
          ),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        controller: _scrollController,
        padding: EdgeInsets.only(
            top: 16,
            bottom: 60,
            left: DesignConstants.horizontalPadding,
            right: DesignConstants.horizontalPadding),
        itemCount: _users.length,
        itemBuilder: (context, index) {
          final user = _users[index];
          return widget.tileBuilder(user, () {
            setState(() => _users.removeWhere((e) => e.id == user.id));
            widget.onRemoved?.call();
          }, () => setState(() {}));
        },
        separatorBuilder: (_, __) => const SizedBox(height: 12),
      ),
    );
  }
}
