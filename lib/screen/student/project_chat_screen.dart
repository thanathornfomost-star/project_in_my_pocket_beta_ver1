import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';
import 'package:project_in_my_pocket_beta_ver1/services/notification_service.dart';

import 'package:project_in_my_pocket_beta_ver1/widgets/user_avatar.dart';

class StudentProjectChatScreen extends StatefulWidget {
  final String projectId;
  final String projectName;

  const StudentProjectChatScreen({
    super.key,
    required this.projectId,
    required this.projectName,
  });

  @override
  State<StudentProjectChatScreen> createState() =>
      _StudentProjectChatScreenState();
}

class _StudentProjectChatScreenState extends State<StudentProjectChatScreen> {
  final _messageController = TextEditingController();
  final _currentUser = FirebaseAuth.instance.currentUser;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

    void _sendMessage() async {
    if (_messageController.text.trim().isEmpty || _currentUser == null) {
      return;
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(_currentUser.uid)
        .get();
    final userData = userDoc.data();

    if (userData == null) return;

    final messageText = _messageController.text.trim();
    final senderName = userData['name'] ?? 'ผู้ใช้ไม่มีชื่อ';
    _messageController.clear();

    await FirebaseFirestore.instance
        .collection('Events')
        .doc(widget.projectId)
        .collection('messages')
        .add({
          'text': messageText,
          'createdAt': Timestamp.now(),
          'senderId': _currentUser.uid,
          'senderName': senderName,
          'senderRole': userData['role'] ?? 'student',
          'senderEmoji': userData['avatarEmoji'] ?? '🧑‍💻',
        });

    // ดึงรายชื่อสมาชิกในโครงงานเพื่อยิงแจ้งเตือน (ตัดตัวคนส่งออก)
    final projectDoc = await FirebaseFirestore.instance
        .collection('Events')
        .doc(widget.projectId)
        .get();
    final List<dynamic> rawMemberUids = projectDoc.data()?['memberUids'] ?? [];
    final receiverUids = rawMemberUids
        .map((e) => e.toString())
        .where((uid) => uid != _currentUser.uid)
        .toList();

    await NotificationService.sendChatNotification(
      receiverUids: receiverUids,
      title: '${widget.projectName} • $senderName',
      message: messageText,
    );
  }


  Widget _buildRoleBadge(String role) {
    if (role == 'teacher') {
      return const Text(
        ' (ที่ปรึกษา)',
        style: TextStyle(
          color: AppColors.danger,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      );
    }
    return const Text(
      ' (นักเรียน)',
      style: TextStyle(
        color: AppColors.primary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildGlassAppBar(title: Text(widget.projectName)),
      body: AnimatedSkyBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('Events')
                      .doc(widget.projectId)
                      .collection('messages')
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: GlassTile(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          child: const Text(
                            'ยังไม่มีข้อความ เริ่มการสนทนาได้เลย!',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      );
                    }

                    final messages = snapshot.data!.docs;

                    return ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final messageData =
                            messages[index].data() as Map<String, dynamic>;
                        final isMe =
                            messageData['senderId'] == _currentUser?.uid;

                        final bubbleRadius = BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(isMe ? 18 : 4),
                          bottomRight: Radius.circular(isMe ? 4 : 18),
                        );

                        final bubbleContent = Column(
                          crossAxisAlignment: isMe
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            if (!isMe)
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                    fontSize: 13,
                                  ),
                                  children: [
                                    TextSpan(
                                      text:
                                          messageData['senderName'] ??
                                          'Unknown',
                                    ),
                                    WidgetSpan(
                                      child: _buildRoleBadge(
                                        messageData['senderRole'] ?? 'student',
                                      ),
                                      alignment: PlaceholderAlignment.middle,
                                    ),
                                  ],
                                ),
                              ),
                            if (!isMe) const SizedBox(height: 4),
                            Text(
                              messageData['text'] ?? '',
                              style: TextStyle(
                                color: isMe
                                    ? Colors.white
                                    : AppColors.textPrimary,
                                fontSize: 14.5,
                              ),
                            ),
                          ],
                        );

                        final Widget messageBubble = isMe
                            ? Container(
                                margin: const EdgeInsets.only(
                                  top: 4,
                                  bottom: 4,
                                  left: 64,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  gradient: AppColors.primaryGradient,
                                  borderRadius: bubbleRadius,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.2,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: bubbleContent,
                              )
                            : Container(
                                margin: const EdgeInsets.only(
                                  top: 4,
                                  bottom: 4,
                                  right: 64,
                                ),
                                child: ClipRRect(
                                  borderRadius: bubbleRadius,
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: 10,
                                      sigmaY: 10,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                        horizontal: 14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.78,
                                        ),
                                        borderRadius: bubbleRadius,
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.9,
                                          ),
                                        ),
                                      ),
                                      child: bubbleContent,
                                    ),
                                  ),
                                ),
                              );

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: isMe
                              ? Align(
                                  alignment: Alignment.centerRight,
                                  child: messageBubble,
                                )
                              : Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    LiveUserAvatar(
                                      uid: (messageData['senderId'] ?? '')
                                          .toString(),
                                      fallbackEmoji:
                                          (messageData['senderEmoji'] ?? '👤')
                                              .toString(),
                                      size: 32,
                                      backgroundColor: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(child: messageBubble),
                                  ],
                                ),
                        );
                      },
                    );
                  },
                ),
              ),
              _buildMessageComposer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageComposer() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.78),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.9)),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    hintText: 'พิมพ์ข้อความ...',
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.85),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 18,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                  onPressed: _sendMessage,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
