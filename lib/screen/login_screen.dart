import 'package:firebase_auth/firebase_auth.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/auth/phone_auth_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/auth/signup_choice_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/services/auth_service.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _showPassword = false;
  bool _isEmailLoading = false;
  bool _isGoogleLoading = false;

  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  bool get _isBusy => _isEmailLoading || _isGoogleLoading;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleEmailLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showAppSnackBar(context, 'กรุณากรอกอีเมลและรหัสผ่าน', isError: true);
      return;
    }

    setState(() => _isEmailLoading = true);
    try {
      await AuthService.signInWithEmail(email: email, password: password);
      // AuthGate reacts automatically and routes to Verification / Trust / Dashboard.
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String message = 'เกิดข้อผิดพลาดในการเข้าสู่ระบบ';
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        message = 'อีเมลหรือรหัสผ่านไม่ถูกต้อง';
      } else if (e.code == 'invalid-email') {
        message = 'รูปแบบอีเมลไม่ถูกต้อง';
      } else if (e.code == 'too-many-requests') {
        message = 'ลองเข้าสู่ระบบหลายครั้งเกินไป กรุณารอสักครู่';
      }
      showAppSnackBar(context, message, isError: true);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, 'เกิดข้อผิดพลาด: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isEmailLoading = false);
    }
  }

  Future<void> _handleGoogleLogin() async {
    setState(() => _isGoogleLoading = true);
    try {
      final result = await AuthService.signInWithGoogle(isSignUpMode: false);
      if (!mounted) return;
      if (result.status == AuthFlowStatus.cancelled &&
          result.errorMessage != null) {
        showAppSnackBar(context, result.errorMessage!, isError: true);
      }
      // If existing user -> AuthGate opens Dashboard immediately (no welcome-back screen).
      // If brand-new Google user -> AuthGate opens ProfileSetupWizardScreen.
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, 'เกิดข้อผิดพลาด: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final resetEmailController = TextEditingController(
      text: _emailController.text.trim(),
    );

    final sent = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('รีเซ็ตรหัสผ่าน'),
        content: Column(
          children: [
            const SizedBox(height: 8),
            const Text('กรอกอีเมลที่ใช้สมัคร เพื่อรับลิงก์ตั้งรหัสผ่านใหม่'),
            const SizedBox(height: 12),
            CupertinoTextField(
              controller: resetEmailController,
              placeholder: 'example@email.com',
              keyboardType: TextInputType.emailAddress,
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ส่งลิงก์'),
          ),
        ],
      ),
    );

    if (sent != true) return;
    final email = resetEmailController.text.trim();
    if (email.isEmpty) {
      if (mounted) {
        showAppSnackBar(context, 'กรุณากรอกอีเมล', isError: true);
      }
      return;
    }

    try {
      await AuthService.sendPasswordResetEmail(email);
      if (!mounted) return;
      showAppSnackBar(
        context,
        'ส่งลิงก์รีเซ็ตรหัสผ่านไปยัง $email แล้ว',
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, 'ไม่สามารถส่งอีเมลรีเซ็ตได้: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Project in My Pocket',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.4,
                              ),
                            ),
                            Text(
                              'โครงงานในกระเป๋า',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'เข้าสู่ระบบ',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'ลงชื่อเข้าใช้เพื่อจัดการและติดตามโครงงานของคุณต่อ',
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 22),

                  IosCard(
                    child: Column(
                      children: [
                        TextField(
                          controller: _emailController,
                          enabled: !_isBusy,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'อีเมล',
                            prefixIcon: Icon(CupertinoIcons.mail),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _passwordController,
                          enabled: !_isBusy,
                          obscureText: !_showPassword,
                          onSubmitted: (_) => _handleEmailLogin(),
                          decoration: InputDecoration(
                            labelText: 'รหัสผ่าน',
                            prefixIcon: const Icon(CupertinoIcons.lock),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _showPassword
                                    ? CupertinoIcons.eye_slash
                                    : CupertinoIcons.eye,
                              ),
                              onPressed: () => setState(
                                () => _showPassword = !_showPassword,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isBusy ? null : _showForgotPasswordDialog,
                            child: const Text('ลืมรหัสผ่าน?'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        IosPrimaryButton(
                          label: 'เข้าสู่ระบบ',
                          isLoading: _isEmailLoading,
                          onPressed: _isBusy ? null : _handleEmailLogin,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.border)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'หรือดำเนินการต่อด้วย',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: AppColors.border)),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Google Login (existing users go straight to Dashboard)
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: _isBusy ? null : _handleGoogleLogin,
                      child: _isGoogleLoading
                          ? const CupertinoActivityIndicator()
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.g_mobiledata_rounded,
                                  size: 28,
                                  color: Color(0xFFDB4437),
                                ),
                                SizedBox(width: 8),
                                Text('เข้าสู่ระบบด้วย Google'),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Phone OTP Login
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: _isBusy
                          ? null
                          : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const PhoneAuthScreen(isSignUpMode: false),
                                ),
                              );
                            },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            CupertinoIcons.phone_fill,
                            size: 20,
                            color: AppColors.success,
                          ),
                          SizedBox(width: 10),
                          Text('เข้าสู่ระบบด้วยเบอร์โทร (OTP)'),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'ยังไม่มีบัญชีใช่ไหม? ',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      TextButton(
                        onPressed: _isBusy
                            ? null
                            : () {
                                Navigator.push(
                                  context,
                                  SignupChoiceScreen.route(),
                                );
                              },
                        child: const Text('สมัครสมาชิก'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
