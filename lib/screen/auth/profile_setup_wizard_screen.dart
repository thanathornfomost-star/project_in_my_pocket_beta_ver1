import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';
import 'package:project_in_my_pocket_beta_ver1/util/thai_provinces.dart';

/// Duolingo-style 3-step progressive registration wizard:
/// Step 1: Full name + Nickname
/// Step 2: Swipeable Role Cards (Student vs Teacher)
/// Step 3: School, Province, and Role-specific Education/Teaching details
class ProfileSetupWizardScreen extends StatefulWidget {
  final User user;

  const ProfileSetupWizardScreen({super.key, required this.user});

  @override
  State<ProfileSetupWizardScreen> createState() =>
      _ProfileSetupWizardScreenState();
}

class _ProfileSetupWizardScreenState extends State<ProfileSetupWizardScreen> {
  static const int _totalSteps = 3;

  int _step = 0;
  bool _isSaving = false;

  late final TextEditingController _fullNameController;
  final TextEditingController _nicknameController = TextEditingController();

  late final PageController _rolePageController;
  int _selectedRoleIndex = 0;

  final TextEditingController _schoolController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  String? _selectedProvince;
  String? _selectedStudentLevel;
  final Set<String> _selectedTeacherGrades = {};

  String get _selectedRole => _selectedRoleIndex == 0 ? 'student' : 'teacher';

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController(
      text: widget.user.displayName ?? '',
    );
    _rolePageController = PageController(
      initialPage: _selectedRoleIndex,
      viewportFraction: 0.84,
    );
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _nicknameController.dispose();
    _rolePageController.dispose();
    _schoolController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (_step > 0) {
      setState(() => _step--);
    } else {
      _confirmSignOut();
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยกเลิกการตั้งค่าบัญชี?'),
        content: const Text(
          'คุณต้องการออกจากขั้นตอนนี้และกลับไปหน้าเข้าสู่ระบบใช่หรือไม่',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ทำต่อ'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'ออกจากระบบ',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await FirebaseAuth.instance.signOut();
    }
  }

  void _nextFromStep() {
    if (_step == 0) {
      if (_fullNameController.text.trim().isEmpty) {
        showAppSnackBar(context, 'กรุณากรอกชื่อ-นามสกุลจริง', isError: true);
        return;
      }
      if (_nicknameController.text.trim().isEmpty) {
        showAppSnackBar(context, 'กรุณากรอกชื่อเล่น', isError: true);
        return;
      }
      setState(() => _step = 1);
      return;
    }

    if (_step == 1) {
      setState(() => _step = 2);
      return;
    }

    if (_step == 2) {
      _submitProfile();
    }
  }

  Future<void> _submitProfile() async {
    if (_schoolController.text.trim().isEmpty) {
      showAppSnackBar(context, 'กรุณากรอกชื่อโรงเรียน', isError: true);
      return;
    }
    if (_selectedProvince == null || _selectedProvince!.isEmpty) {
      showAppSnackBar(context, 'กรุณาเลือกจังหวัด', isError: true);
      return;
    }

    if (_selectedRole == 'student') {
      if (_selectedStudentLevel == null) {
        showAppSnackBar(context, 'กรุณาเลือกระดับชั้น', isError: true);
        return;
      }
    } else {
      if (_subjectController.text.trim().isEmpty) {
        showAppSnackBar(context, 'กรุณากรอกวิชาที่สอน', isError: true);
        return;
      }
      if (_selectedTeacherGrades.isEmpty) {
        showAppSnackBar(
          context,
          'กรุณาเลือกระดับชั้นที่สอนอย่างน้อย 1 ระดับ',
          isError: true,
        );
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      final email = widget.user.email ?? '';
      final nickname = _nicknameController.text.trim();
      final school = _schoolController.text.trim();

      final userData = <String, dynamic>{
        'uid': widget.user.uid,
        'name': _fullNameController.text.trim(),
        'nickname': nickname,
        'username': nickname.isNotEmpty
            ? nickname
            : (email.isNotEmpty ? email.split('@').first : 'user'),
        'email': email,
        'role': _selectedRole,
        'school': school,
        'schoolName': school,
        'province': _selectedProvince!,
        'avatarEmoji': _selectedRole == 'teacher' ? '🧑‍🏫' : '🧑‍🎓',
        'onboardingCompleted': false,
        'createdAt': FieldValue.serverTimestamp(),
        if (_selectedRole == 'student') ...{
          'level': _selectedStudentLevel,
        } else ...{
          'subject': _subjectController.text.trim(),
          'teachingGrades': _selectedTeacherGrades.toList(),
        },
      };

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .set(userData, SetOptions(merge: true));
      // AuthGate streams users/{uid} and transitions automatically to RoleOnboardingScreen.
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, 'บันทึกข้อมูลไม่สำเร็จ: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openProvincePicker() async {
    final searchController = TextEditingController();
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final query = searchController.text.trim();
            final filtered = query.isEmpty
                ? kThaiProvinces
                : kThaiProvinces.where((p) => p.contains(query)).toList();

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
              maxChildSize: 0.9,
              minChildSize: 0.45,
              builder: (_, scrollController) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'เลือกจังหวัด',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: searchController,
                        onChanged: (_) => setSheetState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'ค้นหาจังหวัด...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const Divider(
                            height: 1,
                            color: AppColors.border,
                          ),
                          itemBuilder: (_, index) {
                            final province = filtered[index];
                            final isSelected = province == _selectedProvince;
                            return ListTile(
                              title: Text(
                                province,
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              trailing: isSelected
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: AppColors.primary,
                                    )
                                  : null,
                              onTap: () => Navigator.pop(context, province),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );

    searchController.dispose();
    if (picked != null && mounted) {
      setState(() => _selectedProvince = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSkyBackground(
        child: SafeArea(
          child: Column(
            children: [
              StepProgressHeader(
                currentStep: _step + 1,
                totalSteps: _totalSteps,
                onBack: _handleBack,
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.06, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: _buildCurrentStep(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _nextFromStep,
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            _step == _totalSteps - 1 ? 'เริ่มใช้งาน' : 'ถัดไป',
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_step) {
      case 0:
        return _buildStepName();
      case 1:
        return _buildStepRoleSwipe();
      case 2:
      default:
        return _buildStepSchoolAndDetails();
    }
  }

  Widget _buildStepName() {
    return SingleChildScrollView(
      key: const ValueKey('step_name'),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ยินดีต้อนรับ! คุณชื่ออะไรเอ่ย?',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'บอกชื่อจริงและชื่อเล่น เพื่อให้เพื่อนร่วมทีมและอาจารย์รู้จักคุณมากขึ้น',
            style: TextStyle(
              fontSize: 15,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 24),
          GlassTile(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                TextField(
                  controller: _fullNameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'ชื่อ-นามสกุลจริง',
                    hintText: 'เช่น สมชาย ใจดี',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nicknameController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'ชื่อเล่น',
                    hintText: 'เช่น กาย, มิ้นท์',
                    prefixIcon: Icon(Icons.tag_faces_rounded),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepRoleSwipe() {
    final roles = [
      const _RoleCardData(
        role: 'student',
        emoji: '🧑‍🎓',
        title: 'นักเรียน / นักศึกษา',
        subtitle: 'สร้างโครงงาน ชวนเพื่อนเข้าทีม แบ่งงาน และส่งออกเล่มรายงาน',
        highlights: [
          'เทมเพลตโครงงาน NSC, วิทย์, สังคม',
          'บอร์ดงานและส่งออก PDF / Word',
          'แชทกลุ่มทีมและอาจารย์ที่ปรึกษา',
        ],
      ),
      const _RoleCardData(
        role: 'teacher',
        emoji: '🧑‍🏫',
        title: 'คุณครู / อาจารย์ที่ปรึกษา',
        subtitle: 'ติดตามความคืบหน้ากลุ่มโครงงานและให้คำปรึกษานักเรียน',
        highlights: [
          'ดูแลโครงงานในที่ปรึกษาหลายกลุ่ม',
          'ดูเปอร์เซ็นต์ความคืบหน้าแบบเรียลไทม์',
          'พูดคุยแนะนำนักเรียนแยกตามห้องโครงงาน',
        ],
      ),
    ];

    return Column(
      key: const ValueKey('step_role'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 14, 24, 4),
          child: Text(
            'บทบาทของคุณคือ?',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'ปัดการ์ดซ้าย-ขวา เพื่อเลือกระหว่าง นักเรียน หรือ คุณครู',
            style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              Expanded(
                child: _RolePillTab(
                  label: 'นักเรียน',
                  selected: _selectedRoleIndex == 0,
                  onTap: () {
                    setState(() => _selectedRoleIndex = 0);
                    _rolePageController.animateToPage(
                      0,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _RolePillTab(
                  label: 'คุณครู',
                  selected: _selectedRoleIndex == 1,
                  onTap: () {
                    setState(() => _selectedRoleIndex = 1);
                    _rolePageController.animateToPage(
                      1,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: PageView.builder(
            controller: _rolePageController,
            itemCount: roles.length,
            onPageChanged: (index) => setState(() => _selectedRoleIndex = index),
            itemBuilder: (context, index) {
              final item = roles[index];
              final isSelected = _selectedRoleIndex == index;
              return AnimatedScale(
                scale: isSelected ? 1.0 : 0.92,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: isSelected ? 1.0 : 0.65,
                  duration: const Duration(milliseconds: 250),
                  child: GlassTile(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    padding: const EdgeInsets.all(24),
                    borderRadius: 26,
                    borderColor: isSelected
                        ? AppColors.primary
                        : Colors.white.withValues(alpha: 0.9),
                    tintColor: isSelected
                        ? Colors.white.withValues(alpha: 0.88)
                        : Colors.white.withValues(alpha: 0.65),
                    onTap: () {
                      setState(() => _selectedRoleIndex = index);
                      _rolePageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                      );
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Center(
                            child: Text(
                              item.emoji,
                              style: const TextStyle(fontSize: 44),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          item.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 18),
                        ...item.highlights.map(
                          (h) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.primary,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    h,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        const Center(
          child: Text(
            '← ปัดซ้าย-ขวาเพื่อสลับบทบาท →',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _buildStepSchoolAndDetails() {
    final isStudent = _selectedRole == 'student';
    final nickname = _nicknameController.text.trim();

    return SingleChildScrollView(
      key: ValueKey('step_details_$_selectedRole'),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isStudent
                ? 'ข้อมูลโรงเรียนของ$nickname'
                : 'ข้อมูลการสอนของครู$nickname',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isStudent
                ? 'ระบุโรงเรียน จังหวัด และระดับชั้นที่กำลังศึกษาอยู่'
                : 'ระบุโรงเรียน จังหวัด วิชาที่สอน และระดับชั้นที่สอน',
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 22),
          GlassTile(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _schoolController,
                  decoration: const InputDecoration(
                    labelText: 'โรงเรียน / สถานศึกษา',
                    hintText: 'เช่น โรงเรียนขุขันธ์',
                    prefixIcon: Icon(Icons.school_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _openProvincePicker,
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'จังหวัด',
                      prefixIcon: Icon(Icons.location_on_outlined),
                      suffixIcon: Icon(Icons.keyboard_arrow_down_rounded),
                    ),
                    child: Text(
                      _selectedProvince ?? 'เลือกจังหวัด...',
                      style: TextStyle(
                        fontSize: 15,
                        color: _selectedProvince != null
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (isStudent) ...[
                  DropdownButtonFormField<String>(
                    initialValue: _selectedStudentLevel,
                    decoration: const InputDecoration(
                      labelText: 'ระดับชั้น',
                      prefixIcon: Icon(Icons.menu_book_rounded),
                    ),
                    items: kStudentLevels
                        .map(
                          (level) => DropdownMenuItem(
                            value: level,
                            child: Text(level),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedStudentLevel = value),
                  ),
                ] else ...[
                  TextField(
                    controller: _subjectController,
                    decoration: const InputDecoration(
                      labelText: 'วิชาที่สอน',
                      hintText: 'เช่น วิทยาการคำนวณ, ฟิสิกส์, สังคมศึกษา',
                      prefixIcon: Icon(Icons.book_outlined),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'ระดับชั้นที่สอน (เลือกได้มากกว่า 1)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kTeacherGradeOptions.map((grade) {
                      final selected = _selectedTeacherGrades.contains(grade);
                      return FilterChip(
                        label: Text(grade),
                        selected: selected,
                        selectedColor: AppColors.primarySoft,
                        checkmarkColor: AppColors.primary,
                        labelStyle: TextStyle(
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.normal,
                          color: selected
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                        side: BorderSide(
                          color:
                              selected ? AppColors.primary : AppColors.border,
                        ),
                        onSelected: (isNowSelected) {
                          setState(() {
                            if (isNowSelected) {
                              _selectedTeacherGrades.add(grade);
                            } else {
                              _selectedTeacherGrades.remove(grade);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RolePillTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RolePillTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : Colors.white.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : Colors.white.withValues(alpha: 0.9),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCardData {
  final String role;
  final String emoji;
  final String title;
  final String subtitle;
  final List<String> highlights;

  const _RoleCardData({
    required this.role,
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.highlights,
  });
}
