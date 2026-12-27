import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

/// แสดงรูปโปรไฟล์จาก base64 / URL หรือ fallback เป็นอิโมจิ
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.emoji,
    this.avatarBase64,
    this.photoUrl,
    this.size = 36,
    this.backgroundColor = const Color(0xFFF1F5F9),
    this.border,
  });

  final String emoji;
  final String? avatarBase64;
  final String? photoUrl;
  final double size;
  final Color backgroundColor;
  final BoxBorder? border;

  Uint8List? _decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _decode(avatarBase64);
    final url = (photoUrl ?? '').trim();

    Widget content;
    if (bytes != null) {
      content = ClipOval(
        child: Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    } else if (url.isNotEmpty) {
      content = ClipOval(
        child: Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Center(
            child: Text(emoji, style: TextStyle(fontSize: size * 0.48)),
          ),
        ),
      );
    } else {
      content = Center(
        child: Text(emoji, style: TextStyle(fontSize: size * 0.48)),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        border: border,
      ),
      child: content,
    );
  }
}

/// ดึงรูปโปรไฟล์ล่าสุดจาก Firestore แบบเรียลไทม์ (เหมาะกับช่องแชทและคอมเมนต์)
class LiveUserAvatar extends StatelessWidget {
  const LiveUserAvatar({
    super.key,
    required this.uid,
    this.fallbackEmoji = '🧑‍💻',
    this.size = 32,
    this.backgroundColor = const Color(0xFFF1F5F9),
    this.border,
  });

  final String uid;
  final String fallbackEmoji;
  final double size;
  final Color backgroundColor;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) {
      return UserAvatar(
        emoji: fallbackEmoji,
        size: size,
        backgroundColor: backgroundColor,
        border: border,
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        return UserAvatar(
          emoji: (data?['avatarEmoji'] ?? fallbackEmoji).toString(),
          avatarBase64: data?['avatarBase64'] as String?,
          photoUrl: data?['photoUrl'] as String?,
          size: size,
          backgroundColor: backgroundColor,
          border: border,
        );
      },
    );
  }
}
