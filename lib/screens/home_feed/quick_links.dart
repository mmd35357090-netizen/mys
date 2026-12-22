import 'package:foap/screens/profile/friends_screen.dart';
import 'package:foap/api_handler/apis/misc_api.dart';
import 'package:foap/controllers/coupons/near_by_offers.dart';
import 'package:foap/controllers/fund_raising/fund_raising_controller.dart';
import 'package:foap/controllers/shop/shop_controller.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/helper/imports/event_imports.dart';
import 'package:foap/screens/add_on/ui/dating/dating_dashboard.dart';
import 'package:foap/screens/add_on/ui/dating/profile/upload_profile_picture.dart';
import 'package:foap/screens/chatgpt/chat_gpt.dart';
import 'package:foap/screens/fund_raising/fund_raising_dashboard.dart';
import 'package:foap/screens/home_feed/story_uploader.dart';
import 'package:foap/screens/jobs_listing/job_listing_dashboard.dart';
import 'package:foap/screens/live/live_users_screen.dart';
import 'package:foap/screens/near_by_offers/offers_dashboard.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../controllers/home/home_controller.dart';
import '../../controllers/job/job_controller.dart';
import '../../helper/permission_utils.dart';
import '../add_on/ui/podcast/podcast_dashboard.dart';
import '../add_on/ui/reel/create_reel_video.dart';
import '../chat/random_chat/choose_profile_category.dart';
import '../club/explore_clubs.dart';
import '../competitions/competitions_screen.dart';
import '../content_creator_view.dart';
import '../highlights/choose_stories.dart';
import '../shop_feature/home/shop_dashboard.dart';
import '../tvs/tv_dashboard.dart';

enum QuickLinkType {
  live,
  randomChat,
  randomCall,
  competition,
  clubs,
  pages,
  tv,
  event,
  podcast,
  story,
  highlights,
  goLive,
  liveUsers,
  reel,
  dating,
  chatGPT,
  fundRaising,
  offers,
  shop,
  job
}

class QuickLink {
  String icon;
  String heading;
  String subHeading;
  QuickLinkType linkType;

  QuickLink(
      {required this.icon,
      required this.heading,
      required this.subHeading,
      required this.linkType});
}

class QuickLinkWidget extends StatefulWidget {
  final VoidCallback callback;

  const QuickLinkWidget({super.key, required this.callback});

  @override
  State<QuickLinkWidget> createState() => _QuickLinkWidgetState();
}

class _QuickLinkWidgetState extends State<QuickLinkWidget> {
  final HomeController _homeController = Get.find();
  final UserProfileManager _userProfileManager = Get.find();
  final FundRaisingController _fundRaisingController = Get.find();
  final NearByOffersController _nearByOffersController = Get.find();

  int _pendingRequests = 0;

  @override
  void initState() {
    super.initState();
    _loadRequestCount();
  }

  void _loadRequestCount() {
    MiscApi.getFollowRequests(
        page: 1,
        resultCallback: (_, meta) {
          if (!mounted) return;
          setState(() => _pendingRequests = meta.totalCount);
        });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => GridView(
            padding: EdgeInsets.only(
                left: DesignConstants.horizontalPadding,
                right: DesignConstants.horizontalPadding,
                top: 20,
                bottom: 100),
            clipBehavior: Clip.hardEdge,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10.0,
                mainAxisSpacing: 10.0,
                childAspectRatio: 2.8),
            children: [
              _friendsTile().ripple(() {
                widget.callback();
                Get.to(() => const FriendsScreen())
                    ?.then((_) => _loadRequestCount());
              }),
              for (QuickLink link in _homeController.quickLinks)
                quickLinkView2(link).ripple(() {
                  widget.callback();

                  if (link.linkType == QuickLinkType.competition) {
                    Get.to(() => const CompetitionsScreen());
                  } else if (link.linkType == QuickLinkType.randomChat) {
                    if (AppConfigConstants.isDemoApp) {
                      AppUtil.showDemoAppConfirmationAlert(
                          title: 'Demo app',
                          subTitle:
                              'This is demo app so might not find online user to test it',
                          okHandler: () {
                            Get.to(() => const ChooseProfileCategory(
                                  isCalling: false,
                                ));
                          });
                      return;
                    } else {
                      Get.to(() => const ChooseProfileCategory(
                            isCalling: false,
                          ));
                    }
                  } else if (link.linkType == QuickLinkType.randomCall) {
                    Get.to(() => const ChooseProfileCategory(
                          isCalling: true,
                        ));
                  } else if (link.linkType == QuickLinkType.clubs) {
                    Get.to(() => const ExploreClubs());
                  } else if (link.linkType == QuickLinkType.pages) {
                  } else if (link.linkType == QuickLinkType.goLive) {
                    Future.delayed(
                      Duration.zero,
                      () => showGeneralDialog(
                          context: Get.context!,
                          pageBuilder:
                              (context, animation, secondaryAnimation) =>
                                  const ContentCreatorView(animateToIndex: 2,)),
                    );
                  } else if (link.linkType == QuickLinkType.story) {
                    openStoryUploader();
                    //Get.to(() => const ChooseMediaForStory());
                  } else if (link.linkType == QuickLinkType.highlights) {
                    Get.to(() => const ChooseStoryForHighlights());
                  } else if (link.linkType == QuickLinkType.tv) {
                    Get.to(() => const TvDashboardScreen());
                  } else if (link.linkType == QuickLinkType.liveUsers) {
                    Get.to(() => const LiveUserScreen());
                  } else if (link.linkType == QuickLinkType.event) {
                    Get.to(() => const EventsDashboardScreen());
                  } else if (link.linkType == QuickLinkType.podcast) {
                    Get.to(() => PodcastDashboard());
                  } else if (link.linkType == QuickLinkType.reel) {
                    Get.to(() => const CreateReelScreen());
                  } else if (link.linkType == QuickLinkType.dating) {
                    if (_userProfileManager.user.value!.canUseDating) {
                      Get.to(() => const DatingDashboard());
                    } else {
                      AppUtil.showNewConfirmationAlert(
                          title: enableDatingString,
                          subTitle: enableDatingProfileToUseString,
                          okHandler: () {
                            Get.to(() => const UploadProfilePicture(
                                isSettingProfile: true));
                          },
                          cancelHandler: () {});
                    }
                  } else if (link.linkType == QuickLinkType.chatGPT) {
                    Get.to(() => const ChatGPT());
                  } else if (link.linkType == QuickLinkType.fundRaising) {
                    _fundRaisingController.initiate();
                    Get.to(() => FundRaisingDashboard())!.then((value) {
                      _fundRaisingController.clear();
                    });
                  } else if (link.linkType == QuickLinkType.offers) {
                    _nearByOffersController.initiate();
                    Get.to(() => OffersDashboard())!.then((value) {
                      _nearByOffersController.clear();
                    });
                  } else if (link.linkType == QuickLinkType.shop) {
                    final ShopController shopController = Get.find();

                    Get.to(() => ShopDashboard())!.then((value) {
                      shopController.clear();
                    });
                  } else if (link.linkType == QuickLinkType.job) {
                    final JobController jobController = Get.find();
                    Get.to(() => JobDashboard())!.then((value) {
                      jobController.clear();
                    });
                  }
                })
            ]));
  }

  Widget quickLinkView1(QuickLink link) {
    return Container(
      color: AppColorConstants.cardColor,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(
            height: 20,
          ),
          Image.asset(
            link.icon,
            height: 80,
            width: 80,
          ),
          // const Spacer(),
          const Spacer(),
          Heading6Text(
            link.heading.tr,
          ),
          const SizedBox(
            height: 20,
          ),
        ],
      ),
    ).round(20);
  }

  Widget _friendsTile() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColorConstants.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: AppColorConstants.dividerColor.withValues(alpha: 0.5),
            width: 0.6),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 5)),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: AppColorConstants.themeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(Icons.people_alt_rounded,
                size: 24, color: AppColorConstants.themeColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: BodySmallText(
              friendsAndRequestsString.tr,
              weight: TextWeight.semiBold,
              maxLines: 2,
            ),
          ),
          if (_pendingRequests > 0)
            Container(
              constraints: const BoxConstraints(minWidth: 22),
              height: 22,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColorConstants.red,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                _pendingRequests > 99 ? '99+' : '$_pendingRequests',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }

  Widget quickLinkView2(QuickLink link) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColorConstants.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: AppColorConstants.dividerColor.withValues(alpha: 0.5),
            width: 0.6),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 5)),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: AppColorConstants.themeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Center(
              child: link.linkType == QuickLinkType.chatGPT
                  ? Icon(Icons.auto_awesome,
                      size: 24, color: AppColorConstants.themeColor)
                  : Image.asset(
                      link.icon,
                      height: 24,
                      width: 24,
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: BodySmallText(
              link.heading.tr,
              weight: TextWeight.semiBold,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}
