import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';
import 'package:project_in_my_pocket_beta_ver1/widgets/user_avatar.dart';

class AdvisorProfileScreen extends StatefulWidget {
  const AdvisorProfileScreen({super.key});

  @override
  State<AdvisorProfileScreen> createState() => _AdvisorProfileScreenState();
}

class _AdvisorProfileScreenState extends State<AdvisorProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  Stream<DocumentSnapshot>? _userStream;
  bool _isUploadingAvatar = false;

  static const int _maxAvatarBytes = 500 * 1024; // 500 KB

  static const List<String> _availableGrades = [
    'ม.1',
    'ม.2',
    'ม.3',
    'ม.4',
    'ม.5',
    'ม.6',
    'ปวช.',
    'ปวส.',
    'ป.ตรี',
  ];

  static const List<String> _emojiChoices = [
    '🧑‍🏫', '👩‍🏫', '👨‍🏫', '🧑‍💻', '👩‍💻', '👨‍💻',
    '🧑‍🔬', '👩‍🔬', '👨‍🔬', '📚', '🎓', '✏️',
    '📝', '🔬', '🧪', '💻', '🧠', '💡',
    '⭐', '🌟', '🚀', '🏆', '🎯', '📌',
    '😊', '😄', '😎', '🤓', '🥳', '😇',
    '🐶', '🐱', '🐼', '🦊', '🦉', '🐧',
    '🦁', '🐯', '🐻', '🐨', '🐸', '🦋',
    '🌸', '🌻', '🍀', '🌈', '☀️', '🌙',
    '☕', '🍵', '🎨', '🎵', '⚽', '🏀',
  ];

  @override
  void initState() {
    super.initState();
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      _userStream = FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .snapshots();
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _pickAndUploadPhoto(User user) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (bytes.length > _maxAvatarBytes) {
        if (mounted) {
          showAppSnackBar(
            context,
            'รูปใหญ่เกินไป (กรุณาเลือกรูปที่เล็กกว่า 500 KB)',
          );
        }
        return;
      }

      if (mounted) setState(() => _isUploadingAvatar = true);
      final encoded = base64Encode(bytes);
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'avatarBase64': encoded,
      });
      if (mounted) {
        showAppSnackBar(context, 'อัปเดตรูปโปรไฟล์เรียบร้อยแล้ว');
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'อัปโหลดรูปไม่สำเร็จ: $e');
      }
    } finally {
      if (mounted) setState(() => _isUploadingAvatar = false);
    }
  }

  Future<void> _removePhoto(User user) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'avatarBase64': FieldValue.delete(),
        'photoUrl': FieldValue.delete(),
      });
      if (mounted) {
        showAppSnackBar(context, 'ลบรูปโปรไฟล์เรียบร้อยแล้ว');
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'ลบรูปไม่สำเร็จ: $e');
      }
    }
  }

  Future<void> _selectEmoji(User user, String emoji) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'avatarEmoji': emoji,
        'avatarBase64': FieldValue.delete(),
      });
      if (mounted) {
        showAppSnackBar(context, 'เปลี่ยนอิโมจิโปรไฟล์เป็น $emoji แล้ว');
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'เปลี่ยนอิโมจิไม่สำเร็จ: $e');
      }
    }
  }

  void _showAvatarOptionsSheet(
    BuildContext context,
    User user,
    Map<String, dynamic> userData,
  ) {
    final hasPhoto =
        ((userData['avatarBase64'] ?? '').toString().isNotEmpty) ||
            ((userData['photoUrl'] ?? '').toString().isNotEmpty);
    final currentEmoji = (userData['avatarEmoji'] ?? '🧑‍🏫').toString();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'เปลี่ยนรูปโปรไฟล์',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: const Color(0xFFF0F9FF),
                  leading: const Icon(
                    Icons.photo_library_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text(
                    'เลือกรูปจากแกลเลอรี',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('ขนาดไม่เกิน 500 KB'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickAndUploadPhoto(user);
                  },
                ),
                if (hasPhoto) ...[
                  const SizedBox(height: 8),
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    tileColor: const Color(0xFFFEF2F2),
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.danger,
                    ),
                    title: const Text(
                      'ลบรูปโปรไฟล์ (กลับไปใช้อิโมจิ)',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _removePhoto(user);
                    },
                  ),
                ],
                const SizedBox(height: 16),
                const Text(
                  'หรือเลือกอิโมจิ',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 220,
                  child: GridView.builder(
                    itemCount: _emojiChoices.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 6,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                    ),
                    itemBuilder: (context, index) {
                      final emoji = _emojiChoices[index];
                      final isSelected = !hasPhoto && emoji == currentEmoji;
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _selectEmoji(user, emoji);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.16)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: isSelected
                                ? Border.all(
                                    color: AppColors.primary,
                                    width: 2,
                                  )
                                : Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Center(
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showEditProfileDialog(
    BuildContext context,
    User user,
    Map<String, dynamic> userData,
  ) async {
    final nameCtrl = TextEditingController(
      text: (userData['name'] ?? '').toString(),
    );
    final nicknameCtrl = TextEditingController(
      text: (userData['nickname'] ?? '').toString(),
    );
    final schoolCtrl = TextEditingController(
      text: (userData['school'] ?? userData['schoolName'] ?? '').toString(),
    );
    final provinceCtrl = TextEditingController(
      text: (userData['province'] ?? '').toString(),
    );
    final subjectCtrl = TextEditingController(
      text: (userData['subject'] ?? '').toString(),
    );
    final selectedGrades = <String>{
      ...((userData['teachingGrades'] as List<dynamic>?)
              ?.whereType<String>() ??
          const []),
    };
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
                  Icon(Icons.edit_rounded, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text(
                    'แก้ไขข้อมูลอาจารย์',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'ชื่อ–นามสกุล *',
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nicknameCtrl,
                      decoration: InputDecoration(
                        labelText: 'ชื่อเล่น',
                        prefixIcon: const Icon(Icons.badge_outlined),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: schoolCtrl,
                      decoration: InputDecoration(
                        labelText: 'สถานศึกษา',
                        prefixIcon: const Icon(Icons.school_outlined),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: provinceCtrl,
                      decoration: InputDecoration(
                        labelText: 'จังหวัด',
                        prefixIcon: const Icon(Icons.location_on_outlined),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: subjectCtrl,
                      decoration: InputDecoration(
                        labelText: 'วิชาที่สอน',
                        prefixIcon: const Icon(Icons.book_outlined),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'ระดับชั้นที่สอน',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _availableGrades.map((grade) {
                        final isSelected = selectedGrades.contains(grade);
                        return FilterChip(
                          label: Text(grade),
                          selected: isSelected,
                          selectedColor:
                              AppColors.primary.withValues(alpha: 0.18),
                          checkmarkColor: AppColors.primary,
                          onSelected: (checked) {
                            setDialogState(() {
                              if (checked) {
                                selectedGrades.add(grade);
                              } else {
                                selectedGrades.remove(grade);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      isSaving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('ยกเลิก'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameCtrl.text.trim();
                          if (name.isEmpty) {
                            showAppSnackBar(
                                context, 'กรุณากรอกชื่อ–นามสกุลก่อนบันทึก');
                            return;
                          }
                          setDialogState(() => isSaving = true);
                          try {
                            final school = schoolCtrl.text.trim();
                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.uid)
                                .set(
                              {
                                'name': name,
                                'nickname': nicknameCtrl.text.trim(),
                                'school': school,
                                'schoolName': school,
                                'province': provinceCtrl.text.trim(),
                                'subject': subjectCtrl.text.trim(),
                                'teachingGrades': selectedGrades.toList(),
                              },
                              SetOptions(merge: true),
                            );
                            if (mounted && dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                              showAppSnackBar(
                                this.context,
                                'บันทึกข้อมูลโปรไฟล์เรียบร้อยแล้ว',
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
                  label: const Text('บันทึก'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Center(child: Text('ไม่พบผู้ใช้ปัจจุบัน'));
    }

    _userStream ??= FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .snapshots();

    return StreamBuilder<DocumentSnapshot>(
      stream: _userStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData &&
            snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: Text('ไม่พบข้อมูลผู้ใช้ในฐานข้อมูล'));
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final name = (userData['name'] ?? 'ไม่มีข้อมูล').toString();
        final nickname = (userData['nickname'] ?? '').toString().trim();
        final school =
            (userData['school'] ?? userData['schoolName'] ?? 'ไม่มีข้อมูล')
                .toString();
        final province = (userData['province'] ?? '').toString().trim();
        final subject = (userData['subject'] ?? '').toString().trim();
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
                  GestureDetector(
                    onTap: () =>
                        _showAvatarOptionsSheet(context, currentUser, userData),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        UserAvatar(
                          emoji: (userData['avatarEmoji'] ?? '🧑‍🏫').toString(),
                          avatarBase64: userData['avatarBase64'] as String?,
                          photoUrl: userData['photoUrl'] as String?,
                          size: 96,
                          backgroundColor: AppColors.primary,
                          border: Border.all(color: Colors.white, width: 3.5),
                        ),
                        if (_isUploadingAvatar)
                          Positioned.fill(
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Colors.black38,
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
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
                    (userData['email'] ?? 'ไม่มีข้อมูล').toString(),
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () =>
                        _showEditProfileDialog(context, currentUser, userData),
                    icon: const Icon(Icons.edit_rounded, size: 17),
                    label: const Text('แก้ไขโปรไฟล์'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'ข้อมูลอาจารย์',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _showEditProfileDialog(
                            context, currentUser, userData),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('แก้ไข'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20, color: AppColors.border),
                  _buildProfileDetailRow(
                    icon: Icons.school_outlined,
                    title: 'สถานศึกษา',
                    value: school.isNotEmpty ? school : 'ไม่มีข้อมูล',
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
                    value: subject.isNotEmpty ? subject : 'ไม่มีข้อมูล',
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