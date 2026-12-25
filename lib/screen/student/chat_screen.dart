import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/student/project_chat_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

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

            return GlassTile(
              borderRadius: 18,
              leftAccentColor: AppColors.primary,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => StudentProjectChatScreen(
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
                subtitle: RichText(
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
