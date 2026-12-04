import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/services/auth_service.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

/// Phone number + SMS OTP screen for both Sign-Up and Login.
class PhoneAuthScreen extends StatefulWidget {
  final bool isSignUpMode;

  const PhoneAuthScreen({
    super.key,
    required this.isSignUpMode,
  });

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  bool _codeSent = false;
  bool _isLoading = false;
  String? _verificationId;
  int? _resendToken;
  int _resendCooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  String _formatThaiPhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (digits.startsWith('+')) return digits;
    if (digits.startsWith('0')) {
      return '+66${digits.substring(1)}';
    }
    return '+66$digits';
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _resendCooldown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldown <= 1) {
        timer.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  Future<void> _sendOtp() async {
    final rawPhone = _phoneController.text.trim();
    if (rawPhone.length < 9) {
      showAppSnackBar(context, 'กรุณากรอกเบอร์โทรศัพท์ให้ถูกต้อง', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final formatted = _formatThaiPhone(rawPhone);

    await AuthService.verifyPhoneNumber(
      phoneNumber: formatted,
      forceResendingToken: _resendToken,
      onAutoVerified: (credential) async {
        await _completePhoneSignIn(credential);
      },
      onFailed: (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        showAppSnackBar(
          context,
          e.message ?? 'ส่งรหัส OTP ไม่สำเร็จ (${e.code})',
          isError: true,
        );
      },
      onCodeSent: (verificationId, resendToken) {
        if (!mounted) return;
        setState(() {
          _verificationId = verificationId;
          _resendToken = resendToken;
          _codeSent = true;
          _isLoading = false;
        });
        _startCooldown();
        showAppSnackBar(
          context,
          'ส่งรหัส OTP ไปยัง $formatted แล้ว',
          isSuccess: true,
        );
      },
    );
  }

  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();
    if (_verificationId == null || otp.length < 6) {
      showAppSnackBar(context, 'กรุณากรอกรหัส OTP 6 หลัก', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );
      await _completePhoneSignIn(credential);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showAppSnackBar(
        context,
        e.code == 'invalid-verification-code'
            ? 'รหัส OTP ไม่ถูกต้อง'
            : (e.message ?? 'ยืนยัน OTP ไม่สำเร็จ'),
        isError: true,
      );
    }
  }

  Future<void> _completePhoneSignIn(PhoneAuthCredential credential) async {
    try {
      final result = await AuthService.signInWithPhoneCredential(
        credential: credential,
        isSignUpMode: widget.isSignUpMode,
      );
      if (!mounted) return;

      if (result.status == AuthFlowStatus.alreadyRegistered) {
        showAppSnackBar(
          context,
          'เบอร์โทรนี้มีบัญชีอยู่แล้ว กรุณาเข้าสู่ระบบ',
          isError: true,
        );
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }

      if (result.status == AuthFlowStatus.cancelled &&
          result.errorMessage != null) {
        setState(() => _isLoading = false);
        showAppSnackBar(context, result.errorMessage!, isError: true);
        return;
      }

      // AuthGate at root will route automatically to ProfileSetupWizard / Onboarding / Dashboard.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showAppSnackBar(context, 'เกิดข้อผิดพลาด: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isSignUpMode
        ? 'สมัครด้วยเบอร์โทรศัพท์'
        : 'เข้าสู่ระบบด้วยเบอร์โทร';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(title),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  CupertinoIcons.device_phone_portrait,
                  color: AppColors.primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _codeSent ? 'กรอกรหัส OTP 6 หลัก' : 'ใส่เบอร์โทรศัพท์ของคุณ',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _codeSent
                    ? 'รหัสยืนยันถูกส่งไปที่ ${_formatThaiPhone(_phoneController.text.trim())}'
                    : 'เราจะส่งรหัส OTP ทาง SMS เพื่อยืนยันตัวตนของคุณ',
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              IosCard(
                child: Column(
                  children: [
                    TextField(
                      controller: _phoneController,
                      enabled: !_codeSent && !_isLoading,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'เบอร์โทรศัพท์',
                        hintText: 'เช่น 0812345678',
                        prefixIcon: Icon(CupertinoIcons.phone),
                      ),
                    ),
                    if (_codeSent) ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: _otpController,
                        enabled: !_isLoading,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 8,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'รหัส OTP',
                          hintText: '••••••',
                          counterText: '',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              IosPrimaryButton(
                label: _codeSent ? 'ยืนยันรหัส OTP' : 'ขอรหัส OTP',
                isLoading: _isLoading,
                onPressed: _codeSent ? _verifyOtp : _sendOtp,
              ),
              if (_codeSent) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () => setState(() {
                                _codeSent = false;
                                _otpController.clear();
                              }),
                      child: const Text('เปลี่ยนเบอร์โทร'),
                    ),
                    TextButton(
                      onPressed:
                          (_resendCooldown > 0 || _isLoading) ? null : _sendOtp,
                      child: Text(
                        _resendCooldown > 0
                            ? 'ส่งใหม่ ($_resendCooldownวิ)'
                            : 'ส่งรหัสอีกครั้ง',
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
