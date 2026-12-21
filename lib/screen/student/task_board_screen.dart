import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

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
    _tabController = TabController(length: 2, vsync: this);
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
      backgroundColor: const Color(0xFFF0F9FF),
      appBar: AppBar(
        title: const Text(
          'บอร์ดโครงงาน',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'เอกสาร'),
            Tab(text: 'สิ่งที่ต้องทำ'),
          ],
          labelColor: const Color(0xFF2563EB),
          unselectedLabelColor: const Color(0xFF64748B),
          indicatorColor: const Color(0xFF2563EB),
          indicatorWeight: 4,
        ),
      ),
      body: _AnimatedBackground(
        child: StreamBuilder<QuerySnapshot>(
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
    final done =
        subTasks.where((d) => (d.data() as Map)['isDone'] == true).length;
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

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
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
    final overdue = due != null &&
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

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(40 * (1 - t), 0),
          child: child,
        ),
      ),
      child: Card(
        margin: const EdgeInsets.only(top: 10),
        color: isDone ? const Color(0xFFD1FAE5) : Colors.white,
        elevation: 2,
        shadowColor: Colors.black26,
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: color, width: 6)),
          ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          onTap: toggle,
          contentPadding: const EdgeInsets.only(left: 12, right: 4),
          leading: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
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
          subtitle: due == null && assigned == null
              ? null
              : Text(
                  [
                    if (due != null)
                      '${overdue ? "เลยกำหนด" : "ส่ง"} ${due.day}/${due.month}/${due.year}',
                    if (assigned != null)
                      '${assigned['emoji'] ?? '🧑‍💻'} ${assigned['name'] ?? ''}',
                  ].join('  •  '),
                  style: TextStyle(
                    fontSize: 12,
                    color: overdue ? color : const Color(0xFF64748B),
                  ),
                ),
          trailing: IconButton(
            tooltip: 'แก้ไขงาน',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: () => _showEditTaskDialog(
              context,
              taskDoc: taskDoc,
              projectId: projectId,
              teamMembers: teamMembers,
            ),
          ),
        ),
      ),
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

void _showTaskFormDialog(
  BuildContext context, {
  DocumentSnapshot? taskDoc,
  required String projectId,
  required List<Member> teamMembers,
  String? parentChapterId,
}) {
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
      // If member not found in the current list, leave selectedMember as null.
      // The dropdown will show the hint text.
      selectedMember = null;
    }
  }

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
    ),
    builder: (context) {
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 20,
              right: 20,
              top: 20,
            ),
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
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: titleController,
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
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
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
                    onChanged: (m) => setModalState(() => selectedMember = m),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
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
                          onPressed: () async {
                            if (formKey.currentState!.validate()) {
                              final data = {
                                'title': titleController.text.trim(),
                                'dueDate': selectedDate != null
                                    ? Timestamp.fromDate(selectedDate!)
                                    : null,
                                'assignedTo': selectedMember?.toMap(),
                                'isTemplate': taskData?['isTemplate'] ?? false,
                                'isChapter': taskData?['isChapter'] ?? false,
                                'parentChapterId':
                                      ?parentChapterId, // Add parentChapterId
                              };

                              try {
                                if (isEditing) {
                                  await taskDoc.reference.update(data);
                                } else {
                                  data['isDone'] = false;
                                  data['createdAt'] =
                                      FieldValue.serverTimestamp();
                                  await FirebaseFirestore.instance
                                      .collection('Events')
                                      .doc(projectId)
                                      .collection('tasks')
                                      .add(data);
                                  // After adding a sub-task, check its parent chapter
                                  if (parentChapterId != null) {
                                    _checkAndToggleParentChapter(
                                      projectId,
                                      parentChapterId,
                                    );
                                  }
                                }
                                if (context.mounted) Navigator.pop(context);
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('เกิดข้อผิดพลาด: $e'),
                                    ),
                                  );
                                }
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
                          child: Text(
                            isEditing ? "บันทึก" : "สร้างงาน",
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          );
        },
      );
    },
  );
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

/// พื้นหลังสีพาสเทลที่ลอยช้าๆ
class _AnimatedBackground extends StatefulWidget {
  const _AnimatedBackground({required this.child});

  final Widget child;

  @override
  State<_AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<_AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // หยุดเคลื่อนไหวถ้าผู้ใช้ปิดอนิเมชันในเครื่อง
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _blob(Color color, double size, Alignment from, Alignment to) {
    return AlignTransition(
      alignment: AlignmentTween(begin: from, end: to).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      ),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFE0F2FE), Color(0xFFFFFFFF)],
            ),
          ),
        ),
        RepaintBoundary(
          child: Stack(
            children: [
              _blob(const Color(0x9993C5FD), 360,
                  const Alignment(-1.8, -0.9), const Alignment(0.6, -0.4)),
              _blob(const Color(0x99BAE6FD), 320,
                  const Alignment(1.8, -0.1), const Alignment(-0.8, 0.4)),
              _blob(const Color(0x997DD3FC), 340,
                  const Alignment(-1.4, 1.2), const Alignment(1.2, 0.6)),
            ],
          ),
        ),
        widget.child,
      ],
    );
  }
}