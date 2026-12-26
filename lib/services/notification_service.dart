import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

class NotificationService {
  static const String _appId = '97bd74bc-2fba-40b1-8c88-8f6bba9ad7fd';
  static String? _cachedRestApiKey;

  static Future<String?> _getRestApiKey() async {
    if (_cachedRestApiKey != null) return _cachedRestApiKey;
    final doc = await FirebaseFirestore.instance
        .collection('app_config')
        .doc('onesignal')
        .get();
    _cachedRestApiKey = doc.data()?['restApiKey'] as String?;
    return _cachedRestApiKey;
  }

  static Future<void> sendChatNotification({
    required List<String> receiverUids,
    required String title,
    required String message,
  }) async {
    if (receiverUids.isEmpty) return;

    try {
      final restApiKey = await _getRestApiKey();
      if (restApiKey == null || restApiKey.isEmpty) {
        print('ไม่พบ OneSignal REST API Key ใน Firestore');
        return;
      }

      final url = Uri.parse('https://api.onesignal.com/notifications');
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Key $restApiKey',
        },
        body: jsonEncode({
          'app_id': _appId,
          'include_aliases': {
            'external_id': receiverUids,
          },
          'target_channel': 'push',
          'headings': {'en': title},
          'contents': {'en': message},
        }),
      );

      if (response.statusCode != 200) {
        print('ส่งแจ้งเตือนไม่สำเร็จ: ${response.body}');
      }
    } catch (e) {
      print('Error sending notification: $e');
    }
  }
}
