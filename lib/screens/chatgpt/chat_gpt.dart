import 'package:flutter/services.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:focused_menu/focused_menu.dart';
import 'package:focused_menu/modals.dart';
// import 'package:lottie/lottie.dart';

import '../../controllers/chat_and_call/chat_gpt_controller.dart';
import '../settings_menu/help_screen.dart';

class ChatGPT extends StatefulWidget {
  const ChatGPT({super.key}) ;

  @override
  State<ChatGPT> createState() => _ChatGPTState();
}

class _ChatGPTState extends State<ChatGPT> {
  TextEditingController textField = TextEditingController();
  final ChatGPTController _chatGPTController = ChatGPTController();

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          backNavigationBar(title: 'Connect to Friends AI'),
          Obx(() => Container(
                width: double.infinity,
                color: AppColorConstants.cardColor,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: BodyMediumText(
                  _chatGPTController.remaining.value >= 0
                      ? 'AI can make mistakes. Free messages left today: ${_chatGPTController.remaining.value}/${_chatGPTController.limit.value}'
                      : 'AI can make mistakes. It cannot see your account or private data.',
                  color: AppColorConstants.mainTextColor,
                ),
              )),
          Obx(() => Expanded(
              child: _chatGPTController.messages.isEmpty
                  ? _welcome()
                  : ListView.separated(
                padding: EdgeInsets.only(
                    top: 20,
                    bottom: 20,
                    left: DesignConstants.horizontalPadding,
                    right: DesignConstants.horizontalPadding),
                itemBuilder: (ctx, index) {
                  ChatGPTMessage message = _chatGPTController.messages[index];
                  final dataKey = GlobalKey();

                  return FocusedMenuHolder(
                    key: dataKey,

                    menuWidth: MediaQuery.of(context).size.width * 0.50,
                    blurSize: 5.0,
                    menuItemExtent: 45,
                    menuBoxDecoration: BoxDecoration(
                        color: AppColorConstants.backgroundColor,
                        borderRadius:
                        const BorderRadius.all(Radius.circular(15.0))),
                    duration: const Duration(milliseconds: 100),
                    animateMenuItems: false,
                    blurBackgroundColor: Colors.black54,
                    openWithTap: false,
                    // Open Focused-Menu on Tap rather than Long Press
                    menuOffset: 10.0,
                    // Offset value to show menuItem from the selected item
                    bottomOffsetHeight: 80.0,
                    // Offset height to consider, for showing the menu item ( for example bottom navigation bar), so that the popup menu will be shown on top of selected item.
                    menuItems: [
                      FocusedMenuItem(
                          backgroundColor: AppColorConstants.backgroundColor,
                          title: BodyLargeText(
                            copyString.tr,
                          ),
                          trailingIcon: Icon(
                            Icons.file_copy,
                            size: 18,
                            color: AppColorConstants.iconColor,
                          ),
                          onPressed: () async {
                            AppUtil.showToast(message: copiedString.tr, isSuccess: true);
                            await Clipboard.setData(
                                ClipboardData(text: message.content));
                          }),
                      if (!message.isSent)
                        FocusedMenuItem(
                            backgroundColor: AppColorConstants.backgroundColor,
                            title: BodyLargeText('Report this reply'),
                            trailingIcon: Icon(Icons.flag_outlined,
                                size: 18, color: AppColorConstants.iconColor),
                            onPressed: () async {
                              final ok = await _chatGPTController.report(message);
                              AppUtil.showToast(
                                  message: ok ? 'Thanks, we will review it' : 'Could not send report',
                                  isSuccess: ok);
                            }),
                    ],
                    onPressed: () {},
                    child: Row(
                      mainAxisAlignment: message.isSent
                          ? MainAxisAlignment.end
                          : MainAxisAlignment.start,
                      children: [
                        if (message.isSent) const Spacer(),
                        Container(
                          constraints: BoxConstraints(
                              minWidth: 50, maxWidth: Get.width - 80),
                          decoration: BoxDecoration(
                            color: message.isSent
                                ? AppColorConstants.cardColor
                                : AppColorConstants.themeColor,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(18),
                              topRight: const Radius.circular(18),
                              bottomLeft:
                                  Radius.circular(message.isSent ? 18 : 4),
                              bottomRight:
                                  Radius.circular(message.isSent ? 4 : 18),
                            ),
                            border: message.isSent
                                ? Border.all(
                                    color: AppColorConstants.dividerColor
                                        .withValues(alpha: 0.5),
                                    width: 0.6)
                                : null,
                          ),
                          child: BodyLargeText(message.visible,
                                  color: message.isSent
                                      ? AppColorConstants.mainTextColor
                                      : Colors.white)
                              .setPadding(
                                  left: 14, right: 14, top: 10, bottom: 10),
                        ),
                        if (!message.isSent) const Spacer(),
                      ],
                    ),
                  );
                },
                separatorBuilder: (ctx, index) {
                  return const SizedBox(
                    height: 20,
                  );
                },
                itemCount: _chatGPTController.messages.length,
              ))),
          Obx(() => _chatGPTController.busy.value
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                      margin: EdgeInsets.only(
                          left: DesignConstants.horizontalPadding, bottom: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                          color: AppColorConstants.themeColor,
                          borderRadius: BorderRadius.circular(18)),
                      child: const _ChatDots()))
              : Container()),
          Obx(() => (_chatGPTController.messages.isNotEmpty &&
                  _chatGPTController.messages.last.isError)
              ? TextButton(
                  onPressed: () => Get.to(() => const HelpScreen()),
                  child: const Text('Contact support'))
              : Container()),
          messageComposerView()
        ],
      ),
    );
  }

  Widget _welcome() {
    final tips = <String>[
      'Write a short caption for a sunset photo',
      'How do I go live in this app?',
      'Give me a fun bio idea',
      'Translate "good morning" to Bangla',
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
          horizontal: DesignConstants.horizontalPadding, vertical: 30),
      child: Column(
        children: [
          Icon(Icons.auto_awesome, size: 44, color: AppColorConstants.themeColor),
          const SizedBox(height: 12),
          BodyLargeText('Hi! I am Connect to Friends AI',
              color: AppColorConstants.mainTextColor),
          const SizedBox(height: 6),
          BodyMediumText(
              'Ask me anything, get help with the app, or let me write a caption for you.',
              textAlign: TextAlign.center,
              color: AppColorConstants.mainTextColor),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: tips
                .map((t) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColorConstants.cardColor,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: AppColorConstants.dividerColor
                                .withValues(alpha: 0.5),
                            width: 0.6),
                      ),
                      child: BodyMediumText(t,
                          color: AppColorConstants.mainTextColor),
                    ).ripple(() => _chatGPTController.sendMessage(t)))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget messageComposerView() {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColorConstants.cardColor,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 14,
                  offset: const Offset(0, -4))
            ],
          ),
          height: 84,
          child: Column(
            children: [
              const SizedBox(
                height: 10,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 40,
                            child: TextField(
                              controller: textField,
                              textAlign: TextAlign.start,
                              style: TextStyle(
                                  fontSize: FontSizes.h5,
                                  color: AppColorConstants.mainTextColor,
                                  fontWeight: TextWeight.medium),
                              maxLines: 50,
                              decoration: InputDecoration(
                                  floatingLabelBehavior:
                                  FloatingLabelBehavior.never,
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.only(
                                      left: 10, right: 10, top: 5),
                                  labelStyle: TextStyle(
                                      fontSize: FontSizes.b2,
                                      color: AppColorConstants.themeColor,
                                      fontWeight: TextWeight.medium),
                                  hintStyle: TextStyle(
                                      fontSize: FontSizes.b2,
                                      color: AppColorConstants.themeColor,
                                      fontWeight: TextWeight.medium),
                                  hintText: pleaseEnterMessageString.tr),
                            ),
                          ),
                        ),
                        const SizedBox(
                          width: 10,
                        ),
                        Container(
                          height: 40,
                          width: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: [
                              AppColorConstants.themeColor,
                              AppColorConstants.themeColor
                                  .withValues(alpha: 0.75)
                            ]),
                          ),
                          child: const Icon(Icons.send_rounded,
                              color: Colors.white, size: 18),
                        ).ripple(() {
                          if (textField.text.trim().isNotEmpty && !_chatGPTController.busy.value) {
                            _chatGPTController.sendMessage(textField.text);
                            textField.text = '';
                          }

                          //sendMessage();
                        }),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(
                height: 20,
              ),
            ],
          ).hp(DesignConstants.horizontalPadding),
        )
      ],
    );
  }
}


/// three bouncing dots while the answer is being prepared
class _ChatDots extends StatefulWidget {
  const _ChatDots();
  @override
  State<_ChatDots> createState() => _ChatDotsState();
}

class _ChatDotsState extends State<_ChatDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
        animation: _a,
        builder: (_, __) => Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final t = ((_a.value - i * 0.18) % 1.0);
              final up = t < 0.5 ? t * 2 : (1 - t) * 2;
              return Container(
                  width: 8,
                  height: 8,
                  margin: EdgeInsets.only(right: i == 2 ? 0 : 5, bottom: 4 * up),
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.55 + 0.45 * up),
                      shape: BoxShape.circle));
            })));
  }
}
