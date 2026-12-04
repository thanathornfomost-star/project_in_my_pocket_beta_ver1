import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/services/auth_service.dart';
import 'package:project_in_my_pocket_beta_ver1/services/trusted_device_service.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

/// Handles two verification gates in Phase 1 (Firebase Native):
/// 1. [isDeviceTrustGate] == false: Email verification link check for new sign-ups.
/// 2. [isDeviceTrustGate] == true: Trusted device confirmation on email login
///    (30 days vs permanent; ready to plug in 6-digit email OTP in Phase 2).
class EmailVerificationScreen extends StatefulWidget {
  final bool isDeviceTrustGate;
  final VoidCallback? onVerified;

  const EmailVerificationScreen({
    super.key,
    this.isDeviceTrustGate = false,
    this.onVerified,
  });

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _isChecking = false;
  bool _isResending = false;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;
  TrustDurationOption _selectedTrust = TrustDurationOption.thirtyDays;

  @override
  void initState() {
    super.initState();
    if (!widget.isDeviceTrustGate) {
      _startCooldown(30);
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() => _resendCooldown = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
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

  Future<void> _handleCheckVerification() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isChecking = true);
    try {
      if (widget.isDeviceTrustGate) {
        await TrustedDeviceService.markTrusted(
          uid: user.uid,
          option: _selectedTrust,
        );
        if (!mounted) return;
        widget.onVerified?.call();
        return;
      }

      final verified = await AuthService.reloadAndCheckEmailVerified();
      if (!mounted) return;

      if (verified) {
        await TrustedDeviceService.markTrusted(
          uid: user.uid,
          option: _selectedTrust,
        );
        if (!mounted) return;
        showAppSnackBar(
          context,
          'ยืนยันอีเมลสำเร็จแล้ว!',
          isSuccess: true,
        );
        widget.onVerified?.call();
      } else {
        showAppSnackBar(
          context,
          'ยังไม่พบการยืนยันอีเมล กรุณากดลิงก์ในกล่องจดหมายก่อน',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, 'เกิดข้อผิดพลาด: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _handleResendEmail() async {
    if (_resendCooldown > 0 || _isResending) return;
    setState(() => _isResending = true);
    try {
      await AuthService.resendVerificationEmail();
      if (!mounted) return;
      _startCooldown(60);
      showAppSnackBar(
        context,
        'ส่งลิงก์ยืนยันไปยังอีเมลของคุณอีกครั้งแล้ว',
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'ส่งอีเมลไม่สำเร็จ กรุณารอสักครู่แล้วลองใหม่',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  Future<void> _handleCancelAndSignOut() async {
    await AuthService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = FirebaseAuth.instance.currentUser?.email ?? '';
    final isTrustGate = widget.isDeviceTrustGate;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: _handleCancelAndSignOut,
        ),
        title: Text(isTrustGate ? 'ยืนยันอุปกรณ์นี้' : 'ยืนยันอีเมลของคุณ'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Icon(
                  isTrustGate
                      ? CupertinoIcons.shield_lefthalf_fill
                      : CupertinoIcons.mail_solid,
                  color: AppColors.primary,
                  size: 42,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                isTrustGate
                    ? 'ตรวจพบการเข้าสู่ระบบใหม่'
                    : 'กรุณาตรวจสอบกล่องจดหมาย',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isTrustGate
                    ? 'บัญชี $userEmail ต้องยืนยันความน่าเชื่อถือของเครื่องนี้ก่อนเข้าใช้งาน'
                    : 'เราได้ส่งลิงก์ยืนยันตัวตนไปที่\n$userEmail\nกดลิงก์ในอีเมลแล้วกลับมาแตะปุ่มด้านล่าง',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),

              // Trusted Device Selector
              IosCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'การจดจำเครื่องนี้',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'เปิดแอปครั้งถัดไปจะยังคงล็อกอินค้างไว้ให้ตามปกติ',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _TrustOptionTile(
                      title: 'เชื่อถือเครื่องนี้ 30 วัน',
                      subtitle:
                          'หากล็อกเอาต์หลังครบ 30 วัน จะต้องยืนยันตัวตนใหม่อีกครั้ง',
                      selected: _selectedTrust == TrustDurationOption.thirtyDays,
                      onTap: () => setState(
                        () => _selectedTrust = TrustDurationOption.thirtyDays,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _TrustOptionTile(
                      title: 'เชื่อถือเครื่องนี้ถาวร',
                      subtitle:
                          'จดจำเครื่องนี้ไว้ตลอดไปจนกว่าจะถอนสิทธิ์หรือเปลี่ยนเครื่อง',
                      selected: _selectedTrust == TrustDurationOption.permanent,
                      onTap: () => setState(
                        () => _selectedTrust = TrustDurationOption.permanent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              IosPrimaryButton(
                label: isTrustGate
                    ? 'ยืนยันและเข้าใช้งาน'
                    : 'ฉันยืนยันอีเมลแล้ว',
                isLoading: _isChecking,
                onPressed: _handleCheckVerification,
              ),
              if (!isTrustGate) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed:
                        (_resendCooldown > 0 || _isResending)
                            ? null
                            : _handleResendEmail,
                    child: Text(
                      _resendCooldown > 0
                          ? 'ส่งลิงก์อีกครั้งใน $_resendCooldown วินาที'
                          : 'ส่งลิงก์ยืนยันอีกครั้ง',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextButton(
                onPressed: _handleCancelAndSignOut,
                child: const Text('กลับไปหน้าเข้าสู่ระบบ'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrustOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _TrustOptionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.fieldFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected
                  ? CupertinoIcons.check_mark_circled_solid
                  : CupertinoIcons.circle,
              color: selected ? AppColors.primary : AppColors.textMuted,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color:
                          selected ? AppColors.primaryDark : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
