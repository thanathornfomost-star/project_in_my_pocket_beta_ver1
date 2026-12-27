import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/shared/project_comments_sheet.dart';
import 'package:project_in_my_pocket_beta_ver1/services/notification_service.dart';



// --- Data Models ---

class Member {
  final String id;
  final String name;
  final String emoji;

  const Member({required this.id, required this.name, required this.emoji});

  factory Member.fromMap(Map<String, dynamic> map) {
    return Member(
      id: map['uid'] ?? '',
      name: map['name'] ?? 'Unknown',
      emoji: map['emoji'] ?? '🧑‍💻',
    );
  }

  Map<String, dynamic> toMap() {
    return {'uid': id, 'name': name, 'emoji': emoji};
  }
}

// --- Main Screen Widget ---

class TaskBoardScreen extends StatefulWidget {
  final String projectId;
  const TaskBoardScreen({super.key, required this.projectId});

  @override
  State<TaskBoardScreen> createState() => _TaskBoardScreenState();
}

class _TaskBoardScreenState extends State<TaskBoardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Member> _teamMembers = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchTeamMembers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchTeamMembers() async {
    try {
      final projectDoc = await FirebaseFirestore.instance
          .collection('Events')
          .doc(widget.projectId)
          .get();
      if (projectDoc.exists && mounted) {
        final membersData =
            (projectDoc.data()?['members'] as List<dynamic>?) ?? [];
        setState(() {
          _teamMembers = membersData.map((m) => Member.fromMap(m)).toList();
        });
      }
    } catch (e) {
      debugPrint("Error fetching members: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ไม่สามารถโหลดรายชื่อสมาชิกได้'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          'บอร์ดโครงงาน',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white.withValues(alpha: 0.84),
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'เล่มโครงงาน',
            icon: const Icon(Icons.menu_book_rounded),
            onPressed: () =>
                showBookSheet(context, projectId: widget.projectId),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'ข้อมูลเล่ม'),
            Tab(text: 'เอกสาร'),
            Tab(text: 'สิ่งที่ต้องทำ'),
          ],
          labelColor: const Color(0xFF2563EB),
          unselectedLabelColor: const Color(0xFF64748B),
          indicatorColor: const Color(0xFF2563EB),
          indicatorWeight: 4,
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('Events')
            .doc(widget.projectId)
            .collection('tasks')
            .orderBy('createdAt')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));
          }

          final allTasks = snapshot.data?.docs ?? [];

          // --- Client-Side Sorting ---
          // Sort by the 'order' field first to respect the template order.
          // Custom tasks without an 'order' field are placed at the end.
          allTasks.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final aOrder = aData['order'] as int?;
            final bOrder = bData['order'] as int?;

            // If both have an order, compare them.
            if (aOrder != null && bOrder != null) {
              return aOrder.compareTo(bOrder);
            }
            // If only 'a' has an order, it comes first.
            if (aOrder != null) {
              return -1;
            }
            // If only 'b' has an order, it comes first.
            if (bOrder != null) {
              return 1;
            }
            // If neither has an order (two custom tasks), maintain their original relative order (or treat as equal).
            return 0;
          });

          final templateChapterIds = {
            for (final doc in allTasks)
              if ((doc.data() as Map)['isTemplate'] == true &&
                  (doc.data() as Map)['isChapter'] == true)
                doc.id,
          };
          bool isDocument(QueryDocumentSnapshot doc) {
            final data = doc.data() as Map;
            return data['isTemplate'] == true ||
                templateChapterIds.contains(data['parentChapterId']);
          }

          final templateTasks = allTasks.where(isDocument).toList();
          final userTasks = allTasks.where((d) => !isDocument(d)).toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _BookInfoTab(projectId: widget.projectId),
              _DocumentTasksView(
                templateTasks: templateTasks,
                projectId: widget.projectId,
                teamMembers: _teamMembers,
              ),
              _UserTasksView(
                userTasks: userTasks,
                projectId: widget.projectId,
                teamMembers: _teamMembers,
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddTaskDialog(
          context,
          projectId: widget.projectId,
          teamMembers: _teamMembers,
        ),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('เพิ่มงาน'),
      ),
    );
  }
}

// --- Tab View for Template Documents ---

class _DocumentTasksView extends StatelessWidget {
  final String projectId;
  final List<DocumentSnapshot> templateTasks;
  final List<Member> teamMembers;

  const _DocumentTasksView({
    required this.projectId,
    required this.templateTasks,
    required this.teamMembers,
  });

  Map<DocumentSnapshot, List<DocumentSnapshot>> _groupTasks(
    List<DocumentSnapshot> tasks,
  ) {
    final Map<DocumentSnapshot, List<DocumentSnapshot>> chapters = {};
    DocumentSnapshot? currentChapter;

    for (final task in tasks) {
      final taskData = task.data() as Map<String, dynamic>;
      if (taskData['isChapter'] == true) {
        currentChapter = task;
        chapters[currentChapter] = [];
      }
    }
    currentChapter = null;
    for (final task in tasks) {
      final data = task.data() as Map<String, dynamic>;
      if (data['isChapter'] == true) {
        currentChapter = task;
        continue;
      }
      final parent = chapters.keys
          .where((c) => c.id == data['parentChapterId'])
          .firstOrNull;
      chapters[parent ?? currentChapter]?.add(task);
    }
    return chapters;
  }

  @override
  Widget build(BuildContext context) {
    if (templateTasks.isEmpty) {
      return const Center(
        child: Text('ไม่พบรายการเอกสาร', style: TextStyle(color: Colors.grey)),
      );
    }

    final groupedTasks = _groupTasks(templateTasks);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
      children: [
        _ProgressHeader(tasks: templateTasks),
        for (final entry in groupedTasks.entries)
          _ChapterCard(
            chapter: entry.key,
            subTasks: entry.value,
            projectId: projectId,
            teamMembers: teamMembers,
          ),
      ],
    );
  }
}

// --- Tab View for User-created Tasks ---

class _UserTasksView extends StatelessWidget {
  final String projectId;
  final List<DocumentSnapshot> userTasks;
  final List<Member> teamMembers;

  const _UserTasksView({
    required this.projectId,
    required this.userTasks,
    required this.teamMembers,
  });

  @override
  Widget build(BuildContext context) {
    if (userTasks.isEmpty) {
      return const Center(
        child: Text(
          'ยังไม่มีงาน\nกดปุ่ม + เพื่อเพิ่มงาน',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey, fontSize: 16),
        ),
      );
    }

    // --- New Logic to Separate and Sort Tasks ---

    // 1. Separate chapters from all other tasks.
    final chapters = userTasks.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data['isChapter'] == true;
    }).toList();

    // Create a map from chapterId to chapterDoc for quick lookup.
    final chapterMap = {for (var c in chapters) c.id: c};

    // 2. Initialize the grouped tasks map.
    final Map<DocumentSnapshot, List<DocumentSnapshot>> groupedTasks = {
      for (var c in chapters) c: [],
    };

    // 3. Separate standalone tasks from sub-tasks.
    final List<DocumentSnapshot> customUserTasks = [];
    DocumentSnapshot? lastSeenChapter;

    for (final task in userTasks) {
      final taskData = task.data() as Map<String, dynamic>;

      if (taskData['isChapter'] == true) {
        lastSeenChapter = task;
        continue; // Skip to next task
      }

      // It's a sub-task. Now find its parent.
      final parentId = taskData['parentChapterId'] as String?;

      if (parentId != null) {
        // It's a user-added sub-task with an explicit parent.
        final parentChapter = chapterMap[parentId];
        if (parentChapter != null) {
          groupedTasks[parentChapter]!.add(task);
        } else {
          // Parent chapter not found, treat as standalone.
          customUserTasks.add(task);
        }
      } else if (taskData['isGeneralTemplate'] == true) {
        // It's an original template sub-task. Use the last seen chapter.
        if (lastSeenChapter != null) {
          groupedTasks[lastSeenChapter]!.add(task);
        } else {
          // Template sub-task with no preceding chapter.
          customUserTasks.add(task);
        }
      } else {
        // It's a standalone task (created with the main FAB).
        customUserTasks.add(task);
      }
    }

    // 4. Sort the chapters themselves based on their 'order' field.
    final sortedGroupedEntries = groupedTasks.entries.toList()
      ..sort((a, b) {
        final aData = a.key.data() as Map<String, dynamic>;
        final bData = b.key.data() as Map<String, dynamic>;
        final aOrder = aData['order'] as int?;
        final bOrder = bData['order'] as int?;
        if (aOrder != null && bOrder != null) {
          return aOrder.compareTo(bOrder);
        }
        return 0;
      });

    // 5. Sort sub-tasks within each chapter.
    for (var entry in sortedGroupedEntries) {
      entry.value.sort((a, b) {
        final aData = a.data() as Map<String, dynamic>;
        final bData = b.data() as Map<String, dynamic>;
        final aIsTemplate = aData['isGeneralTemplate'] == true;
        final bIsTemplate = bData['isGeneralTemplate'] == true;

        if (aIsTemplate && !bIsTemplate) return -1;
        if (!aIsTemplate && bIsTemplate) return 1;

        if (aIsTemplate) {
          final aOrder = aData['order'] as int?;
          final bOrder = bData['order'] as int?;
          if (aOrder != null && bOrder != null) return aOrder.compareTo(bOrder);
        }

        final aTimestamp = aData['createdAt'] as Timestamp?;
        final bTimestamp = bData['createdAt'] as Timestamp?;
        if (aTimestamp != null && bTimestamp != null) {
          return aTimestamp.compareTo(bTimestamp);
        }
        return 0;
      });
    }

    // 6. Sort the custom tasks: incomplete first, then by due date.
    customUserTasks.sort((a, b) {
      final aData = a.data() as Map<String, dynamic>;
      final bData = b.data() as Map<String, dynamic>;
      final aIsDone = aData['isDone'] ?? false;
      final bIsDone = bData['isDone'] ?? false;
      final aDate = aData['dueDate'] as Timestamp?;
      final bDate = bData['dueDate'] as Timestamp?;

      if (aIsDone != bIsDone) return aIsDone ? 1 : -1; // Incomplete tasks first
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1; // Tasks without due date at the end
      if (bDate == null) return -1;
      return aDate.compareTo(bDate); // Sort by due date ascending
    });

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
      children: [
        _ProgressHeader(tasks: userTasks),
        for (final entry in sortedGroupedEntries)
          _ChapterCard(
            chapter: entry.key,
            subTasks: entry.value,
            projectId: projectId,
            teamMembers: teamMembers,
          ),
        if (customUserTasks.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 20, 4, 4),
            child: Text(
              'งานที่สร้างเพิ่มเติม',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          for (final task in customUserTasks)
            _TaskTile(
              key: ValueKey(task.id),
              taskDoc: task,
              projectId: projectId,
              teamMembers: teamMembers,
            ),
        ],
      ],
    );
  }
}

// --- การ์ดสรุปความคืบหน้า ---

class _ProgressHeader extends StatelessWidget {
  final List<DocumentSnapshot> tasks;
  const _ProgressHeader({required this.tasks});

  @override
  Widget build(BuildContext context) {
    final real = tasks.where((d) => (d.data() as Map)['isChapter'] != true);
    final total = real.length;
    final done = real.where((d) => (d.data() as Map)['isDone'] == true).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: total == 0 ? 0 : done / total),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${(value * 100).round()}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 40,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              total > 0 && done == total
                  ? 'เยี่ยมมาก เสร็จครบแล้ว 🎉'
                  : 'เสร็จแล้ว $done จาก $total งาน',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: value,
              minHeight: 10,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: Colors.white24,
              color: Colors.white,
            ),
          ],
        ),
      ),
    );
  }
}

// --- การ์ดบท กดเพื่อพับ/กาง ---

class _ChapterCard extends StatelessWidget {
  final DocumentSnapshot chapter;
  final List<DocumentSnapshot> subTasks;
  final String projectId;
  final List<Member> teamMembers;

  const _ChapterCard({
    required this.chapter,
    required this.subTasks,
    required this.projectId,
    required this.teamMembers,
  });

  @override
  Widget build(BuildContext context) {
    final data = chapter.data() as Map<String, dynamic>;
    final total = subTasks.length;
    final done = subTasks
        .where((d) => (d.data() as Map)['isDone'] == true)
        .length;
    final complete = total > 0 && done == total;
    // แต่ละบทได้สีวนตามลำดับ
    const palette = [
      Color(0xFF1D4ED8),
      Color(0xFF0284C7),
      Color(0xFF0891B2),
      Color(0xFF4F8EF7),
      Color(0xFF0369A1),
    ];
    final order = (data['order'] as int?) ?? chapter.id.hashCode;
    final base = palette[(order ~/ 4) % palette.length];
    final color = complete ? const Color(0xFF059669) : base;

    return GlassTile(
      margin: const EdgeInsets.only(bottom: 10),
      borderRadius: 20,
      child: ExpansionTile(
        iconColor: color,
        collapsedIconColor: color,
        key: PageStorageKey(chapter.id),
        shape: const Border(),
        leading: Stack(
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: total == 0 ? 0 : done / total,
              color: color,
              backgroundColor: const Color(0xFFDBEAFE),
              strokeWidth: 5,
            ),
            if (complete)
              Icon(Icons.check, color: color)
            else
              Text('$done/$total', style: const TextStyle(fontSize: 11)),
          ],
        ),
        title: Text(
          data['title'] ?? 'บท',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Color.lerp(color, Colors.black, 0.35),
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        children: [
          for (final task in subTasks)
            _TaskTile(
              key: ValueKey(task.id),
              taskDoc: task,
              projectId: projectId,
              teamMembers: teamMembers,
            ),
          TextButton.icon(
            onPressed: () => _showAddTaskDialog(
              context,
              projectId: projectId,
              teamMembers: teamMembers,
              parentChapterId: chapter.id,
            ),
            icon: const Icon(Icons.add),
            label: const Text('เพิ่มงานในบทนี้'),
          ),
        ],
      ),
    );
  }
}

// --- การ์ดงาน แตะเพื่อติ๊ก ---

class _TaskTile extends StatelessWidget {
  final DocumentSnapshot taskDoc;
  final String projectId;
  final List<Member> teamMembers;

  const _TaskTile({
    super.key,
    required this.taskDoc,
    required this.projectId,
    required this.teamMembers,
  });

  @override
  Widget build(BuildContext context) {
    final data = taskDoc.data() as Map<String, dynamic>;
    final bool isDone = data['isDone'] ?? false;
    final due = (data['dueDate'] as Timestamp?)?.toDate();
    final assigned = data['assignedTo'] as Map<String, dynamic>?;
    final hasContent = (data['content'] ?? '').toString().trim().isNotEmpty;
    final isDocument = data['isTemplate'] == true;
    final overdue =
        due != null &&
        !isDone &&
        due.isBefore(DateUtils.dateOnly(DateTime.now()));
    final color = isDone
        ? const Color(0xFF10B981)
        : overdue
        ? const Color(0xFFEF4444)
        : const Color(0xFF3B82F6);

    Future<void> toggle() async {
      await taskDoc.reference.update({'isDone': !isDone});
      final parent = data['parentChapterId'] as String?;
      if (parent != null) {
        await _checkAndToggleParentChapter(projectId, parent);
      }
    }

    return GlassTile(
      margin: const EdgeInsets.only(top: 10),
      borderRadius: 16,
      tintColor: isDone
          ? const Color(0xFFD1FAE5).withValues(alpha: 0.80)
          : Colors.white.withValues(alpha: 0.78),
      leftAccentColor: color,
      child: ListTile(
        onTap: toggle,
        contentPadding: const EdgeInsets.only(left: 12, right: 4),
        leading: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Icon(
            isDone ? Icons.check_circle : Icons.radio_button_unchecked,
            key: ValueKey(isDone),
            color: color,
            size: 28,
          ),
        ),
        title: Text(
          data['title'] ?? 'ไม่มีชื่องาน',
          style: TextStyle(
            fontSize: 14,
            color: isDone ? Colors.grey : const Color(0xFF1E293B),
            decoration: isDone ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (due != null || assigned != null || hasContent)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  [
                    if (due != null)
                      '${overdue ? "เลยกำหนด" : "ส่ง"} ${due.day}/${due.month}/${due.year}',
                    if (assigned != null)
                      '${assigned['emoji'] ?? '🧑‍💻'} ${assigned['name'] ?? ''}',
                    if (hasContent) '✍️ เขียนเนื้อหาแล้ว',
                  ].join('  •  '),
                  style: TextStyle(
                    fontSize: 12,
                    color: overdue ? color : const Color(0xFF64748B),
                  ),
                ),
              ),
            const SizedBox(height: 6),
            CommentCountBadge(
              projectId: projectId,
              taskId: taskDoc.id,
              onTap: () => showProjectCommentsSheet(
                context,
                projectId: projectId,
                taskId: taskDoc.id,
                taskTitle: (data['title'] ?? 'ไม่มีชื่องาน').toString(),
                currentUserRole: 'student',
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isDocument)
              IconButton(
                tooltip: 'เขียนเนื้อหาของหัวข้อนี้',
                icon: Icon(
                  hasContent ? Icons.article : Icons.edit_note,
                  color: const Color(0xFF2563EB),
                ),
                onPressed: () => showContentSheet(context, taskDoc),
              ),
            IconButton(
              tooltip: 'แก้ไขงาน',
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () => _showEditTaskDialog(
                context,
                taskDoc: taskDoc,
                projectId: projectId,
                teamMembers: teamMembers,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Dialog Functions ---

void _showAddTaskDialog(
  BuildContext context, {
  required String projectId,
  required List<Member> teamMembers,
  String? parentChapterId,
}) {
  _showTaskFormDialog(
    context,
    projectId: projectId,
    teamMembers: teamMembers,
    parentChapterId: parentChapterId,
  );
}

void _showEditTaskDialog(
  BuildContext context, {
  required DocumentSnapshot taskDoc,
  required String projectId,
  required List<Member> teamMembers,
}) {
  final taskData = taskDoc.data() as Map<String, dynamic>;
  final String? parentChapterId = taskData['parentChapterId'] as String?;

  _showTaskFormDialog(
    context,
    taskDoc: taskDoc,
    projectId: projectId,
    teamMembers: teamMembers,
    parentChapterId: parentChapterId,
  );
}

Future<void> _showTaskFormDialog(
  BuildContext context, {
  DocumentSnapshot? taskDoc,
  required String projectId,
  required List<Member> teamMembers,
  String? parentChapterId,
}) async {
  final bool isEditing = taskDoc != null;
  final taskData = isEditing ? taskDoc.data() as Map<String, dynamic> : null;

  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController(text: taskData?['title']);
  DateTime? selectedDate = (taskData?['dueDate'] as Timestamp?)?.toDate();
  Member? selectedMember;
  if (taskData?['assignedTo'] != null && teamMembers.isNotEmpty) {
    try {
      selectedMember = teamMembers.firstWhere(
        (m) => m.id == taskData!['assignedTo']['uid'],
      );
    } catch (e) {
      selectedMember = null;
    }
  }

  bool isSaving = false;
  String? errorMessage;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
    ),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (BuildContext sheetContext, StateSetter setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isEditing ? "แก้ไขงาน" : "สร้างงานใหม่",
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: isSaving
                              ? null
                              : () {
                                  FocusScope.of(sheetContext).unfocus();
                                  Navigator.pop(sheetContext);
                                },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: titleController,
                      enabled: !isSaving,
                      decoration: InputDecoration(
                        labelText: 'ชื่องาน',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'กรุณาใส่ชื่องาน'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "กำหนดส่ง",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: isSaving
                          ? null
                          : () async {
                              final picked = await showDatePicker(
                                context: sheetContext,
                                initialDate: selectedDate ?? DateTime.now(),
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2030),
                              );
                              if (picked != null) {
                                setModalState(() => selectedDate = picked);
                              }
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              selectedDate != null
                                  ? "${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}"
                                  : "ไม่ได้กำหนด",
                            ),
                            const Icon(
                              Icons.calendar_today,
                              color: Color(0xFF2563EB),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "มอบหมายให้",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<Member>(
                      initialValue: selectedMember,
                      hint: const Text('เลือกสมาชิกในทีม'),
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                      ),
                      items: teamMembers
                          .map(
                            (m) => DropdownMenuItem<Member>(
                              value: m,
                              child: Row(
                                children: [
                                  Text(
                                    m.emoji,
                                    style: const TextStyle(fontSize: 18),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(m.name),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: isSaving
                          ? null
                          : (m) => setModalState(() => selectedMember = m),
                    ),
                    if (errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        errorMessage!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSaving
                                ? null
                                : () {
                                    FocusScope.of(sheetContext).unfocus();
                                    Navigator.pop(sheetContext);
                                  },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text("ยกเลิก"),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }
                                    FocusScope.of(sheetContext).unfocus();
                                    setModalState(() {
                                      isSaving = true;
                                      errorMessage = null;
                                    });

                                    final taskTitle =
                                        titleController.text.trim();
                                    final previousAssigneeUid =
                                        (taskData?['assignedTo']
                                            as Map<String, dynamic>?)?['uid']
                                        as String?;

                                    final data = <String, dynamic>{
                                      'title': taskTitle,
                                      'dueDate': selectedDate != null
                                          ? Timestamp.fromDate(selectedDate!)
                                          : null,
                                      'assignedTo': selectedMember?.toMap(),
                                      'isTemplate':
                                          taskData?['isTemplate'] ?? false,
                                      'isChapter':
                                          taskData?['isChapter'] ?? false,
                                      'parentChapterId': ?parentChapterId,
                                    };

                                    try {
                                      if (isEditing) {
                                        await taskDoc.reference
                                            .update(data)
                                            .timeout(
                                              const Duration(seconds: 6),
                                            );
                                      } else {
                                        data['isDone'] = false;
                                        data['createdAt'] =
                                            FieldValue.serverTimestamp();
                                        await FirebaseFirestore.instance
                                            .collection('Events')
                                            .doc(projectId)
                                            .collection('tasks')
                                            .add(data)
                                            .timeout(
                                              const Duration(seconds: 6),
                                            );
                                        if (parentChapterId != null) {
                                          unawaited(
                                            _checkAndToggleParentChapter(
                                              projectId,
                                              parentChapterId,
                                            ),
                                          );
                                        }
                                      }

                                      // ยิงแจ้งเตือน OneSignal เมื่อมีการมอบหมายงานให้สมาชิก (ที่ไม่ใช่ตัวเอง)
                                      final currentUid = FirebaseAuth
                                          .instance
                                          .currentUser
                                          ?.uid;
                                      final newAssignee = selectedMember;
                                      final shouldNotify =
                                          newAssignee != null &&
                                          newAssignee.id.isNotEmpty &&
                                          newAssignee.id != currentUid &&
                                          (!isEditing ||
                                              newAssignee.id !=
                                                  previousAssigneeUid);

                                      if (shouldNotify) {
                                        final dueText = selectedDate != null
                                            ? ' (กำหนดส่ง: ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year})'
                                            : '';
                                        unawaited(
                                          NotificationService
                                              .sendChatNotification(
                                            receiverUids: [newAssignee.id],
                                            title:
                                                'คุณได้รับมอบหมายงานใหม่ 📋',
                                            message: 'งาน: $taskTitle$dueText',
                                          ),
                                        );
                                      }

                                      if (sheetContext.mounted) {
                                        Navigator.pop(sheetContext);
                                      }
                                      if (context.mounted) {
                                        showAppSnackBar(
                                          context,
                                          isEditing
                                              ? 'บันทึกการแก้ไขงานแล้ว'
                                              : 'สร้างงานใหม่แล้ว',
                                          isSuccess: true,
                                        );
                                      }
                                    } on TimeoutException {
                                      if (sheetContext.mounted) {
                                        Navigator.pop(sheetContext);
                                      }
                                      if (context.mounted) {
                                        showAppSnackBar(
                                          context,
                                          'บันทึกในเครื่องแล้ว กำลังซิงค์กับเซิร์ฟเวอร์',
                                        );
                                      }
                                    } catch (e) {
                                      if (sheetContext.mounted) {
                                        setModalState(() {
                                          isSaving = false;
                                          errorMessage = 'บันทึกไม่สำเร็จ: $e';
                                        });
                                      }
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    isEditing ? "บันทึก" : "สร้างงาน",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
  titleController.dispose();
}


// --- Utility function to check and toggle parent chapter status ---
Future<void> _checkAndToggleParentChapter(
  String projectId,
  String parentChapterId,
) async {
  try {
    final subTasksSnapshot = await FirebaseFirestore.instance
        .collection('Events')
        .doc(projectId)
        .collection('tasks')
        .where('parentChapterId', isEqualTo: parentChapterId)
        .get();

    if (subTasksSnapshot.docs.isEmpty) {
      // If there are no sub-tasks, the chapter itself should probably not be marked as done automatically.
      // Or, it could be marked as not done. Let's default to not done if no subtasks.
      await FirebaseFirestore.instance
          .collection('Events')
          .doc(projectId)
          .collection('tasks')
          .doc(parentChapterId)
          .update({'isDone': false});
      return;
    }

    final allSubTasksDone = subTasksSnapshot.docs.every((doc) {
      final data = doc.data();
      return data['isDone'] == true;
    });

    // Update the parent chapter's isDone status
    await FirebaseFirestore.instance
        .collection('Events')
        .doc(projectId)
        .collection('tasks')
        .doc(parentChapterId)
        .update({'isDone': allSubTasksDone});
  } catch (e) {
    debugPrint("Error checking and toggling parent chapter: $e");
  }
}

// =========================================================================
// เล่มโครงงาน: ฟอร์มข้อมูล + ส่งออก PDF / Word
// =========================================================================

const _reportFields = <(String, String, int)>[
  ('title', 'ชื่อโครงงาน', 1),
  ('authors', 'ผู้จัดทำ (พิมพ์ชื่อบรรทัดละคน)', 4),
  ('advisor', 'ครูที่ปรึกษา', 1),
  ('school', 'โรงเรียน / สถาบัน', 1),
  ('year', 'ปีการศึกษา', 1),
  ('background', 'ที่มาและความสำคัญ', 5),
  ('objectives', 'วัตถุประสงค์', 4),
  ('scope', 'ขอบเขตของโครงงาน', 4),
  ('benefits', 'ประโยชน์ที่คาดว่าจะได้รับ', 4),
];

/// ฟอร์มกรอกข้อมูลเล่มโครงงาน (เปิดอัตโนมัติหลังสร้างโครงงานใหม่)
Future<void> showReportFormSheet(
  BuildContext context, {
  required String projectId,
  bool isNew = false,
}) async {
  final ref = FirebaseFirestore.instance.collection('Events').doc(projectId);
  final project = (await ref.get()).data() ?? {};
  if (!context.mounted) return;

  final saved = Map<String, dynamic>.from(project['report'] ?? {});
  final memberNames = ((project['members'] as List?) ?? [])
      .map((m) => (m as Map)['name'])
      .whereType<String>();
  saved.putIfAbsent('title', () => project['name_th'] ?? '');
  saved.putIfAbsent('authors', () => memberNames.join('\n'));

  final controllers = {
    for (final f in _reportFields)
      f.$1: TextEditingController(text: saved[f.$1]?.toString() ?? ''),
  };

  bool isSaving = false;
  String? errorMessage;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isNew ? 'โครงงานสร้างเสร็จแล้ว 🎉' : 'ข้อมูลเล่มโครงงาน',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'ข้อมูลนี้จะถูกใส่ในหน้าปกและบทที่ 1 ของเล่มโครงงาน '
                'ข้ามไปก่อนแล้วกรอกทีหลังได้',
                style: TextStyle(color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),
              for (final f in _reportFields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: controllers[f.$1],
                    enabled: !isSaving,
                    minLines: f.$3 > 1 ? 2 : 1,
                    maxLines: f.$3,
                    keyboardType: f.$3 > 1
                        ? TextInputType.multiline
                        : TextInputType.text,
                    decoration: InputDecoration(
                      labelText: f.$2,
                      alignLabelWithHint: true,
                    ),
                  ),
                ),
              if (errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  errorMessage!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 13),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isSaving
                          ? null
                          : () {
                              FocusScope.of(sheetContext).unfocus();
                              Navigator.pop(sheetContext);
                            },
                      child: Text(isNew ? 'ข้ามไปก่อน' : 'ยกเลิก'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              FocusScope.of(sheetContext).unfocus();
                              setSheetState(() {
                                isSaving = true;
                                errorMessage = null;
                              });
                              try {
                                await ref
                                    .set({
                                      'report': {
                                        for (final f in _reportFields)
                                          f.$1: controllers[f.$1]!.text.trim(),
                                      },
                                    }, SetOptions(merge: true))
                                    .timeout(const Duration(seconds: 6));
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                                if (context.mounted) {
                                  showAppSnackBar(
                                    context,
                                    'บันทึกข้อมูลเล่มแล้ว ✅',
                                    isSuccess: true,
                                  );
                                }
                              } on TimeoutException {
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                                if (context.mounted) {
                                  showAppSnackBar(
                                    context,
                                    'บันทึกในเครื่องแล้ว กำลังซิงค์กับเซิร์ฟเวอร์',
                                  );
                                }
                              } catch (e) {
                                if (sheetContext.mounted) {
                                  setSheetState(() {
                                    isSaving = false;
                                    errorMessage = 'บันทึกไม่สำเร็จ: $e';
                                  });
                                }
                              }
                            },
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('บันทึก'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  for (final c in controllers.values) {
    c.dispose();
  }
}

/// แท็บ "ข้อมูลเล่ม": ช่องกรอกข้อมูลหน้าปกและบทที่ 1 + ปุ่มส่งออก
class _BookInfoTab extends StatefulWidget {
  final String projectId;
  const _BookInfoTab({required this.projectId});

  @override
  State<_BookInfoTab> createState() => _BookInfoTabState();
}

class _BookInfoTabState extends State<_BookInfoTab> {
  final Map<String, TextEditingController> _controllers = {
    for (final f in _reportFields) f.$1: TextEditingController(),
  };
  bool _loading = true;
  bool _saving = false;

  DocumentReference<Map<String, dynamic>> get _ref =>
      FirebaseFirestore.instance.collection('Events').doc(widget.projectId);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final project = (await _ref.get()).data() ?? {};
      final saved = Map<String, dynamic>.from(project['report'] ?? {});
      final names = ((project['members'] as List?) ?? [])
          .map((m) => (m as Map)['name'])
          .whereType<String>();
      saved.putIfAbsent('title', () => project['name_th'] ?? '');
      saved.putIfAbsent('authors', () => names.join('\n'));
      for (final f in _reportFields) {
        _controllers[f.$1]!.text = saved[f.$1]?.toString() ?? '';
      }
    } catch (e) {
      debugPrint('load report error: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await _ref
          .set({
            'report': {
              for (final f in _reportFields)
                f.$1: _controllers[f.$1]!.text.trim(),
            },
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 6));
      if (mounted) {
        showAppSnackBar(context, 'บันทึกข้อมูลเล่มแล้ว ✅', isSuccess: true);
      }
    } on TimeoutException {
      if (mounted) {
        showAppSnackBar(
          context,
          'บันทึกในเครื่องแล้ว กำลังซิงค์กับเซิร์ฟเวอร์',
        );
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'บันทึกไม่สำเร็จ: $e', isError: true);
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '📘 ข้อมูลเล่มโครงงาน',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'กรอกข้อมูลที่นี่ แล้วระบบจะนำไปใส่หน้าปกและบทที่ 1 ของเล่ม',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassTile(
          padding: const EdgeInsets.all(16),
          borderRadius: 20,
          child: Column(
            children: [
              for (final f in _reportFields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: TextField(
                    controller: _controllers[f.$1],
                    minLines: f.$3 > 1 ? 2 : 1,
                    maxLines: f.$3,
                    keyboardType: f.$3 > 1
                        ? TextInputType.multiline
                        : TextInputType.text,
                    decoration: InputDecoration(
                      labelText: f.$2,
                      alignLabelWithHint: true,
                    ),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save),
                  label: Text(_saving ? 'กำลังบันทึก...' : 'บันทึกข้อมูล'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await _save();
                  if (context.mounted) {
                    _exportBook(context, widget.projectId, asPdf: true);
                  }
                },
                icon: const Icon(
                  Icons.picture_as_pdf,
                  color: Color(0xFFEF4444),
                ),
                label: const Text('ส่งออก PDF'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await _save();
                  if (context.mounted) {
                    _exportBook(context, widget.projectId, asPdf: false);
                  }
                },
                icon: const Icon(Icons.description, color: Color(0xFF2563EB)),
                label: const Text('ส่งออก Word'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// เมนูเล่มโครงงาน: แก้ข้อมูล / ส่งออก PDF / ส่งออก Word
void showBookSheet(BuildContext context, {required String projectId}) {
  showModalBottomSheet<void>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'เล่มโครงงาน',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.edit_note, color: Color(0xFF2563EB)),
            title: const Text('กรอก / แก้ไขข้อมูลเล่ม'),
            onTap: () {
              Navigator.pop(sheetContext);
              showReportFormSheet(context, projectId: projectId);
            },
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf, color: Color(0xFFEF4444)),
            title: const Text('ส่งออกเป็น PDF'),
            onTap: () {
              Navigator.pop(sheetContext);
              _exportBook(context, projectId, asPdf: true);
            },
          ),
          ListTile(
            leading: const Icon(Icons.description, color: Color(0xFF2563EB)),
            title: const Text('ส่งออกเป็น Word (.docx)'),
            onTap: () {
              Navigator.pop(sheetContext);
              _exportBook(context, projectId, asPdf: false);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

/// เขียนเนื้อหาของหัวข้อหนึ่งในเล่มโครงงาน
Future<void> showContentSheet(
  BuildContext context,
  DocumentSnapshot taskDoc,
) async {
  final data = taskDoc.data() as Map<String, dynamic>;
  var content = (data['content'] ?? '').toString();
  bool isSaving = false;
  String? errorMessage;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data['title'] ?? 'เนื้อหา',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'สิ่งที่เขียนตรงนี้จะถูกใส่ในเล่มโครงงานเมื่อส่งออก',
                style: TextStyle(color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: content,
                enabled: !isSaving,
                minLines: 6,
                maxLines: 14,
                keyboardType: TextInputType.multiline,
                onChanged: (value) => content = value,
                decoration: const InputDecoration(
                  hintText: 'พิมพ์เนื้อหาของหัวข้อนี้...',
                  alignLabelWithHint: true,
                ),
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  errorMessage!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 13),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isSaving
                          ? null
                          : () {
                              FocusScope.of(sheetContext).unfocus();
                              Navigator.pop(sheetContext);
                            },
                      child: const Text('ยกเลิก'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              FocusScope.of(sheetContext).unfocus();
                              setSheetState(() {
                                isSaving = true;
                                errorMessage = null;
                              });
                              try {
                                await taskDoc.reference
                                    .update({'content': content.trim()})
                                    .timeout(const Duration(seconds: 6));
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                                if (context.mounted) {
                                  showAppSnackBar(
                                    context,
                                    'บันทึกเนื้อหาแล้ว',
                                    isSuccess: true,
                                  );
                                }
                              } on TimeoutException {
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                                if (context.mounted) {
                                  showAppSnackBar(
                                    context,
                                    'บันทึกในเครื่องแล้ว กำลังซิงค์กับเซิร์ฟเวอร์',
                                  );
                                }
                              } catch (e) {
                                if (sheetContext.mounted) {
                                  setSheetState(() {
                                    isSaving = false;
                                    errorMessage = 'บันทึกไม่สำเร็จ: $e';
                                  });
                                }
                              }
                            },
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('บันทึก'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Section {
  final String heading;
  final String body;
  final bool isChapter;
  const _Section(this.heading, this.body, {this.isChapter = false});
}

class _Chapter {
  final String id;
  final String title;
  final List<(String, String)> subs = []; // (หัวข้อ, เนื้อหาที่เขียน)
  _Chapter(this.id, this.title);
}

class _Book {
  final Map<String, String> info;
  final String titleEn;
  final List<_Section> sections;
  const _Book(this.info, this.titleEn, this.sections);

  String get title => info['title'] ?? '';
  List<String> get authors => (info['authors'] ?? '')
      .split('\n')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
}

/// รวมข้อมูลฟอร์ม + หัวข้อบทจากบอร์ดงาน เป็นโครงเล่มโครงงาน
Future<_Book> _loadBook(String projectId) async {
  final ref = FirebaseFirestore.instance.collection('Events').doc(projectId);
  final project = (await ref.get()).data() ?? {};
  final report = {
    for (final e in Map<String, dynamic>.from(project['report'] ?? {}).entries)
      e.key: e.value.toString().trim(),
  };
  report['title'] = (report['title'] ?? '').isNotEmpty
      ? report['title']!
      : (project['name_th'] ?? '').toString();

  final snap = await ref.collection('tasks').get();
  int order(QueryDocumentSnapshot<Map<String, dynamic>> d) =>
      (d.data()['order'] as int?) ?? (1 << 30);
  final template =
      snap.docs.where((d) => d.data()['isTemplate'] == true).toList()
        ..sort((a, b) => order(a).compareTo(order(b)));

  final chapters = <_Chapter>[];
  for (final d in template) {
    final data = d.data();
    final title = (data['title'] ?? '').toString();
    if (data['isChapter'] == true) {
      chapters.add(_Chapter(d.id, title));
    } else if (chapters.isNotEmpty) {
      chapters.last.subs.add((
        title,
        (data['content'] ?? '').toString().trim(),
      ));
    }
  }
  // งานที่ผู้ใช้เพิ่มใต้บท
  for (final d in snap.docs) {
    final data = d.data();
    if (data['isTemplate'] == true) continue;
    final parent = chapters.where((c) => c.id == data['parentChapterId']);
    if (parent.isNotEmpty) {
      parent.first.subs.add((
        (data['title'] ?? '').toString(),
        (data['content'] ?? '').toString().trim(),
      ));
    }
  }
  if (chapters.isEmpty) chapters.add(_Chapter('', 'บทที่ 1: บทนำ'));

  final sections = <_Section>[];
  for (final (i, ch) in chapters.indexed) {
    sections.add(_Section(ch.title, '', isChapter: true));
    if (i == 0) {
      // บทที่ 1 ใช้ข้อมูลจากฟอร์ม ถ้าว่างให้ใช้ที่เขียนไว้ในหัวข้อนั้นแทน
      String pick(String key, String keyword) {
        final fromForm = report[key] ?? '';
        if (fromForm.isNotEmpty) return fromForm;
        return ch.subs
            .where((x) => x.$1.contains(keyword))
            .map((x) => x.$2)
            .firstWhere((c) => c.isNotEmpty, orElse: () => '');
      }

      sections.addAll([
        _Section('ที่มาและความสำคัญของโครงงาน', pick('background', 'ที่มา')),
        _Section('วัตถุประสงค์ของโครงงาน', pick('objectives', 'วัตถุประสงค์')),
        _Section('ขอบเขตของโครงงาน', pick('scope', 'ขอบเขต')),
        _Section('ประโยชน์ที่คาดว่าจะได้รับ', pick('benefits', 'ประโยชน์')),
      ]);
    } else {
      for (final sub in ch.subs) {
        sections.add(_Section(sub.$1, sub.$2));
      }
    }
  }
  return _Book(report, (project['name_en'] ?? '').toString(), sections);
}

Future<void> _exportBook(
  BuildContext context,
  String projectId, {
  required bool asPdf,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(
    const SnackBar(
      content: Text('กำลังสร้างเล่มโครงงาน...'),
      duration: Duration(seconds: 30),
    ),
  );
  try {
    final book = await _loadBook(projectId);
    final bytes = asPdf ? await _buildPdf(book) : _buildDocx(book);
    final name = book.title.isEmpty ? 'เล่มโครงงาน' : book.title;
    final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
    final file = File(
      '${(await getTemporaryDirectory()).path}/$safe.${asPdf ? 'pdf' : 'docx'}',
    );
    await file.writeAsBytes(bytes);
    messenger.hideCurrentSnackBar();
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType: asPdf
                ? 'application/pdf'
                : 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
          ),
        ],
      ),
    );
  } catch (e) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text('สร้างเล่มไม่สำเร็จ: $e')));
  }
}

const _emptyBody = '(รอเพิ่มเนื้อหา)';

// --- PDF (ต้องต่ออินเทอร์เน็ตครั้งแรกเพื่อโหลดฟอนต์ Sarabun) ---
Future<Uint8List> _buildPdf(_Book book) async {
  final regular = await PdfGoogleFonts.sarabunRegular();
  final bold = await PdfGoogleFonts.sarabunBold();
  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  pw.Widget centered(String t, double size, {bool isBold = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Text(
          t,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: size,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      );

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(64),
      build: (_) => pw.Center(
        child: pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            centered('โครงงาน', 26, isBold: true),
            pw.SizedBox(height: 12),
            centered(
              book.title.isEmpty ? '(ชื่อโครงงาน)' : book.title,
              30,
              isBold: true,
            ),
            if (book.titleEn.isNotEmpty) centered(book.titleEn, 22),
            pw.SizedBox(height: 48),
            centered('จัดทำโดย', 20, isBold: true),
            for (final a in book.authors) centered(a, 20),
            pw.SizedBox(height: 24),
            if ((book.info['advisor'] ?? '').isNotEmpty)
              centered('ครูที่ปรึกษา: ${book.info['advisor']}', 20),
            if ((book.info['school'] ?? '').isNotEmpty)
              centered(book.info['school']!, 20),
            if ((book.info['year'] ?? '').isNotEmpty)
              centered('ปีการศึกษา ${book.info['year']}', 20),
          ],
        ),
      ),
    ),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(64, 56, 56, 56),
      footer: (c) => pw.Align(
        alignment: pw.Alignment.center,
        child: pw.Text(
          '${c.pageNumber}',
          style: const pw.TextStyle(fontSize: 14),
        ),
      ),
      build: (_) => [
        for (final s in book.sections) ...[
          pw.Padding(
            padding: pw.EdgeInsets.only(top: s.isChapter ? 20 : 8, bottom: 4),
            child: pw.Text(
              s.heading,
              style: pw.TextStyle(
                fontSize: s.isChapter ? 24 : 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          if (!s.isChapter)
            pw.Paragraph(
              text: s.body.isEmpty ? _emptyBody : s.body,
              style: pw.TextStyle(
                fontSize: 16,
                color: s.body.isEmpty ? PdfColors.grey600 : PdfColors.black,
              ),
              margin: const pw.EdgeInsets.only(bottom: 8),
            ),
        ],
      ],
    ),
  );
  return doc.save();
}

// --- Word (.docx) สร้างเองแบบไฟล์ zip ไม่ต้องใช้แพ็กเกจเฉพาะ ---
Uint8List _buildDocx(_Book book) {
  String esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');

  String para(
    String text, {
    bool bold = false,
    int size = 32,
    String align = 'left',
    bool pageBreakBefore = false,
    int after = 120,
    String color = '000000',
  }) {
    final runs = text
        .split('\n')
        .map(
          (line) =>
              '<w:r><w:rPr>'
              '<w:rFonts w:ascii="TH Sarabun New" w:hAnsi="TH Sarabun New" w:cs="TH Sarabun New"/>'
              '${bold ? '<w:b/><w:bCs/>' : ''}'
              '<w:color w:val="$color"/>'
              '<w:sz w:val="$size"/><w:szCs w:val="$size"/>'
              '</w:rPr><w:t xml:space="preserve">${esc(line)}</w:t></w:r>',
        )
        .join('<w:r><w:br/></w:r>');
    return '<w:p><w:pPr>${pageBreakBefore ? '<w:pageBreakBefore/>' : ''}'
        '<w:spacing w:after="$after"/><w:jc w:val="$align"/></w:pPr>$runs</w:p>';
  }

  final body = StringBuffer()
    ..write(para('โครงงาน', bold: true, size: 52, align: 'center', after: 240))
    ..write(
      para(
        book.title.isEmpty ? '(ชื่อโครงงาน)' : book.title,
        bold: true,
        size: 60,
        align: 'center',
        after: 120,
      ),
    );
  if (book.titleEn.isNotEmpty) {
    body.write(para(book.titleEn, size: 40, align: 'center', after: 600));
  }
  body.write(
    para('จัดทำโดย', bold: true, size: 40, align: 'center', after: 60),
  );
  for (final a in book.authors) {
    body.write(para(a, size: 40, align: 'center', after: 60));
  }
  if ((book.info['advisor'] ?? '').isNotEmpty) {
    body.write(
      para('ครูที่ปรึกษา: ${book.info['advisor']}', size: 40, align: 'center'),
    );
  }
  if ((book.info['school'] ?? '').isNotEmpty) {
    body.write(para(book.info['school']!, size: 40, align: 'center'));
  }
  if ((book.info['year'] ?? '').isNotEmpty) {
    body.write(
      para('ปีการศึกษา ${book.info['year']}', size: 40, align: 'center'),
    );
  }

  for (final s in book.sections) {
    if (s.isChapter) {
      body.write(
        para(
          s.heading,
          bold: true,
          size: 44,
          align: 'center',
          pageBreakBefore: true,
          after: 240,
        ),
      );
    } else {
      body.write(para(s.heading, bold: true, size: 36, after: 60));
      body.write(
        s.body.isEmpty ? para(_emptyBody, color: '888888') : para(s.body),
      );
    }
  }

  final documentXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
      '<w:body>$body'
      '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
      '<w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" '
      'w:header="720" w:footer="720" w:gutter="0"/></w:sectPr>'
      '</w:body></w:document>';

  const contentTypes =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
      '</Types>';
  const rels =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
      '</Relationships>';

  final archive = Archive()
    ..addFile(ArchiveFile.string('[Content_Types].xml', contentTypes))
    ..addFile(ArchiveFile.string('_rels/.rels', rels))
    ..addFile(ArchiveFile.string('word/document.xml', documentXml));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}
