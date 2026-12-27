import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/services/notification_service.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

/// เปิดหน้าคอมเมนต์แบบ Bottom Sheet ใช้ได้ทั้งหน้านักเรียนและหน้าครู
Future<void> showProjectCommentsSheet(
  BuildContext context, {
  required String projectId,
  required String taskId,
  required String taskTitle,
  String? currentUserRole,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => ProjectCommentsSheet(
      projectId: projectId,
      taskId: taskId,
      taskTitle: taskTitle,
      currentUserRole: currentUserRole,
    ),
  );
}

/// แสดงจำนวนคอมเมนต์แบบเรียลไทม์บนการ์ดงานหรือเอกสาร
class CommentCountBadge extends StatelessWidget {
  const CommentCountBadge({
    super.key,
    required this.projectId,
    required this.taskId,
    required this.onTap,
  });

  final String projectId;
  final String taskId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final commentsRef = FirebaseFirestore.instance
        .collection('Events')
        .doc(projectId)
        .collection('tasks')
        .doc(taskId)
        .collection('comments');

    return StreamBuilder<QuerySnapshot>(
      stream: commentsRef.snapshots(),
      builder: (context, snapshot) {
        final count = snapshot.data?.docs.length ?? 0;
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: count > 0 ? AppColors.primarySoft : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: count > 0
                    ? AppColors.primary.withValues(alpha: 0.35)
                    : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  count > 0
                      ? Icons.chat_bubble_rounded
                      : Icons.chat_bubble_outline_rounded,
                  size: 13,
                  color: count > 0
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  count > 0 ? '$count คอมเมนต์' : 'คอมเมนต์',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: count > 0
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ProjectCommentsSheet extends StatefulWidget {
  const ProjectCommentsSheet({
    super.key,
    required this.projectId,
    required this.taskId,
    required this.taskTitle,
    this.currentUserRole,
  });

  final String projectId;
  final String taskId;
  final String taskTitle;
  final String? currentUserRole;

  @override
  State<ProjectCommentsSheet> createState() => _ProjectCommentsSheetState();
}

class _ProjectCommentsSheetState extends State<ProjectCommentsSheet> {
  final TextEditingController _commentController = TextEditingController();
  bool _isSending = false;

  CollectionReference<Map<String, dynamic>> get _commentsRef =>
      FirebaseFirestore.instance
          .collection('Events')
          .doc(widget.projectId)
          .collection('tasks')
          .doc(widget.taskId)
          .collection('comments');

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _formatTimestamp(dynamic raw) {
    if (raw is! Timestamp) return 'กำลังส่ง...';
    final dt = raw.toDate();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}/${dt.year} · $hh:$mm';
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _isSending) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isSending = true);
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final userData = userDoc.data() ?? {};
      final senderName = (userData['name'] ?? user.email ?? 'สมาชิก').toString();
      final senderRole = (widget.currentUserRole ?? userData['role'] ?? 'student')
          .toString();

      await _commentsRef.add({
        'text': text,
        'senderUid': user.uid,
        'senderName': senderName,
        'senderEmoji': (userData['avatarEmoji'] ?? '🧑‍💻').toString(),
        'senderRole': senderRole,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _commentController.clear();

      // ยิงแจ้งเตือน OneSignal ไปยังสมาชิกทุกคนในโครงงาน (ยกเว้นคนส่ง)
      final projectDoc = await FirebaseFirestore.instance
          .collection('Events')
          .doc(widget.projectId)
          .get();
      final List<dynamic> rawMemberUids =
          projectDoc.data()?['memberUids'] ?? [];
      final receiverUids = rawMemberUids
          .map((e) => e.toString())
          .where((uid) => uid != user.uid)
          .toList();

      if (receiverUids.isNotEmpty) {
        final roleLabel = senderRole == 'teacher' ? ' (ครูที่ปรึกษา)' : '';
        unawaited(
          NotificationService.sendChatNotification(
            receiverUids: receiverUids,
            title: '$senderName$roleLabel คอมเมนต์ใน "${widget.taskTitle}" 💬',
            message: text,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'ส่งคอมเมนต์ไม่สำเร็จ: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _deleteComment(String commentId) async {
    try {
      await _commentsRef.doc(commentId).delete();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'ลบคอมเมนต์ไม่สำเร็จ: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.72,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                const Icon(
                  Icons.forum_outlined,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'คอมเมนต์งาน / เอกสาร',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        widget.taskTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
            const Divider(height: 18, color: AppColors.border),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _commentsRef
                    .orderBy('createdAt', descending: false)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'ยังไม่มีคอมเมนต์\nเริ่มแสดงความคิดเห็นหรือให้ข้อเสนอแนะได้เลย',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: docs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data();
                      final isTeacher = data['senderRole'] == 'teacher';
                      final isMine = data['senderUid'] == currentUid;

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isTeacher
                              ? const Color(0xFFFEF2F2)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isTeacher
                                ? const Color(0xFFFECACA)
                                : AppColors.border,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: isTeacher
                                  ? const Color(0xFFFEE2E2)
                                  : AppColors.primarySoft,
                              child: Text(
                                (data['senderEmoji'] ?? '🧑‍💻').toString(),
                                style: const TextStyle(fontSize: 17),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          (data['senderName'] ?? 'สมาชิก')
                                              .toString(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13.5,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isTeacher
                                              ? const Color(0xFFFEE2E2)
                                              : AppColors.primarySoft,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          isTeacher ? 'ครูที่ปรึกษา' : 'สมาชิก',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                            color: isTeacher
                                                ? const Color(0xFFB91C1C)
                                                : AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    (data['text'] ?? '').toString(),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.4,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatTimestamp(data['createdAt']),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isMine)
                              IconButton(
                                tooltip: 'ลบคอมเมนต์',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: AppColors.textMuted,
                                ),
                                onPressed: () => _deleteComment(doc.id),
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    minLines: 1,
                    maxLines: 3,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendComment(),
                    decoration: InputDecoration(
                      hintText: 'เขียนคอมเมนต์หรือข้อเสนอแนะ...',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 46,
                  width: 46,
                  child: ElevatedButton(
                    onPressed: _isSending ? null : _sendComment,
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.send_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
