import 'package:foap/helper/imports/common_import.dart';
import '../../../controllers/post/promotion_controller.dart';
import '../../../model/post_promotion_model.dart';
import 'promotion_estimate_card.dart';
import 'promotion_placement.dart';
import 'promotion_ui.dart';

class PromotionReviewScreen extends StatelessWidget {
  PromotionReviewScreen({super.key});
  final PromotionController _promotionController = Get.find();

  String _taxText(double percent) {
    return percent == percent.roundToDouble()
        ? percent.toInt().toString()
        : percent.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<PromotionController>(
        init: _promotionController,
        builder: (ctx) {
          final order = _promotionController.order;
          final String currency = _promotionController.currency;
          final bool needsApproval =
              _promotionController.pricing.value?.autoApprove == false;

          return Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Heading4Text(
                  reviewAd.tr,
                  weight: FontWeight.bold,
                ).setPadding(top: 30, bottom: 2),
                const SizedBox(
                  height: 20,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          adPreview(order).hP16.bP16,
                          const PromotionPlacementCard(),
                          const SizedBox(height: 12),
                          addReviewTile(
                                  adGoal.tr,
                                  promotionGoalText(goalTypeCode(order.goalType)))
                              .hP16,
                          addReviewTile(
                                  audience.tr,
                                  order.audience == null
                                      ? '${automatic.tr} | ${subAutomatic.tr}'
                                      : '${order.audience!.name} | ${_promotionController.audienceSelectedInfo.value}')
                              .hP16,
                          addReviewTile(budgetDuration.tr,
                                  '$currency${order.totalAmount.toInt()} ${boostOverLabel.tr} ${order.duration} ${promotionDaysText(order.duration)}')
                              .hP16,
                          PromotionEstimateCard().hP16.bP16,
                          divider(
                              height: 1, color: AppColorConstants.dividerColor),
                          const SizedBox(
                            height: 10,
                          ),
                          promotionCard(
                            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            child: Column(children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Heading6Text(
                                  costSummary.tr,
                                  weight: TextWeight.semiBold,
                                ),
                              ),
                              const SizedBox(height: 10),
                              paymentInfoTile(adBudget.tr,
                                  '$currency${order.totalAmount.toStringAsFixed(2)}'),
                              paymentInfoTile(
                                  '${gst.tr} (${_taxText(order.taxPercent)}%)',
                                  '$currency${order.gst.toStringAsFixed(2)}'),
                              Divider(
                                  height: 20,
                                  color: AppColorConstants.dividerColor),
                              paymentInfoTile(totalSpend.tr,
                                  '$currency${order.grandTotalAmount.toStringAsFixed(2)}',
                                  boldHeader: true),
                            ]),
                          ),
                          if (needsApproval)
                            BodySmallText(
                              boostPendingNote.tr,
                              color: AppColorConstants.subHeadingTextColor,
                            ).p16,
                        ]),
                  ),
                ),
                AppThemeButton(
                    text: makePaymentString.tr,
                    onPress: () {
                      //Create post promotion api
                      _promotionController.createPostPromotionApi();
                    }).bP25.hP16,
              ]);
        });
  }

  /// How the ad will look in other people's feed.
  Widget adPreview(dynamic order) {
    final post = order.post;
    String? imageUrl;
    bool isVideo = false;
    if (post != null && post.gallery.isNotEmpty) {
      final g = post.gallery.first;
      isVideo = g.mediaType == 2;
      imageUrl = (isVideo ? g.videoThumbnail : g.filePath);
    }
    final GoalType? goal = order.goalType;
    final bool hasOwnText =
        order.urlText != null && order.urlText.toString().isNotEmpty;
    final String buttonText = goal == GoalType.reach
        ? ''
        : (goal == GoalType.website || goal == GoalType.whatsapp || goal == GoalType.call)
            ? (hasOwnText
                ? order.urlText.toString()
                : goal == GoalType.website
                    ? learnMore.tr
                    : goal == GoalType.whatsapp
                        ? 'WhatsApp us'
                        : 'Call now')
            : goal == GoalType.message
                ? sendMessagesString.tr
                : viewProfileString.tr;
    final String caption = post == null ? '' : post.postTitle;
    final String who = post == null
        ? ''
        : ((post.user.name ?? '').toString().trim().isNotEmpty
            ? post.user.name.toString()
            : post.user.userName.toString());
    final Color c = AppColorConstants.themeColor;

    return Container(
      decoration: BoxDecoration(
        color: AppColorConstants.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: AppColorConstants.dividerColor.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 6))
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // header: who is advertising
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: Row(children: [
            if (post != null)
              UserAvatarView(
                  user: post.user,
                  size: 42,
                  hideLiveIndicator: true,
                  hideOnlineIndicator: true),
            if (post != null) const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Heading6Text(who,
                        maxLines: 1, weight: TextWeight.semiBold),
                    Row(children: [
                      BodySmallText(sponsoredString.tr,
                          weight: TextWeight.semiBold,
                          color: AppColorConstants.subHeadingTextColor),
                      const SizedBox(width: 4),
                      Icon(Icons.public,
                          size: 12,
                          color: AppColorConstants.subHeadingTextColor),
                    ]),
                  ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: c.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20)),
              child: BodySmallText('Ad preview',
                  weight: TextWeight.semiBold, color: c),
            ),
          ]),
        ),
        if (caption.isNotEmpty)
          Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: BodyMediumText(caption, maxLines: 3)),
        // media: a square, fully visible picture
        if (imageUrl != null && imageUrl.isNotEmpty)
          AspectRatio(
            aspectRatio: 1,
            child: Stack(fit: StackFit.expand, children: [
              Container(color: AppColorConstants.backgroundColor),
              CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  errorWidget: (cx, u, e) =>
                      const Center(child: Icon(Icons.image_not_supported))),
              if (isVideo)
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow_rounded,
                        color: Colors.white, size: 34),
                  ),
                ),
            ]),
          ),
        // call to action bar
        if (buttonText.isNotEmpty)
          Container(
            color: c.withValues(alpha: 0.07),
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BodySmallText(
                          promotionGoalText(goalTypeCode(goal)),
                          color: AppColorConstants.subHeadingTextColor),
                      BodyMediumText(who,
                          maxLines: 1, weight: TextWeight.semiBold),
                    ]),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [c, c.withValues(alpha: 0.8)]),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                          color: c.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3))
                    ]),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  BodyMediumText(buttonText,
                      color: Colors.white, weight: TextWeight.bold),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_forward_rounded,
                      size: 18, color: Colors.white),
                ]),
              ),
            ]),
          ),
        // like / comment / share row, faded (preview only)
        Opacity(
          opacity: 0.45,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(children: [
              Icon(Icons.favorite_border_rounded,
                  size: 22, color: AppColorConstants.mainTextColor),
              const SizedBox(width: 18),
              Icon(Icons.mode_comment_outlined,
                  size: 22, color: AppColorConstants.mainTextColor),
              const SizedBox(width: 18),
              Icon(Icons.share_outlined,
                  size: 22, color: AppColorConstants.mainTextColor),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget addReviewTile(String title, String subTitle) {
    return promotionCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BodySmallText(title,
                  color: AppColorConstants.subHeadingTextColor),
              if (subTitle != '') ...[
                const SizedBox(height: 4),
                BodyLargeText(subTitle, weight: TextWeight.semiBold),
              ],
            ],
          ),
        ),
      ]),
    );
  }

  Widget paymentInfoTile(String title, String subTitle,
      {bool boldHeader = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Heading6Text(
          title,
          weight: boldHeader ? TextWeight.semiBold : FontWeight.normal,
        ),
        BodyMediumText(
          subTitle,
          weight: FontWeight.normal,
          color: AppColorConstants.subHeadingTextColor,
        )
      ],
    ).vP16;
  }
}
