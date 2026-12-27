import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/advisor_dashboard_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/advisor_project_chat_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';
import 'package:project_in_my_pocket_beta_ver1/util/page_transition.dart';
import 'package:project_in_my_pocket_beta_ver1/util/sound_helper.dart';

class AdvisorChatScreen extends StatelessWidget {
  const AdvisorChatScreen({super.key});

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
                'ยังไม่มีโครงงานในที่ปรึกษา\nเพื่อเริ่มการสนทนา',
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
            final group = ProjectGroup.fromFirestore(projectDocs[index]);
            return GlassTile(
              borderRadius: 18,
              leftAccentColor: AppColors.primary,
              onTap: () {
                AppSound.tap();
                Navigator.push(
                  context,
                  smoothPageRoute(
                    AdvisorProjectChatScreen(projectGroup: group),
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
                  group.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'ห้องแชทสำหรับโครงงาน ${group.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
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
