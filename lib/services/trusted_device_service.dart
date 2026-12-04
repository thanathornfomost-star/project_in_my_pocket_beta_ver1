import 'package:shared_preferences/shared_preferences.dart';

enum TrustDurationOption {
  thirtyDays,
  permanent,
}

/// Manages per-user device trust preferences for email logins.
///
/// Users remain signed in across app launches via Firebase Auth persistence.
/// When a user logs in via email on an untrusted device (or logs back in
/// after a 30-day trust period expires), verification is required again.
class TrustedDeviceService {
  TrustedDeviceService._();

  static const _prefixMode = 'trusted_device_mode_';
  static const _prefixUntil = 'trusted_device_until_';
  static const _pendingVerificationKey = 'pending_device_trust_uid';

  static Future<void> markTrusted({
    required String uid,
    required TrustDurationOption option,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (option == TrustDurationOption.permanent) {
      await prefs.setString('$_prefixMode$uid', 'permanent');
      await prefs.remove('$_prefixUntil$uid');
    } else {
      final until = DateTime.now().add(const Duration(days: 30));
      await prefs.setString('$_prefixMode$uid', 'thirtyDays');
      await prefs.setInt('$_prefixUntil$uid', until.millisecondsSinceEpoch);
    }
    if (prefs.getString(_pendingVerificationKey) == uid) {
      await prefs.remove(_pendingVerificationKey);
    }
  }

  static Future<bool> isDeviceTrusted(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString('$_prefixMode$uid');
    if (mode == 'permanent') {
      return true;
    }
    if (mode == 'thirtyDays') {
      final untilMs = prefs.getInt('$_prefixUntil$uid');
      if (untilMs == null) return false;
      return DateTime.now().millisecondsSinceEpoch < untilMs;
    }
    return false;
  }

  static Future<TrustDurationOption?> getTrustMode(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString('$_prefixMode$uid');
    if (mode == 'permanent') return TrustDurationOption.permanent;
    if (mode == 'thirtyDays') return TrustDurationOption.thirtyDays;
    return null;
  }

  static Future<void> setPendingDeviceTrust(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingVerificationKey, uid);
  }

  static Future<bool> hasPendingDeviceTrust(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pendingVerificationKey) == uid;
  }

  static Future<void> clearPendingDeviceTrust() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingVerificationKey);
  }
}
