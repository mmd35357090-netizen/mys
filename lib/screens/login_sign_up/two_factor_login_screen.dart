import 'dart:async';
import 'package:foap/helper/imports/common_import.dart';
import '../../api_handler/apis/two_factor_api.dart';
import '../../components/otp_fields/otp_field1.dart';
import '../../controllers/auth/login_controller.dart';
import '../../universal_components/app_buttons.dart';

/// 6-box code field used by both two-step screens.
Widget twoFactorPinField({required ValueChanged<String> onChanged}) {
  return SizedBox(
    height: 70,
    child: OTPFieldView(
      length: 6,
      defaultPinTheme: PinTheme(
          height: 56,
          width: 50,
          decoration: BoxDecoration(
            color: AppColorConstants.cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: AppColorConstants.dividerColor.withValues(alpha: 0.8)),
          ),
          textStyle: TextStyle(
              fontSize: FontSizes.h4, fontWeight: TextWeight.medium)),
      onSubmitted: onChanged,
      onChanged: onChanged,
    ),
  );
}

/// Shown after a correct email + password when the account has two-step verification on.
class TwoFactorLoginScreen extends StatefulWidget {
  final String challenge;
  final String emailHint;
  final String note;

  const TwoFactorLoginScreen(
      {super.key,
      required this.challenge,
      required this.emailHint,
      this.note = ''});

  @override
  State<TwoFactorLoginScreen> createState() => _TwoFactorLoginScreenState();
}

class _TwoFactorLoginScreenState extends State<TwoFactorLoginScreen> {
  final LoginController _loginController = Get.find();
  late String _challenge;
  String _pin = '';
  bool _busy = false;
  bool _trust = true;
  bool _useRecovery = false;
  final TextEditingController _recovery = TextEditingController();
  // the server sends "AUTHENTICATOR" instead of the masked email when the code comes from an authenticator app
  bool get _auth => widget.emailHint == 'AUTHENTICATOR';
  int _cool = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _challenge = widget.challenge;
    if (!_auth) _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recovery.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    _cool = 30;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_cool <= 1) {
        t.cancel();
      }
      setState(() => _cool = _cool > 0 ? _cool - 1 : 0);
    });
  }

  Future<void> _verify() async {
    if (_busy) return;
    final String rec = _recovery.text.trim();
    if (_useRecovery ? rec.length < 10 : _pin.length != 6) {
      AppUtil.showToast(
          message: _useRecovery
              ? 'Please enter your recovery code.'
              : 'Please enter the 6-digit code.',
          isSuccess: false);
      return;
    }
    setState(() => _busy = true);
    final res = await TwoFactorApi.verifyLogin(
        challenge: _challenge,
        code: _useRecovery ? '' : _pin,
        recoveryCode: _useRecovery ? rec : '',
        trustDevice: _trust);
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['authKey'] != null) {
      final String left = res['recoveryLeft'] ?? '';
      if (_useRecovery && left.isNotEmpty) {
        AppUtil.showToast(
            message: 'Recovery code used. $left left. Make new ones in Settings.',
            isSuccess: true);
      }
      _loginController.loginSuccess(res['authKey']!);
    } else {
      AppUtil.showToast(message: res['error'] ?? 'Could not verify.', isSuccess: false);
    }
  }

  Future<void> _resend() async {
    if (_cool > 0 || _busy) return;
    setState(() => _busy = true);
    final res = await TwoFactorApi.resendLogin(_challenge);
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['challenge'] != null) {
      _challenge = res['challenge']!;
      _startCooldown();
      final String note = res['note'] ?? '';
      AppUtil.showToast(
          message: note.isNotEmpty ? note : 'A new code was sent to your email.',
          isSuccess: note.isEmpty);
    } else {
      AppUtil.showToast(message: res['error'] ?? 'Could not send a new code.', isSuccess: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).requestFocus(FocusNode()),
        child: Column(
          children: [
            backNavigationBar(title: 'Two-step verification'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
                children: [
                  Center(
                    child: Container(
                      height: 84,
                      width: 84,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColorConstants.themeColor.withValues(alpha: 0.12),
                      ),
                      child: Icon(Icons.shield_outlined,
                          size: 40, color: AppColorConstants.themeColor),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Heading4Text('Enter your code',
                      weight: TextWeight.bold, textAlign: TextAlign.center),
                  const SizedBox(height: 10),
                  BodyMediumText(
                    _auth
                        ? 'Open your authenticator app and enter the 6-digit code for Connect to Friends.'
                        : widget.emailHint.isEmpty
                            ? 'We sent a 6-digit code to your email.'
                            : 'We sent a 6-digit code to ${widget.emailHint}',
                    textAlign: TextAlign.center,
                    color: AppColorConstants.subHeadingTextColor,
                  ),
                  const SizedBox(height: 28),
                  if (widget.note.isNotEmpty) ...[
                    BodySmallText(widget.note,
                        textAlign: TextAlign.center,
                        color: const Color(0xFFF59E0B)),
                    const SizedBox(height: 16),
                  ],
                  if (!_useRecovery)
                    twoFactorPinField(onChanged: (p) => _pin = p)
                  else
                    TextField(
                      controller: _recovery,
                      autocorrect: false,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        hintText: 'XXXXX-XXXXX',
                        filled: true,
                        fillColor: AppColorConstants.cardColor,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: AppColorConstants.borderColor)),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Checkbox(
                          value: _trust,
                          onChanged: (v) => setState(() => _trust = v ?? false)),
                      Expanded(
                        child: BodyMediumText('Trust this device for 30 days'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _busy
                      ? const Center(child: CircularProgressIndicator())
                      : AppThemeButton(text: 'Verify', onPress: _verify),
                  const SizedBox(height: 20),
                  if (!_auth) ...[
                    Center(
                      child: BodyLargeText(
                        _cool > 0 ? 'Resend code in ${_cool}s' : 'Resend code',
                        weight: TextWeight.bold,
                        color: _cool > 0
                            ? AppColorConstants.disabledColor
                            : AppColorConstants.themeColor,
                      ).ripple(_resend),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Center(
                    child: BodyMediumText(
                      _useRecovery
                          ? (_auth ? 'Use the app code instead' : 'Use the email code instead')
                          : 'Use a recovery code',
                      color: AppColorConstants.themeColor,
                      weight: TextWeight.bold,
                    ).ripple(() => setState(() => _useRecovery = !_useRecovery)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
