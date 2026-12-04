import 'package:firebase_auth/firebase_auth.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/services/auth_service.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';
import 'package:project_in_my_pocket_beta_ver1/util/thai_provinces.dart';

/// Duolingo-style 3-step onboarding registration wizard:
/// Step 1: Full Name + Nickname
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

  // Step 1
  late final TextEditingController _fullNameController;
  final TextEditingController _nicknameController = TextEditingController();

  // Step 2: 0 = student, 1 = teacher
  late final PageController _rolePageController;
  int _selectedRoleIndex = 0;

  // Step 3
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
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('ยกเลิกการตั้งค่าบัญชี?'),
        content: const Text(
          'คุณต้องการออกจากขั้นตอนนี้และกลับไปหน้าเข้าสู่ระบบใช่หรือไม่',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ทำต่อ'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ออกจากระบบ'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await AuthService.signOut();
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
      await AuthService.saveUserProfile(
        user: widget.user,
        fullName: _fullNameController.text,
        nickname: _nicknameController.text,
        role: _selectedRole,
        school: _schoolController.text,
        province: _selectedProvince!,
        level: _selectedRole == 'student' ? _selectedStudentLevel : null,
        subject: _selectedRole == 'teacher' ? _subjectController.text : null,
        teachingGrades:
            _selectedRole == 'teacher' ? _selectedTeacherGrades.toList() : null,
      );
      // AuthGate streams users/{uid} and will automatically transition to RoleOnboardingScreen.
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
                          prefixIcon: Icon(CupertinoIcons.search),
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
                                      ? FontWeight.w700
                                      : FontWeight.normal,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              trailing: isSelected
                                  ? const Icon(
                                      CupertinoIcons.checkmark_alt,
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

    if (picked != null && mounted) {
      setState(() => _selectedProvince = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            StepProgressHeader(
              currentStep: _step + 1,
              totalSteps: _totalSteps,
              onBack: _handleBack,
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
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
              child: IosPrimaryButton(
                label: _step == _totalSteps - 1 ? 'เริ่มใช้งาน' : 'ถัดไป',
                isLoading: _isSaving,
                onPressed: _nextFromStep,
              ),
            ),
          ],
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
              letterSpacing: -0.6,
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
          const SizedBox(height: 28),
          IosCard(
            child: Column(
              children: [
                TextField(
                  controller: _fullNameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'ชื่อ-นามสกุลจริง',
                    hintText: 'เช่น สมชาย ใจดี',
                    prefixIcon: Icon(CupertinoIcons.person),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nicknameController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'ชื่อเล่น',
                    hintText: 'เช่น กาย, มิ้นท์',
                    prefixIcon: Icon(CupertinoIcons.smiley),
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
      _RoleCardData(
        role: 'student',
        emoji: '🧑‍🎓',
        title: 'นักเรียน / นักศึกษา',
        subtitle: 'สร้างโครงงาน ชวนเพื่อนเข้าทีม แบ่งงาน และปรึกษาอาจารย์',
        highlights: const [
          'เทมเพลตโครงงาน NSC, วิทย์, สังคม',
          'บอร์ดงานและติดตามกำหนดส่ง',
          'แชทกลุ่มทีมและอาจารย์ที่ปรึกษา',
        ],
      ),
      _RoleCardData(
        role: 'teacher',
        emoji: '🧑‍🏫',
        title: 'คุณครู / อาจารย์ที่ปรึกษา',
        subtitle: 'ติดตามความคืบหน้ากลุ่มโครงงานและให้คำปรึกษานักเรียน',
        highlights: const [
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
          padding: EdgeInsets.fromLTRB(24, 16, 24, 4),
          child: Text(
            'บทบาทของคุณคือ?',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: -0.6,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'ปัดการ์ดซ้าย-ขวา เพื่อเลือกระหว่าง นักเรียน หรือ คุณครู',
            style: TextStyle(
              fontSize: 15,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Quick Segmented Indicator
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<int>(
              groupValue: _selectedRoleIndex,
              children: const {
                0: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'นักเรียน',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                1: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'คุณครู',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              },
              onValueChanged: (idx) {
                if (idx == null) return;
                setState(() => _selectedRoleIndex = idx);
                _rolePageController.animateToPage(
                  idx,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Swipeable Role Cards
        Expanded(
          child: PageView.builder(
            controller: _rolePageController,
            itemCount: roles.length,
            onPageChanged: (index) {
              setState(() => _selectedRoleIndex = index);
            },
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
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _selectedRoleIndex = index);
                      _rolePageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.border,
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.12)
                                : Colors.black.withValues(alpha: 0.04),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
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
                          const SizedBox(height: 20),
                          Text(
                            item.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item.subtitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 20),
                          ...item.highlights.map(
                            (h) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  const Icon(
                                    CupertinoIcons.check_mark_circled_solid,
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
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        const Center(
          child: Text(
            '← ปัดซ้าย-ขวาเพื่อสลับบทบาท →',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 8),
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
              letterSpacing: -0.5,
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
          const SizedBox(height: 24),
          IosCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _schoolController,
                  decoration: const InputDecoration(
                    labelText: 'โรงเรียน / สถานศึกษา',
                    hintText: 'เช่น โรงเรียนขุขันธ์',
                    prefixIcon: Icon(CupertinoIcons.building_2_fill),
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _openProvincePicker,
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'จังหวัด',
                      prefixIcon: Icon(CupertinoIcons.location_solid),
                      suffixIcon: Icon(CupertinoIcons.chevron_down, size: 18),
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
                      prefixIcon: Icon(CupertinoIcons.book),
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
                      prefixIcon: Icon(CupertinoIcons.book_fill),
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
                              selected ? FontWeight.w600 : FontWeight.normal,
                          color: selected
                              ? AppColors.primaryDark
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
