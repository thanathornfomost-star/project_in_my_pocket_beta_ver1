import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/student/project_chat_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';
import 'package:project_in_my_pocket_beta_ver1/util/page_transition.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  String? _buildTypingText(
    Map<String, dynamic> projectData,
    String currentUid,
    List<dynamic> members,
  ) {
    final rawTyping = projectData['typingUsers'];
    if (rawTyping == null) return null;

    final now = DateTime.now();
    final List<String> typingNames = [];

    String resolveName(String uid, {String? fallback}) {
      if (fallback != null && fallback.trim().isNotEmpty) {
        return fallback.trim();
      }
      for (final m in members) {
        if (m is Map && m['uid'] == uid) {
          final name = (m['name'] ?? '').toString().trim();
          if (name.isNotEmpty) return name;
        }
      }
      return 'สมาชิก';
    }

    if (rawTyping is Map) {
      rawTyping.forEach((key, value) {
        final uid = key.toString();
        if (uid == currentUid || value == null || value == false) return;

        if (value is Map) {
          final updatedAt = value['updatedAt'];
          if (updatedAt is Timestamp &&
              now.difference(updatedAt.toDate()).inSeconds > 15) {
            return;
          }
          typingNames.add(
            resolveName(uid, fallback: value['name']?.toString()),
          );
        } else if (value is String) {
          typingNames.add(resolveName(uid, fallback: value));
        } else if (value == true) {
          typingNames.add(resolveName(uid));
        }
      });
    } else if (rawTyping is List) {
      for (final item in rawTyping) {
        if (item is Map) {
          final uid = (item['uid'] ?? '').toString();
          if (uid.isEmpty || uid == currentUid) continue;
          final updatedAt = item['updatedAt'];
          if (updatedAt is Timestamp &&
              now.difference(updatedAt.toDate()).inSeconds > 15) {
            continue;
          }
          typingNames.add(resolveName(uid, fallback: item['name']?.toString()));
        } else {
          final uid = item.toString();
          if (uid.isEmpty || uid == currentUid) continue;
          typingNames.add(resolveName(uid));
        }
      }
    }

    if (typingNames.isEmpty) return null;
    if (typingNames.length == 1) {
      return '${typingNames.first} กำลังพิมพ์';
    }
    if (typingNames.length == 2) {
      return '${typingNames[0]} และ ${typingNames[1]} กำลังพิมพ์';
    }
    return '${typingNames.first} และอีก ${typingNames.length - 1} คน กำลังพิมพ์';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: Text('ไม่พบผู้ใช้ กรุณาล็อกอินใหม่'));
    }
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Events')
          .where('memberUids', arrayContains: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: GlassTile(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(24),
              child: const Text(
                'ยังไม่มีโครงงาน\nเพื่อเริ่มการสนทนา',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
              ),
            ),
          );
        }

        final projectDocs = snapshot.data!.docs;
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: projectDocs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final projectData =
                projectDocs[index].data() as Map<String, dynamic>;
            final projectId = projectDocs[index].id;
            final projectName = projectData['name_th'] ?? 'ไม่มีชื่อโครงงาน';
            final List<dynamic> members = projectData['members'] ?? [];
            final int memberCount = members.length;
            final bool hasTeacher = members.any((m) => m['role'] == 'teacher');
            final String? typingText = _buildTypingText(
              projectData,
              user.uid,
              members,
            );

            return GlassTile(
              borderRadius: 18,
              leftAccentColor: AppColors.primary,
              onTap: () {
                Navigator.push(
                  context,
                  smoothPageRoute(
                    StudentProjectChatScreen(
                      projectId: projectId,
                      projectName: projectName,
                    ),
                  ),
                );
              },
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.chat_bubble_rounded,
                    color: AppColors.primary,
                  ),
                ),
                title: Text(
                  projectName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: typingText != null
                    ? Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                typingText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const _TypingDots(color: AppColors.primary),
                          ],
                        ),
                      )
                    : RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                          children: [
                            TextSpan(text: 'สมาชิก $memberCount คน '),
                            if (hasTeacher)
                              const TextSpan(
                                text: '(มีที่ปรึกษา)',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                      ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots({required this.color});

  final Color color;

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final progress = (_controller.value - index * 0.2) % 1.0;
            final opacity = progress < 0.5
                ? 0.35 + (progress * 1.3)
                : 1.0 - ((progress - 0.5) * 1.3);
            return Container(
              width: 4,
              height: 4,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: opacity.clamp(0.25, 1.0)),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}
