import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:foap/helper/imports/common_import.dart';
import '../../api_handler/apis/two_factor_api.dart';
import '../../screens/login_sign_up/two_factor_login_screen.dart';
import '../../universal_components/app_buttons.dart';

/// Security: email code or authenticator app as the second step, recovery codes and trusted phones.
class TwoFactorSettingsScreen extends StatefulWidget {
  const TwoFactorSettingsScreen({super.key});

  @override
  State<TwoFactorSettingsScreen> createState() =>
      _TwoFactorSettingsScreenState();
}

class _TwoFactorSettingsScreenState extends State<TwoFactorSettingsScreen> {
  bool _loading = true;
  bool _failed = false;
  bool _enabled = false;
  String _hint = '';
  int _recoveryLeft = 0;
  int _devices = 0;
  bool _busy = false;
  String _method = 'EMAIL'; // EMAIL or TOTP (Authenticator app)
  bool _totpAvail = false;
  Map<String, String>? _setup; // {secret, uri} while the Authenticator app is being added
  String _setupPin = '';

  bool get _isTotp => _method == 'TOTP';

  /// ENABLE, DISABLE or REGENERATE while a code has been sent and is awaited.
  String? _pending;
  String _pin = '';
  List<String> _codes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final s = await TwoFactorApi.status();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (s == null) {
        _failed = true;
      } else {
        _enabled = s['enabled'] == true;
        _hint = '${s['hint']}';
        _recoveryLeft = (s['recovery'] as int?) ?? 0;
        _devices = (s['devices'] as int?) ?? 0;
        _method = '${s['method']}' == 'TOTP' ? 'TOTP' : 'EMAIL';
        _totpAvail = s['totpAvailable'] == true;
      }
    });
  }

  Future<void> _sendCode(String purpose) async {
    if (_busy) return;
    setState(() => _busy = true);
    final err = await TwoFactorApi.sendCode(purpose);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      AppUtil.showToast(message: err, isSuccess: false);
      return;
    }
    setState(() {
      _pending = purpose;
      _pin = '';
    });
    AppUtil.showToast(
        message: _isTotp
            ? 'Enter the code shown in your authenticator app.'
            : 'We sent a code to your email.',
        isSuccess: true);
  }

  Future<void> _startTotp() async {
    if (_busy) return;
    setState(() => _busy = true);
    final res = await TwoFactorApi.totpStart();
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['error'] != null) {
      AppUtil.showToast(message: res['error']!, isSuccess: false);
      return;
    }
    setState(() {
      _setup = res;
      _setupPin = '';
    });
  }

  Future<void> _confirmTotp() async {
    if (_busy || _setup == null) return;
    if (_setupPin.length != 6) {
      AppUtil.showToast(message: 'Please enter the 6-digit code.', isSuccess: false);
      return;
    }
    setState(() => _busy = true);
    final res = await TwoFactorApi.totpConfirm(_setupPin);
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['error'] != null) {
      AppUtil.showToast(message: '${res['error']}', isSuccess: false);
      return;
    }
    setState(() {
      _setup = null;
      _setupPin = '';
      _codes = List<String>.from(res['codes'] as List);
    });
    AppUtil.showToast(
        message: 'Authenticator app is now on.', isSuccess: true);
    _load();
  }

  Future<void> _openAuthenticator() async {
    final String uri = _setup?['uri'] ?? '';
    bool opened = false;
    try {
      opened = uri.isNotEmpty &&
          await launchUrl(Uri.parse(uri), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened) {
      AppUtil.showToast(
          message: 'No authenticator app found. Install Google Authenticator and use the key below.',
          isSuccess: false);
    }
  }

  Future<void> _confirm() async {
    if (_busy || _pending == null) return;
    if (_pin.length != 6) {
      AppUtil.showToast(message: 'Please enter the 6-digit code.', isSuccess: false);
      return;
    }
    final String purpose = _pending!;
    setState(() => _busy = true);
    final res = await TwoFactorApi.confirm(purpose, _pin);
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['error'] != null) {
      AppUtil.showToast(message: '${res['error']}', isSuccess: false);
      return;
    }
    setState(() {
      _pending = null;
      _pin = '';
      _codes = List<String>.from(res['codes'] as List);
    });
    AppUtil.showToast(
        message: purpose == 'DISABLE'
            ? 'Two-step verification is now off.'
            : purpose == 'ENABLE'
                ? 'Two-step verification is now on.'
                : 'New recovery codes created.',
        isSuccess: true);
    _load();
  }

  Future<void> _revoke() async {
    if (_busy) return;
    setState(() => _busy = true);
    final err = await TwoFactorApi.revokeDevices();
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      AppUtil.showToast(message: err, isSuccess: false);
      return;
    }
    AppUtil.showToast(
        message: 'All trusted phones will ask for a code again.',
        isSuccess: true);
    _load();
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
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColorConstants.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColorConstants.borderColor),
        ),
        child: child,
      );

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_failed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BodyMediumText('Could not load. Check your connection.',
                color: AppColorConstants.subHeadingTextColor),
            const SizedBox(height: 12),
            AppThemeButton(text: 'Try again', width: 160, onPress: _load),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(_enabled ? Icons.verified_user : Icons.shield_outlined,
                      color: _enabled
                          ? const Color(0xFF10B981)
                          : AppColorConstants.subHeadingTextColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BodyLargeText(
                      _enabled
                          ? 'Two-step verification is ON'
                          : 'Two-step verification is OFF',
                      weight: TextWeight.semiBold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              BodySmallText(
                _enabled && _isTotp
                    ? 'Logging in with your email and password also needs the 6-digit code shown in your authenticator app. '
                        'A phone you trust skips the code for 30 days. This does not apply to Google login, which Google already protects.'
                    : 'When it is on, logging in with your email and password also needs a 6-digit code sent to your email${_hint.isEmpty ? '' : ' ($_hint)'} or shown in your authenticator app. '
                        'A phone you trust skips the code for 30 days. This does not apply to Google login, which Google already protects.',
                color: AppColorConstants.subHeadingTextColor,
              ),
            ],
          ),
        ),
        if (_codes.isNotEmpty) _codesCard(),
        if (_setup != null)
          _setupCard()
        else if (_pending != null)
          _codeEntry()
        else
          _actions(),
      ],
    );
  }

  Widget _codesCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BodyLargeText('Your recovery codes', weight: TextWeight.semiBold),
          const SizedBox(height: 6),
          BodySmallText(
            'Save these now, they are shown only once. Each code works one time '
            'if you cannot get your code or lose your phone. Keep them somewhere safe.',
            color: AppColorConstants.subHeadingTextColor,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: _codes
                .map((c) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColorConstants.backgroundColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColorConstants.borderColor),
                      ),
                      child: SelectableText(c,
                          style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1)),
                    ))
                .toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppThemeButton(
                    text: 'Copy all',
                    height: 42,
                    onPress: () {
                      Clipboard.setData(ClipboardData(text: _codes.join('\n')));
                      AppUtil.showToast(message: 'Copied.', isSuccess: true);
                    }),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppThemeButton(
                    text: 'I saved them',
                    height: 42,
                    backgroundColor: const Color(0xFF64748B),
                    onPress: () => setState(() => _codes = [])),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actions() {
    if (_busy) return const Center(child: CircularProgressIndicator());
    if (!_enabled) {
      return Column(
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BodyLargeText('Choose a method', weight: TextWeight.semiBold),
                const SizedBox(height: 6),
                BodySmallText(
                  'Authenticator app is the safer choice: the code is made on your phone and does not depend on email.',
                  color: AppColorConstants.subHeadingTextColor,
                ),
                const SizedBox(height: 12),
                if (_totpAvail) ...[
                  AppThemeButton(
                      text: 'Authenticator app (Recommended)',
                      height: 46,
                      onPress: _startTotp),
                  const SizedBox(height: 10),
                ],
                AppThemeButton(
                    text: 'Email code',
                    height: 46,
                    backgroundColor: _totpAvail
                        ? const Color(0xFF64748B)
                        : AppColorConstants.themeColor,
                    onPress: () => _sendCode('ENABLE')),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BodyMediumText('Recovery codes left: $_recoveryLeft',
                  weight: TextWeight.semiBold),
              const SizedBox(height: 4),
              BodySmallText('Trusted phones: $_devices',
                  color: AppColorConstants.subHeadingTextColor),
              const SizedBox(height: 12),
              AppThemeButton(
                  text: 'Create new recovery codes',
                  height: 42,
                  onPress: () => _sendCode('REGENERATE')),
              if (_devices > 0) ...[
                const SizedBox(height: 10),
                AppThemeButton(
                    text: 'Sign out trusted phones',
                    height: 42,
                    backgroundColor: const Color(0xFF64748B),
                    onPress: _revoke),
              ],
            ],
          ),
        ),
        AppThemeButton(
            text: 'Turn off',
            backgroundColor: const Color(0xFFEF4444),
            onPress: () => _sendCode('DISABLE')),
      ],
    );
  }

  Widget _codeEntry() {
    final String what = _pending == 'ENABLE'
        ? 'turn it on'
        : _pending == 'DISABLE'
            ? 'turn it off'
            : 'create new recovery codes';
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BodyMediumText(
            _isTotp
                ? 'Enter the 6-digit code from your authenticator app to $what.'
                : 'Enter the 6-digit code we sent to your email to $what.',
            color: AppColorConstants.subHeadingTextColor,
          ),
          const SizedBox(height: 16),
          twoFactorPinField(onChanged: (p) => _pin = p),
          const SizedBox(height: 16),
          _busy
              ? const Center(child: CircularProgressIndicator())
              : AppThemeButton(text: 'Confirm', onPress: _confirm),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _isTotp
                  ? const SizedBox()
                  : BodyMediumText('Send a new code',
                          color: AppColorConstants.themeColor,
                          weight: TextWeight.bold)
                      .ripple(() => _sendCode(_pending!)),
              BodyMediumText('Cancel',
                      color: AppColorConstants.subHeadingTextColor)
                  .ripple(() => setState(() => _pending = null)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _setupCard() {
    final String secret = _setup?['secret'] ?? '';
    final String uri = _setup?['uri'] ?? '';
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BodyLargeText('Add to your authenticator app',
              weight: TextWeight.semiBold),
          const SizedBox(height: 8),
          BodySmallText(
            '1. Open Google Authenticator (or Microsoft Authenticator, Authy, 2FAS).\n'
            '2. Tap Add, then scan this QR code, or type the key below.\n'
            '3. Enter the 6-digit code the app shows.',
            color: AppColorConstants.subHeadingTextColor,
          ),
          const SizedBox(height: 14),
          Center(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(8),
              child: QrImageView(
                data: uri,
                version: QrVersions.auto,
                size: 190,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColorConstants.backgroundColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColorConstants.borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SelectableText(secret,
                      style: const TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5)),
                ),
                const SizedBox(width: 8),
                Icon(Icons.copy_rounded,
                        size: 20, color: AppColorConstants.themeColor)
                    .ripple(() {
                  Clipboard.setData(ClipboardData(text: secret));
                  AppUtil.showToast(message: 'Key copied.', isSuccess: true);
                }),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: BodyMediumText('Open authenticator app on this phone',
                    color: AppColorConstants.themeColor,
                    weight: TextWeight.bold)
                .ripple(_openAuthenticator),
          ),
          const SizedBox(height: 16),
          twoFactorPinField(onChanged: (p) => _setupPin = p),
          const SizedBox(height: 16),
          _busy
              ? const Center(child: CircularProgressIndicator())
              : AppThemeButton(text: 'Confirm and turn on', onPress: _confirmTotp),
          const SizedBox(height: 12),
          Center(
            child: BodyMediumText('Cancel',
                    color: AppColorConstants.subHeadingTextColor)
                .ripple(() => setState(() => _setup = null)),
          ),
        ],
      ),
    );
  }
}
