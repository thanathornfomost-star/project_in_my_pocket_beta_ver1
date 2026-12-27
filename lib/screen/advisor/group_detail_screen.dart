import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/advisor_dashboard_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/shared/project_comments_sheet.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';
import 'package:project_in_my_pocket_beta_ver1/widgets/user_avatar.dart';

class GroupDetailScreen extends StatefulWidget {
  const GroupDetailScreen({
    super.key,
    required this.projectGroup,
    this.isAdvisor = true,
  });

  final ProjectGroup projectGroup;

  /// กำหนด false หากต้องการนำหน้านี้ไปใช้ร่วมกับฝั่งนักเรียน
  final bool isAdvisor;

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  // 0 = ทั้งหมด, 1 = ยังไม่เสร็จ, 2 = เสร็จแล้ว
  int _taskFilter = 0;
  bool _isExporting = false;

  String _formatDate(dynamic raw) {
    if (raw is Timestamp) {
      final d = raw.toDate();
      return '${d.day}/${d.month}/${d.year}';
    }
    return '-';
  }

  String _resolveAssigneeLabel(
    Map<String, dynamic> task,
    Map<String, String> memberNamesByUid,
  ) {
    final directName =
        (task['assigneeName'] ??
                task['assignedToName'] ??
                task['responsibleName'] ??
                '')
            .toString()
            .trim();
    if (directName.isNotEmpty) return directName;

    final assignees = task['assignees'] ?? task['assignedTo'];
    if (assignees is List && assignees.isNotEmpty) {
      final names = assignees
          .map((item) {
            if (item is Map) {
              final n = (item['name'] ?? '').toString().trim();
              if (n.isNotEmpty) return n;
              final uid = (item['uid'] ?? '').toString();
              return memberNamesByUid[uid] ?? '';
            }
            final s = item.toString().trim();
            return memberNamesByUid[s] ?? s;
          })
          .where((e) => e.isNotEmpty)
          .toList();
      if (names.isNotEmpty) return names.join(', ');
    }

    final uid = (task['assigneeUid'] ?? task['assignedToUid'] ?? '')
        .toString()
        .trim();
    if (uid.isNotEmpty && memberNamesByUid.containsKey(uid)) {
      return memberNamesByUid[uid]!;
    }
    return 'ยังไม่มอบหมาย';
  }

  List<String> _resolveAssigneeKeys(
    Map<String, dynamic> task,
    Map<String, String> memberNamesByUid,
  ) {
    final label = _resolveAssigneeLabel(task, memberNamesByUid);
    if (label == 'ยังไม่มอบหมาย') return ['ยังไม่มอบหมาย'];
    return label
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  String _readContent(Map<String, dynamic> task) {
    return (task['content'] ??
            task['body'] ??
            task['documentContent'] ??
            task['note'] ??
            task['description'] ??
            '')
        .toString()
        .trim();
  }

  (String thai, String? eng) _splitTitle(String title) {
    final match = RegExp(
      r'^(.+?)\s*\(([A-Za-z0-9 &/,.\-]+)\)$',
    ).firstMatch(title);
    if (match != null) {
      return (match.group(1)!.trim(), match.group(2)!.trim());
    }
    return (title, null);
  }

  (Color color, String label) _dueStatus(Map<String, dynamic> task) {
    if (task['isDone'] == true) {
      return (const Color(0xFF10B981), 'เสร็จแล้ว');
    }
    final due = (task['dueDate'] as Timestamp?)?.toDate();
    if (due == null) {
      return (const Color(0xFF3B82F6), 'ยังไม่กำหนดวันส่ง');
    }
    final days = DateUtils.dateOnly(
      due,
    ).difference(DateUtils.dateOnly(DateTime.now())).inDays;
    if (days < 0) return (const Color(0xFFEF4444), 'เลยกำหนด ${-days} วัน');
    if (days == 0) return (const Color(0xFFF59E0B), 'ส่งวันนี้');
    return (const Color(0xFF10B981), 'เหลืออีก $days วัน');
  }

  List<_ChapterGroup> _groupByChapter(List<QueryDocumentSnapshot> allDocs) {
    final sorted = allDocs.toList();
    sorted.sort((a, b) {
      final ad = a.data() as Map<String, dynamic>;
      final bd = b.data() as Map<String, dynamic>;
      final ao = (ad['order'] ?? ad['chapterOrder'] ?? 9999) as num;
      final bo = (bd['order'] ?? bd['chapterOrder'] ?? 9999) as num;
      if (ao != bo) return ao.compareTo(bo);
      final ac = ad['createdAt'] as Timestamp?;
      final bc = bd['createdAt'] as Timestamp?;
      if (ac != null && bc != null) return ac.compareTo(bc);
      return 0;
    });

    final bool hasExplicitChapters = sorted.any(
      (d) => (d.data() as Map<String, dynamic>)['isChapter'] == true,
    );

    if (hasExplicitChapters) {
      final List<_ChapterGroup> groups = [];
      final Map<String, _ChapterGroup> byId = {};
      _ChapterGroup? current;

      for (final doc in sorted) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['isChapter'] == true) {
          final group = _ChapterGroup(
            title: (data['title'] ?? 'บทไม่มีชื่อ').toString(),
          );
          groups.add(group);
          byId[doc.id] = group;
        }
      }

      final fallback = _ChapterGroup(title: 'งานทั่วไป');
      for (final doc in sorted) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['isChapter'] == true) {
          current = byId[doc.id];
          continue;
        }
        final parentKey = (data['parentId'] ?? data['chapterId'] ?? '')
            .toString();
        if (parentKey.isNotEmpty && byId.containsKey(parentKey)) {
          byId[parentKey]!.tasks.add(doc);
        } else if (current != null) {
          current.tasks.add(doc);
        } else {
          fallback.tasks.add(doc);
        }
      }
      if (fallback.tasks.isNotEmpty) groups.add(fallback);
      return groups;
    }

    final Map<String, _ChapterGroup> map = {};
    for (final doc in sorted) {
      final data = doc.data() as Map<String, dynamic>;
      final key = (data['chapter'] ?? data['category'] ?? 'รายการทั้งหมด')
          .toString()
          .trim();
      final groupTitle = key.isEmpty ? 'รายการทั้งหมด' : key;
      map.putIfAbsent(groupTitle, () => _ChapterGroup(title: groupTitle));
      map[groupTitle]!.tasks.add(doc);
    }
    return map.values.toList();
  }

  // -------------------- EXPORT PDF --------------------
  Future<void> _exportAsPdf(
    Map<String, dynamic> projectData,
    List<_ChapterGroup> chapters,
    Map<String, String> memberNamesByUid,
  ) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final baseFont = await PdfGoogleFonts.sarabunRegular();
      final boldFont = await PdfGoogleFonts.sarabunBold();
      final pdf = pw.Document();

      final titleTh = (projectData['name_th'] ?? widget.projectGroup.name)
          .toString();
      final titleEn = (projectData['name_en'] ?? '').toString().trim();
      final projectType = (projectData['type'] ?? '-').toString();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          theme: pw.ThemeData.withFont(base: baseFont, bold: boldFont),
          margin: const pw.EdgeInsets.all(36),
          build: (context) => [
            pw.Text(
              titleTh,
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
            if (titleEn.isNotEmpty)
              pw.Text(
                titleEn,
                style: const pw.TextStyle(
                  fontSize: 13,
                  color: PdfColors.grey700,
                ),
              ),
            pw.SizedBox(height: 6),
            pw.Text(
              'ประเภท: $projectType | ระยะเวลา: ${_formatDate(projectData['startDate'])} - ${_formatDate(projectData['endDate'])}',
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
            ),
            pw.Divider(height: 20),
            for (final chapter in chapters) ...[
              pw.SizedBox(height: 10),
              pw.Text(
                chapter.title,
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
              pw.SizedBox(height: 6),
              for (final doc in chapter.tasks) ...[
                pw.Builder(
                  builder: (_) {
                    final data = doc.data() as Map<String, dynamic>;
                    final title = (data['title'] ?? 'หัวข้อ').toString();
                    final assignee = _resolveAssigneeLabel(
                      data,
                      memberNamesByUid,
                    );
                    final content = _readContent(data);
                    final doneText = data['isDone'] == true
                        ? 'เสร็จแล้ว'
                        : 'ยังไม่เสร็จ';
                    return pw.Container(
                      margin: const pw.EdgeInsets.only(bottom: 10),
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            title,
                            style: pw.TextStyle(
                              fontSize: 12.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'ผู้รับผิดชอบ: $assignee | สถานะ: $doneText',
                            style: const pw.TextStyle(
                              fontSize: 10,
                              color: PdfColors.grey700,
                            ),
                          ),
                          pw.SizedBox(height: 6),
                          pw.Text(
                            content.isNotEmpty
                                ? content
                                : '(ยังไม่มีเนื้อหาในหัวข้อนี้)',
                            style: const pw.TextStyle(fontSize: 11.5),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ],
        ),
      );

      final bytes = await pdf.save();
      final safeName = titleTh.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      await Printing.sharePdf(bytes: bytes, filename: '$safeName.pdf');
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'ส่งออก PDF ไม่สำเร็จ: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  // -------------------- EXPORT WORD (.doc) --------------------
  String _escapeHtml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll('\n', '<br/>');
  }

  Future<void> _exportAsWord(
    Map<String, dynamic> projectData,
    List<_ChapterGroup> chapters,
    Map<String, String> memberNamesByUid,
  ) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final titleTh = (projectData['name_th'] ?? widget.projectGroup.name)
          .toString();
      final titleEn = (projectData['name_en'] ?? '').toString().trim();
      final projectType = (projectData['type'] ?? '-').toString();

      final buffer = StringBuffer()
        ..writeln(
          "<html xmlns:o='urn:schemas-microsoft-com:office:office' "
          "xmlns:w='urn:schemas-microsoft-com:office:word' "
          "xmlns='http://www.w3.org/TR/REC-html40'>",
        )
        ..writeln(
          '<head><meta charset="utf-8"><title>${_escapeHtml(titleTh)}</title>',
        )
        ..writeln(
          '<style>body{font-family:"TH Sarabun New","Sarabun",sans-serif;font-size:14pt;line-height:1.5;}'
          'h1{font-size:20pt;margin-bottom:4px;}'
          'h2{font-size:16pt;color:#1e3a8a;border-bottom:1px solid #cbd5e1;padding-bottom:3px;}'
          'h3{font-size:14pt;margin:10px 0 2px;}'
          '.meta{font-size:11pt;color:#475569;margin-bottom:6px;}</style></head><body>',
        )
        ..writeln('<h1>${_escapeHtml(titleTh)}</h1>');

      if (titleEn.isNotEmpty) {
        buffer.writeln('<p class="meta"><b>${_escapeHtml(titleEn)}</b></p>');
      }
      buffer.writeln(
        '<p class="meta">ประเภท: ${_escapeHtml(projectType)} | ระยะเวลา: '
        '${_formatDate(projectData['startDate'])} - ${_formatDate(projectData['endDate'])}</p><hr/>',
      );

      for (final chapter in chapters) {
        buffer.writeln('<h2>${_escapeHtml(chapter.title)}</h2>');
        for (final doc in chapter.tasks) {
          final data = doc.data() as Map<String, dynamic>;
          final title = (data['title'] ?? 'หัวข้อ').toString();
          final assignee = _resolveAssigneeLabel(data, memberNamesByUid);
          final content = _readContent(data);
          final doneText = data['isDone'] == true ? 'เสร็จแล้ว' : 'ยังไม่เสร็จ';

          buffer
            ..writeln('<h3>${_escapeHtml(title)}</h3>')
            ..writeln(
              '<p class="meta">ผู้รับผิดชอบ: ${_escapeHtml(assignee)} | สถานะ: $doneText</p>',
            )
            ..writeln(
              '<p>${content.isNotEmpty ? _escapeHtml(content) : '<i>(ยังไม่มีเนื้อหาในหัวข้อนี้)</i>'}</p>',
            );
        }
      }
      buffer.writeln('</body></html>');

      final bytes = Uint8List.fromList(utf8.encode(buffer.toString()));
      final safeName = titleTh.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      await Printing.sharePdf(bytes: bytes, filename: '$safeName.doc');
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'ส่งออก Word ไม่สำเร็จ: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  // -------------------- แบ่งงาน / มอบหมายผู้รับผิดชอบ --------------------
  Future<void> _showAssignTaskDialog(
    QueryDocumentSnapshot taskDoc,
    List<dynamic> members,
    Map<String, String> memberNamesByUid,
  ) async {
    final data = taskDoc.data() as Map<String, dynamic>;
    final title = (data['title'] ?? 'งาน').toString();
    final currentNames = _resolveAssigneeKeys(
      data,
      memberNamesByUid,
    ).where((n) => n != 'ยังไม่มอบหมาย').toSet();
    final selectedUids = <String>{};
    for (final m in members) {
      if (m is Map && m['uid'] != null) {
        final uid = m['uid'].toString();
        final name = (m['name'] ?? '').toString();
        if (data['assigneeUid'] == uid ||
            (data['assignees'] is List &&
                (data['assignees'] as List).contains(uid)) ||
            currentNames.contains(name)) {
          selectedUids.add(uid);
        }
      }
    }

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'แบ่งงาน / เลือกผู้รับผิดชอบ',
            style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                if (members.isEmpty)
                  const Text('ยังไม่มีสมาชิกในทีม')
                else
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: members.map((raw) {
                        final m = raw is Map ? raw : <String, dynamic>{};
                        final uid = (m['uid'] ?? '').toString();
                        final name = (m['name'] ?? 'สมาชิก').toString();
                        final emoji = (m['emoji'] ?? '🧑‍💻').toString();
                        final role = (m['role'] ?? 'student').toString();
                        final checked = selectedUids.contains(uid);
                        return CheckboxListTile(
                          value: checked,
                          contentPadding: EdgeInsets.zero,
                          secondary: LiveUserAvatar(
                            uid: uid,
                            fallbackEmoji: emoji,
                            size: 34,
                          ),
                          title: Text(name),
                          subtitle: Text(
                            role == 'teacher' ? 'ครูที่ปรึกษา' : 'นักเรียน',
                            style: const TextStyle(fontSize: 12),
                          ),
                          onChanged: uid.isEmpty
                              ? null
                              : (val) => setDialogState(() {
                                  if (val == true) {
                                    selectedUids.add(uid);
                                  } else {
                                    selectedUids.remove(uid);
                                  }
                                }),
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('ยกเลิก'),
            ),
            ElevatedButton(
              onPressed: () async {
                final chosenNames = selectedUids
                    .map((uid) => memberNamesByUid[uid] ?? '')
                    .where((n) => n.isNotEmpty)
                    .toList();
                await taskDoc.reference.update({
                  'assignees': selectedUids.toList(),
                  'assigneeUid': selectedUids.isNotEmpty
                      ? selectedUids.first
                      : null,
                  'assigneeName': chosenNames.join(', '),
                });
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
                if (mounted) {
                  showAppSnackBar(
                    this.context,
                    'บันทึกการแบ่งงานเรียบร้อย',
                    isSuccess: true,
                  );
                }
              },
              child: const Text('บันทึก'),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------- เปิดอ่าน/แก้ไขเนื้อหาเอกสาร --------------------
  void _showDocumentEditorSheet(
    QueryDocumentSnapshot taskDoc,
    List<dynamic> members,
    Map<String, String> memberNamesByUid,
  ) {
    final data = taskDoc.data() as Map<String, dynamic>;
    final title = (data['title'] ?? 'หัวข้อเอกสาร').toString();
    final assignee = _resolveAssigneeLabel(data, memberNamesByUid);
    final isDone = data['isDone'] == true;
    final contentCtrl = TextEditingController(text: _readContent(data));
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final bottomInset = MediaQuery.of(context).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Container(
              height: MediaQuery.of(context).size.height * 0.78,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          Navigator.of(sheetContext).pop();
                        },
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.person_outline, size: 16),
                        label: Text('ผู้รับผิดชอบ: $assignee'),
                        onPressed: () async {
                          await _showAssignTaskDialog(
                            taskDoc,
                            members,
                            memberNamesByUid,
                          );
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        label: const Text('เปิดคอมเมนต์'),
                        onPressed: () {
                          showProjectCommentsSheet(
                            this.context,
                            projectId: widget.projectGroup.id,
                            taskId: taskDoc.id,
                            taskTitle: title,
                            currentUserRole: widget.isAdvisor
                                ? 'teacher'
                                : 'student',
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'เนื้อหาเอกสารที่นักเรียนรับผิดชอบพิมพ์แนบ',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: TextField(
                      controller: contentCtrl,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      decoration: InputDecoration(
                        hintText: 'พิมพ์หรือวางเนื้อหาสำหรับหัวข้อเอกสารนี้...',
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  await taskDoc.reference.update({
                                    'isDone': !isDone,
                                  });
                                  if (sheetContext.mounted) {
                                    Navigator.of(sheetContext).pop();
                                  }
                                },
                          icon: Icon(
                            isDone
                                ? Icons.restart_alt_rounded
                                : Icons.check_circle_outline_rounded,
                          ),
                          label: Text(
                            isDone ? 'ทำเครื่องหมายยังไม่เสร็จ' : 'เสร็จแล้ว',
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  setSheetState(() => isSaving = true);
                                  await taskDoc.reference.update({
                                    'content': contentCtrl.text.trim(),
                                    'updatedAt': FieldValue.serverTimestamp(),
                                    'updatedBy':
                                        FirebaseAuth.instance.currentUser?.uid,
                                  });
                                  if (sheetContext.mounted) {
                                    FocusManager.instance.primaryFocus
                                        ?.unfocus();
                                    Navigator.of(sheetContext).pop();
                                  }
                                  if (mounted) {
                                    showAppSnackBar(
                                      this.context,
                                      'บันทึกเนื้อหาเอกสารแล้ว',
                                      isSuccess: true,
                                    );
                                  }
                                },
                          icon: isSaving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: const Text('บันทึกเนื้อหา'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(46),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      Future.delayed(const Duration(milliseconds: 350), contentCtrl.dispose);
    });
  }

  @override
  Widget build(BuildContext context) {
    final projectRef = FirebaseFirestore.instance
        .collection('Events')
        .doc(widget.projectGroup.id);

    return DefaultTabController(
      length: 3,
      child: StreamBuilder<DocumentSnapshot>(
        stream: projectRef.snapshots(),
        builder: (context, projectSnap) {
          final projectData =
              (projectSnap.data?.data() as Map<String, dynamic>?) ?? {};
          final projectTitle =
              (projectData['name_th'] ?? widget.projectGroup.name).toString();
          final members = (projectData['members'] as List<dynamic>?) ?? [];
          final Map<String, String> memberNamesByUid = {
            for (final m in members)
              if (m is Map && m['uid'] != null)
                m['uid'].toString(): (m['name'] ?? 'สมาชิก').toString(),
          };

          return StreamBuilder<QuerySnapshot>(
            stream: projectRef.collection('tasks').snapshots(),
            builder: (context, taskSnap) {
              final allDocs = taskSnap.data?.docs ?? [];
              final chapters = _groupByChapter(allDocs);
              final allTasks = allDocs.where((d) {
                final data = d.data() as Map<String, dynamic>;
                return data['isChapter'] != true;
              }).toList();
              final total = allTasks.length;
              final done = allTasks.where((d) {
                final data = d.data() as Map<String, dynamic>;
                return data['isDone'] == true;
              }).length;
              final remaining = total - done;
              final progress = total > 0 ? done / total : 0.0;

              return Scaffold(
                appBar: AppBar(
                  leading: const AppBackButton(),
                  automaticallyImplyLeading: false,
                  title: Text(
                    projectTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  backgroundColor: Colors.white.withValues(alpha: 0.92),
                  elevation: 0,
                  iconTheme: const IconThemeData(color: AppColors.textPrimary),
                  bottom: const TabBar(
                    labelColor: AppColors.primary,
                    unselectedLabelColor: AppColors.textSecondary,
                    indicatorColor: AppColors.primary,
                    indicatorWeight: 3,
                    tabs: [
                      Tab(text: 'ข้อมูลเล่ม'),
                      Tab(text: 'เอกสาร'),
                      Tab(text: 'สิ่งที่ต้องทำ'),
                    ],
                  ),
                ),
                body: AnimatedSkyBackground(
                  child: Column(
                    children: [
                      _buildOverviewBanner(total, done, remaining, progress),
                      Expanded(
                        child:
                            taskSnap.connectionState == ConnectionState.waiting
                            ? const Center(child: CircularProgressIndicator())
                            : TabBarView(
                                children: [
                                  _buildBookInfoTab(
                                    projectData,
                                    members,
                                    allTasks,
                                    memberNamesByUid,
                                  ),
                                  _buildDocumentsTab(
                                    projectData,
                                    chapters,
                                    members,
                                    memberNamesByUid,
                                  ),
                                  _buildTasksTab(
                                    chapters,
                                    members,
                                    memberNamesByUid,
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
      ),
    );
  }

  Widget _buildOverviewBanner(
    int total,
    int done,
    int remaining,
    double progress,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ความคืบหน้ารวมของโครงงาน',
                style: TextStyle(fontSize: 13.5, color: Colors.white),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'เสร็จแล้ว $done / $total งาน',
                style: const TextStyle(fontSize: 12.5, color: Colors.white),
              ),
              Text(
                'เหลืออีก $remaining งาน',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------- TAB 1: ข้อมูลเล่ม --------------------
  Widget _buildBookInfoTab(
    Map<String, dynamic> projectData,
    List<dynamic> members,
    List<QueryDocumentSnapshot> allTasks,
    Map<String, String> memberNamesByUid,
  ) {
    final nameTh = (projectData['name_th'] ?? widget.projectGroup.name)
        .toString();
    final nameEn = (projectData['name_en'] ?? '-').toString().trim();
    final type = (projectData['type'] ?? '-').toString();
    final ownerUid = (projectData['ownerUid'] ?? '').toString();

    final Map<String, ({int total, int done})> statsByPerson = {};
    for (final doc in allTasks) {
      final data = doc.data() as Map<String, dynamic>;
      final isDone = data['isDone'] == true;
      for (final person in _resolveAssigneeKeys(data, memberNamesByUid)) {
        final prev = statsByPerson[person] ?? (total: 0, done: 0);
        statsByPerson[person] = (
          total: prev.total + 1,
          done: prev.done + (isDone ? 1 : 0),
        );
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        GlassTile(
          borderRadius: 20,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ข้อมูลโครงงาน',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const Divider(height: 20),
              _infoRow('ชื่อภาษาไทย', nameTh),
              _infoRow('ชื่อภาษาอังกฤษ', nameEn.isEmpty ? '-' : nameEn),
              _infoRow('ประเภทโครงงาน', type),
              _infoRow(
                'ระยะเวลาดำเนินงาน',
                '${_formatDate(projectData['startDate'])} - ${_formatDate(projectData['endDate'])}',
              ),
              _infoRow(
                'สถานะ',
                (projectData['status'] ?? widget.projectGroup.status)
                    .toString(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassTile(
          borderRadius: 20,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ความรับผิดชอบรายบุคคล',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              if (statsByPerson.isEmpty)
                const Text(
                  'ยังไม่มีรายการงานในโครงงานนี้',
                  style: TextStyle(color: AppColors.textSecondary),
                )
              else
                ...statsByPerson.entries.map((entry) {
                  final name = entry.key;
                  final total = entry.value.total;
                  final done = entry.value.done;
                  final left = total - done;
                  final ratio = total > 0 ? done / total : 0.0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              'เสร็จ $done/$total · เหลือ $left',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 6,
                            backgroundColor: AppColors.primarySoft,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              left == 0
                                  ? const Color(0xFF10B981)
                                  : AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassTile(
          borderRadius: 20,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'สมาชิกในทีม (${members.length} คน)',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ...members.map((raw) {
                final m = raw is Map ? raw : <String, dynamic>{};
                final name = (m['name'] ?? 'ไม่มีชื่อ').toString();
                final emoji = (m['emoji'] ?? '🧑‍💻').toString();
                final role = (m['role'] ?? 'student').toString();
                final isOwner = (m['uid'] ?? '').toString() == ownerUid;
                final badgeText = role == 'teacher'
                    ? 'ครูที่ปรึกษา'
                    : isOwner
                    ? 'หัวหน้าทีม'
                    : 'สมาชิก';
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: LiveUserAvatar(
                    uid: (m['uid'] ?? '').toString(),
                    fallbackEmoji: emoji,
                    size: 40,
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: role == 'teacher'
                          ? const Color(0xFFFEE2E2)
                          : AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: role == 'teacher'
                            ? const Color(0xFFB91C1C)
                            : AppColors.primary,
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------- TAB 2: เอกสาร (รายการหัวข้อ + เนื้อหา + ส่งออก PDF/Word + คอมเมนต์) --------------------
  Widget _buildDocumentsTab(
    Map<String, dynamic> projectData,
    List<_ChapterGroup> chapters,
    List<dynamic> members,
    Map<String, String> memberNamesByUid,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        // แถบปุ่มส่งออก PDF / Word
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isExporting
                    ? null
                    : () =>
                          _exportAsPdf(projectData, chapters, memberNamesByUid),
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                label: const Text('ส่งออก PDF'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isExporting
                    ? null
                    : () => _exportAsWord(
                        projectData,
                        chapters,
                        memberNamesByUid,
                      ),
                icon: const Icon(Icons.description_rounded, size: 18),
                label: const Text('ส่งออก Word'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (chapters.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'ยังไม่มีรายการหัวข้อเอกสารในโครงงานนี้',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
              ),
            ),
          )
        else
          ...chapters.map((chapter) {
            final totalDocs = chapter.tasks.length;
            final doneDocs = chapter.tasks.where((d) {
              return (d.data() as Map<String, dynamic>)['isDone'] == true;
            }).length;
            final remainingDocs = totalDocs - doneDocs;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  initiallyExpanded: true,
                  title: Text(
                    chapter.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    '$totalDocs หัวข้อ · เสร็จแล้ว $doneDocs · ยังไม่เสร็จ $remainingDocs',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  children: chapter.tasks.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final (thai, eng) = _splitTitle(
                      (data['title'] ?? 'หัวข้อ').toString(),
                    );
                    final assignee = _resolveAssigneeLabel(
                      data,
                      memberNamesByUid,
                    );
                    final content = _readContent(data);
                    final isDone = data['isDone'] == true;

                    return InkWell(
                      onTap: () => _showDocumentEditorSheet(
                        doc,
                        members,
                        memberNamesByUid,
                      ),
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDone
                              ? const Color(0xFFF0FDF4)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDone
                                ? const Color(0xFFBBF7D0)
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  isDone
                                      ? Icons.check_circle_rounded
                                      : Icons.edit_document,
                                  size: 20,
                                  color: isDone
                                      ? const Color(0xFF10B981)
                                      : AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        thai,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      if (eng != null)
                                        Text(
                                          eng,
                                          style: const TextStyle(
                                            fontSize: 12,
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
                            const SizedBox(height: 8),
                            Text(
                              content.isNotEmpty
                                  ? content
                                  : 'ยังไม่มีเนื้อหา · แตะเพื่อพิมพ์หรือตรวจเอกสาร',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.35,
                                color: content.isNotEmpty
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted,
                                fontStyle: content.isEmpty
                                    ? FontStyle.italic
                                    : FontStyle.normal,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDone
                                        ? const Color(0xFFDCFCE7)
                                        : const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: isDone
                                          ? const Color(0xFF86EFAC)
                                          : const Color(0xFFFCD34D),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isDone
                                            ? Icons.check_circle_rounded
                                            : Icons.schedule_rounded,
                                        size: 13,
                                        color: isDone
                                            ? const Color(0xFF15803D)
                                            : const Color(0xFFB45309),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        isDone ? 'เสร็จแล้ว' : 'ยังไม่เสร็จ',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: isDone
                                              ? const Color(0xFF15803D)
                                              : const Color(0xFFB45309),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                InkWell(
                                  onTap: () => _showAssignTaskDialog(
                                    doc,
                                    members,
                                    memberNamesByUid,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.person_outline,
                                          size: 13,
                                          color: AppColors.textSecondary,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          assignee,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                CommentCountBadge(
                                  projectId: widget.projectGroup.id,
                                  taskId: doc.id,
                                  onTap: () => showProjectCommentsSheet(
                                    context,
                                    projectId: widget.projectGroup.id,
                                    taskId: doc.id,
                                    taskTitle: thai,
                                    currentUserRole: widget.isAdvisor
                                        ? 'teacher'
                                        : 'student',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            );
          }),
      ],
    );
  }

  // -------------------- TAB 3: สิ่งที่ต้องทำ (แบ่งตามหมวด/บท + แบ่งงาน + คอมเมนต์) --------------------
  Widget _buildTasksTab(
    List<_ChapterGroup> chapters,
    List<dynamic> members,
    Map<String, String> memberNamesByUid,
  ) {
    if (chapters.isEmpty) {
      return const Center(
        child: Text(
          'ยังไม่มีรายการงานในโครงงานนี้',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('ทั้งหมด'),
              selected: _taskFilter == 0,
              onSelected: (_) => setState(() => _taskFilter = 0),
            ),
            ChoiceChip(
              label: const Text('ยังไม่เสร็จ'),
              selected: _taskFilter == 1,
              onSelected: (_) => setState(() => _taskFilter = 1),
            ),
            ChoiceChip(
              label: const Text('เสร็จแล้ว'),
              selected: _taskFilter == 2,
              onSelected: (_) => setState(() => _taskFilter = 2),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...chapters.map((chapter) {
          final totalInChapter = chapter.tasks.length;
          final doneInChapter = chapter.tasks.where((d) {
            return (d.data() as Map<String, dynamic>)['isDone'] == true;
          }).length;
          final remainingInChapter = totalInChapter - doneInChapter;
          final ratio = totalInChapter > 0
              ? doneInChapter / totalInChapter
              : 0.0;

          final visibleTasks = chapter.tasks.where((d) {
            final isDone = (d.data() as Map<String, dynamic>)['isDone'] == true;
            if (_taskFilter == 1) return !isDone;
            if (_taskFilter == 2) return isDone;
            return true;
          }).toList();

          if (_taskFilter != 0 && visibleTasks.isEmpty) {
            return const SizedBox.shrink();
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                initiallyExpanded: true,
                tilePadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                title: Text(
                  chapter.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      'เสร็จแล้ว $doneInChapter/$totalInChapter · เหลือ $remainingInChapter งาน',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 5,
                        backgroundColor: AppColors.primarySoft,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          remainingInChapter == 0 && totalInChapter > 0
                              ? const Color(0xFF10B981)
                              : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                children: visibleTasks.isEmpty
                    ? const [
                        Padding(
                          padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Text(
                            'ไม่มีงานในหมวดนี้',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ]
                    : visibleTasks.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final isDone = data['isDone'] == true;
                        final (thai, eng) = _splitTitle(
                          (data['title'] ?? 'ไม่มีชื่องาน').toString(),
                        );
                        final assignee = _resolveAssigneeLabel(
                          data,
                          memberNamesByUid,
                        );
                        final (statusColor, statusText) = _dueStatus(data);

                        return Container(
                          margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDone
                                ? const Color(0xFFF0FDF4)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDone
                                  ? const Color(0xFFBBF7D0)
                                  : AppColors.border,
                            ),
                          ),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 4,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        thai,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          height: 1.3,
                                          decoration: isDone
                                              ? TextDecoration.lineThrough
                                              : null,
                                          color: isDone
                                              ? AppColors.textSecondary
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                      if (eng != null) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          eng,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: statusColor.withValues(
                                                alpha: 0.12,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              statusText,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: statusColor,
                                              ),
                                            ),
                                          ),
                                          InkWell(
                                            onTap: () => _showAssignTaskDialog(
                                              doc,
                                              members,
                                              memberNamesByUid,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                  color: AppColors.border,
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons.person_outline,
                                                    size: 13,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    assignee,
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      color:
                                                          AppColors.textPrimary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          CommentCountBadge(
                                            projectId: widget.projectGroup.id,
                                            taskId: doc.id,
                                            onTap: () =>
                                                showProjectCommentsSheet(
                                                  context,
                                                  projectId:
                                                      widget.projectGroup.id,
                                                  taskId: doc.id,
                                                  taskTitle: thai,
                                                  currentUserRole:
                                                      widget.isAdvisor
                                                      ? 'teacher'
                                                      : 'student',
                                                ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  isDone
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: statusColor,
                                  size: 24,
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _ChapterGroup {
  _ChapterGroup({required this.title});

  final String title;
  final List<QueryDocumentSnapshot> tasks = [];
}
