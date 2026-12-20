import 'package:foap/helper/imports/common_import.dart';
import '../../../api_handler/apis/promo_submission_api.dart';
import '../../../model/promo_submission_model.dart';
import '../../../universal_components/app_buttons.dart';

/// Form: the creator pastes the link of a video that promotes the app.
class PromoSubmitScreen extends StatefulWidget {
  const PromoSubmitScreen({super.key});

  @override
  State<PromoSubmitScreen> createState() => _PromoSubmitScreenState();
}

class _PromoSubmitScreenState extends State<PromoSubmitScreen> {
  final TextEditingController _url = TextEditingController();
  String _platform = 'YOUTUBE';
  String _category = 'FULL_REVIEW';
  bool _busy = false;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final String link = _url.text.trim();
    if (link.isEmpty ||
        !(link.startsWith('http://') || link.startsWith('https://'))) {
      AppUtil.showToast(
          message: 'Please paste the full link of your video (starts with https://).',
          isSuccess: false);
      return;
    }
    setState(() => _busy = true);
    final String? error = await PromoSubmissionApi.submit(
        platform: _platform, videoUrl: link, category: _category);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      AppUtil.showToast(message: error, isSuccess: false);
      return;
    }
    AppUtil.showToast(
        message: 'Submitted. We will review your video soon.',
        isSuccess: true);
    Get.back(result: true);
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: BodyMediumText(text, weight: TextWeight.semiBold),
      );

  Widget _chips(List<String> values, String selected,
      String Function(String) label, ValueChanged<String> onPick) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: values.map((v) {
        final bool on = v == selected;
        return ChoiceChip(
          label: Text(label(v)),
          selected: on,
          onSelected: (_) => onPick(v),
          selectedColor: AppColorConstants.themeColor,
          labelStyle: TextStyle(
              color: on ? Colors.white : AppColorConstants.mainTextColor),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: Column(
        children: [
          backNavigationBar(title: 'Submit a video'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              children: [
                _label('Where is your video?'),
                _chips(['YOUTUBE', 'FACEBOOK', 'OTHER'], _platform,
                    PromoSubmission.platformLabel,
                    (v) => setState(() => _platform = v)),
                _label('Video link'),
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: InputDecoration(
                    hintText: 'https://...',
                    filled: true,
                    fillColor: AppColorConstants.cardColor,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            BorderSide(color: AppColorConstants.borderColor)),
                  ),
                ),
                _label('What kind of video is it?'),
                _chips(['FULL_REVIEW', 'MID_ROLL_MENTION'], _category,
                    PromoSubmission.categoryLabel,
                    (v) => setState(() => _category = v)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColorConstants.cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColorConstants.borderColor),
                  ),
                  child: BodySmallText(
                    'Your video must really talk about the app. A video that only '
                    'shows a banner or logo is not eligible. Each link can be '
                    'submitted once. You can have up to 3 videos in review at a time.',
                    color: AppColorConstants.subHeadingTextColor,
                  ),
                ),
                const SizedBox(height: 24),
                _busy
                    ? const Center(child: CircularProgressIndicator())
                    : AppThemeButton(text: 'Submit', onPress: _submit),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
