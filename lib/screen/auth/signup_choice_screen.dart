import 'package:firebase_auth/firebase_auth.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/auth/phone_auth_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/services/auth_service.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

/// Duolingo-style crisp white pop-up screen asking how the user wants to sign up.
class SignupChoiceScreen extends StatefulWidget {
  const SignupChoiceScreen({super.key});

  /// Opens [SignupChoiceScreen] with an upward white reveal animation.
  static Route<void> route() {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 360),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, _, _) => const SignupChoiceScreen(),
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.12),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<SignupChoiceScreen> createState() => _SignupChoiceScreenState();
}

class _SignupChoiceScreenState extends State<SignupChoiceScreen> {
  bool _isGoogleLoading = false;

  Future<void> _handleGoogleSignUp() async {
    setState(() => _isGoogleLoading = true);
    try {
      final result = await AuthService.signInWithGoogle(isSignUpMode: true);
      if (!mounted) return;

      if (result.status == AuthFlowStatus.alreadyRegistered) {
        showAppSnackBar(
          context,
          'บัญชี Google นี้สมัครสมาชิกไปแล้ว กรุณาเข้าสู่ระบบ',
          isError: true,
        );
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }

      if (result.status == AuthFlowStatus.needsProfileSetup) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }

      if (result.errorMessage != null) {
        showAppSnackBar(context, result.errorMessage!, isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, 'เกิดข้อผิดพลาด: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed:
                        _isGoogleLoading ? null : () => Navigator.pop(context),
                    icon: const Icon(
                      CupertinoIcons.xmark,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'บัญชีใหม่',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.school_rounded,
                  color: AppColors.primary,
                  size: 36,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'คุณต้องการสมัครบัญชีใหม่ใช่ไหม?',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.6,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'เลือกวิธีที่สะดวกเพื่อสร้างบัญชีและเริ่มต้นทำโครงงานของคุณ',
                style: TextStyle(
                  fontSize: 15.5,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 32),

              _SignupOptionCard(
                icon: Icons.g_mobiledata_rounded,
                iconBg: const Color(0xFFFFF1F0),
                iconColor: const Color(0xFFDB4437),
                title: 'สมัครด้วย Google',
                subtitle: 'รวดเร็วด้วยบัญชี Google ของคุณ',
                isLoading: _isGoogleLoading,
                onTap: _isGoogleLoading ? null : _handleGoogleSignUp,
              ),
              const SizedBox(height: 14),
              _SignupOptionCard(
                icon: CupertinoIcons.mail_solid,
                iconBg: AppColors.primarySoft,
                iconColor: AppColors.primary,
                title: 'สมัครด้วยอีเมล',
                subtitle: 'ใช้อีเมลและรหัสผ่าน พร้อมยืนยันตัวตน',
                onTap: _isGoogleLoading
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EmailSignUpScreen(),
                          ),
                        );
                      },
              ),
              const SizedBox(height: 14),
              _SignupOptionCard(
                icon: CupertinoIcons.phone_fill,
                iconBg: const Color(0xFFEAFBF0),
                iconColor: AppColors.success,
                title: 'สมัครด้วยเบอร์โทร',
                subtitle: 'ยืนยันตัวตนผ่านรหัส OTP ทาง SMS',
                onTap: _isGoogleLoading
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const PhoneAuthScreen(isSignUpMode: true),
                          ),
                        );
                      },
              ),
              const Spacer(),
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'มีบัญชีอยู่แล้ว? ',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 15,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('เข้าสู่ระบบ'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignupOptionCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool isLoading;

  const _SignupOptionCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return IosCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (isLoading)
            const CupertinoActivityIndicator()
          else
            const Icon(
              CupertinoIcons.chevron_right,
              color: AppColors.textMuted,
              size: 18,
            ),
        ],
      ),
    );
  }
}

/// Email + Password registration step (triggers Firebase email verification).
class EmailSignUpScreen extends StatefulWidget {
  const EmailSignUpScreen({super.key});

  @override
  State<EmailSignUpScreen> createState() => _EmailSignUpScreenState();
}

class _EmailSignUpScreenState extends State<EmailSignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedTerms = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_acceptedTerms) {
      showAppSnackBar(
        context,
        'กรุณายอมรับเงื่อนไขการใช้งานก่อนดำเนินการต่อ',
        isError: true,
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final result = await AuthService.signUpWithEmail(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;

      if (result.status == AuthFlowStatus.alreadyRegistered) {
        showAppSnackBar(
          context,
          'อีเมลนี้ถูกสมัครไปแล้ว กรุณาเข้าสู่ระบบ',
          isError: true,
        );
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }

      // AuthGate will now display EmailVerificationScreen automatically.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String message = 'เกิดข้อผิดพลาดในการสมัครสมาชิก';
      if (e.code == 'weak-password') {
        message = 'รหัสผ่านต้องมีความปลอดภัยมากกว่านี้ (อย่างน้อย 6 ตัวอักษร)';
      } else if (e.code == 'invalid-email') {
        message = 'รูปแบบอีเมลไม่ถูกต้อง';
      } else if (e.code == 'email-already-in-use') {
        message = 'อีเมลนี้ถูกสมัครไปแล้ว กรุณาเข้าสู่ระบบ';
      }
      showAppSnackBar(context, message, isError: true);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, 'เกิดข้อผิดพลาด: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('สมัครด้วยอีเมล'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'สร้างบัญชีด้วยอีเมล',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'ระบบจะส่งลิงก์ยืนยันตัวตนไปยังอีเมลนี้หลังกดถัดไป',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                IosCard(
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'อีเมล',
                          prefixIcon: Icon(CupertinoIcons.mail),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'กรุณากรอกอีเมล';
                          }
                          if (!RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$')
                              .hasMatch(value.trim())) {
                            return 'รูปแบบอีเมลไม่ถูกต้อง';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'รหัสผ่าน',
                          prefixIcon: const Icon(CupertinoIcons.lock),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? CupertinoIcons.eye
                                  : CupertinoIcons.eye_slash,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'กรุณากรอกรหัสผ่าน';
                          }
                          if (value.length < 6) {
                            return 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _confirmController,
                        obscureText: _obscureConfirm,
                        decoration: InputDecoration(
                          labelText: 'ยืนยันรหัสผ่าน',
                          prefixIcon: const Icon(CupertinoIcons.lock_shield),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirm
                                  ? CupertinoIcons.eye
                                  : CupertinoIcons.eye_slash,
                            ),
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value != _passwordController.text) {
                            return 'รหัสผ่านไม่ตรงกัน';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    CupertinoCheckbox(
                      value: _acceptedTerms,
                      activeColor: AppColors.primary,
                      onChanged: (v) =>
                          setState(() => _acceptedTerms = v ?? false),
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'ฉันยอมรับเงื่อนไขการใช้งานและนโยบายความเป็นส่วนตัว',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                IosPrimaryButton(
                  label: 'ส่งลิงก์ยืนยันอีเมล',
                  isLoading: _isLoading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
