import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/advisor/advisor_dashboard_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/auth/profile_setup_wizard_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/auth/role_onboarding_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/login_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/student/dashboard_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScaffold();
        }
        final user = snapshot.data;
        if (user == null) {
          OneSignal.logout();
          return const LoginScreen();
        }
        OneSignal.login(user.uid);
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
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScaffold();
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: AnimatedSkyBackground(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: GlassTile(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 48,
                          color: AppColors.danger,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'ไม่สามารถโหลดข้อมูลผู้ใช้ได้',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () => setState(() {}),
                          child: const Text('ลองอีกครั้ง'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => FirebaseAuth.instance.signOut(),
                          child: const Text('กลับไปหน้าเข้าสู่ระบบ'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final doc = snapshot.data;
        final data = doc?.data();

        // User exists in Auth but hasn't finished the profile setup wizard yet.
        if (doc == null || !doc.exists || data == null) {
          return ProfileSetupWizardScreen(user: widget.user);
        }

        final role = data['role'] as String?;
        if (role == null || role.isEmpty) {
          return ProfileSetupWizardScreen(user: widget.user);
        }

        // Show role-specific onboarding once for newly created accounts.
        final onboardingCompleted =
            data['onboardingCompleted'] as bool? ?? true;
        if (!onboardingCompleted) {
          final nickname =
              (data['nickname'] as String?)?.trim().isNotEmpty == true
                  ? data['nickname'] as String
                  : (data['name'] as String? ?? '');
          return RoleOnboardingScreen(
            uid: widget.user.uid,
            role: role,
            nickname: nickname,
          );
        }

        if (role == 'teacher') {
          return const AdvisorDashboardScreen();
        }
        return const DashboardScreen();
      },
    );
  }
}

class _LoadingScaffold extends StatelessWidget {
  const _LoadingScaffold();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: AnimatedSkyBackground(
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
    );
  }
}
