import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  User? _user;
  bool _isEditing = false;
  bool _isLoading = false;

  late final TextEditingController _nameController;
  String _selectedEmoji = '🧑‍💻';

  @override
  void initState() {
    super.initState();
    _user = _auth.currentUser;
    _nameController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges(String uid) async {
    if (_nameController.text.trim().isEmpty) {
      if (mounted) {
        showAppSnackBar(context, 'กรุณากรอกชื่อ-สกุล', isError: true);
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _firestore.collection('users').doc(uid).update({
        'name': _nameController.text.trim(),
        'avatarEmoji': _selectedEmoji,
      });

      if (mounted) {
        showAppSnackBar(context, 'บันทึกข้อมูลสำเร็จ', isSuccess: true);
        setState(() => _isEditing = false);
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'เกิดข้อผิดพลาดในการบันทึก: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _translateRole(String role) {
    switch (role) {
      case 'student':
        return 'นักเรียน/นักศึกษา';
      case 'teacher':
        return 'อาจารย์';
      default:
        return role;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return const Scaffold(
        body: Center(child: Text('ไม่พบผู้ใช้, กรุณาเข้าสู่ระบบอีกครั้ง')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(_user!.uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return const Center(child: Text('ไม่พบข้อมูลผู้ใช้'));
            }

            final userData = snapshot.data!.data() as Map<String, dynamic>;

            if (!_isEditing) {
              _nameController.text = userData['name'] ?? '';
              _selectedEmoji = userData['avatarEmoji'] ?? '🧑‍💻';
            }

            return RefreshIndicator(
              onRefresh: () async => setState(() {}),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                children: [
                  _buildProfileHeader(userData),
                  const SizedBox(height: 20),
                  _buildProfileCard(userData),
                  const SizedBox(height: 16),
                  _buildActions(context),
                ],
              ),
            );
          },
        ),
    );
  }

  Widget _buildProfileHeader(Map<String, dynamic> userData) {
    final String name = userData['name'] ?? 'ไม่มีชื่อ';
    final String nickname = (userData['nickname'] ?? '').toString().trim();
    final String email = userData['email'] ?? _user!.email ?? 'ไม่มีอีเมล';
    final String emoji = userData['avatarEmoji'] ?? '🧑‍💻';

    return GlassTile(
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
                _isEditing ? _selectedEmoji : emoji,
                style: const TextStyle(fontSize: 46),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _isEditing
                ? _nameController.text
                : (nickname.isNotEmpty ? '$name ($nickname)' : name),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            email,
            style: const TextStyle(fontSize: 14.5, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(Map<String, dynamic> userData) {
    return GlassTile(
      padding: const EdgeInsets.all(20),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ข้อมูลส่วนตัว',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              if (!_isEditing)
                IconButton(
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primary,
                  ),
                  tooltip: 'แก้ไขข้อมูล',
                  onPressed: () => setState(() => _isEditing = true),
                ),
            ],
          ),
          const Divider(height: 24, color: AppColors.border),
          _isEditing ? _buildEditForm(userData) : _buildDisplayInfo(userData),
        ],
      ),
    );
  }

  Widget _buildDisplayInfo(Map<String, dynamic> userData) {
    final school = (userData['school'] ?? userData['schoolName'] ?? '').toString().trim();
    final province = (userData['province'] ?? '').toString().trim();
    final level = (userData['level'] ?? '').toString().trim();

    return Column(
      children: [
        _buildInfoRow(
          Icons.person_outline,
          'ชื่อ-สกุล',
          userData['name'] ?? '-',
        ),
        _buildInfoRow(Icons.alternate_email, 'อีเมล', userData['email'] ?? '-'),
        _buildInfoRow(
          Icons.school_outlined,
          'สถานศึกษา',
          school.isNotEmpty ? school : 'ยังไม่ระบุ',
        ),
        if (level.isNotEmpty)
          _buildInfoRow(Icons.menu_book_outlined, 'ระดับชั้น', level),
        if (province.isNotEmpty)
          _buildInfoRow(Icons.location_on_outlined, 'จังหวัด', province),
        _buildInfoRow(
          Icons.badge_outlined,
          'บทบาท',
          _translateRole(userData['role'] ?? '-'),
        ),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditForm(Map<String, dynamic> userData) {
    final school = (userData['school'] ?? userData['schoolName'] ?? '').toString().trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'ชื่อ-สกุล',
            prefixIcon: Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 16),
        _buildInfoRow(
          Icons.school_outlined,
          'สถานศึกษา (ไม่สามารถแก้ไขได้)',
          school.isNotEmpty ? school : 'ยังไม่ระบุ',
        ),
        _buildInfoRow(
          Icons.alternate_email,
          'อีเมล (ไม่สามารถแก้ไขได้)',
          userData['email'] ?? '-',
        ),
        _buildInfoRow(
          Icons.badge_outlined,
          'บทบาท (ไม่สามารถแก้ไขได้)',
          _translateRole(userData['role'] ?? '-'),
        ),
        const SizedBox(height: 18),
        _buildEmojiPicker(),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: () {
                setState(() {
                  _isEditing = false;
                  _nameController.text = userData['name'] ?? '';
                  _selectedEmoji = userData['avatarEmoji'] ?? '🧑‍💻';
                });
              },
              style: OutlinedButton.styleFrom(minimumSize: const Size(96, 44)),
              child: const Text('ยกเลิก'),
            ),
            const SizedBox(width: 10),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : () => _saveChanges(_user!.uid),
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save_outlined, size: 20),
              label: const Text('บันทึก'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 44)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmojiPicker() {
    const emojis = [
      '🧑‍💻',
      '🧑‍🔬',
      '🎨',
      '💡',
      '🚀',
      '🧠',
      '✍️',
      '👩‍🎓',
      '👨‍🏫',
      '🔬',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'เลือกไอคอนประจำตัว',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 50,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: emojis.map((emoji) {
              final isSelected = _selectedEmoji == emoji;
              return GestureDetector(
                onTap: () => setState(() => _selectedEmoji = emoji),
                child: Container(
                  width: 50,
                  height: 50,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primarySoft
                        : Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(25),
                    border: isSelected
                        ? Border.all(color: AppColors.primary, width: 2)
                        : Border.all(color: AppColors.border),
                  ),
                  child: Center(
                    child: Text(emoji, style: const TextStyle(fontSize: 24)),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    return GlassTile(
      borderRadius: 16,
      tintColor: const Color(0xFFFEE2E2).withValues(alpha: 0.72),
      borderColor: const Color(0xFFFECACA),
      onTap: () async {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('ยืนยันการออกจากระบบ'),
            content: const Text('คุณต้องการออกจากระบบใช่หรือไม่?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('ยกเลิก'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'ยืนยัน',
                  style: TextStyle(color: AppColors.danger),
                ),
              ),
            ],
          ),
        );
        if (confirm == true) {
          await FirebaseAuth.instance.signOut();
        }
      },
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
    );
  }
}
