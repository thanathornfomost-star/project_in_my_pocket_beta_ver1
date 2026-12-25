import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

class AdvisorProfileScreen extends StatelessWidget {
  const AdvisorProfileScreen({super.key});

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Center(child: Text('ไม่พบผู้ใช้ปัจจุบัน'));
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: Text('ไม่พบข้อมูลผู้ใช้ในฐานข้อมูล'));
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final name = userData['name'] ?? 'ไม่มีข้อมูล';
        final nickname = (userData['nickname'] ?? '').toString().trim();
        final school =
            (userData['school'] ?? userData['schoolName'] ?? 'ไม่มีข้อมูล')
                .toString();
        final province = (userData['province'] ?? '').toString().trim();
        final grades = (userData['teachingGrades'] as List<dynamic>?)
            ?.whereType<String>()
            .toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            GlassTile(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              borderRadius: 24,
              child: Column(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        userData['avatarEmoji'] ?? '🧑‍🏫',
                        style: const TextStyle(fontSize: 46),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    nickname.isNotEmpty ? '$name ($nickname)' : name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    userData['email'] ?? 'ไม่มีข้อมูล',
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            GlassTile(
              padding: const EdgeInsets.all(20),
              borderRadius: 22,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ข้อมูลอาจารย์',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Divider(height: 24, color: AppColors.border),
                  _buildProfileDetailRow(
                    icon: Icons.school_outlined,
                    title: 'สถานศึกษา',
                    value: school,
                  ),
                  if (province.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildProfileDetailRow(
                      icon: Icons.location_on_outlined,
                      title: 'จังหวัด',
                      value: province,
                    ),
                  ],
                  const SizedBox(height: 16),
                  _buildProfileDetailRow(
                    icon: Icons.book_outlined,
                    title: 'วิชาที่สอน',
                    value: userData['subject'] ?? 'ไม่มีข้อมูล',
                  ),
                  if (grades != null && grades.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildProfileDetailRow(
                      icon: Icons.groups_outlined,
                      title: 'ระดับชั้นที่สอน',
                      value: grades.join(', '),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            GlassTile(
              borderRadius: 16,
              tintColor: const Color(0xFFFEE2E2).withValues(alpha: 0.72),
              borderColor: const Color(0xFFFECACA),
              onTap: _logout,
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.logout_rounded, color: AppColors.danger),
                  SizedBox(width: 8),
                  Text(
                    'ออกจากระบบ',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 15.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProfileDetailRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
