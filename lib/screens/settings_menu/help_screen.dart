import 'package:foap/screens/settings_menu/support_requests_screen.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'help_support_contorller.dart';
import 'support_subjects.dart';
import '../chatgpt/chat_gpt.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  HelpSupportController helpSupportContorller = Get.find();
  final emailController = TextEditingController();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final messageController = TextEditingController();
  final UserProfileManager _userProfileManager = Get.find();
  String subject = 'account';


  bool get _isVip => _userProfileManager.user.value?.isVIPUser == true;

  @override
  void initState() {
    super.initState();
    // the account details are already known: fill them in so the user only writes the message
    final u = _userProfileManager.user.value;
    if (u != null) {
      nameController.text = u.name ?? '';
      emailController.text = u.email ?? '';
      phoneController.text = u.phone ?? '';
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    nameController.dispose();
    phoneController.dispose();
    messageController.dispose();
    super.dispose();
  }

  Widget _subjectField() {
    return DropdownButtonFormField<String>(
      value: subject,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Subject',
        filled: true,
        fillColor: AppColorConstants.cardColor,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppColorConstants.disabledColor)),
      ),
      items: [
        for (final e in kSupportSubjects.entries)
          DropdownMenuItem(
              value: e.key,
              child: Row(children: [
                Icon(supportSubjectIcon(e.key), size: 20, color: AppColorConstants.themeColor),
                const SizedBox(width: 10),
                Expanded(child: Text(e.value, overflow: TextOverflow.ellipsis)),
              ])),
      ],
      onChanged: (v) => setState(() => subject = v ?? 'other'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            backNavigationBarWithTrailingWidget(
              title: helpString.tr,
              widget: ThemeIconWidget(ThemeIcon.card).ripple(() {
                Get.to(() => const SupportRequestsScreen());
              }),
            ),
            SingleChildScrollView(
              child: GestureDetector(
                onTap: () {
                  FocusScope.of(context).requestFocus(FocusNode());
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColorConstants.themeColor,
                            AppColorConstants.themeColor
                                .withValues(alpha: 0.72),
                          ],
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.support_agent_rounded,
                              color: Colors.white, size: 34),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Need help? Send us a message and our team will reply as soon as possible.',
                              style: TextStyle(
                                  fontSize: 14,
                                  height: 1.35,
                                  color: Colors.white.withValues(alpha: 0.95)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Get.to(() => const ChatGPT()),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        margin: const EdgeInsets.only(bottom: 18),
                        decoration: BoxDecoration(
                          color: AppColorConstants.cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColorConstants.themeColor.withValues(alpha: 0.6)),
                        ),
                        child: Row(children: [
                          Icon(Icons.smart_toy_outlined, color: AppColorConstants.themeColor, size: 30),
                          const SizedBox(width: 12),
                          const Expanded(
                              child: Text('Ask the AI assistant first: instant answers about the app, wallet, shop and more. Still stuck? Send a message below.',
                                  style: TextStyle(fontSize: 13.5, height: 1.35))),
                          const Icon(Icons.chevron_right_rounded),
                        ]),
                      ),
                    ),
                    if (_isVip)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 18),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4D6),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(children: [
                          Icon(Icons.workspace_premium_rounded, color: Color(0xFFE0A100)),
                          SizedBox(width: 10),
                          Expanded(
                              child: Text('VIP priority support: your request is handled first.',
                                  style: TextStyle(fontSize: 13, color: Colors.black87))),
                        ]),
                      ),
                    _subjectField(),
                    if (kSupportHints[subject] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, left: 4),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Icon(Icons.info_outline, size: 15, color: Colors.grey),
                          const SizedBox(width: 6),
                          Expanded(child: Text(kSupportHints[subject]!, style: const TextStyle(fontSize: 12.5, color: Colors.grey))),
                        ]),
                      ),
                    SizedBox(
                      height: Get.height * 0.025,
                    ),
                    AppTextField(
                      controller: nameController,
                      hintText: nameString.tr,
                    ),
                    SizedBox(
                      height: Get.height * 0.025,
                    ),
                    AppTextField(
                      controller: emailController,
                      hintText: emailString.tr,
                    ),
                    SizedBox(
                      height: Get.height * 0.025,
                    ),
                    AppTextField(
                      controller: phoneController,
                      hintText: phoneNumberString.tr,
                    ),
                    SizedBox(
                      height: Get.height * 0.025,
                    ),
                    AppTextField(
                      controller: messageController,
                      maxLines: 5,
                      hintText: messageString.tr,
                    ),
                    SizedBox(
                      height: Get.height * 0.04,
                    ),
                    _submitBtn(),
                  ],
                ),
              ),
            ).p25
          ],
        ),
      ),
    );
  }

  Widget _submitBtn() {
    return AppThemeButton(
      onPress: () {
        if (nameController.text.trim().isEmpty ||
            emailController.text.trim().isEmpty ||
            phoneController.text.trim().isEmpty ||
            messageController.text.trim().isEmpty) {
          // nothing is cleared when something is missing
          AppUtil.showToast(message: fillFormString.tr, isSuccess: false);
          return;
        }
        helpSupportContorller.submitSupportRequest(
            name: nameController.text.trim(),
            email: emailController.text.trim(),
            phone: phoneController.text.trim(),
            subject: subject,
            message: messageController.text.trim());
        messageController.text = '';
        // show the new request in the list, the way the user will follow it
        Future.delayed(const Duration(milliseconds: 600), () {
          if (mounted) Get.off(() => const SupportRequestsScreen());
        });
      },
      text: submitString.tr,
    );
  }
}
