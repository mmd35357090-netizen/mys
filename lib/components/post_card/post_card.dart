import 'dart:ui' show ImageFilter;
import 'package:flare_flutter/flare_actor.dart';
import 'package:flare_flutter/flare_controls.dart';
import 'package:foap/components/photos_view/post_image_viewer.dart';
import 'package:foap/components/post_card/poll_post_tile.dart';
import 'package:foap/components/post_card/post_user_info.dart';
import 'package:foap/components/post_card/reshared_post_card.dart';
import 'package:foap/components/post_card/post_text_widget.dart';
import 'package:foap/components/post_card/share_post.dart';
import 'package:foap/controllers/clubs/clubs_controller.dart';
import 'package:foap/helper/imports/competition_imports.dart';
import 'package:foap/helper/imports/event_imports.dart';
import 'package:foap/screens/fund_raising/fund_raising_campaign_detail.dart';
import 'package:foap/screens/jobs_listing/job_detail.dart';
import 'package:foap/screens/near_by_offers/offer_detail.dart';
import 'package:foap/components/post_card/video_widget.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/helper/imports/post_imports.dart';
import 'package:foap/theme/app_design.dart';
import 'package:foap/screens/shop_feature/home/ad_detail_screen.dart';
import 'package:profanity_filter/profanity_filter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:visibility_detector/visibility_detector.dart';
import '../../controllers/chat_and_call/chat_detail_controller.dart';
import '../../controllers/coupons/near_by_offers.dart';
import '../../controllers/fund_raising/fund_raising_controller.dart';
import '../../controllers/home/home_controller.dart';
import '../../controllers/post/comments_controller.dart';
import '../../screens/post/liked_by_users.dart';
import '../../controllers/post/promotion_controller.dart';
import '../../api_handler/apis/promotion_api.dart';
import '../../model/post_promotion_model.dart';
import '../../screens/chat/chat_detail.dart';
import '../../screens/club/club_detail.dart';
import '../../screens/home_feed/comments_screen.dart';
import '../../screens/live/gifts_list.dart';
import '../../screens/post/post_promotion/post_promotion.dart';
import '../../screens/post/view_post_insight.dart';
import '../../screens/profile/other_user_profile.dart';
import 'audio_tile.dart';
import 'classified_product_post_tile.dart';
import 'club_post_tile.dart';
import 'competition_post_tile.dart';
import 'event_post_tile.dart';
import 'fund_raising_campaign_tile.dart';
import 'job_post_tile.dart';
import 'offer_post_tile.dart';

class PostMediaTile extends StatelessWidget {
  final PostCardController postCardController = Get.find();
  final HomeController homeController = Get.find();

  final PostModel model;
  final bool isResharedPost;
  final VoidCallback? onDoubleTap; // keeps "double tap to like" working on photos

  PostMediaTile(
      {super.key, required this.model, required this.isResharedPost, this.onDoubleTap});

  @override
  Widget build(BuildContext context) {
    return mediaTile();
  }

  Widget mediaTile() {
    if (model.gallery.length > 1) {
      return SizedBox(
        height: 350,
        child: Stack(
          children: [
            WKCarouselSlider(
              items: mediaList(isResharedPost),
              // aspectRatio: 1,
              enlargeCenterPage: false,
              enableInfiniteScroll: false,
              height: double.infinity,
              viewportFraction: 1,
              onPageChanged: (index) {
                postCardController.updateGallerySlider(index, model.id);
              },
            ),
            Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Align(
                  alignment: Alignment.center,
                  child: Obx(
                    () {
                      return WKIndicator1(
                        dotsCount: model.gallery.length,
                        position: (postCardController
                                .postScrollIndexMapping[model.id] ??
                            0),
                        activeDotColor: AppColorConstants.themeColor,
                        dotColor: AppColorConstants.disabledColor,
                      );
                    },
                  ),
                ))
          ],
        ),
      );
    } else {
      return model.contentType == PostContentType.media
          ? model.gallery.first.isVideoPost == true
              ? videoPostTile(
                  media: model.gallery.first, isReshared: isResharedPost)
              : model.gallery.first.isAudioPost
                  ? AudioPostTile(
                      post: model,
                      isResharedPost: isResharedPost,
                    )
                  : photoPostTile(model.gallery.first)
          : model.contentType == PostContentType.event
              ? EventPostTile(
                  post: model,
                  isResharedPost: isResharedPost,
                )
              : model.contentType == PostContentType.competitionAdded ||
                      model.contentType ==
                          PostContentType.competitionResultDeclared
                  ? CompetitionPostTile(
                      post: model,
                      isResharedPost: isResharedPost,
                    )
                  : model.contentType == PostContentType.fundRaising
                      ? FundRaisingCampaignPostTile(
                          post: model,
                          isResharedPost: isResharedPost,
                        )
                      : model.contentType == PostContentType.job
                          ? JobPostTile(
                              post: model,
                              isResharedPost: isResharedPost,
                            )
                          : model.contentType == PostContentType.offer
                              ? OfferPostTile(
                                  post: model,
                                  isResharedPost: isResharedPost,
                                )
                              : model.contentType ==
                                      PostContentType.classified
                                  ? ClassifiedProductPostTile(
                                      post: model,
                                      isResharedPost: isResharedPost,
                                    )
                                  : model.contentType ==
                                          PostContentType.donation
                                      ? FundRaisingCampaignPostTile(
                                          post: model,
                                          isResharedPost: isResharedPost,
                                        )
                                      : model.contentType ==
                                              PostContentType.club
                                          ? ClubPostTile(
                                              post: model,
                                              isResharedPost:
                                                  isResharedPost,
                                            )
                                          : model.contentType ==
                                                  PostContentType.poll
                                              ? PollPostTile(
                                                  post: model,
                                                  isResharedPost:
                                                      isResharedPost,
                                                )
                                              : Container();
    }
  }

  List<Widget> mediaList(bool isReshared) {
    return model.gallery.map((item) {
      if (item.isVideoPost == true) {
        return videoPostTile(media: item, isReshared: isReshared);
      } else {
        return photoPostTile(item);
      }
    }).toList();
  }

  Widget videoPostTile(
      {required PostGallery media, required bool isReshared}) {
    return VisibilityDetector(
      key: Key(media.id.toString()),
      onVisibilityChanged: (visibilityInfo) {
        var visiblePercentage = visibilityInfo.visibleFraction * 100;
        homeController.setCurrentVisibleVideo(
            media: media, visibility: visiblePercentage);
      },
      child: Obx(() => VideoPostTile(
            media: media,
            width: isReshared
                ? Get.width -
                    ((DesignConstants.horizontalPadding * 3) + 10)
                : Get.width,
            url: media.filePath,
            isLocalFile: false,
            play: homeController.currentVisibleVideoId.value == media.id,
            onTapActionHandler: () {},
          )),
    );
  }

  /// Opens the photos of this post in the full screen viewer (swipe, zoom, save). Videos are not affected.
  void _openPhoto(PostGallery media) {
    final photos = model.gallery.where((g) => g.isVideoPost != true && g.isAudioPost != true).toList();
    final i = photos.indexWhere((g) => g.id == media.id);
    Get.to(() => PostImageViewer(urls: photos.map((g) => g.filePath).toList(), initialIndex: i < 0 ? 0 : i));
  }

  Widget photoPostTile(PostGallery media) {
    return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openPhoto(media),
        onDoubleTap: onDoubleTap,
        child: _photoImage(media));
  }

  Widget _photoImage(PostGallery media) {
    return CachedNetworkImage(
      imageUrl: media.filePath,
      fit: BoxFit.cover,
      width: Get.width,
      placeholder: (context, url) =>
          AppUtil.addProgressIndicator(size: 100),
      errorWidget: (context, url, error) => Container(
        height: 200,
        width: Get.width,
        color: AppColorConstants.cardColor,
        child: Icon(Icons.broken_image_outlined,
            size: 32, color: AppColorConstants.disabledColor),
      ),
    );
  }
}

class PostContent extends StatelessWidget {
  final PostModel model;
  final PostCardController postCardController = Get.find();

  final FlareControls flareControls = FlareControls();

  final bool isSponsored;

  PostContent({
    super.key,
    required this.model,
    required this.isSponsored,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
            onDoubleTap: () {
              if (!model.isLocked) {
                postCardController.likeUnlikePost(post: model);
                flareControls.play("like");
              }
            },
            child: Stack(
              children: [
                if (!model.isLocked)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (model.postTitle.isNotEmpty)
                        RichTextPostTitle(model: model).setPadding(
                            left: DesignConstants.horizontalPadding / 2,
                            right: DesignConstants.horizontalPadding / 2,
                            bottom: 25),
                      PostMediaTile(
                        model: model,
                        isResharedPost: model.sharedPost != null,
                        onDoubleTap: () {
                          if (!model.isLocked) {
                            postCardController.likeUnlikePost(post: model);
                            flareControls.play("like");
                          }
                        },
                      ),
                      if (model.sharedPost != null)
                        ResharedPostCard(model: model.sharedPost!)
                            .setPadding(
                                left: DesignConstants.horizontalPadding,
                                right: 10,
                                top: 5,
                                bottom: 15),
                    ],
                  ),
                if (!model.isLocked)
                  Obx(() => Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        bottom: 0,
                        child: SizedBox(
                            width: double.infinity,
                            height: double.infinity,
                            child: Center(
                              child: SizedBox(
                                width: 80,
                                height: 80,
                                child: FlareActor(
                                  'assets/like.flr',
                                  controller: flareControls,
                                  animation: 'idle',
                                  color: postCardController.likedPosts
                                              .contains(model) ||
                                          model.isLike
                                      ? Colors.red
                                      : Colors.white,
                                ),
                              ),
                            )),
                      )),
                if (model.isLocked)
                  _lockedTeaser().ripple(() {
                    Get.to(OtherUserProfile(
                        userId: model.user.id, user: model.user));
                  })
              ],
            )),
      ],
    );
  }

  /// Subscribers-only post as seen by everybody else: the picture is shown
  /// heavily blurred behind a lock badge, so people get a hint of what they
  /// would unlock instead of a plain locked box.
  Widget _lockedTeaser() {
    String preview = '';
    if (model.gallery.isNotEmpty) {
      final g = model.gallery.first;
      preview = (g.mediaType == 2 ? g.videoThumbnail : g.filePath) ?? '';
      if (g.mediaType == 3) preview = '';
    }
    final fallback = Container(color: AppColorConstants.themeColor);
    return SizedBox(
      height: 350,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (preview.startsWith('http'))
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Image.network(preview,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => fallback),
            )
          else
            fallback,
          Container(color: Colors.black.withValues(alpha: 0.30)),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.5), width: 1),
                ),
                child:
                    const Icon(Icons.lock_rounded, color: Colors.white, size: 40),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Heading5Text(
                  subscribeToViewThisContentString.tr
                      .replaceAll('{{userName}}', model.user.userName),
                  color: Colors.white,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: BodyMediumText(subscribeString.tr,
                    weight: TextWeight.bold,
                    color: AppColorConstants.themeColor),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void openClubDetail() async {
    Get.to(() => ClubDetail(
        club: model.postedInClub!,
        needRefreshCallback: () {},
        deleteCallback: (club) {}));
  }
}

class PostCard extends StatefulWidget {
  final PostModel model;

  final VoidCallback removePostHandler;
  final VoidCallback blockUserHandler;

  const PostCard({
    super.key,
    required this.model,
    required this.removePostHandler,
    required this.blockUserHandler,
  });

  @override
  PostCardState createState() => PostCardState();
}

class PostCardState extends State<PostCard> {
  final HomeController homeController = Get.find();
  final PostCardController postCardController = Get.find();
  final ChatDetailController chatDetailController = Get.find();

  final PromotionController _promotionController = Get.find();
  final ChatDetailController _chatDetailController = Get.find();

  TextEditingController commentInputField = TextEditingController();
  final CommentsController _commentsController = CommentsController();

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
        key: Key(widget.model.id.toString()),
        onVisibilityChanged: (visibilityInfo) {
          var visiblePercentage = visibilityInfo.visibleFraction * 100;
          if (visiblePercentage >= 80) {
            postCardController.postView(
                postId: widget.model.id,
                source: widget.model.postPromotionData != null
                    ? ItemViewSource.promotion
                    : ItemViewSource.normal,
                postPromotionId: widget.model.postPromotionData?.id);
          }
        },
        child: Container(
            // Full-bleed card separated from its neighbours by a soft
            // gap and hairline borders (feed-style, no harsh dividers).
            clipBehavior: Clip.antiAlias,
            margin: const EdgeInsets.fromLTRB(8, 4, 8, 10),
            padding: const EdgeInsets.only(
                top: AppSpacing.md, bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColorConstants.cardColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                  color: AppColorConstants.dividerColor.withValues(alpha: 0.5),
                  width: 0.6),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 6)),
              ],
            ),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                      child: PostUserInfo(
                    post: widget.model,
                    isSponsored: widget.model.postPromotionData != null,
                    removePostHandler: widget.removePostHandler,
                    blockUserHandler: widget.blockUserHandler,
                    isResharedPost: false,
                  )),
                ],
              ).setPadding(
                  left: DesignConstants.horizontalPadding / 2,
                  right: DesignConstants.horizontalPadding / 2,
                  bottom: 16),
              PostContent(
                model: widget.model,
                isSponsored: widget.model.postPromotionData != null,
              ),
              if (widget.model.isMyPost)
                Container(
                  color: AppColorConstants.cardColor.darken(),
                  height: 50,
                  width: double.infinity,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      BodyLargeText(
                        viewInsightsString.tr,
                        weight: TextWeight.semiBold,
                      ).ripple(() {
                        Get.to(() => ViewPostInsights(post: widget.model));
                      }),
                      AppThemeButton(
                          text: boostPost.tr,
                          cornerRadius: 5,
                          height: 36,
                          onPress: () {
                            _promotionController
                                .setPromotingPost(widget.model);
                            Get.to(() => PostPromotionScreen());
                          })
                    ],
                  ).hp(DesignConstants.horizontalPadding),
                ),
              if (!widget.model.isMyPost &&
                  widget.model.isPendingCollaborationRequest)
                Container(
                  color: AppColorConstants.cardColor.darken(),
                  height: 50,
                  width: double.infinity,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      BodyLargeText(
                        collaborationRequestString.tr,
                        weight: TextWeight.semiBold,
                      ),
                      Row(
                        children: [
                          AppThemeButton(
                              text: acceptString.tr,
                              cornerRadius: 5,
                              height: 36,
                              onPress: () {
                                AddPostController controller = Get.find();
                                controller.updateCollaborationStatus(
                                    id: widget.model.myCollaboration.id,
                                    status:
                                        CollaborationStatusType.accepted);
                                setState(() {
                                  widget.model.acceptMyCollaboration();
                                });
                              }),
                          const SizedBox(
                            width: 5,
                          ),
                          AppThemeButton(
                              backgroundColor: AppColorConstants.red,
                              text: rejectString.tr,
                              cornerRadius: 5,
                              height: 36,
                              onPress: () {
                                setState(() {
                                  widget.model.removeMyCollaboration();
                                });
                                AddPostController controller = Get.find();
                                controller.updateCollaborationStatus(
                                    id: widget.model.myCollaboration.id,
                                    status:
                                        CollaborationStatusType.rejected);
                              })
                        ],
                      )
                    ],
                  ).hp(DesignConstants.horizontalPadding),
                ),
              const SizedBox(
                height: AppSpacing.md,
              ),
              if (widget.model.postPromotionData != null)
                sponsoredPostView().bP16,
              commentAndLikeWidget()
                  .hp(DesignConstants.horizontalPadding / 2),
            ])));
  }

  Widget sponsoredPostView() {
    final PostPromotionModel? promo = widget.model.postPromotionData;
    final GoalType? goal = promo?.type;
    // "only reach" ads have no button
    if (goal == GoalType.reach) {
      return const SizedBox();
    }
    final String ownText = (promo?.urlText ?? '').trim();
    final String label = goal == GoalType.website
        ? (ownText.isNotEmpty ? ownText : learnMore.tr)
        : goal == GoalType.whatsapp
            ? (ownText.isNotEmpty ? ownText : 'WhatsApp us')
            : goal == GoalType.call
                ? (ownText.isNotEmpty ? ownText : 'Call now')
                : goal == GoalType.message
                    ? sendMessagesString.tr
                    : viewProfileString.tr;
    return Container(
      decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
        AppColorConstants.themeColor,
        AppColorConstants.themeColor.withValues(alpha: 0.78)
      ])),
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              Icon(
                  goal == GoalType.whatsapp
                      ? Icons.chat_rounded
                      : goal == GoalType.call
                          ? Icons.call_rounded
                          : goal == GoalType.website
                              ? Icons.open_in_new_rounded
                              : goal == GoalType.message
                                  ? Icons.chat_bubble_rounded
                                  : Icons.person_rounded,
                  color: Colors.white,
                  size: 20),
              const SizedBox(width: 10),
              BodyLargeText(
                label,
                color: Colors.white,
                weight: TextWeight.semiBold,
              ),
            ]),
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle),
              child: const Icon(Icons.arrow_forward_rounded,
                  size: 18, color: Colors.white),
            )
          ])).ripple(() {
        // count the tap for the advertiser's campaign report
        final int? promotionId = promo?.id;
        if (promotionId != null && promotionId > 0) {
          PromotionApi.trackEvent(promotionId: promotionId, event: 'click');
          PromotionApi.trackEvent(
              promotionId: promotionId,
              event: goal == GoalType.website
                  ? 'website'
                  : goal == GoalType.message
                      ? 'message'
                      : goal == GoalType.whatsapp
                          ? 'whatsapp'
                          : goal == GoalType.call
                              ? 'call'
                              : 'profile_visit');
        }
        _openPromotionAction(promo);
      }),
    );
  }

  /// What the sponsored button does for each goal.
  void _openPromotionAction(PostPromotionModel? promo) {
    final GoalType? goal = promo?.type;
    final String value = (promo?.url ?? '').trim();
    if (goal == GoalType.website) {
      launchUrl(Uri.parse(value), mode: LaunchMode.externalApplication)
          .catchError((_) => false);
    } else if (goal == GoalType.whatsapp) {
      // opens WhatsApp with a chat to the advertiser's number
      launchUrl(Uri.parse('https://wa.me/${value.replaceAll(RegExp(r'[^0-9]'), '')}'),
              mode: LaunchMode.externalApplication)
          .then((ok) {
        if (!ok) {
          AppUtil.showToast(message: 'WhatsApp could not be opened', isSuccess: false);
        }
      }).catchError((_) {
        AppUtil.showToast(message: 'WhatsApp could not be opened', isSuccess: false);
      });
    } else if (goal == GoalType.call) {
      // opens the phone dialer with the number, the person only has to press call
      launchUrl(Uri(scheme: 'tel', path: '+${value.replaceAll(RegExp(r'[^0-9]'), '')}'))
          .catchError((_) => false);
    } else if (goal == GoalType.message) {
      openChatRoom();
    } else {
      Get.to(() => OtherUserProfile(
          userId: widget.model.user.id, user: widget.model.user));
    }
  }

  Widget _actionChip({
    required Widget icon,
    String? label,
    Color? tint,
    VoidCallback? onTap,
    VoidCallback? onLabelTap,
  }) {
    final Color base = tint ?? AppColorConstants.iconColor;
    return Material(
      color: base.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              if (label != null) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onLabelTap ?? onTap,
                  child: BodyMediumText(
                    label,
                    weight: TextWeight.semiBold,
                    color: AppColorConstants.mainTextColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget commentAndLikeWidget() {
    return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Obx(() {
            final bool liked =
                postCardController.likedPosts.contains(widget.model) ||
                    widget.model.isLike;
            int totalLikes = widget.model.totalLike;
            if (postCardController.likedPosts.contains(widget.model)) {
              totalLikes = postCardController.likedPosts
                  .where((e) => e.id == widget.model.id)
                  .first
                  .totalLike;
            }
            return AnimatedScale(
              scale: liked ? 1.0 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: _actionChip(
                tint: liked ? AppColorConstants.red : null,
                icon: ThemeIconWidget(
                  liked ? ThemeIcon.favFilled : ThemeIcon.fav,
                  color: liked
                      ? AppColorConstants.red
                      : AppColorConstants.iconColor,
                  size: 18,
                ),
                label: '$totalLikes',
                onTap: () {
                  postCardController.likeUnlikePost(post: widget.model);
                },
                onLabelTap: () {
                  Get.to(() => LikedByUsers(postId: widget.model.id));
                },
              ),
            );
          }),
          if (widget.model.commentsEnabled)
            _actionChip(
              icon: ThemeIconWidget(ThemeIcon.message, size: 18),
              label: '${widget.model.totalComment}',
              onTap: () {
                openComments();
              },
            ),
          _actionChip(
            icon: ThemeIconWidget(ThemeIcon.eye, size: 18),
            label: '${widget.model.totalView}',
          ),
          if (widget.model.sharedPost == null && widget.model.audience == 1)
            _actionChip(
              icon: ThemeIconWidget(ThemeIcon.share, size: 18),
              label: '${widget.model.totalShare}',
              onTap: () {
                showModalBottomSheet(
                    backgroundColor: Colors.transparent,
                    context: context,
                    isScrollControlled: true,
                    builder: (context) => FractionallySizedBox(
                        heightFactor: 0.95,
                        child: SharePost(post: widget.model)));
              },
            ),
          if (!widget.model.isMyPost &&
              widget.model.user.role != UserRole.admin)
            _actionChip(
              tint: const Color(0xFFF59E0B),
              icon: ThemeIconWidget(
                ThemeIcon.gift,
                size: 18,
                color: const Color(0xFFF59E0B),
              ),
              onTap: () {
                showModalBottomSheet<void>(
                    context: context,
                    builder: (BuildContext context) {
                      return FractionallySizedBox(
                          heightFactor: 0.8,
                          child: GiftsPageView(giftSelectedCompletion: (gift) {
                            Get.back();
                            homeController.sendPostGift(
                                gift, widget.model.user.id, widget.model.id);
                          }));
                    });
              },
            ),

          if (widget.model.contentType == PostContentType.event &&
              widget.model.event != null)
            Row(
              children: [
                ThemeIconWidget(
                  ThemeIcon.event,
                  size: 15,
                ),
                const SizedBox(
                  width: 5,
                ),
                BodyMediumText(!widget.model.event!.isCompleted &&
                        !widget.model.event!.isTicketBooked
                    ? bookNow.tr
                    : viewString.tr)
              ],
            ).ripple(() {
              Get.to(() => EventDetail(
                  event: widget.model.event!, needRefreshCallback: () {}));
            }),
          if (widget.model.contentType == PostContentType.competitionAdded)
            Row(
              children: [
                ThemeIconWidget(
                  ThemeIcon.event,
                  size: 15,
                ),
                const SizedBox(
                  width: 5,
                ),
                BodyMediumText(widget.model.competition!.isPast ||
                        widget.model.competition!.isJoined
                    ? viewString.tr
                    : joinString.tr)
              ],
            ).ripple(() {
              Get.to(() => CompetitionDetailScreen(
                  competitionId: widget.model.competition!.id,
                  refreshPreviousScreen: () {}));
            }),
          if (widget.model.contentType ==
              PostContentType.competitionResultDeclared)
            Row(
              children: [
                ThemeIconWidget(
                  ThemeIcon.event,
                  size: 15,
                ),
                const SizedBox(
                  width: 5,
                ),
                BodyMediumText(viewResultString.tr)
              ],
            ).ripple(() {
              Get.to(() => CompetitionDetailScreen(
                  competitionId: widget.model.competition!.id,
                  refreshPreviousScreen: () {}));
            }),
          if (widget.model.contentType == PostContentType.fundRaising)
            Row(
              children: [
                ThemeIconWidget(
                  ThemeIcon.event,
                  size: 15,
                ),
                const SizedBox(
                  width: 5,
                ),
                BodyMediumText(donateNowString.tr)
              ],
            ).ripple(() {
              final FundRaisingController fundRaisingController =
                  Get.find();

              fundRaisingController
                  .setCurrentCampaign(widget.model.fundRaisingCampaign!);
              Get.to(() => FundRaisingCampaignDetail(
                    campaign: widget.model.fundRaisingCampaign!,
                  ));
            }),
          if (widget.model.contentType == PostContentType.job)
            Row(
              children: [
                ThemeIconWidget(
                  ThemeIcon.event,
                  size: 15,
                ),
                const SizedBox(
                  width: 5,
                ),
                BodyMediumText(applyString.tr)
              ],
            ).ripple(() {
              Get.to(() => JobDetail(
                    job: widget.model.job!,
                  ));
            }),
          if (widget.model.contentType == PostContentType.offer)
            Row(
              children: [
                ThemeIconWidget(
                  ThemeIcon.event,
                  size: 15,
                ),
                const SizedBox(
                  width: 5,
                ),
                BodyMediumText(viewString.tr)
              ],
            ).ripple(() {
              final NearByOffersController nearByOffersController =
                  Get.find();
              nearByOffersController.setCurrentOffer(widget.model.offer!);
              Get.to(() => OfferDetail(
                    offer: widget.model.offer!,
                  ));
            }),
          if (widget.model.contentType == PostContentType.classified)
            if (widget.model.product?.isSold != true &&
                widget.model.product?.isDeleted != true)
              Row(
                children: [
                  ThemeIconWidget(
                    ThemeIcon.cart,
                    size: 15,
                  ),
                  const SizedBox(
                    width: 5,
                  ),
                  BodyMediumText(buyString.tr)
                ],
              ).ripple(() {
                Get.to(() => AdDetailScreen(
                      widget.model.product!,
                    ));
              }),
          if (widget.model.contentType == PostContentType.donation)
            Row(
              children: [
                ThemeIconWidget(
                  ThemeIcon.event,
                  size: 15,
                ),
                const SizedBox(
                  width: 5,
                ),
                BodyMediumText(donateNowString.tr)
              ],
            ).ripple(() {
              final FundRaisingController fundRaisingController =
                  Get.find();

              fundRaisingController
                  .setCurrentCampaign(widget.model.fundRaisingCampaign!);
              Get.to(() => FundRaisingCampaignDetail(
                    campaign: widget.model.fundRaisingCampaign!,
                  ));
            }),
          if (widget.model.contentType == PostContentType.club)
            Row(
              children: [
                ThemeIconWidget(
                  ThemeIcon.event,
                  size: 15,
                ),
                const SizedBox(
                  width: 5,
                ),
                BodyMediumText(widget.model.createdClub!.isJoined == true
                    ? viewString.tr
                    : joinString.tr)
              ],
            ).ripple(() {
              ClubsController clubController = Get.find();
              clubController.getClubDetail(widget.model.createdClub!.id!,
                  (club) {
                Get.to(() => ClubDetail(
                      club: club,
                      needRefreshCallback: () {},
                      deleteCallback: (club) {},
                    ));
              });
            })
        ]);
  }

  openChatRoom() {
    Loader.show(status: loadingString.tr);
    _chatDetailController.getChatRoomWithUser(
        userId: widget.model.user.id,
        callback: (room) {
          Loader.dismiss();
          Get.to(() => ChatDetail(
                chatRoom: room,
              ));
        });
  }

  void addNewMessage() {
    if (commentInputField.text.trim().isNotEmpty) {
      final filter = ProfanityFilter();
      bool hasProfanity = filter.hasProfanity(commentInputField.text);
      if (hasProfanity) {
        AppUtil.showToast(
            message: notAllowedMessageString.tr, isSuccess: true);
        return;
      }

      _commentsController.postCommentsApiCall(
          comment: commentInputField.text.trim(),
          postId: widget.model.id,
          commentPosted: () {
            setState(() {
              widget.model.totalComment += 1;
            });
          });
      commentInputField.text = '';
    }
  }

  void openComments() {
    Get.to(() => CommentsScreen(
          isPopup: true,
          model: widget.model,
          commentPostedCallback: () {
            setState(() {
              widget.model.totalComment += 1;
            });
          },
        ));
    // showModalBottomSheet(
    //     backgroundColor: Colors.transparent,
    //     context: Get.context!,
    //     isScrollControlled: true,
    //     builder: (context) => FractionallySizedBox(
    //         heightFactor: 0.8,
    //         child: CommentsScreen(
    //           isPopup: true,
    //           model: widget.model,
    //           commentPostedCallback: () {
    //             setState(() {
    //               widget.model.totalComment += 1;
    //             });
    //           },
    //         ).round(40)));
  }
}
