import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import '../../../controllers/post/promotion_controller.dart';
import '../../../model/post_promotion_model.dart';
import 'promotion_ui.dart';

/// "Where your ad will show": three small phone previews (Home Feed, Reels,
/// Explore). Tap a card to switch that place on or off; one stays on at least.
class PromotionPlacementCard extends StatelessWidget {
  const PromotionPlacementCard({super.key});

  @override
  Widget build(BuildContext context) {
    final PromotionController controller = Get.find();
    return GetBuilder<PromotionController>(
      init: controller,
      builder: (ctx) {
        final order = controller.order;
        bool on(String k) => order.placements.contains(k);
        return promotionCard(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              promotionIconBubble(
                  Icons.place_rounded, AppColorConstants.themeColor,
                  size: 38),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Heading6Text('Where your ad will show',
                        weight: TextWeight.semiBold),
                    BodySmallText('Tap to turn a place on or off',
                        color: AppColorConstants.subHeadingTextColor),
                  ])),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColorConstants.themeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: BodySmallText('${order.placements.length} of 3',
                    weight: TextWeight.semiBold,
                    color: AppColorConstants.themeColor),
              ),
            ]),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: _tile(controller, 'Home Feed', 'Between posts',
                      PromotionPlacement.feed, on(PromotionPlacement.feed),
                      _feedMock())),
              const SizedBox(width: 8),
              Expanded(
                  child: _tile(controller, 'Reels', 'Full screen between reels',
                      PromotionPlacement.reels, on(PromotionPlacement.reels),
                      _reelsMock())),
              const SizedBox(width: 8),
              Expanded(
                  child: _tile(controller, 'Explore', 'Top of Explore page',
                      PromotionPlacement.explore,
                      on(PromotionPlacement.explore), _exploreMock())),
            ]),
          ]),
        );
      },
    );
  }

  Widget _tile(PromotionController controller, String title, String sub,
      String key, bool selected, Widget mock) {
    final Color c = AppColorConstants.themeColor;
    return GestureDetector(
      onTap: () => controller.togglePlacement(key),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: selected ? 1 : 0.5,
        child: Column(children: [
          Stack(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 124,
              width: double.infinity,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColorConstants.backgroundColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: selected ? c : AppColorConstants.dividerColor,
                    width: selected ? 2 : 1),
              ),
              child: mock,
            ),
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                height: 20,
                width: 20,
                decoration: BoxDecoration(
                    color: selected ? c : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: selected
                            ? c
                            : AppColorConstants.subHeadingTextColor)),
                child: selected
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              ),
            ),
          ]),
          const SizedBox(height: 8),
          BodyMediumText(title,
              weight: TextWeight.semiBold,
              color: selected ? c : AppColorConstants.mainTextColor),
          const SizedBox(height: 2),
          BodySmallText(sub,
              textAlign: TextAlign.center,
              color: AppColorConstants.subHeadingTextColor),
        ]),
      ),
    );
  }

  Widget _bar(double w, double h, Color color, {double r = 3}) => Container(
      width: w,
      height: h,
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(r)));

  Color get _grey => AppColorConstants.dividerColor;
  Color get _theme => AppColorConstants.themeColor;

  Widget _adTag() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(
            color: _theme.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(4)),
        child: Text('Ad',
            style: TextStyle(
                fontSize: 7, fontWeight: FontWeight.w800, color: _theme)),
      );

  // story dots, our sponsored post, then a normal post
  Widget _feedMock() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(
          children: List.generate(
              4,
              (i) => Container(
                  margin: const EdgeInsets.only(right: 4),
                  height: 12,
                  width: 12,
                  decoration:
                      BoxDecoration(color: _grey, shape: BoxShape.circle)))),
      const SizedBox(height: 5),
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
            color: _theme.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: _theme.withValues(alpha: 0.6))),
        child: Column(children: [
          Row(children: [
            Container(
                height: 8,
                width: 8,
                decoration: BoxDecoration(color: _theme, shape: BoxShape.circle)),
            const SizedBox(width: 3),
            _bar(22, 3, _grey),
            const Spacer(),
            _adTag(),
          ]),
          const SizedBox(height: 4),
          Container(
              height: 30,
              decoration: BoxDecoration(
                  color: _theme.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(3))),
          const SizedBox(height: 3),
          _bar(double.infinity, 7, _theme, r: 3),
        ]),
      ),
      const SizedBox(height: 5),
      _bar(double.infinity, 3, _grey),
      const SizedBox(height: 3),
      _bar(40, 3, _grey),
    ]);
  }

  // dark full screen page with the ad
  Widget _reelsMock() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.grey.shade800, Colors.black])),
        child: Stack(children: [
          Positioned(top: 5, left: 5, child: _adTag()),
          Center(
              child: Icon(Icons.play_circle_fill_rounded,
                  size: 26, color: Colors.white.withValues(alpha: 0.85))),
          Positioned(
              right: 4,
              bottom: 26,
              child: Column(
                  children: List.generate(
                      3,
                      (i) => Container(
                          margin: const EdgeInsets.only(top: 4),
                          height: 8,
                          width: 8,
                          decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.6),
                              shape: BoxShape.circle)))),),
          Positioned(
              left: 5,
              right: 5,
              bottom: 5,
              child: Container(
                height: 12,
                decoration: BoxDecoration(
                    color: _theme, borderRadius: BorderRadius.circular(6)),
              )),
        ]),
      ),
    );
  }

  // search bar, our sponsored card, then the usual items
  Widget _exploreMock() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
          height: 10,
          decoration: BoxDecoration(
              color: _grey, borderRadius: BorderRadius.circular(5))),
      const SizedBox(height: 6),
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
            color: _theme.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: _theme.withValues(alpha: 0.6))),
        child: Row(children: [
          Container(
              height: 24,
              width: 24,
              decoration: BoxDecoration(
                  color: _theme.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 4),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                _adTag(),
                const SizedBox(height: 3),
                _bar(double.infinity, 3, _grey),
              ])),
        ]),
      ),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(child: _bar(double.infinity, 20, _grey, r: 4)),
        const SizedBox(width: 4),
        Expanded(child: _bar(double.infinity, 20, _grey, r: 4)),
      ]),
      const SizedBox(height: 4),
      Row(children: [
        Expanded(child: _bar(double.infinity, 20, _grey, r: 4)),
        const SizedBox(width: 4),
        Expanded(child: _bar(double.infinity, 20, _grey, r: 4)),
      ]),
    ]);
  }
}
