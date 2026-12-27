import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/student/learn_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/student/profile_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/student/chat_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/student/task_board_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';
import 'package:project_in_my_pocket_beta_ver1/widgets/user_avatar.dart';
import 'package:project_in_my_pocket_beta_ver1/util/project_templates.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _activeNavIndex = 0;
  String? _activeProjectId;
  final Set<String> _shownApptAlertForProjects = {};
  DateTime? _jumpToApptDate;
  int _jumpToken = 0;
  Stream<DocumentSnapshot>? _userStream;
  Stream<QuerySnapshot>? _projectsStream;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _userStream = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots();
      _projectsStream = FirebaseFirestore.instance
          .collection('Events')
          .where('memberUids', arrayContains: user.uid)
          .snapshots();
    }
  }

  String _generateInviteCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return 'PJM-${String.fromCharCodes(Iterable.generate(6, (_) => chars.codeUnitAt(random.nextInt(chars.length))))}';
  }

  Future<void> _checkAndShowAppointmentAlert(
    String projectId,
    String projectName,
  ) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('Events')
          .doc(projectId)
          .collection('appointments')
          .get();

      if (!mounted || snap.docs.isEmpty) return;

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final upcoming = <Map<String, dynamic>>[];

      for (final doc in snap.docs) {
        final data = doc.data();
        final ts = data['date'] as Timestamp?;
        if (ts == null) continue;
        final dt = ts.toDate();
        final day = DateTime(dt.year, dt.month, dt.day);
        if (!day.isBefore(today)) {
          upcoming.add({...data, '_dateTime': dt, '_day': day});
        }
      }

      if (upcoming.isEmpty || !mounted) return;
      upcoming.sort(
        (a, b) =>
            (a['_dateTime'] as DateTime).compareTo(b['_dateTime'] as DateTime),
      );

      const months = [
        'มกราคม',
        'กุมภาพันธ์',
        'มีนาคม',
        'เมษายน',
        'พฤษภาคม',
        'มิถุนายน',
        'กรกฎาคม',
        'สิงหาคม',
        'กันยายน',
        'ตุลาคม',
        'พฤศจิกายน',
        'ธันวาคม',
      ];

      String formatFullDate(DateTime d) =>
          '${d.day} ${months[d.month - 1]} ${d.year + 543}';

      String formatTime(DateTime d) =>
          '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')} น.';

      String countdownLabel(DateTime day) {
        final diff = day.difference(today).inDays;
        if (diff == 0) return 'วันนี้!';
        if (diff == 1) return 'พรุ่งนี้';
        return 'อีก $diff วัน';
      }

      final firstDt = upcoming.first['_dateTime'] as DateTime;

      await showDialog(
        context: context,
        builder: (dialogContext) {
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFFDC2626),
                        Color(0xFFEF4444),
                        Color(0xFFF97316),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.notifications_active_rounded,
                        color: Colors.white,
                        size: 34,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'แจ้งเตือนนัดหมายอาจารย์',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'กลุ่ม: $projectName • มี ${upcoming.length} นัดที่กำลังจะมาถึง',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                    itemCount: upcoming.length,
                    itemBuilder: (context, index) {
                      final appt = upcoming[index];
                      final dt = appt['_dateTime'] as DateTime;
                      final day = appt['_day'] as DateTime;
                      final title = (appt['title'] ?? 'นัดหมายอาจารย์')
                          .toString();
                      final note = (appt['note'] ?? '').toString().trim();
                      final teacherName =
                          (appt['createdByName'] ?? 'อาจารย์ที่ปรึกษา')
                              .toString();

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(
                              0xFFEF4444,
                            ).withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 4,
                              height: 52,
                              decoration: BoxDecoration(
                                color: const Color(0xFFDC2626),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF7F1D1D),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFDC2626),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Text(
                                          countdownLabel(day),
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '📅 ${formatFullDate(dt)} เวลา ${formatTime(dt)}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFB91C1C),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    note.isNotEmpty
                                        ? '$teacherName • $note'
                                        : teacherName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('รับทราบ'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            if (mounted) {
                              setState(() {
                                _activeNavIndex = 0;
                                _jumpToApptDate = firstDt;
                                _jumpToken++;
                              });
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFDC2626),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.calendar_month_rounded,
                            size: 18,
                          ),
                          label: const Text('ดูบนปฏิทิน'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
    } catch (_) {
      // เงียบไว้หากยังไม่มีสิทธิ์หรือโหลดไม่สำเร็จ
    }
  }

  Widget _buildPageForIndex(
    int index,
    bool hasProject,
    Map<String, dynamic>? activeProject,
    Map<String, dynamic> userData,
  ) {
    switch (index) {
      case 0:
        return hasProject
            ? _buildActiveState(activeProject!)
            : _buildEmptyState(userData);
      case 1:
        return const LearnScreen();
      case 2:
        return hasProject
            ? TaskBoardScreen(projectId: activeProject!['id'])
            : const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text(
                    "สร้างหรือเข้าร่วมโครงงานก่อน จึงจะสามารถดูบอร์ดงานได้",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ),
              );
      case 3:
        return hasProject
            ? const ChatScreen()
            : const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text(
                    "สร้างหรือเข้าร่วมโครงงานเพื่อเริ่มแชทกับทีม",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ),
              );
      case 4:
        return const ProfileScreen();
      default:
        return hasProject
            ? _buildActiveState(activeProject!)
            : _buildEmptyState(userData);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("ไม่พบผู้ใช้, กรุณาเข้าสู่ระบบใหม่อีกครั้ง")),
      );
    }

    _userStream ??= FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots();
    _projectsStream ??= FirebaseFirestore.instance
        .collection('Events')
        .where('memberUids', arrayContains: user.uid)
        .snapshots();

    return StreamBuilder<DocumentSnapshot>(
      stream: _userStream,
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData || userSnapshot.data?.data() == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final userData = userSnapshot.data!.data() as Map<String, dynamic>;

        return StreamBuilder<QuerySnapshot>(
          stream: _projectsStream,
          builder: (context, projectSnapshot) {
            if (!projectSnapshot.hasData &&
                projectSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (projectSnapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: Text('เกิดข้อผิดพลาด: ${projectSnapshot.error}'),
                ),
              );
            }

            final userProjects = projectSnapshot.data?.docs ?? [];
            final bool hasProject = userProjects.isNotEmpty;
            Map<String, dynamic>? activeProject;

            if (hasProject) {
              if (_activeProjectId == null ||
                  !userProjects.any((doc) => doc.id == _activeProjectId)) {
                _activeProjectId = userProjects.first.id;
              }

              final activeProjectDoc = userProjects.firstWhere(
                (doc) => doc.id == _activeProjectId,
              );

              activeProject = activeProjectDoc.data() as Map<String, dynamic>;
              activeProject['id'] = activeProjectDoc.id;
              final pid = activeProjectDoc.id;
              final pname = (activeProject['name_th'] ?? 'โครงงานของคุณ')
                  .toString();
              if (!_shownApptAlertForProjects.contains(pid)) {
                _shownApptAlertForProjects.add(pid);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _checkAndShowAppointmentAlert(pid, pname);
                });
              }
            } else {
              _activeProjectId = null;
            }

            return Scaffold(
              backgroundColor: const Color(0xFFF0F9FF),
              appBar: _buildAppBar(
                context,
                hasProject,
                activeProject?['name_th'] ?? 'ยังไม่มีโครงงาน',
                userData['avatarEmoji'] ?? '🧑‍💻',
                userProjects,
                userData,
              ),
              body: AnimatedSkyBackground(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: KeyedSubtree(
                    key: ValueKey(_activeNavIndex),
                    child: _buildPageForIndex(
                      _activeNavIndex,
                      hasProject,
                      activeProject,
                      userData,
                    ),
                  ),
                ),
              ),
              bottomNavigationBar: _buildBottomNavBar(),
            );
          },
        );
      },
    );
  }

  Widget _buildActiveState(Map<String, dynamic> activeProject) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('Events')
                  .doc(activeProject['id'])
                  .collection('tasks')
                  .snapshots(),
              builder: (context, taskSnapshot) {
                final tasks = (taskSnapshot.data?.docs ?? []).where(
                  (doc) => (doc.data() as Map)['isChapter'] != true,
                );
                final total = tasks.length;
                final done = tasks
                    .where((doc) => (doc.data() as Map)['isDone'] == true)
                    .length;
                final progress = total > 0 ? done / total : 0.0;

                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2563EB), Color(0xFF0EA5E9)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ความคืบหน้าโครงงาน',
                          style: TextStyle(fontSize: 15, color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(value * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: value,
                            minHeight: 10,
                            backgroundColor: Colors.white24,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'เสร็จแล้ว $done จาก $total งาน',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 20.0, 12.0, 6.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "งานที่ต้องทำ",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _activeNavIndex = 2;
                    });
                  },
                  child: const Text(
                    "ดูทั้งหมด >",
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF2563EB),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('Events')
                .doc(activeProject['id'])
                .collection('tasks')
                .where('isDone', isEqualTo: false)
                .snapshots(),
            builder: (context, taskSnapshot) {
              if (taskSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              if (taskSnapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      'เกิดข้อผิดพลาดในการโหลดงาน: ${taskSnapshot.error}',
                    ),
                  ),
                );
              }
              if (!taskSnapshot.hasData || taskSnapshot.data!.docs.isEmpty) {
                return GlassTile(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.post_add,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "ไม่มีงานค้าง 🎉",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "เพิ่มงานใหม่ได้ที่หน้างาน",
                        style: TextStyle(color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _activeNavIndex = 2;
                          });
                        },
                        icon: const Icon(Icons.add),
                        label: const Text("เพิ่มงาน"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                );
              }

              final tasks = taskSnapshot.data!.docs
                  .where((d) => (d.data() as Map)['isChapter'] != true)
                  .toList();
              tasks.sort((a, b) {
                final aData = a.data() as Map<String, dynamic>;
                final bData = b.data() as Map<String, dynamic>;
                final aDate = aData['dueDate'] as Timestamp?;
                final bDate = bData['dueDate'] as Timestamp?;
                if (aDate == null) return 1;
                if (bDate == null) return -1;
                return aDate.compareTo(bDate);
              });

              final displayTasks = tasks.take(3).toList();

              return Column(
                children: [
                  for (final (index, taskDoc) in displayTasks.indexed)
                    _buildTaskCard(taskDoc, index),
                ],
              );
            },
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 24, 16, 12),
            child: Text(
              "เมนูลัดสำหรับคุณ",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.6,
              children: [
                _buildQuickActionCard(
                  "📋",
                  "บอร์ดงาน",
                  onTap: () => setState(() => _activeNavIndex = 2),
                ),
                _buildQuickActionCard(
                  "💬",
                  "แชทกลุ่ม",
                  onTap: () => setState(() => _activeNavIndex = 3),
                ),
                _buildQuickActionCard(
                  "🧑‍🤝‍🧑",
                  "เชิญเพื่อน",
                  iconData: Icons.group_add_rounded,
                  onTap: () {
                    _showInviteFriendDialog(activeProject['inviteCode']);
                  },
                ),
                _buildQuickActionCard(
                  "📘",
                  "เล่มโครงงาน",
                  onTap: () =>
                      showBookSheet(context, projectId: activeProject['id']),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _ProjectDeadlineCalendar(
            projectId: activeProject['id'] as String,
            focusDate: _jumpToApptDate,
            focusToken: _jumpToken,
            onOpenTaskBoard: () => setState(() => _activeNavIndex = 2),
          ),
          const SizedBox(height: 24),
          _buildTeamMembersSection(activeProject),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildEmptyState(Map<String, dynamic> userData) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 200,
              width: 200,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.folder_open_rounded,
                      size: 90,
                      color: const Color(0xFF2563EB).withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "🎒 Empty Bag",
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              "ยังไม่มีโครงงาน",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "เริ่มสร้างโครงงานแรกของคุณ เพื่อเริ่มบันทึกกิจกรรม และพัฒนาไอเดียของคุณสู่ความจริง",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () => _showCreateProjectBottomSheet(userData),
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                label: const Text(
                  "สร้างโครงงานใหม่",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () => _showJoinProjectDialog(userData),
                icon: const Icon(Icons.group_add_outlined),
                label: const Text(
                  "เข้าร่วมโครงงาน",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2563EB),
                  side: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateProjectBottomSheet(
    Map<String, dynamic> userData,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final createdProjectId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _CreateProjectFlashcardSheet(
        userData: userData,
        generateInviteCode: _generateInviteCode,
      ),
    );

    if (!mounted || createdProjectId == null) return;

    FocusManager.instance.primaryFocus?.unfocus();
    await Future.delayed(const Duration(milliseconds: 300));
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('สร้างโครงงานสำเร็จเรียบร้อย!'),
        backgroundColor: Colors.green,
      ),
    );
    await showReportFormSheet(
      context,
      projectId: createdProjectId,
      isNew: true,
    );
  }

  void _showProjectSelectionDropdown(
    List<QueryDocumentSnapshot> projects,
    Map<String, dynamic> userData,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'เลือกโครงงาน',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: projects.length + 1,
              separatorBuilder: (context, index) =>
                  const Divider(height: 1, indent: 16, endIndent: 16),
              itemBuilder: (context, index) {
                if (index == projects.length) {
                  return ListTile(
                    leading: const Icon(
                      Icons.add_circle_outline,
                      color: Color(0xFF2563EB),
                    ),
                    title: const Text(
                      "สร้างโครงงานใหม่",
                      style: TextStyle(fontSize: 14, color: Color(0xFF2563EB)),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _showCreateProjectBottomSheet(userData);
                    },
                  );
                }

                final projectDoc = projects[index];
                final projectData = projectDoc.data() as Map<String, dynamic>;
                final projectName =
                    projectData['name_th'] ?? 'โครงงานไม่มีชื่อ';
                return ListTile(
                  leading: const Icon(
                    Icons.folder_outlined,
                    color: Color(0xFF64748B),
                  ),
                  title: Text(
                    projectName,
                    style: const TextStyle(fontSize: 14),
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline, color: Colors.red[400]),
                    tooltip: 'ลบโครงงาน',
                    onPressed: () {
                      Navigator.pop(context);
                      _deleteProject(projectDoc.id, projectName);
                    },
                  ),
                  onTap: () {
                    setState(() {
                      _activeProjectId = projectDoc.id;
                    });
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _showJoinProjectDialog(Map<String, dynamic> userData) {
    final codeController = TextEditingController();
    bool isLoadingInDialog = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'เข้าร่วมโครงงาน',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'กรอกโค้ดเชิญที่ได้รับเพื่อเข้าร่วมโครงงาน',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: codeController,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4,
                    ),
                    decoration: InputDecoration(
                      hintText: 'PJM-XXXXXX',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isLoadingInDialog
                      ? null
                      : () => Navigator.pop(context),
                  child: const Text('ยกเลิก'),
                ),
                ElevatedButton(
                  onPressed: isLoadingInDialog
                      ? null
                      : () async {
                          final inviteCode = codeController.text.trim();
                          if (inviteCode.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('กรุณากรอกโค้ดเชิญ'),
                                backgroundColor: Colors.orange,
                              ),
                            );
                            return;
                          }

                          setDialogState(() => isLoadingInDialog = true);

                          final firestore = FirebaseFirestore.instance;
                          final user = FirebaseAuth.instance.currentUser;

                          if (user == null) {
                            setDialogState(() => isLoadingInDialog = false);
                            return;
                          }

                          try {
                            final projectQuery = await firestore
                                .collection('Events')
                                .where('inviteCode', isEqualTo: inviteCode)
                                .limit(1)
                                .get();
                            if (!context.mounted) return;

                            if (projectQuery.docs.isEmpty) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('ไม่พบโครงงานสำหรับโค้ดนี้'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            } else {
                              final projectDoc = projectQuery.docs.first;
                              final List<dynamic> memberUids =
                                  projectDoc.data()['memberUids'] ?? [];

                              if (memberUids.contains(user.uid)) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'คุณเป็นสมาชิกของโครงงานนี้อยู่แล้ว',
                                      ),
                                      backgroundColor: Colors.orange,
                                    ),
                                  );
                                }
                              } else {
                                final newMemberData = {
                                  'uid': user.uid,
                                  'name': userData['name'],
                                  'emoji': userData['avatarEmoji'],
                                  'role': userData['role'],
                                };

                                await projectDoc.reference.update({
                                  'memberUids': FieldValue.arrayUnion([
                                    user.uid,
                                  ]),
                                  'members': FieldValue.arrayUnion([
                                    newMemberData,
                                  ]),
                                });
                                if (!context.mounted) return;

                                if (mounted) {
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('เข้าร่วมโครงงานสำเร็จ!'),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                }
                              }
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('เกิดข้อผิดพลาด: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          } finally {
                            if (mounted) {
                              setDialogState(() => isLoadingInDialog = false);
                            }
                          }
                        },
                  child: isLoadingInDialog
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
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

  void _showInviteFriendDialog(String inviteCode) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.group_add_outlined, color: Color(0xFF2563EB)),
              SizedBox(width: 8),
              Text(
                'เชิญเพื่อนเข้าร่วม',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'แชร์โค้ดนี้ให้เพื่อนของคุณเพื่อเข้าร่วมโครงงาน',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  inviteCode,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFCD34D)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: Color(0xFFD97706),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'โปรดอย่าแชร์โค้ดนี้ให้คนอื่นที่ไม่ใช่สมาชิกในทีม',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          color: Color(0xFF92400E),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: inviteCode));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('คัดลอกโค้ดเชิญแล้ว!'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              child: const Text('คัดลอกโค้ด'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ปิด'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTeamMembersSection(Map<String, dynamic> activeProject) {
    final List<dynamic> memberUids = activeProject['memberUids'] ?? [];
    final String ownerUid = activeProject['ownerUid'] ?? '';

    if (memberUids.isEmpty) {
      return const SizedBox.shrink();
    }

    final List<dynamic> queryableUids = memberUids.length > 30
        ? memberUids.sublist(0, 30)
        : memberUids;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            "สมาชิกในทีม",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .where(FieldPath.documentId, whereIn: queryableUids)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('ไม่พบข้อมูลสมาชิก'),
              );
            }

            final members = snapshot.data!.docs.toList();
            members.sort((a, b) {
              final aData = a.data() as Map<String, dynamic>;
              final bData = b.data() as Map<String, dynamic>;
              final aIsTeacher = (aData['role'] ?? 'student') == 'teacher';
              final bIsTeacher = (bData['role'] ?? 'student') == 'teacher';
              final aIsOwner = a.id == ownerUid;
              final bIsOwner = b.id == ownerUid;

              if (aIsTeacher && !bIsTeacher) return -1;
              if (!aIsTeacher && bIsTeacher) return 1;

              if (aIsOwner && !bIsOwner) return -1;
              if (!aIsOwner && bIsOwner) return 1;

              final aName = aData['name'] ?? '';
              final bName = bData['name'] ?? '';
              return aName.compareTo(bName);
            });

            return GlassTile(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              borderRadius: 20,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: members.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                itemBuilder: (context, index) {
                  final memberData =
                      members[index].data() as Map<String, dynamic>;
                  final String name = memberData['name'] ?? 'ไม่มีชื่อ';
                  final String email = memberData['email'] ?? 'ไม่มีอีเมล';
                  final String emoji = memberData['avatarEmoji'] ?? '🧑‍💻';
                  final bool isOwner = members[index].id == ownerUid;
                  final String role = memberData['role'] ?? 'student';
                  final bool isTeacher = role == 'teacher';

                  List<Widget> trailingBadges = [];

                  if (isTeacher) {
                    trailingBadges.add(
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'ครูที่ปรึกษา',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFB91C1C),
                          ),
                        ),
                      ),
                    );
                  }

                  if (isOwner) {
                    if (trailingBadges.isNotEmpty) {
                      trailingBadges.add(const SizedBox(width: 4));
                    }
                    trailingBadges.add(
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'ผู้สร้าง',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    );
                  }

                  return Container(
                    color: isTeacher ? const Color(0xFFFEF2F2) : null,
                    child: ListTile(
                      leading: UserAvatar(
                        emoji: emoji,
                        avatarBase64: memberData['avatarBase64'] as String?,
                        photoUrl: memberData['photoUrl'] as String?,
                        size: 40,
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        email,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      trailing: trailingBadges.isNotEmpty
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: trailingBadges,
                            )
                          : null,
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _deleteProject(String projectId, String projectName) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยืนยันการลบโครงงาน'),
        content: Text(
          'คุณต้องการลบโครงงาน "$projectName" ใช่หรือไม่? การกระทำนี้จะลบข้อมูลและงานทั้งหมดที่เกี่ยวข้องอย่างถาวร',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ยืนยันลบ', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (!context.mounted) return;

    if (confirm != true) return;

    messenger.showSnackBar(
      SnackBar(content: Text('กำลังลบโครงงาน "$projectName"...')),
    );

    final firestore = FirebaseFirestore.instance;
    final projectRef = firestore.collection('Events').doc(projectId);

    try {
      final tasksSnapshot = await projectRef.collection('tasks').get();
      if (!context.mounted) return;
      if (tasksSnapshot.docs.isNotEmpty) {
        final batch = firestore.batch();
        for (final taskDoc in tasksSnapshot.docs) {
          batch.delete(taskDoc.reference);
        }
        await batch.commit();
        if (!context.mounted) return;
      }

      await projectRef.delete();
      if (!context.mounted) return;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ลบโครงงาน "$projectName" สำเร็จแล้ว'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการลบโครงงาน: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildTaskCard(QueryDocumentSnapshot taskDoc, int index) {
    final data = taskDoc.data() as Map<String, dynamic>;
    final due = (data['dueDate'] as Timestamp?)?.toDate();
    final days = due == null
        ? null
        : DateUtils.dateOnly(
            due,
          ).difference(DateUtils.dateOnly(DateTime.now())).inDays;

    final (color, status) = switch (days) {
      null => (const Color(0xFF3B82F6), 'ยังไม่กำหนดวันส่ง'),
      < 0 => (const Color(0xFFEF4444), 'เลยกำหนด ${-days} วัน'),
      0 => (const Color(0xFFF59E0B), 'ส่งวันนี้'),
      _ => (const Color(0xFF10B981), 'เหลืออีก $days วัน'),
    };

    final title = (data['title'] ?? 'ไม่มีชื่องาน') as String;
    final match = RegExp(
      r'^(.+?)\s*\(([A-Za-z0-9 &/,.\-]+)\)$',
    ).firstMatch(title);

    return TweenAnimationBuilder<double>(
      key: ValueKey(taskDoc.id),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + index * 150),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(40 * (1 - t), 0),
          child: child,
        ),
      ),
      child: GlassTile(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        borderRadius: 18,
        onTap: () => setState(() => _activeNavIndex = 2),
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      match?.group(1) ?? title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    if (match != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        match.group(2)!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'ทำเสร็จแล้ว',
                iconSize: 28,
                color: color,
                icon: const Icon(Icons.radio_button_unchecked),
                onPressed: () => taskDoc.reference.update({'isDone': true}),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionCard(
    String icon,
    String title, {
    IconData? iconData,
    VoidCallback? onTap,
    bool isEnabled = true,
  }) {
    final color = switch (icon) {
      "📋" => const Color(0xFFDBEAFE).withValues(alpha: 0.72),
      "💬" => const Color(0xFFD1FAE5).withValues(alpha: 0.72),
      "📘" => const Color(0xFFBAE6FD).withValues(alpha: 0.72),
      _ => const Color(0xFFFEF3C7).withValues(alpha: 0.72),
    };
    var pressed = false;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.85, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: StatefulBuilder(
        builder: (context, setCardState) => AnimatedScale(
          scale: pressed ? 0.94 : 1,
          duration: const Duration(milliseconds: 120),
          child: GestureDetector(
            onTapDown: isEnabled
                ? (_) => setCardState(() => pressed = true)
                : null,
            onTapUp: isEnabled
                ? (_) => setCardState(() => pressed = false)
                : null,
            onTapCancel: isEnabled
                ? () => setCardState(() => pressed = false)
                : null,
            child: GlassTile(
              borderRadius: 20,
              tintColor: color,
              onTap: isEnabled ? onTap : null,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (iconData == null)
                    Text(icon, style: const TextStyle(fontSize: 32))
                  else
                    Icon(iconData, size: 32, color: const Color(0xFF2563EB)),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isEnabled
                          ? const Color(0xFF1E293B)
                          : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    bool hasProject,
    String projectTitle,
    String userAvatar,
    List<QueryDocumentSnapshot> projects,
    Map<String, dynamic> userData,
  ) {
    return buildGlassAppBar(
      automaticallyImplyLeading: false,
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: GestureDetector(
              onTap: hasProject
                  ? () => _showProjectSelectionDropdown(projects, userData)
                  : null,
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      projectTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                  if (hasProject)
                    const Icon(
                      Icons.arrow_drop_down,
                      color: Color(0xFF64748B),
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.group_add_outlined,
                  color: Color(0xFF64748B),
                ),
                tooltip: 'เข้าร่วมโครงงาน',
                onPressed: () {
                  _showJoinProjectDialog(userData);
                },
              ),
              IconButton(
                icon: const Icon(
                  Icons.notifications_outlined,
                  color: Color(0xFF64748B),
                ),
                onPressed: () {},
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _activeNavIndex = 4;
                  });
                },
                child: UserAvatar(
                  emoji: userAvatar,
                  avatarBase64: userData['avatarBase64'] as String?,
                  photoUrl: userData['photoUrl'] as String?,
                  size: 36,
                  backgroundColor: const Color(0xFF2563EB),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ],
          ),
        ],
      ),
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
                  icon: Icon(Icons.school_rounded),
                  label: 'เรียนรู้',
                ),
                NavigationDestination(
                  icon: Icon(Icons.assignment_rounded),
                  label: 'งาน',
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
}

class _CreateProjectFlashcardSheet extends StatefulWidget {
  const _CreateProjectFlashcardSheet({
    required this.userData,
    required this.generateInviteCode,
  });

  final Map<String, dynamic> userData;
  final String Function() generateInviteCode;

  @override
  State<_CreateProjectFlashcardSheet> createState() =>
      _CreateProjectFlashcardSheetState();
}

class _CreateProjectFlashcardSheetState
    extends State<_CreateProjectFlashcardSheet> {
  static const _types = ['NSC', 'วิทยาศาสตร์', 'สังคม', 'ทั่วไป'];

  final PageController _pageController = PageController();
  final TextEditingController _ctrlTh = TextEditingController();
  final TextEditingController _ctrlEn = TextEditingController();

  late final String _inviteCode;
  int _step = 0;
  String _selectedType = 'NSC';
  DateTimeRange? _dateRange;
  bool _isSubmitting = false;
  bool _codeCopied = false;

  @override
  void initState() {
    super.initState();
    _inviteCode = widget.generateInviteCode();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _ctrlTh.dispose();
    _ctrlEn.dispose();
    super.dispose();
  }

  void _goToStep(int nextStep) {
    if (_step != nextStep) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    setState(() => _step = nextStep);
    _pageController.animateToPage(
      nextStep,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _onNextPressed() {
    if (_step == 0 && _ctrlTh.text.trim().isEmpty) {
      _showError('กรุณากรอกชื่อโครงงานภาษาไทยก่อน');
      return;
    }
    if (_step == 2 && _dateRange == null) {
      _showError('กรุณาเลือกระยะเวลาดำเนินโครงงาน');
      return;
    }
    if (_step < 3) {
      _goToStep(_step + 1);
    } else {
      _submitProject();
    }
  }

  Future<void> _copyInviteCode() async {
    await Clipboard.setData(ClipboardData(text: _inviteCode));
    if (!mounted) return;
    setState(() => _codeCopied = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('คัดลอกโค้ดเชิญแล้ว!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _dateRange,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) {
      setState(() => _dateRange = picked);
    }
  }

  Future<void> _submitProject() async {
    if (_ctrlTh.text.trim().isEmpty) {
      _goToStep(0);
      _showError('กรุณากรอกชื่อโครงงานภาษาไทย');
      return;
    }
    if (_dateRange == null) {
      _goToStep(2);
      _showError('กรุณาเลือกระยะเวลาดำเนินโครงงาน');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showError('ไม่พบข้อมูลผู้ใช้ กรุณาเข้าสู่ระบบใหม่');
      return;
    }

    setState(() => _isSubmitting = true);

    final newProjectData = {
      'name_th': _ctrlTh.text.trim(),
      'name_en': _ctrlEn.text.trim(),
      'type': _selectedType,
      'startDate': Timestamp.fromDate(_dateRange!.start),
      'endDate': Timestamp.fromDate(_dateRange!.end),
      'inviteCode': _inviteCode,
      'ownerUid': user.uid,
      'memberUids': [user.uid],
      'createdAt': FieldValue.serverTimestamp(),
      'members': [
        {
          'uid': user.uid,
          'name': widget.userData['name'],
          'emoji': widget.userData['avatarEmoji'],
          'role': widget.userData['role'],
        },
      ],
    };

    try {
      final docRef = await FirebaseFirestore.instance
          .collection('Events')
          .add(newProjectData);
      await ProjectTemplates.createTasksFromTemplate(docRef.id, _selectedType);
      if (!mounted) return;
      FocusManager.instance.primaryFocus?.unfocus();
      Navigator.of(context).pop(docRef.id);
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showError('เกิดข้อผิดพลาด: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF0F9FF), Colors.white],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'สร้างโครงงาน · การ์ด ${_step + 1}/4',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(4, (index) {
                final active = index <= _step;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 6,
                    margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                    decoration: BoxDecoration(
                      color: active
                          ? const Color(0xFF2563EB)
                          : const Color(0xFFDBEAFE),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 355,
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildFlashcard(
                    badge: 'STEP 01',
                    emoji: '📝',
                    title: 'ชื่อโครงงาน (ไทย / อังกฤษ)',
                    subtitle: 'ตั้งชื่อหลักภาษาไทย และชื่ออังกฤษ (เว้นว่างได้)',
                    tint: const Color(0xFFEFF6FF),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: _ctrlTh,
                          autofocus: true,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'ชื่อโครงงานภาษาไทย *',
                            hintText: 'เช่น ระบบช่วยวางแผนโครงงาน...',
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _ctrlEn,
                          decoration: InputDecoration(
                            labelText: 'ชื่อโครงงานภาษาอังกฤษ (ไม่บังคับ)',
                            hintText: 'e.g. Smart Project Companion',
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildFlashcard(
                    badge: 'STEP 02',
                    emoji: '🏷️',
                    title: 'เลือกประเภทโครงงาน',
                    subtitle: 'ระบบจะสร้างเช็กลิสต์งานเริ่มต้นตามหมวดที่เลือก',
                    tint: const Color(0xFFF5F3FF),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _types.map((type) {
                            final selected = _selectedType == type;
                            return ChoiceChip(
                              label: Text(type),
                              selected: selected,
                              selectedColor: const Color(0xFF2563EB),
                              labelStyle: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF1E293B),
                                fontWeight: FontWeight.bold,
                              ),
                              onSelected: (_) =>
                                  setState(() => _selectedType = type),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFDDD6FE)),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: Color(0xFF6D28D9),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'ในอนาคตจะมีการเพิ่มประเภทโครงงานต่างๆ เพิ่มเติม',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF4C1D95),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildFlashcard(
                    badge: 'STEP 03',
                    emoji: '📅',
                    title: 'ระยะเวลาดำเนินโครงงาน',
                    subtitle: _ctrlTh.text.trim().isEmpty
                        ? 'ตรวจสอบวันเริ่มและวันสิ้นสุด'
                        : 'โครงงาน: ${_ctrlTh.text.trim()}',
                    tint: const Color(0xFFFEF3C7),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: _pickDateRange,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFF2563EB),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _dateRange == null
                                      ? 'แตะเพื่อเลือกช่วงเวลา...'
                                      : '${_dateRange!.start.day}/${_dateRange!.start.month}/${_dateRange!.start.year + 543} - ${_dateRange!.end.day}/${_dateRange!.end.month}/${_dateRange!.end.year + 543}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Icon(
                                  Icons.date_range_rounded,
                                  color: Color(0xFF2563EB),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_dateRange != null) ...[
                          const SizedBox(height: 12),
                          Builder(
                            builder: (context) {
                              final now = DateTime.now();
                              final today = DateTime(
                                now.year,
                                now.month,
                                now.day,
                              );
                              final startDay = DateTime(
                                _dateRange!.start.year,
                                _dateRange!.start.month,
                                _dateRange!.start.day,
                              );
                              final endDay = DateTime(
                                _dateRange!.end.year,
                                _dateRange!.end.month,
                                _dateRange!.end.day,
                              );
                              final totalDays =
                                  endDay.difference(startDay).inDays + 1;
                              final daysLeft = endDay.difference(today).inDays;

                              final Color badgeColor;
                              final IconData badgeIcon;
                              final String mainText;
                              String subText =
                                  'ระยะเวลาทำโครงงานทั้งหมด $totalDays วัน';

                              if (daysLeft < 0) {
                                badgeColor = const Color(0xFFDC2626);
                                badgeIcon = Icons.warning_amber_rounded;
                                mainText =
                                    'เลยกำหนดไปแล้ว ${daysLeft.abs()} วัน';
                              } else if (daysLeft == 0) {
                                badgeColor = const Color(0xFFD97706);
                                badgeIcon = Icons.alarm_rounded;
                                mainText = 'ครบกำหนดส่งวันนี้!';
                              } else {
                                badgeColor = daysLeft <= 14
                                    ? const Color(0xFFD97706)
                                    : const Color(0xFF059669);
                                badgeIcon = Icons.hourglass_bottom_rounded;
                                mainText = 'เหลือเวลาอีก $daysLeft วัน';
                                if (daysLeft >= 7) {
                                  final weeks = daysLeft ~/ 7;
                                  final remDays = daysLeft % 7;
                                  final approx = remDays == 0
                                      ? '$weeks สัปดาห์'
                                      : '$weeks สัปดาห์ $remDays วัน';
                                  subText =
                                      'ประมาณ $approx • รวมระยะเวลาทั้งหมด $totalDays วัน';
                                }
                              }

                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: badgeColor.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: badgeColor,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        badgeIcon,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            mainText,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: badgeColor,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            subText,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF475569),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  _buildFlashcard(
                    badge: 'STEP 04',
                    emoji: '🤝',
                    title: 'โค้ดเชิญเพื่อนและครูที่ปรึกษาเข้าทีม',
                    subtitle:
                        'คัดลอกโค้ดนี้ส่งให้เพื่อน แล้วกดเสร็จสิ้นเพื่อสร้างโครงงาน',
                    tint: const Color(0xFFECFDF5),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFF10B981),
                              width: 1.4,
                            ),
                          ),
                          child: Text(
                            _inviteCode,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 3,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _isSubmitting ? null : _copyInviteCode,
                            icon: Icon(
                              _codeCopied
                                  ? Icons.check_rounded
                                  : Icons.copy_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _codeCopied ? 'คัดลอกแล้ว' : 'คัดลอกโค้ด',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF059669),
                              side: const BorderSide(color: Color(0xFF10B981)),
                              backgroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFCD34D)),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                size: 18,
                                color: Color(0xFFD97706),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'โปรดอย่าแชร์โค้ดนี้ให้คนอื่นที่ไม่ใช่สมาชิกในทีม',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF92400E),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (_step > 0) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => _goToStep(_step - 1),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('ย้อนกลับ'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _onNextPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            _step < 3 ? 'การ์ดถัดไป' : 'เสร็จสิ้น',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlashcard({
    required String badge,
    required String emoji,
    required String title,
    required String subtitle,
    required Color tint,
    required Widget child,
  }) {
    return GlassTile(
      borderRadius: 24,
      tintColor: tint.withValues(alpha: 0.9),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ),
              Text(emoji, style: const TextStyle(fontSize: 28)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          const Spacer(),
          child,
        ],
      ),
    );
  }
}

// =========================================================================
// ปฏิทินเดดไลน์โครงงาน + นัดหมายอาจารย์ (ไฮไลต์สีแดงอัตโนมัติ)
// =========================================================================
class _ProjectDeadlineCalendar extends StatefulWidget {
  const _ProjectDeadlineCalendar({
    required this.projectId,
    required this.onOpenTaskBoard,
    this.focusDate,
    this.focusToken = 0,
  });

  final String projectId;
  final VoidCallback onOpenTaskBoard;
  final DateTime? focusDate;
  final int focusToken;

  @override
  State<_ProjectDeadlineCalendar> createState() =>
      _ProjectDeadlineCalendarState();
}

class _ProjectDeadlineCalendarState extends State<_ProjectDeadlineCalendar> {
  static const List<String> _thaiMonths = [
    'มกราคม',
    'กุมภาพันธ์',
    'มีนาคม',
    'เมษายน',
    'พฤษภาคม',
    'มิถุนายน',
    'กรกฎาคม',
    'สิงหาคม',
    'กันยายน',
    'ตุลาคม',
    'พฤศจิกายน',
    'ธันวาคม',
  ];

  static const List<String> _thaiWeekdays = [
    'อา',
    'จ',
    'อ',
    'พ',
    'พฤ',
    'ศ',
    'ส',
  ];

  late DateTime _focusedMonth;
  DateTime? _selectedDay;
  late Stream<QuerySnapshot> _tasksStream;
  late Stream<QuerySnapshot> _appointmentsStream;

  @override
  void initState() {
    super.initState();
    final target = widget.focusDate ?? DateTime.now();
    _focusedMonth = DateTime(target.year, target.month);
    _selectedDay = DateTime(target.year, target.month, target.day);
    _initStreams();
  }

  void _initStreams() {
    final base = FirebaseFirestore.instance
        .collection('Events')
        .doc(widget.projectId);
    _tasksStream = base.collection('tasks').snapshots();
    _appointmentsStream = base.collection('appointments').snapshots();
  }

  @override
  void didUpdateWidget(covariant _ProjectDeadlineCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.projectId != widget.projectId) {
      _initStreams();
    }
    if (widget.focusDate != null && widget.focusToken != oldWidget.focusToken) {
      final d = widget.focusDate!;
      setState(() {
        _focusedMonth = DateTime(d.year, d.month);
        _selectedDay = DateTime(d.year, d.month, d.day);
      });
    }
  }

  DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Color _statusColor(
    Map<String, dynamic> task,
    DateTime dueDay,
    DateTime today,
  ) {
    final isDone = task['isDone'] == true;
    if (isDone) return const Color(0xFF10B981); // เขียว: เสร็จแล้ว
    if (dueDay.isBefore(today)) return const Color(0xFFEF4444); // แดง: เลยกำหนด
    return const Color(0xFF3B82F6); // ฟ้า: รอทำ
  }

  String _statusLabel(
    Map<String, dynamic> task,
    DateTime dueDay,
    DateTime today,
  ) {
    final isDone = task['isDone'] == true;
    if (isDone) return 'เสร็จแล้ว';
    if (dueDay.isBefore(today)) return 'เลยกำหนด';
    return 'รอทำ';
  }

  IconData _taskIcon(String title) {
    final t = title.toLowerCase();
    if (t.contains('บท') ||
        t.contains('เล่ม') ||
        t.contains('รายงาน') ||
        t.contains('เอกสาร') ||
        t.contains('สรุป') ||
        t.contains('เขียน')) {
      return Icons.description_rounded;
    }
    if (t.contains('นำเสนอ') ||
        t.contains('สไลด์') ||
        t.contains('ppt') ||
        t.contains('slide') ||
        t.contains('poster') ||
        t.contains('โปสเตอร์')) {
      return Icons.slideshow_rounded;
    }
    if (t.contains('โค้ด') ||
        t.contains('ระบบ') ||
        t.contains('เว็บ') ||
        t.contains('แอป') ||
        t.contains('โปรแกรม') ||
        t.contains('app') ||
        t.contains('code')) {
      return Icons.code_rounded;
    }
    if (t.contains('ทดลอง') ||
        t.contains('วิจัย') ||
        t.contains('ทดสอบ') ||
        t.contains('ผล') ||
        t.contains('แบบสอบถาม') ||
        t.contains('ข้อมูล')) {
      return Icons.science_rounded;
    }
    if (t.contains('ออกแบบ') ||
        t.contains('ดีไซน์') ||
        t.contains('วาด') ||
        t.contains('ภาพ') ||
        t.contains('โลโก้')) {
      return Icons.palette_rounded;
    }
    if (t.contains('ค้นคว้า') ||
        t.contains('หาข้อมูล') ||
        t.contains('อ้างอิง') ||
        t.contains('ทฤษฎี')) {
      return Icons.menu_book_rounded;
    }
    if (t.contains('ประชุม') || t.contains('นัด') || t.contains('คุย')) {
      return Icons.groups_rounded;
    }
    return Icons.assignment_rounded;
  }

  String _thaiShortDate(DateTime d) {
    const shortMonths = [
      'ม.ค.',
      'ก.พ.',
      'มี.ค.',
      'เม.ย.',
      'พ.ค.',
      'มิ.ย.',
      'ก.ค.',
      'ส.ค.',
      'ก.ย.',
      'ต.ค.',
      'พ.ย.',
      'ธ.ค.',
    ];
    return '${d.day} ${shortMonths[d.month - 1]} ${d.year + 543}';
  }

  String _formatTime(DateTime d) {
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '$hh:$mm น.';
  }

  void _changeMonth(int delta) {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + delta);
      _selectedDay = null;
    });
  }

  Widget _buildCellAvatarVisual(
    List<Map<String, dynamic>> dayTasks,
    List<Map<String, dynamic>> dayAppts,
    DateTime cellDate,
    DateTime today,
    bool isHighlightedRed,
    bool isSelected,
  ) {
    if (dayAppts.isNotEmpty) {
      final appt = dayAppts.first;
      final uid = (appt['createdByUid'] ?? '').toString();
      final emoji = (appt['createdByEmoji'] ?? '🧑‍🏫').toString();

      return SizedBox(
        width: 34,
        height: 32,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            LiveUserAvatar(
              uid: uid,
              fallbackEmoji: emoji,
              size: 28,
              backgroundColor: Colors.white,
              border: Border.all(color: Colors.white, width: 2),
            ),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 17,
                height: 17,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFDC2626),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.event_available_rounded,
                  size: 10,
                  color: Color(0xFFDC2626),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final firstTask = dayTasks.first;
    final firstTitle = (firstTask['title'] ?? '').toString();
    final firstColor = _statusColor(firstTask, cellDate, today);

    if (dayTasks.length == 1) {
      final assignee = firstTask['assignedTo'] as Map<String, dynamic>?;
      final uid = (assignee?['uid'] ?? '').toString();
      final emoji = (assignee?['emoji'] ?? '🧑‍💻').toString();

      return SizedBox(
        width: 34,
        height: 32,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            LiveUserAvatar(
              uid: uid,
              fallbackEmoji: emoji,
              size: 28,
              backgroundColor: Colors.white,
              border: Border.all(
                color: isSelected ? Colors.white : firstColor,
                width: 2,
              ),
            ),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : firstColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : Colors.white,
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  _taskIcon(firstTitle),
                  size: 9.5,
                  color: isSelected ? firstColor : Colors.white,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final visible = dayTasks.take(2).toList();
    final extraCount = dayTasks.length - visible.length;
    const double avatarSize = 22;
    const double overlap = 13;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: avatarSize + overlap,
          height: avatarSize + 2,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (int i = 0; i < visible.length; i++)
                Positioned(
                  left: i * overlap,
                  child: Builder(
                    builder: (context) {
                      final task = visible[i];
                      final assignee =
                          task['assignedTo'] as Map<String, dynamic>?;
                      final uid = (assignee?['uid'] ?? '').toString();
                      final emoji = (assignee?['emoji'] ?? '🧑‍💻').toString();
                      final ringColor = isSelected || isHighlightedRed
                          ? Colors.white
                          : _statusColor(task, cellDate, today);

                      return LiveUserAvatar(
                        uid: uid,
                        fallbackEmoji: emoji,
                        size: avatarSize,
                        backgroundColor: Colors.white,
                        border: Border.all(color: ringColor, width: 1.8),
                      );
                    },
                  ),
                ),
              if (extraCount > 0)
                Positioned(
                  right: -4,
                  bottom: -3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3.5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : Colors.white,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      '+$extraCount',
                      style: TextStyle(
                        fontSize: 7.5,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? AppColors.primary : Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatPill({
    required Color color,
    required String label,
    required int count,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            '$label $count',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = _dayOnly(DateTime.now());
    final monthTitle =
        '${_thaiMonths[_focusedMonth.month - 1]} ${_focusedMonth.year + 543}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: StreamBuilder<QuerySnapshot>(
        stream: _appointmentsStream,
        builder: (context, apptSnapshot) {
          final Map<DateTime, List<Map<String, dynamic>>> apptsByDay = {};
          final List<Map<String, dynamic>> monthAppts = [];
          final List<Map<String, dynamic>> upcomingAppts = [];

          if (apptSnapshot.hasData) {
            for (final doc in apptSnapshot.data!.docs) {
              final data = doc.data() as Map<String, dynamic>;
              final ts = data['date'] as Timestamp?;
              if (ts == null) continue;
              final dt = ts.toDate();
              final day = _dayOnly(dt);
              final entry = {
                ...data,
                '_dateTime': dt,
                '_day': day,
                '_id': doc.id,
              };
              apptsByDay.putIfAbsent(day, () => []).add(entry);
              if (day.year == _focusedMonth.year &&
                  day.month == _focusedMonth.month) {
                monthAppts.add(entry);
              }
              if (!day.isBefore(today)) {
                upcomingAppts.add(entry);
              }
            }
            monthAppts.sort(
              (a, b) => (a['_dateTime'] as DateTime).compareTo(
                b['_dateTime'] as DateTime,
              ),
            );
            upcomingAppts.sort(
              (a, b) => (a['_dateTime'] as DateTime).compareTo(
                b['_dateTime'] as DateTime,
              ),
            );
          }

          return StreamBuilder<QuerySnapshot>(
            stream: _tasksStream,
            builder: (context, snapshot) {
              final Map<DateTime, List<Map<String, dynamic>>> tasksByDay = {};
              final List<Map<String, dynamic>> monthTasks = [];
              int doneCount = 0;
              int pendingCount = 0;
              int overdueCount = 0;

              if (snapshot.hasData) {
                for (final doc in snapshot.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  if (data['isChapter'] == true) continue;
                  final ts = data['dueDate'] as Timestamp?;
                  if (ts == null) continue;
                  final due = _dayOnly(ts.toDate());
                  final entry = {...data, '_dueDay': due, '_id': doc.id};
                  tasksByDay.putIfAbsent(due, () => []).add(entry);
                  if (due.year == _focusedMonth.year &&
                      due.month == _focusedMonth.month) {
                    monthTasks.add(entry);
                    if (data['isDone'] == true) {
                      doneCount++;
                    } else if (due.isBefore(today)) {
                      overdueCount++;
                    } else {
                      pendingCount++;
                    }
                  }
                }
                monthTasks.sort(
                  (a, b) => (a['_dueDay'] as DateTime).compareTo(
                    b['_dueDay'] as DateTime,
                  ),
                );
              }

              final firstOfMonth = DateTime(
                _focusedMonth.year,
                _focusedMonth.month,
                1,
              );
              final daysInMonth = DateTime(
                _focusedMonth.year,
                _focusedMonth.month + 1,
                0,
              ).day;
              final leadingEmpty = firstOfMonth.weekday % 7;
              final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;

              final selectedDayAppts = _selectedDay != null
                  ? (apptsByDay[_selectedDay!] ?? [])
                  : <Map<String, dynamic>>[];
              final selectedDayTasks = _selectedDay != null
                  ? (tasksByDay[_selectedDay!] ?? [])
                  : <Map<String, dynamic>>[];

              final hasSelectedEvents =
                  selectedDayAppts.isNotEmpty || selectedDayTasks.isNotEmpty;
              final displayAppts = hasSelectedEvents
                  ? selectedDayAppts
                  : monthAppts;
              final displayTasks = hasSelectedEvents
                  ? selectedDayTasks
                  : monthTasks;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Text('📅', style: TextStyle(fontSize: 20)),
                          SizedBox(width: 8),
                          Text(
                            'ปฏิทินเดดไลน์ & นัดหมาย',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: monthAppts.isNotEmpty
                              ? const Color(0xFFFEE2E2)
                              : const Color(0xFFDBEAFE),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          monthAppts.isNotEmpty
                              ? 'นัดครู ${monthAppts.length} • งาน ${monthTasks.length}'
                              : '${monthTasks.length} งานเดือนนี้',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: monthAppts.isNotEmpty
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF1D4ED8),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // การ์ดปฏิทินหลัก
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFF38BDF8,
                          ).withValues(alpha: 0.14),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        // แถบหัวเดือนแบบ Gradient
                        Container(
                          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFF0EA5E9),
                                Color(0xFF3B82F6),
                                Color(0xFF6366F1),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Row(
                            children: [
                              InkWell(
                                onTap: () => _changeMonth(-1),
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.22),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.chevron_left_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  children: [
                                    Text(
                                      monthTitle,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'ช่องสีแดง = นัดหมายจากอาจารย์ที่ปรึกษา',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.white.withValues(
                                          alpha: 0.9,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              InkWell(
                                onTap: () => _changeMonth(1),
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.22),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
                          child: Column(
                            children: [
                              // แถบแสดงวันเดือนปีของนัดหมายอาจารย์ที่กำลังจะถึง (ไม่ต้องเลื่อนหาเอง!)
                              if (upcomingAppts.isNotEmpty) ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(
                                        0xFFEF4444,
                                      ).withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.notifications_active_rounded,
                                            size: 16,
                                            color: Color(0xFFDC2626),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'นัดหมายที่กำลังจะถึง (${upcomingAppts.length}) • แตะเพื่อกระโดดไปวันนั้น',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF991B1B),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      ...upcomingAppts.take(3).map((appt) {
                                        final dt =
                                            appt['_dateTime'] as DateTime;
                                        final day = appt['_day'] as DateTime;
                                        final diff = day
                                            .difference(today)
                                            .inDays;
                                        final badge = diff == 0
                                            ? 'วันนี้!'
                                            : diff == 1
                                            ? 'พรุ่งนี้'
                                            : 'อีก $diff วัน';
                                        final title =
                                            (appt['title'] ?? 'นัดหมายอาจารย์')
                                                .toString();
                                        final fullDate =
                                            '${dt.day} ${_thaiMonths[dt.month - 1]} ${dt.year + 543}';

                                        return InkWell(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          onTap: () => setState(() {
                                            _focusedMonth = DateTime(
                                              dt.year,
                                              dt.month,
                                            );
                                            _selectedDay = day;
                                          }),
                                          child: Container(
                                            margin: const EdgeInsets.only(
                                              bottom: 6,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 7,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: const Color(0xFFFCA5A5),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.event_available_rounded,
                                                  size: 16,
                                                  color: Color(0xFFDC2626),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        title,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          fontSize: 12.5,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          color: Color(
                                                            0xFF7F1D1D,
                                                          ),
                                                        ),
                                                      ),
                                                      Text(
                                                        '$fullDate • ${_formatTime(dt)}',
                                                        style: const TextStyle(
                                                          fontSize: 11.5,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: Color(
                                                            0xFFDC2626,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 3,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                      0xFFDC2626,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          20,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    badge,
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }),
                                    ],
                                  ),
                                ),
                              ],
                              // สรุปสถานะงาน + นัดครู
                              Wrap(
                                spacing: 7,
                                runSpacing: 6,
                                alignment: WrapAlignment.center,
                                children: [
                                  _buildStatPill(
                                    color: const Color(0xFFDC2626),
                                    label: 'นัดครู',
                                    count: monthAppts.length,
                                  ),
                                  _buildStatPill(
                                    color: const Color(0xFF10B981),
                                    label: 'เสร็จ',
                                    count: doneCount,
                                  ),
                                  _buildStatPill(
                                    color: const Color(0xFF3B82F6),
                                    label: 'รอทำ',
                                    count: pendingCount,
                                  ),
                                  if (overdueCount > 0)
                                    _buildStatPill(
                                      color: const Color(0xFFF97316),
                                      label: 'เลยกำหนด',
                                      count: overdueCount,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),

                              // แถบชื่อวัน อา-ส
                              Row(
                                children: _thaiWeekdays
                                    .map(
                                      (label) => Expanded(
                                        child: Center(
                                          child: Text(
                                            label,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.bold,
                                              color: label == 'อา'
                                                  ? const Color(0xFFEF4444)
                                                  : label == 'ส'
                                                  ? const Color(0xFF8B5CF6)
                                                  : const Color(0xFF64748B),
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: 8),

                              // ตารางวันที่
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: totalCells,
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 7,
                                      mainAxisSpacing: 6,
                                      crossAxisSpacing: 5,
                                      childAspectRatio: 0.62,
                                    ),
                                itemBuilder: (context, index) {
                                  final dayNum = index - leadingEmpty + 1;
                                  if (dayNum < 1 || dayNum > daysInMonth) {
                                    return const SizedBox.shrink();
                                  }
                                  final cellDate = DateTime(
                                    _focusedMonth.year,
                                    _focusedMonth.month,
                                    dayNum,
                                  );
                                  final dayAppts = apptsByDay[cellDate] ?? [];
                                  final dayTasks = tasksByDay[cellDate] ?? [];
                                  final hasAppt = dayAppts.isNotEmpty;
                                  final hasTasks = dayTasks.isNotEmpty;
                                  final hasAnything = hasAppt || hasTasks;
                                  final isToday = _isSameDay(cellDate, today);
                                  final isSelected = _isSameDay(
                                    cellDate,
                                    _selectedDay,
                                  );
                                  final accentColor = hasAppt
                                      ? const Color(0xFFDC2626)
                                      : hasTasks
                                      ? _statusColor(
                                          dayTasks.first,
                                          cellDate,
                                          today,
                                        )
                                      : const Color(0xFF3B82F6);

                                  final cellLabel = hasAppt
                                      ? 'นัดครู'
                                      : hasTasks
                                      ? (dayTasks.first['title'] ?? '')
                                            .toString()
                                      : '';

                                  final tooltipParts = <String>[
                                    ...dayAppts.map((a) {
                                      final t = (a['title'] ?? 'นัดหมาย')
                                          .toString();
                                      final dt = a['_dateTime'] as DateTime;
                                      return '📌 นัดครู: $t (${_formatTime(dt)})';
                                    }),
                                    ...dayTasks.map((t) {
                                      final title =
                                          (t['title'] ?? 'ไม่มีชื่องาน')
                                              .toString();
                                      final a =
                                          t['assignedTo']
                                              as Map<String, dynamic>?;
                                      final name = (a?['name'] ?? '')
                                          .toString()
                                          .trim();
                                      return name.isNotEmpty
                                          ? '• $title ($name)'
                                          : '• $title';
                                    }),
                                  ];
                                  final tooltipMessage = tooltipParts.join(
                                    '\n',
                                  );

                                  final cellContent = GestureDetector(
                                    onTap: () =>
                                        setState(() => _selectedDay = cellDate),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        // ไฮไลต์สีแดงเด่นชัดเมื่อมีนัดหมายจากอาจารย์!
                                        gradient: hasAppt
                                            ? const LinearGradient(
                                                colors: [
                                                  Color(0xFFDC2626),
                                                  Color(0xFFEF4444),
                                                ],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              )
                                            : isSelected
                                            ? const LinearGradient(
                                                colors: [
                                                  Color(0xFF0EA5E9),
                                                  Color(0xFF3B82F6),
                                                ],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              )
                                            : null,
                                        color: hasAppt || isSelected
                                            ? null
                                            : hasTasks
                                            ? accentColor.withValues(
                                                alpha: 0.08,
                                              )
                                            : isToday
                                            ? const Color(0xFFF1F5F9)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(15),
                                        border: hasAppt && isSelected
                                            ? Border.all(
                                                color: const Color(0xFF7F1D1D),
                                                width: 2.2,
                                              )
                                            : hasAppt || isSelected
                                            ? null
                                            : isToday
                                            ? Border.all(
                                                color: AppColors.primary,
                                                width: 1.6,
                                              )
                                            : hasTasks
                                            ? Border.all(
                                                color: accentColor.withValues(
                                                  alpha: 0.35,
                                                ),
                                                width: 1.2,
                                              )
                                            : null,
                                        boxShadow: hasAppt
                                            ? [
                                                BoxShadow(
                                                  color: const Color(
                                                    0xFFEF4444,
                                                  ).withValues(alpha: 0.36),
                                                  blurRadius: 10,
                                                  offset: const Offset(0, 4),
                                                ),
                                              ]
                                            : isSelected
                                            ? [
                                                BoxShadow(
                                                  color: const Color(
                                                    0xFF3B82F6,
                                                  ).withValues(alpha: 0.32),
                                                  blurRadius: 10,
                                                  offset: const Offset(0, 4),
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Column(
                                        mainAxisAlignment: hasAnything
                                            ? MainAxisAlignment.spaceBetween
                                            : MainAxisAlignment.start,
                                        children: [
                                          Text(
                                            '$dayNum',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight:
                                                  hasAnything ||
                                                      isSelected ||
                                                      isToday
                                                  ? FontWeight.bold
                                                  : FontWeight.w500,
                                              color: hasAppt || isSelected
                                                  ? Colors.white
                                                  : const Color(0xFF1E293B),
                                            ),
                                          ),
                                          if (hasAnything) ...[
                                            _buildCellAvatarVisual(
                                              dayTasks,
                                              dayAppts,
                                              cellDate,
                                              today,
                                              hasAppt,
                                              isSelected,
                                            ),
                                            Text(
                                              cellLabel,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w700,
                                                color: hasAppt || isSelected
                                                    ? Colors.white
                                                    : const Color(0xFF334155),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  );

                                  if (tooltipMessage.isEmpty) {
                                    return cellContent;
                                  }
                                  return Tooltip(
                                    message: tooltipMessage,
                                    preferBelow: false,
                                    child: cellContent,
                                  );
                                },
                              ),

                              const Divider(
                                height: 28,
                                color: Color(0xFFE2E8F0),
                              ),

                              // รายการนัดหมายอาจารย์ + เดดไลน์ของวันที่เลือก
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      hasSelectedEvents && _selectedDay != null
                                          ? 'กำหนดการวันที่ ${_thaiShortDate(_selectedDay!)}'
                                          : 'กำหนดการเดือน$monthTitle',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0F172A),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (displayTasks.isNotEmpty)
                                    GestureDetector(
                                      onTap: widget.onOpenTaskBoard,
                                      child: const Text(
                                        'ดูบอร์ดงาน ›',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              if (displayAppts.isEmpty && displayTasks.isEmpty)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 18,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Column(
                                    children: [
                                      Text(
                                        '🎉',
                                        style: TextStyle(fontSize: 26),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'ยังไม่มีเดดไลน์หรือนัดหมายในเดือนนี้',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else ...[
                                // 1. แสดงนัดหมายอาจารย์ก่อน (กรอบสีแดงเด่นชัด)
                                ...displayAppts.map((appt) {
                                  final dt = appt['_dateTime'] as DateTime;
                                  final title =
                                      (appt['title'] ?? 'นัดหมายอาจารย์')
                                          .toString();
                                  final note = (appt['note'] ?? '')
                                      .toString()
                                      .trim();
                                  final teacherUid =
                                      (appt['createdByUid'] ?? '').toString();
                                  final teacherName =
                                      (appt['createdByName'] ??
                                              'อาจารย์ที่ปรึกษา')
                                          .toString();
                                  final teacherEmoji =
                                      (appt['createdByEmoji'] ?? '🧑‍🏫')
                                          .toString();

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: const Color(0xFFEF4444),
                                        width: 1.4,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(
                                            0xFFEF4444,
                                          ).withValues(alpha: 0.1),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 4.5,
                                          height: 46,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDC2626),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            LiveUserAvatar(
                                              uid: teacherUid,
                                              fallbackEmoji: teacherEmoji,
                                              size: 44,
                                              border: Border.all(
                                                color: const Color(0xFFDC2626),
                                                width: 2,
                                              ),
                                            ),
                                            Positioned(
                                              right: -4,
                                              bottom: -3,
                                              child: Container(
                                                width: 22,
                                                height: 22,
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0xFFDC2626,
                                                  ),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: Colors.white,
                                                    width: 1.8,
                                                  ),
                                                ),
                                                child: const Icon(
                                                  Icons.event_available_rounded,
                                                  size: 12,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF7F1D1D),
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                '$teacherName • ${_thaiShortDate(dt)} ${_formatTime(dt)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Color(0xFF991B1B),
                                                ),
                                              ),
                                              if (note.isNotEmpty)
                                                Text(
                                                  note,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    color: Color(0xFF64748B),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDC2626),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: const Text(
                                            'นัดอาจารย์',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                                // 2. รายการงานของนักเรียน
                                ...displayTasks.map((task) {
                                  final dueDay = task['_dueDay'] as DateTime;
                                  final color = _statusColor(
                                    task,
                                    dueDay,
                                    today,
                                  );
                                  final statusText = _statusLabel(
                                    task,
                                    dueDay,
                                    today,
                                  );
                                  final title =
                                      (task['title'] ?? 'ไม่มีชื่องาน')
                                          .toString();
                                  final assignee =
                                      task['assignedTo']
                                          as Map<String, dynamic>?;
                                  final assigneeUid = (assignee?['uid'] ?? '')
                                      .toString();
                                  final assigneeName = (assignee?['name'] ?? '')
                                      .toString()
                                      .trim();
                                  final assigneeEmoji =
                                      (assignee?['emoji'] ?? '🧑‍💻')
                                          .toString();

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: color.withValues(alpha: 0.25),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: color.withValues(alpha: 0.06),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: widget.onOpenTaskBoard,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 4.5,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                color: color,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Stack(
                                              clipBehavior: Clip.none,
                                              children: [
                                                LiveUserAvatar(
                                                  uid: assigneeUid,
                                                  fallbackEmoji: assigneeEmoji,
                                                  size: 44,
                                                  border: Border.all(
                                                    color: color,
                                                    width: 2,
                                                  ),
                                                ),
                                                Positioned(
                                                  right: -4,
                                                  bottom: -3,
                                                  child: Container(
                                                    width: 22,
                                                    height: 22,
                                                    decoration: BoxDecoration(
                                                      color: color,
                                                      shape: BoxShape.circle,
                                                      border: Border.all(
                                                        color: Colors.white,
                                                        width: 1.8,
                                                      ),
                                                    ),
                                                    child: Icon(
                                                      _taskIcon(title),
                                                      size: 12,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    title,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Color(0xFF0F172A),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    '${assigneeName.isNotEmpty ? assigneeName : 'ยังไม่ระบุผู้รับผิดชอบ'} • ${_thaiShortDate(dueDay)}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: Color(0xFF64748B),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: color.withValues(
                                                  alpha: 0.14,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                statusText,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: color,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
