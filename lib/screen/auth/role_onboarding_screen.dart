import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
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
          icon: Icons.supervisor_account_rounded,
          badge: 'สำหรับคุณครู',
          title: 'ยินดีต้อนรับ ครู${widget.nickname}',
          description:
              'พื้นที่กลางสำหรับติดตามและให้คำปรึกษาโครงงานนักเรียนทุกกลุ่มอย่างเป็นระบบในที่เดียว',
        ),
        const _OnboardingSlide(
          icon: Icons.bar_chart_rounded,
          badge: 'ติดตามความคืบหน้า',
          title: 'เห็นสถานะงานทุกกลุ่มแบบเรียลไทม์',
          description:
              'ตรวจสอบเปอร์เซ็นต์ความสำเร็จ รายการเอกสาร 5 บท และงานที่ค้างของแต่ละทีมได้ทันที',
        ),
        const _OnboardingSlide(
          icon: Icons.chat_bubble_rounded,
          badge: 'ให้คำปรึกษา',
          title: 'แชทคุยกับนักเรียนแยกตามกลุ่ม',
          description:
              'ตอบข้อสงสัยและให้ฟีดแบ็กตรงประเด็นในห้องแชทของแต่ละโครงงาน พร้อมป้ายสถานะที่ปรึกษา',
        ),
        const _OnboardingSlide(
          icon: Icons.qr_code_rounded,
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
        icon: Icons.assignment_turned_in_rounded,
        badge: 'วางแผนอัตโนมัติ',
        title: 'จัดการทุกขั้นตอนด้วยเทมเพลตสำเร็จรูป',
        description:
            'สร้างโครงงานปุ๊บ ได้รายการเอกสาร 5 บท สิ่งที่ต้องทำ และส่งออกเล่มรายงานเป็น PDF / Word ได้ทันที',
      ),
      const _OnboardingSlide(
        icon: Icons.groups_rounded,
        badge: 'ทำงานเป็นทีม',
        title: 'เชิญเพื่อน แบ่งงาน และแชทคุยในกลุ่ม',
        description:
            'แชร์โค้ดเชิญให้เพื่อนร่วมทีมและอาจารย์ที่ปรึกษา มอบหมายงานพร้อมวันกำหนดส่ง และคุยกันได้ในห้องเดียว',
      ),
      const _OnboardingSlide(
        icon: Icons.menu_book_rounded,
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
      await FirebaseFirestore.instance.collection('users').doc(widget.uid).set(
        {'onboardingCompleted': true},
        SetOptions(merge: true),
      );
      // AuthGate streams users/{uid} and transitions automatically to the Dashboard.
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
      body: AnimatedSkyBackground(
        child: SafeArea(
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
                  onPageChanged: (index) =>
                      setState(() => _currentPage = index),
                  itemBuilder: (context, index) {
                    final slide = slides[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Center(
                        child: GlassTile(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 34,
                          ),
                          borderRadius: 28,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 140,
                                height: 140,
                                decoration: BoxDecoration(
                                  gradient: AppColors.primaryGradient,
                                  borderRadius: BorderRadius.circular(38),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.25),
                                      blurRadius: 20,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  slide.icon,
                                  size: 72,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 24),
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
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                slide.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                slide.description,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: AppColors.textSecondary,
                                  height: 1.5,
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
                          : Colors.white.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isFinishing
                        ? null
                        : () {
                            if (isLastPage) {
                              _finishOnboarding();
                            } else {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutCubic,
                              );
                            }
                          },
                    child: _isFinishing
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(isLastPage ? 'เข้าสู่หน้าหลัก' : 'ถัดไป'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
