import 'package:shared_preferences/shared_preferences.dart';
import 'package:foap/helper/device_info.dart';
import 'package:foap/helper/imports/common_import.dart';
import '../../util/shared_prefs.dart';
import '../api_wrapper.dart';

/// Two-step verification (email code) for password login.
class TwoFactorApi {
  static const String statusUrl = 'two-factor/status';
  static const String sendCodeUrl = 'two-factor/send-code';
  static const String confirmUrl = 'two-factor/confirm';
  static const String verifyLoginUrl = 'two-factor/verify-login';
  static const String resendLoginUrl = 'two-factor/resend-login';
  static const String revokeUrl = 'two-factor/revoke-devices';
  static const String totpStartUrl = 'two-factor/totp-start';
  static const String totpConfirmUrl = 'two-factor/totp-confirm';
  static const String _trustKey = 'twofa_trusted_device';

  /// Token that lets this phone skip the code for 30 days (empty when none).
  static Future<String> trustedToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_trustKey) ?? '';
    } catch (_) {
      return '';
    }
  }

  static Future<void> _saveTrusted(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_trustKey, token);
    } catch (_) {}
  }

  static String _msg(ApiResponse? r) {
    final String m = (r?.message ?? '').trim();
    return m.isEmpty ? 'Something went wrong. Please try again.' : m;
  }

  /// {enabled: bool, hint: String} or null when it could not be loaded.
  static Future<Map<String, dynamic>?> status() async {
    final r = await ApiWrapper().getApi(url: statusUrl);
    if (r?.success == true && r!.data != null) {
      return {
        'enabled': r.data['enabled'] == true,
        'hint': '${r.data['email_hint'] ?? ''}',
        'method': '${r.data['method'] ?? ''}',
        'totpAvailable': r.data['totp_available'] == true,
        'recovery': int.tryParse('${r.data['recovery_remaining'] ?? 0}') ?? 0,
        'devices': int.tryParse('${r.data['trusted_devices'] ?? 0}') ?? 0,
      };
    }
    return null;
  }

  /// purpose: ENABLE or DISABLE. Returns null when the email was sent, else the error text.
  static Future<String?> sendCode(String purpose) async {
    final r = await ApiWrapper()
        .postApi(url: sendCodeUrl, param: {'purpose': purpose});
    return r?.success == true ? null : _msg(r);
  }

  /// purpose: ENABLE, DISABLE or REGENERATE. Returns {codes: [...]} (may be empty) or {error: ...}.
  static Future<Map<String, dynamic>> confirm(String purpose, String code) async {
    final r = await ApiWrapper()
        .postApi(url: confirmUrl, param: {'purpose': purpose, 'code': code});
    if (r?.success == true) {
      final List raw = (r!.data != null && r.data['recovery_codes'] is List)
          ? r.data['recovery_codes'] as List
          : [];
      return {'codes': raw.map((e) => '$e').toList()};
    }
    return {'error': _msg(r)};
  }

  /// Starts the Authenticator app method. Returns {secret, uri} or {error}.
  static Future<Map<String, String>> totpStart() async {
    final r = await ApiWrapper().postApi(url: totpStartUrl, param: {});
    if (r?.success == true && r!.data != null && r.data['secret'] != null) {
      return {'secret': '${r.data['secret']}', 'uri': '${r.data['uri'] ?? ''}'};
    }
    return {'error': _msg(r)};
  }

  /// First code from the app turns the method on. Returns {codes: [...]} or {error}.
  static Future<Map<String, dynamic>> totpConfirm(String code) async {
    final r = await ApiWrapper().postApi(url: totpConfirmUrl, param: {'code': code});
    if (r?.success == true) {
      final List raw = (r!.data != null && r.data['recovery_codes'] is List)
          ? r.data['recovery_codes'] as List
          : [];
      return {'codes': raw.map((e) => '$e').toList()};
    }
    return {'error': _msg(r)};
  }

  /// Every trusted phone must use a code again. Returns null when done, else the error.
  static Future<String?> revokeDevices() async {
    final r = await ApiWrapper().postApi(url: revokeUrl, param: {});
    return r?.success == true ? null : _msg(r);
  }

  /// Finishes a login. Returns {authKey: ...} or {error: ...}.
  static Future<Map<String, String>> verifyLogin(
      {required String challenge,
      String code = '',
      String recoveryCode = '',
      bool trustDevice = false}) async {
    String? fcmToken = await SharedPrefs().getFCMToken();
    String? voipToken = await SharedPrefs().getVoipToken();
    final r = await ApiWrapper().postApiWithoutToken(
        url: verifyLoginUrl,
        param: {
          'challenge': challenge,
          'code': code,
          'recovery_code': recoveryCode,
          'trust_device': trustDevice ? '1' : '0',
          'device_type': DeviceInfoManager.info.deviceType,
          'device_token': fcmToken ?? '',
          'device_token_voip_ios': voipToken ?? '',
          'device_model': DeviceInfoManager.info.model,
          'device_os_version': DeviceInfoManager.info.osVersion,
          'device_app_release_version': AppConfigConstants.currentVersion,
          'login_ip': DeviceInfoManager.info.ip,
          'login_location': '',
        });
    if (r?.success == true && r!.data != null && r.data['auth_key'] != null) {
      final t = r.data['trusted_device_token'];
      if (t != null && '$t'.isNotEmpty) await _saveTrusted('$t');
      return {
        'authKey': '${r.data['auth_key']}',
        'recoveryLeft': '${r.data['recovery_remaining'] ?? ''}',
      };
    }
    return {'error': _msg(r)};
  }

  /// Sends a fresh code. Returns {challenge: ...} or {error: ...}.
  static Future<Map<String, String>> resendLogin(String challenge) async {
    final r = await ApiWrapper().postApiWithoutToken(
        url: resendLoginUrl, param: {'challenge': challenge});
    if (r?.success == true && r!.data != null && r.data['challenge'] != null) {
      return {
        'challenge': '${r.data['challenge']}',
        'note': '${r.data['note'] ?? ''}',
        'sent': '${r.data['code_sent'] == true}',
      };
    }
    return {'error': _msg(r)};
  }
}
