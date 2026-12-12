import 'package:flutter/material.dart';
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
    widgets = [
      const HomeFeedScreen(),
      const Explore(),
      const Reels(needBackBtn: false),
      const ChatHistory(),
      const MyProfile(showBack: false),
    ];
  }

  
  Widget _tab(int index, IconData icon, IconData activeIcon, String label) {
    final active = _dashboardController.currentIndex.value == index;
    final color = active ? AppColorConstants.themeColor : AppColorConstants.iconColor;
    return Expanded(
        child: InkWell(
            onTap: () => _dashboardController.indexChanged(index),
            child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(active ? activeIcon : icon, color: color),
                  const SizedBox(height: 2),
                  Text(label, style: TextStyle(fontSize: 12, color: color)),
                ]))));
  }

  /// Reels is the big round button in the middle, apart from the other four
  Widget _reelsButton() {
    final active = _dashboardController.currentIndex.value == 2;
    return Expanded(
        child: GestureDetector(
            onTap: () => _dashboardController.indexChanged(2),
            behavior: HitTestBehavior.opaque,
            child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.end, children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColorConstants.themeColor, AppColorConstants.themeColor.withValues(alpha: 0.7)]),
                      border: Border.all(color: AppColorConstants.cardColor, width: 4),
                      boxShadow: [
                        BoxShadow(
                            color: AppColorConstants.themeColor.withValues(alpha: active ? 0.55 : 0.3),
                            blurRadius: active ? 14 : 8,
                            offset: const Offset(0, 4))
                      ],
                    ),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32),
                  ),
                  const SizedBox(height: 2),
                  Text('Reels',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: active ? AppColorConstants.themeColor : AppColorConstants.iconColor)),
                ]))));
  }

  Widget _bottomBar() {
    return Container(
        decoration: BoxDecoration(color: AppColorConstants.cardColor, boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8, offset: const Offset(0, -2))
        ]),
        child: SafeArea(
            top: false,
            child: SizedBox(
                height: 74,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  _tab(0, Icons.home_outlined, Icons.home, 'Home'),
                  _tab(1, Icons.search_sharp, Icons.search, 'Explore'),
                  _reelsButton(),
                  _tab(3, Icons.chat_bubble_outline, Icons.chat_bubble, 'Chat'),
                  _tab(4, Icons.account_circle_outlined, Icons.account_circle, 'Profile'),
                ]))));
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
                    body: widgets[_dashboardController.currentIndex.value],
                    bottomNavigationBar: _bottomBar(),
                  ));
  }
}
