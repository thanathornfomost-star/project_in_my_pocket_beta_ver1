import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/advisor_chat_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/advisor_profile_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/group_detail_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/advisor_dashboard_screen.dart'
  as canonical;
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';
import 'package:project_in_my_pocket_beta_ver1/util/page_transition.dart';
import 'package:project_in_my_pocket_beta_ver1/widgets/user_avatar.dart';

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
  String _advisorName = 'อาจารย์ที่ปรึกษา';
  String _advisorEmoji = '🧑‍🏫';

  void _navigateToProjectDetails(ProjectGroup group) {
    Navigator.push(
      context,
      smoothPageRoute(
        GroupDetailScreen(
          projectGroup: canonical.ProjectGroup(
            id: group.id,
            name: group.name,
            status: group.status,
          ),
        ),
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
        return AdvisorChatScreen();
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
        _advisorName = (userData['name'] ?? 'อาจารย์ที่ปรึกษา')
            .toString()
            .trim();
        _advisorEmoji = userAvatar;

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
                child: UserAvatar(
                  emoji: userAvatar,
                  avatarBase64: userData['avatarBase64'] as String?,
                  photoUrl: userData['photoUrl'] as String?,
                  size: 36,
                  backgroundColor: AppColors.primary,
                  border: Border.all(color: Colors.white, width: 1.5),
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
              const SizedBox(height: 24),
              _AdvisorAppointmentCalendar(
                projects: projectDocs
                    .map((doc) => ProjectGroup.fromFirestore(doc))
                    .toList(),
                advisorUid: user.uid,
                advisorName: _advisorName,
                advisorEmoji: _advisorEmoji,
              ),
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

// =========================================================================
// ปฏิทินนัดหมายอาจารย์ (ซิงก์ไปปฏิทินนักเรียนและไฮไลต์สีแดงแบบเรียลไทม์)
// =========================================================================
class _AdvisorAppointmentCalendar extends StatefulWidget {
  const _AdvisorAppointmentCalendar({
    required this.projects,
    required this.advisorUid,
    required this.advisorName,
    required this.advisorEmoji,
  });

  final List<ProjectGroup> projects;
  final String advisorUid;
  final String advisorName;
  final String advisorEmoji;

  @override
  State<_AdvisorAppointmentCalendar> createState() =>
      _AdvisorAppointmentCalendarState();
}

class _AdvisorAppointmentCalendarState
    extends State<_AdvisorAppointmentCalendar> {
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

  static const List<String> _thaiShortMonths = [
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
  final Map<String, StreamSubscription<QuerySnapshot>> _subs = {};
  final Map<String, List<Map<String, dynamic>>> _appointmentsByProject = {};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month);
    _selectedDay = DateTime(now.year, now.month, now.day);
    _syncSubscriptions();
  }

  @override
  void didUpdateWidget(covariant _AdvisorAppointmentCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIds = oldWidget.projects.map((p) => p.id).toSet();
    final newIds = widget.projects.map((p) => p.id).toSet();
    if (oldIds.length != newIds.length || !oldIds.containsAll(newIds)) {
      _syncSubscriptions();
    }
  }

  void _syncSubscriptions() {
    final activeIds = widget.projects.map((p) => p.id).toSet();
    // ยกเลิก listener ของกลุ่มที่ไม่อยู่แล้ว
    final toRemove = _subs.keys.where((id) => !activeIds.contains(id)).toList();
    for (final id in toRemove) {
      _subs.remove(id)?.cancel();
      _appointmentsByProject.remove(id);
    }
    // เพิ่ม listener สำหรับกลุ่มใหม่
    for (final p in widget.projects) {
      if (_subs.containsKey(p.id)) continue;
      _subs[p.id] = FirebaseFirestore.instance
          .collection('Events')
          .doc(p.id)
          .collection('appointments')
          .snapshots()
          .listen((snap) {
            if (!mounted) return;
            setState(() {
              _appointmentsByProject[p.id] = snap.docs.map((doc) {
                final data = doc.data();
                return {
                  ...data,
                  '_id': doc.id,
                  '_projectId': p.id,
                  '_projectName': p.name,
                };
              }).toList();
            });
          });
    }
  }

  @override
  void dispose() {
    for (final sub in _subs.values) {
      sub.cancel();
    }
    _subs.clear();
    super.dispose();
  }

  DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _thaiShortDate(DateTime d) =>
      '${d.day} ${_thaiShortMonths[d.month - 1]} ${d.year + 543}';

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

  Future<void> _showAddAppointmentDialog({DateTime? initialDate}) async {
    if (widget.projects.isEmpty) {
      showAppSnackBar(
        context,
        'กรุณาเข้าร่วมโครงงานอย่างน้อย 1 กลุ่มก่อนสร้างนัดหมาย',
      );
      return;
    }

    String selectedProjectId = widget.projects.first.id;
    DateTime pickedDate = initialDate ?? _selectedDay ?? DateTime.now();
    TimeOfDay pickedTime = const TimeOfDay(hour: 13, minute: 30);
    final titleController = TextEditingController();
    final noteController = TextEditingController();
    bool isSaving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Row(
                children: [
                  Icon(Icons.event_available_rounded, color: Color(0xFFDC2626)),
                  SizedBox(width: 8),
                  Text(
                    'สร้างนัดหมายใหม่',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'เลือกกลุ่มโครงงาน',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedProjectId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: widget.projects
                          .map(
                            (p) => DropdownMenuItem(
                              value: p.id,
                              child: Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedProjectId = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: 'หัวข้อนัดหมาย *',
                        hintText: 'เช่น นัดตรวจเล่มบทที่ 1-3',
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: dialogContext,
                                initialDate: pickedDate,
                                firstDate: DateTime(2024),
                                lastDate: DateTime(2035),
                              );
                              if (date != null) {
                                setDialogState(() => pickedDate = date);
                              }
                            },
                            icon: const Icon(
                              Icons.calendar_today_rounded,
                              size: 16,
                            ),
                            label: Text(
                              _thaiShortDate(pickedDate),
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final time = await showTimePicker(
                              context: dialogContext,
                              initialTime: pickedTime,
                            );
                            if (time != null) {
                              setDialogState(() => pickedTime = time);
                            }
                          },
                          icon: const Icon(Icons.access_time_rounded, size: 16),
                          label: Text(
                            '${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'สถานที่ / หมายเหตุ',
                        hintText: 'เช่น ห้องพักครู 302 หรือ Google Meet',
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '* นัดหมายจะเด้งไปแสดงไฮไลต์สีแดงบนปฏิทินของนักเรียนกลุ่มนี้ทันที',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFFDC2626),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('ยกเลิก'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final title = titleController.text.trim();
                          if (title.isEmpty) {
                            showAppSnackBar(
                              context,
                              'กรุณากรอกหัวข้อนัดหมายก่อนบันทึก',
                            );
                            return;
                          }
                          setDialogState(() => isSaving = true);
                          try {
                            final dt = DateTime(
                              pickedDate.year,
                              pickedDate.month,
                              pickedDate.day,
                              pickedTime.hour,
                              pickedTime.minute,
                            );
                            await FirebaseFirestore.instance
                                .collection('Events')
                                .doc(selectedProjectId)
                                .collection('appointments')
                                .add({
                                  'title': title,
                                  'note': noteController.text.trim(),
                                  'date': Timestamp.fromDate(dt),
                                  'createdByUid': widget.advisorUid,
                                  'createdByName': widget.advisorName,
                                  'createdByEmoji': widget.advisorEmoji,
                                  'createdAt': FieldValue.serverTimestamp(),
                                });
                            if (mounted && dialogContext.mounted) {
                              setState(() {
                                _focusedMonth = DateTime(dt.year, dt.month);
                                _selectedDay = _dayOnly(dt);
                              });
                              Navigator.pop(dialogContext);
                              showAppSnackBar(
                                this.context,
                                'บันทึกนัดหมายแล้ว ระบบส่งไปยังปฏิทินนักเรียนเรียบร้อย',
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              setDialogState(() => isSaving = false);
                              showAppSnackBar(
                                this.context,
                                'บันทึกไม่สำเร็จ: $e',
                              );
                            }
                          }
                        },
                  icon: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 18),
                  label: const Text('บันทึกนัดหมาย'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteAppointment(Map<String, dynamic> appt) async {
    final projectId = appt['_projectId'] as String?;
    final id = appt['_id'] as String?;
    if (projectId == null || id == null) return;
    await FirebaseFirestore.instance
        .collection('Events')
        .doc(projectId)
        .collection('appointments')
        .doc(id)
        .delete();
    if (mounted) {
      showAppSnackBar(context, 'ลบนัดหมายเรียบร้อยแล้ว');
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = _dayOnly(DateTime.now());
    final monthTitle =
        '${_thaiMonths[_focusedMonth.month - 1]} ${_focusedMonth.year + 543}';

    final Map<DateTime, List<Map<String, dynamic>>> apptsByDay = {};
    final List<Map<String, dynamic>> monthAppts = [];

    for (final list in _appointmentsByProject.values) {
      for (final appt in list) {
        final ts = appt['date'] as Timestamp?;
        if (ts == null) continue;
        final dt = ts.toDate();
        final day = _dayOnly(dt);
        final entry = {...appt, '_dateTime': dt, '_day': day};
        apptsByDay.putIfAbsent(day, () => []).add(entry);
        if (day.year == _focusedMonth.year &&
            day.month == _focusedMonth.month) {
          monthAppts.add(entry);
        }
      }
    }
    monthAppts.sort(
      (a, b) =>
          (a['_dateTime'] as DateTime).compareTo(b['_dateTime'] as DateTime),
    );

    final firstOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + 1,
      0,
    ).day;
    final leadingEmpty = firstOfMonth.weekday % 7;
    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;

    final selectedAppts = _selectedDay != null
        ? (apptsByDay[_selectedDay!] ?? [])
        : <Map<String, dynamic>>[];
    final displayAppts = selectedAppts.isNotEmpty ? selectedAppts : monthAppts;
    final showingSelectedDay = _selectedDay != null && selectedAppts.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Text('📌', style: TextStyle(fontSize: 20)),
                  SizedBox(width: 8),
                  Text(
                    'ปฏิทินนัดหมายอาจารย์',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showAddAppointmentDialog(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(
                  'เพิ่มนัดหมาย',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                // แถบหัวเดือนไล่สี
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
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
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'มี ${monthAppts.length} นัดหมายเดือนนี้ • แตะวันที่เพื่อเพิ่มนัด',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.9),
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
                      // ชื่อวัน อา-ส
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
                              childAspectRatio: 0.68,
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
                          final hasAppt = dayAppts.isNotEmpty;
                          final isToday = _isSameDay(cellDate, today);
                          final isSelected = _isSameDay(cellDate, _selectedDay);

                          return GestureDetector(
                            onTap: () {
                              setState(() => _selectedDay = cellDate);
                            },
                            onDoubleTap: () => _showAddAppointmentDialog(
                              initialDate: cellDate,
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                gradient: hasAppt || isSelected
                                    ? LinearGradient(
                                        colors: hasAppt
                                            ? const [
                                                Color(0xFFDC2626),
                                                Color(0xFFEF4444),
                                              ]
                                            : const [
                                                Color(0xFF3B82F6),
                                                Color(0xFF2563EB),
                                              ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      )
                                    : null,
                                color: hasAppt || isSelected
                                    ? null
                                    : isToday
                                    ? const Color(0xFFF1F5F9)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                                border: isToday && !hasAppt && !isSelected
                                    ? Border.all(
                                        color: const Color(0xFFDC2626),
                                        width: 1.5,
                                      )
                                    : isSelected && hasAppt
                                    ? Border.all(
                                        color: const Color(0xFF7F1D1D),
                                        width: 2,
                                      )
                                    : null,
                              ),
                              child: Column(
                                mainAxisAlignment: hasAppt
                                    ? MainAxisAlignment.spaceBetween
                                    : MainAxisAlignment.start,
                                children: [
                                  Text(
                                    '$dayNum',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: hasAppt || isSelected
                                          ? Colors.white
                                          : const Color(0xFF1E293B),
                                    ),
                                  ),
                                  if (hasAppt) ...[
                                    const Icon(
                                      Icons.event_available_rounded,
                                      size: 20,
                                      color: Colors.white,
                                    ),
                                    Text(
                                      dayAppts.length > 1
                                          ? '${dayAppts.length} นัด'
                                          : (dayAppts.first['title'] ?? 'นัด')
                                                .toString(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 26, color: Color(0xFFE2E8F0)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              showingSelectedDay
                                  ? 'นัดหมายวันที่ ${_thaiShortDate(_selectedDay!)}'
                                  : 'นัดหมายเดือน$monthTitle',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_selectedDay != null)
                            TextButton.icon(
                              onPressed: () => _showAddAppointmentDialog(
                                initialDate: _selectedDay,
                              ),
                              icon: const Icon(
                                Icons.add_circle_outline_rounded,
                                size: 17,
                                color: Color(0xFFDC2626),
                              ),
                              label: const Text(
                                'เพิ่มวันนี้',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (displayAppts.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'ยังไม่มีนัดหมายในเดือนนี้ กดปุ่ม "+ เพิ่มนัดหมาย" ได้เลย',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF991B1B),
                            ),
                          ),
                        )
                      else
                        ...displayAppts.map((appt) {
                          final dt = appt['_dateTime'] as DateTime;
                          final title = (appt['title'] ?? 'นัดหมาย').toString();
                          final note = (appt['note'] ?? '').toString().trim();
                          final groupName = (appt['_projectName'] ?? '')
                              .toString();

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFFCA5A5),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDC2626),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDC2626),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.event_available_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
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
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF7F1D1D),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'กลุ่ม: $groupName • ${_thaiShortDate(dt)} ${_formatTime(dt)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF991B1B),
                                        ),
                                      ),
                                      if (note.isNotEmpty)
                                        Text(
                                          note,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => _deleteAppointment(appt),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Color(0xFFDC2626),
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
