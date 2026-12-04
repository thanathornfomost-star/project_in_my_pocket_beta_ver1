import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/advisor_dashboard_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/auth/email_verification_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/auth/profile_setup_wizard_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/auth/role_onboarding_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/login_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/student/dashboard_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/services/trusted_device_service.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScaffold();
        }

        final user = snapshot.data;
        if (user == null) {
          return const LoginScreen();
        }

        return RoleBasedRedirect(user: user);
      },
    );
  }
}

class RoleBasedRedirect extends StatefulWidget {
  final User user;

  const RoleBasedRedirect({super.key, required this.user});

  @override
  State<RoleBasedRedirect> createState() => _RoleBasedRedirectState();
}

class _RoleBasedRedirectState extends State<RoleBasedRedirect> {
  int _trustRefreshTick = 0;

  void _refreshGate() {
    if (mounted) {
      setState(() => _trustRefreshTick++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final usesPassword = user.providerData.any(
      (p) => p.providerId == 'password',
    );

    if (usesPassword && !user.emailVerified) {
      return EmailVerificationScreen(
        isDeviceTrustGate: false,
        onVerified: _refreshGate,
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScaffold();
        }

        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      CupertinoIcons.exclamationmark_triangle,
                      size: 48,
                      color: AppColors.danger,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'ไม่สามารถโหลดข้อมูลผู้ใช้ได้',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    IosPrimaryButton(
                      label: 'ลองอีกครั้ง',
                      onPressed: _refreshGate,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final doc = snapshot.data;
        final data = doc?.data();
        if (doc == null || !doc.exists || data == null) {
          return ProfileSetupWizardScreen(user: user);
        }

        final role = data['role'] as String?;
        if (role == null || role.isEmpty) {
          return ProfileSetupWizardScreen(user: user);
        }

        final onboardingCompleted = data['onboardingCompleted'] as bool? ?? true;
        if (!onboardingCompleted) {
          final nickname =
              (data['nickname'] as String?)?.trim().isNotEmpty == true
                  ? data['nickname'] as String
                  : (data['name'] as String? ?? '');
          return RoleOnboardingScreen(
            uid: user.uid,
            role: role,
            nickname: nickname,
          );
        }

        return FutureBuilder<bool>(
          key: ValueKey('trust_${user.uid}_$_trustRefreshTick'),
          future: TrustedDeviceService.hasPendingDeviceTrust(user.uid),
          builder: (context, trustSnapshot) {
            if (trustSnapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingScaffold();
            }

            final pendingTrust = trustSnapshot.data ?? false;
            if (usesPassword && pendingTrust) {
              return EmailVerificationScreen(
                isDeviceTrustGate: true,
                onVerified: _refreshGate,
              );
            }

            if (role == 'teacher') {
              return const AdvisorDashboardScreen();
            }
            return const DashboardScreen();
          },
        );
      },
    );
  }
}

class _LoadingScaffold extends StatelessWidget {
  const _LoadingScaffold();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: CupertinoActivityIndicator(radius: 14),
      ),
    );
  }
}
