import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/advisor_dashboard_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

class ProjectMember {
  final String name;
  final String emoji;
  ProjectMember({required this.name, required this.emoji});
}

class GroupDetailScreen extends StatefulWidget {
  final ProjectGroup projectGroup;

  const GroupDetailScreen({super.key, required this.projectGroup});

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildGlassAppBar(title: const Text('รายละเอียดกลุ่มโครงงาน')),
      body: AnimatedSkyBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailCard(),
                const SizedBox(height: 22),
                const Text(
                  'สมาชิกในกลุ่ม',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                _buildMembersList(),
                const SizedBox(height: 22),
                _buildTaskList(widget.projectGroup.id),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailCard() {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.projectGroup.name,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          _buildTaskProgress(widget.projectGroup.id),
        ],
      ),
    );
  }

  Widget _buildMembersList() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Events')
          .doc(widget.projectGroup.id)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: Text('ไม่พบข้อมูลโครงงาน'));
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final List<dynamic> membersData = List<dynamic>.from(
          data['members'] ?? [],
        );
        if (membersData.isEmpty) {
          return const Text('ไม่พบข้อมูลสมาชิก');
        }

        final currentUserUid = FirebaseAuth.instance.currentUser?.uid;
        membersData.sort((a, b) {
          final aMap = a as Map<String, dynamic>;
          final bMap = b as Map<String, dynamic>;
          if (aMap['uid'] == currentUserUid) return -1;
          if (bMap['uid'] == currentUserUid) return 1;
          return 0;
        });

        return GlassTile(
          borderRadius: 20,
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: membersData.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: AppColors.border),
            itemBuilder: (context, index) {
              final memberMap = membersData[index] as Map<String, dynamic>;
              final isAdvisor =
                  memberMap['uid'] == currentUserUid ||
                  memberMap['role'] == 'teacher';
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primarySoft,
                  child: Text(
                    memberMap['emoji'] ?? '🧑‍💻',
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
                title: Text(
                  memberMap['name'] ?? 'ไม่มีชื่อ',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                trailing: isAdvisor
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'ที่ปรึกษา',
                          style: TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      )
                    : null,
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTaskProgress(String projectId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Events')
          .doc(projectId)
          .collection('tasks')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox(height: 8);
        final tasks = (snapshot.data?.docs ?? []).where(
          (doc) => (doc.data() as Map<String, dynamic>)['isChapter'] != true,
        );
        final totalTasks = tasks.length;
        final doneTasks = tasks
            .where(
              (doc) => (doc.data() as Map<String, dynamic>)['isDone'] == true,
            )
            .length;
        final progress = totalTasks > 0 ? doneTasks / totalTasks : 0.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'ความคืบหน้าของงาน',
                  style: TextStyle(fontSize: 14, color: Colors.white70),
                ),
                Text(
                  '${(progress * 100).round()}% ($doneTasks/$totalTasks)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTaskList(String projectId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Events')
          .doc(projectId)
          .collection('tasks')
          .where('isDone', isEqualTo: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final tasks = (snapshot.data?.docs ?? [])
            .where((d) => (d.data() as Map<String, dynamic>)['isChapter'] != true)
            .toList();

        if (tasks.isEmpty) {
          return GlassTile(
            padding: const EdgeInsets.all(20),
            child: const Center(
              child: Text(
                'ไม่มีงานที่ต้องทำ 🎉',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          );
        }

        return GlassTile(
          borderRadius: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'งานที่ต้องทำ',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: tasks.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.border),
                itemBuilder: (context, index) {
                  final taskData = tasks[index].data() as Map<String, dynamic>;
                  final dueDate = (taskData['dueDate'] as Timestamp?)?.toDate();

                  return ListTile(
                    leading: const Icon(
                      Icons.radio_button_unchecked,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      taskData['title'] ?? 'ไม่มีชื่องาน',
                      style: const TextStyle(color: AppColors.textPrimary),
                    ),
                    subtitle: dueDate != null
                        ? Text(
                            'กำหนดส่ง: ${dueDate.day}/${dueDate.month}/${dueDate.year}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          )
                        : null,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
