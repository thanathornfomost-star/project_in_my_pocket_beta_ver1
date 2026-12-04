import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/services/auth_service.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

class _OnboardingSlide {
  final IconData icon;
  final String badge;
  final String title;
  final String description;

  const _OnboardingSlide({
    required this.icon,
    required this.badge,
    required this.title,
    required this.description,
  });
}

/// Role-specific onboarding shown once to newly registered users right after
/// selecting their role and completing profile setup.
class RoleOnboardingScreen extends StatefulWidget {
  final String uid;
  final String role;
  final String nickname;

  const RoleOnboardingScreen({
    super.key,
    required this.uid,
    required this.role,
    required this.nickname,
  });

  @override
  State<RoleOnboardingScreen> createState() => _RoleOnboardingScreenState();
}

class _RoleOnboardingScreenState extends State<RoleOnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isFinishing = false;

  List<_OnboardingSlide> get _slides {
    if (widget.role == 'teacher') {
      return [
        _OnboardingSlide(
          icon: CupertinoIcons.person_2_square_stack_fill,
          badge: 'สำหรับคุณครู',
          title: 'ยินดีต้อนรับ ครู${widget.nickname}',
          description:
              'พื้นที่กลางสำหรับติดตามและให้คำปรึกษาโครงงานนักเรียนทุกกลุ่มอย่างเป็นระบบในที่เดียว',
        ),
        const _OnboardingSlide(
          icon: CupertinoIcons.chart_bar_alt_fill,
          badge: 'ติดตามความคืบหน้า',
          title: 'เห็นสถานะงานทุกกลุ่มแบบเรียลไทม์',
          description:
              'ตรวจสอบเปอร์เซ็นต์ความสำเร็จ รายการเอกสาร 5 บท และงานที่ค้างของแต่ละทีมได้ทันที',
        ),
        const _OnboardingSlide(
          icon: CupertinoIcons.chat_bubble_2_fill,
          badge: 'ให้คำปรึกษา',
          title: 'แชทคุยกับนักเรียนแยกตามกลุ่ม',
          description:
              'ตอบข้อสงสัยและให้ฟีดแบ็กตรงประเด็นในห้องแชทของแต่ละโครงงาน พร้อมแสดงสถานะที่ปรึกษาชัดเจน',
        ),
        const _OnboardingSlide(
          icon: CupertinoIcons.qrcode,
          badge: 'เข้าร่วมง่าย',
          title: 'รับโค้ดจากนักเรียนเพื่อเป็นที่ปรึกษา',
          description:
              'กรอกโค้ดเชิญ PJM-XXXXXX เพื่อเข้าร่วมทีมโครงงานและเริ่มดูแลได้ทันที',
        ),
      ];
    }

    return [
      _OnboardingSlide(
        icon: Icons.school_rounded,
        badge: 'สำหรับนักเรียน',
        title: 'ยินดีต้อนรับ ${widget.nickname}!',
        description:
            'ผู้ช่วยพกพาที่จะทำให้การทำโครงงานตั้งแต่คิดหัวข้อจนถึงวันนำเสนอเป็นเรื่องง่ายขึ้น',
      ),
      const _OnboardingSlide(
        icon: CupertinoIcons.checkmark_seal_fill,
        badge: 'วางแผนอัตโนมัติ',
        title: 'จัดการทุกขั้นตอนด้วยเทมเพลตสำเร็จรูป',
        description:
            'สร้างโครงงานปุ๊บ ได้รายการเอกสาร 5 บทและสิ่งที่ต้องทำสำหรับสาย NSC, วิทยาศาสตร์, สังคม หรือทั่วไปทันที',
      ),
      const _OnboardingSlide(
        icon: CupertinoIcons.person_3_fill,
        badge: 'ทำงานเป็นทีม',
        title: 'เชิญเพื่อน แบ่งงาน และแชทคุยในกลุ่ม',
        description:
            'แชร์โค้ดเชิญให้เพื่อนร่วมทีมและอาจารย์ที่ปรึกษา มอบหมายงานพร้อมวันกำหนดส่ง และคุยกันได้ในห้องเดียว',
      ),
      const _OnboardingSlide(
        icon: CupertinoIcons.book_fill,
        badge: 'คลังความรู้',
        title: 'มีคู่มือทำโครงงานติดกระเป๋าตลอดเวลา',
        description:
            'ทบทวนหลักการเขียนรายงาน การตั้งสมมติฐาน และเคล็ดลับเตรียมตัวประกวดได้ทุกเมื่อ',
      ),
    ];
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    try {
      await AuthService.markOnboardingCompleted(widget.uid);
      // AuthGate streams users/{uid} and will switch automatically to the Dashboard.
    } catch (e) {
      if (!mounted) return;
      setState(() => _isFinishing = false);
      showAppSnackBar(context, 'เกิดข้อผิดพลาด: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slides = _slides;
    final isLastPage = _currentPage == slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 12, top: 4),
                child: isLastPage
                    ? const SizedBox(height: 48)
                    : TextButton(
                        onPressed: _isFinishing ? null : _finishOnboarding,
                        child: const Text('ข้าม'),
                      ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: slides.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final slide = slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 196,
                          height: 196,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFEAF3FF),
                                Color(0xFFD6E9FF),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(48),
                          ),
                          child: Icon(
                            slide.icon,
                            size: 88,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            slide.badge,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          slide.description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15.5,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Animated Page Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                slides.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 8,
                  width: _currentPage == index ? 26 : 8,
                  decoration: BoxDecoration(
                    color: _currentPage == index
                        ? AppColors.primary
                        : AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: IosPrimaryButton(
                label: isLastPage ? 'เข้าสู่หน้าหลัก' : 'ถัดไป',
                isLoading: _isFinishing,
                onPressed: () {
                  if (isLastPage) {
                    _finishOnboarding();
                  } else {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
