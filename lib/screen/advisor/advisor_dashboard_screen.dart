import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/advisor_chat_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/advisor_profile_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/group_detail_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

class ProjectGroup {
  final String id;
  final String name;
  final String status;

  ProjectGroup({required this.id, required this.name, required this.status});

  factory ProjectGroup.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProjectGroup(
      id: doc.id,
      name: data['name_th'] ?? 'ไม่มีชื่อโครงงาน',
      status: data['status'] ?? 'ไม่ระบุ',
    );
  }
}

class AdvisorDashboardScreen extends StatefulWidget {
  const AdvisorDashboardScreen({super.key});

  @override
  State<AdvisorDashboardScreen> createState() => _AdvisorDashboardScreenState();
}

class _AdvisorDashboardScreenState extends State<AdvisorDashboardScreen> {
  int _activeNavIndex = 0;

  void _navigateToProjectDetails(ProjectGroup group) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GroupDetailScreen(projectGroup: group),
      ),
    );
  }

  void _showComingSoon() {
    showAppSnackBar(context, 'ฟีเจอร์นี้กำลังจะมาในเร็วๆ นี้ (Coming Soon)');
  }

  void _showJoinProjectDialog() {
    final codeController = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'เข้าร่วมโครงงาน',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'กรอกโค้ดเชิญของโครงงานเพื่อเข้าร่วมเป็นที่ปรึกษา',
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: codeController,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4,
                    ),
                    decoration: const InputDecoration(hintText: 'PJM-XXXXXX'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.pop(context),
                  child: const Text('ยกเลิก'),
                ),
                ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                          setDialogState(() => isLoading = true);
                          await _joinProjectWithCode(
                            codeController.text.trim(),
                          );
                          if (mounted && context.mounted) {
                            setDialogState(() => isLoading = false);
                            Navigator.pop(context);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(96, 44),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('เข้าร่วม'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildPageForIndex(int index) {
    switch (index) {
      case 0:
        return _buildDashboardContent();
      case 1:
        return const AdvisorChatScreen();
      case 2:
        return const AdvisorProfileScreen();
      default:
        return _buildDashboardContent();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('ไม่พบผู้ใช้ กรุณาล็อกอินใหม่')),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData) {
          return const Scaffold(
            body: AnimatedSkyBackground(
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        final userData =
            (userSnapshot.data!.data() as Map<String, dynamic>?) ?? {};
        final String userAvatar = userData['avatarEmoji'] ?? '🧑‍🏫';

        return Scaffold(
          appBar: buildGlassAppBar(
            automaticallyImplyLeading: false,
            title: Text(
              _activeNavIndex == 1
                  ? 'แชตกลุ่มโครงงาน'
                  : _activeNavIndex == 2
                  ? 'โปรไฟล์อาจารย์'
                  : 'หน้าหลัก (อาจารย์)',
            ),
            actions: [
              IconButton(
                icon: const Icon(
                  Icons.notifications_outlined,
                  color: AppColors.textSecondary,
                ),
                onPressed: () {},
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () => setState(() => _activeNavIndex = 2),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      userAvatar,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
            ],
          ),
          body: AnimatedSkyBackground(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: KeyedSubtree(
                key: ValueKey(_activeNavIndex),
                child: _buildPageForIndex(_activeNavIndex),
              ),
            ),
          ),
          bottomNavigationBar: _buildBottomNavBar(),
        );
      },
    );
  }

  Widget _buildBottomNavBar() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.skyTint),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: NavigationBar(
              height: 74,
              selectedIndex: _activeNavIndex,
              onDestinationSelected: (index) =>
                  setState(() => _activeNavIndex = index),
              backgroundColor: Colors.transparent,
              indicatorColor: AppColors.primarySoft,
              indicatorShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_rounded),
                  label: 'หน้าหลัก',
                ),
                NavigationDestination(
                  icon: Icon(Icons.chat_bubble_rounded),
                  label: 'แชต',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_rounded),
                  label: 'โปรไฟล์',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardContent() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text('ไม่พบผู้ใช้'));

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

        final projectDocs = snapshot.data?.docs ?? [];

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryCard(projectDocs.length),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 22, 16, 10),
                child: Text(
                  'โครงงานในที่ปรึกษา',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _buildProjectList(projectDocs),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Text(
                  'เมนูลัด',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _buildQuickActions(),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryCard(int projectCount) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.supervisor_account_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'โครงงานในความดูแล',
                  style: TextStyle(fontSize: 13.5, color: Colors.white70),
                ),
                const SizedBox(height: 2),
                Text(
                  '$projectCount กลุ่มโครงงาน',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectList(List<QueryDocumentSnapshot> projectDocs) {
    if (projectDocs.isEmpty) {
      return GlassTile(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(24),
        child: const Center(
          child: Text(
            'ยังไม่มีโครงงานในที่ปรึกษา\nกดปุ่ม "เข้าร่วมด้วยโค้ด" ด้านล่างเพื่อเพิ่มกลุ่ม',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: projectDocs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final projectDoc = projectDocs[index];
        final projectData = projectDoc.data() as Map<String, dynamic>;
        final group = ProjectGroup.fromFirestore(projectDoc);
        final List<dynamic> members = projectData['members'] ?? [];
        final String projectType = (projectData['type'] ?? '').toString();

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('Events')
              .doc(group.id)
              .collection('tasks')
              .snapshots(),
          builder: (context, taskSnapshot) {
            final allDocs = taskSnapshot.data?.docs ?? [];
            final tasks = allDocs.where((d) {
              final data = d.data() as Map<String, dynamic>;
              return data['isChapter'] != true;
            }).toList();

            final total = tasks.length;
            final done = tasks.where((d) {
              final data = d.data() as Map<String, dynamic>;
              return data['isDone'] == true;
            }).length;
            final remaining = total - done;
            final progress = total > 0 ? done / total : 0.0;

            return GlassTile(
              borderRadius: 18,
              padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
              onTap: () => _navigateToProjectDetails(group),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 4,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.primarySoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.folder_shared_rounded,
                                  color: AppColors.primary,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      group.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15.5,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      [
                                        if (projectType.isNotEmpty) projectType,
                                        'สมาชิก ${members.length} คน',
                                      ].join(' · '),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 7,
                              backgroundColor: AppColors.primarySoft,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'เสร็จแล้ว $done/$total งาน (${(progress * 100).round()}%)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                              Text(
                                'เหลืออีก $remaining งาน',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: remaining == 0 && total > 0
                                      ? const Color(0xFF10B981)
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.55,
        children: [
          _buildQuickActionCard(
            '📅',
            'ปฏิทินนัดหมาย',
            const Color(0xFFDBEAFE),
            onTap: _showComingSoon,
          ),
          _buildQuickActionCard(
            '✅',
            'อนุมัติเอกสาร',
            const Color(0xFFD1FAE5),
            onTap: _showComingSoon,
          ),
          _buildQuickActionCard(
            '🧑‍🏫',
            'เข้าร่วมด้วยโค้ด',
            const Color(0xFFBAE6FD),
            onTap: _showJoinProjectDialog,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard(
    String icon,
    String title,
    Color pastelColor, {
    VoidCallback? onTap,
  }) {
    return GlassTile(
      borderRadius: 20,
      tintColor: pastelColor.withValues(alpha: 0.72),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(icon, style: const TextStyle(fontSize: 30)),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _joinProjectWithCode(String code) async {
    if (code.isEmpty) {
      showAppSnackBar(context, 'กรุณากรอกโค้ดเชิญ', isError: true);
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    if (!mounted) return;
    final userData = userDoc.data();

    if (userData == null) {
      showAppSnackBar(context, 'ไม่พบข้อมูลผู้ใช้', isError: true);
      return;
    }

    final query = await FirebaseFirestore.instance
        .collection('Events')
        .where('inviteCode', isEqualTo: code)
        .limit(1)
        .get();
    if (!mounted) return;

    if (query.docs.isEmpty) {
      showAppSnackBar(context, 'ไม่พบโครงงานสำหรับโค้ดนี้', isError: true);
      return;
    }

    final projectDoc = query.docs.first;
    final newMemberData = {
      'uid': user.uid,
      'name': userData['name'],
      'emoji': userData['avatarEmoji'],
      'role': userData['role'] ?? 'teacher',
    };

    await projectDoc.reference.update({
      'memberUids': FieldValue.arrayUnion([user.uid]),
      'members': FieldValue.arrayUnion([newMemberData]),
    });
    if (!mounted) return;

    showAppSnackBar(context, 'เข้าร่วมโครงงานสำเร็จ!', isSuccess: true);
  }
}