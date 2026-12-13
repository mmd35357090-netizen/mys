import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../../manager/deep_link_manager.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/helper/imports/chat_imports.dart';
import '../../components/force_update_view.dart';
import '../../main.dart';
import '../../manager/location_manager.dart';
import '../add_on/ui/reel/reels.dart';
import '../home_feed/home_feed_screen.dart';
import '../profile/my_profile.dart';
import '../settings_menu/settings_controller.dart';
import 'explore.dart';

class DashboardController extends GetxController {
  RxInt currentIndex = 0.obs;
  RxInt unreadMsgCount = 0.obs;
  RxBool isLoading = false.obs;

  indexChanged(int index) {
    currentIndex.value = index;
  }

  updateUnreadMessageCount(int count) {
    unreadMsgCount.value = count;
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  DashboardState createState() => DashboardState();
}

class DashboardState extends State<DashboardScreen> {
  final DashboardController _dashboardController = Get.find();
  final SettingsController _settingsController = Get.find();
  final LocationManager _locationManager = Get.find();

  List<Widget> widgets = [];

  @override
  void initState() {
    super.initState();
    isAnyPageInStack = true;
    _locationManager.postLocation();
    // a shared post / live link that opened the app is shown now
    WidgetsBinding.instance.addPostFrameCallback((_) => DeepLinkManager.onDashboardReady());
    widgets = [
      const HomeFeedScreen(),
      const Explore(),
      const Reels(needBackBtn: false),
      const ChatHistory(),
      const MyProfile(showBack: false),
    ];
  }

  
  @override
  Widget build(BuildContext context) {
    return Obx(() => _dashboardController.isLoading.value
        ? SizedBox(
            height: Get.height,
            width: Get.width,
            child: const Center(child: CircularProgressIndicator()),
          )
        : _settingsController.forceUpdate.value
            ? ForceUpdateView()
            : _settingsController.appearanceChanged?.value == null
                ? Container()
                : Scaffold(
                    backgroundColor: AppColorConstants.backgroundColor,
                    // let pages scroll behind the floating glass bar
                    extendBody: true,
                    body: widgets[_dashboardController.currentIndex.value],
                    bottomNavigationBar: _bottomBar(),
                  ));
  }

  Widget _bottomBar() {
    // Glass bar with a raised round Reels button in the middle (like the Robi app).
    // The bar is very transparent and blurred, so the feed shows through it.
    final int current = _dashboardController.currentIndex.value;
    const double barH = 62;
    const double lift = 24;
    const double circle = 60;

    Widget tab(int index, IconData icon, String label) {
      final bool active = index == current;
      final Color color =
          active ? AppColorConstants.themeColor : AppColorConstants.mainTextColor;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _dashboardController.indexChanged(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
            decoration: BoxDecoration(
              color: active
                  ? AppColorConstants.themeColor.withValues(alpha: 0.14)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(icon, size: 23, color: color),
                    if (index == 3 &&
                        _dashboardController.unreadMsgCount.value > 0)
                      Positioned(
                        right: -4,
                        top: -2,
                        child: Container(
                          height: 8,
                          width: 8,
                          decoration: BoxDecoration(
                            color: AppColorConstants.red,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: AppColorConstants.cardColor, width: 1.5),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final bool reelsActive = current == 2;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: barH + lift + 6,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // the glass bar
            Positioned(
              left: 16,
              right: 16,
              bottom: 6,
              height: barH,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 20,
                        offset: const Offset(0, 6)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(32),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColorConstants.cardColor.withValues(alpha: 0.30),
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.55),
                            width: 1),
                      ),
                      child: Row(
                        children: [
                          tab(0, Icons.home_rounded, 'Home'),
                          tab(1, Icons.search_rounded, 'Explore'),
                          // room for the raised Reels button
                          const SizedBox(width: 78),
                          tab(3, Icons.chat_bubble_rounded, 'Chat'),
                          tab(4, Icons.account_circle_rounded, 'Profile'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // label of the Reels button, inside the bar
            Positioned(
              bottom: 10,
              child: Text(
                'Reels',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: reelsActive
                      ? AppColorConstants.themeColor
                      : AppColorConstants.mainTextColor,
                ),
              ),
            ),
            // the raised round Reels button
            Positioned(
              bottom: 6 + barH - circle + lift,
              child: GestureDetector(
                onTap: () => _dashboardController.indexChanged(2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: circle,
                  height: circle,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColorConstants.themeColor,
                        AppColorConstants.themeColor.withValues(alpha: 0.75),
                      ],
                    ),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.9), width: 3),
                    boxShadow: [
                      BoxShadow(
                          color: AppColorConstants.themeColor
                              .withValues(alpha: reelsActive ? 0.6 : 0.35),
                          blurRadius: reelsActive ? 16 : 10,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                  child: const Icon(Icons.play_arrow_rounded,
                      color: Colors.white, size: 36),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
