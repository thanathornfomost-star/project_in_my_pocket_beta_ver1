import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:project_in_my_pocket_beta_ver1/services/trusted_device_service.dart';

enum AuthFlowStatus {
  /// Existing user with completed profile & onboarding — go straight to dashboard.
  readyForDashboard,

  /// Existing user who already has an account, encountered during Sign-Up flow.
  alreadyRegistered,

  /// User authenticated, but needs email verification first.
  needsEmailVerification,

  /// User authenticated via email login on an untrusted / expired device.
  needsDeviceTrustVerification,

  /// Authenticated user who hasn't completed the profile wizard yet.
  needsProfileSetup,

  /// Profile saved, but hasn't completed role-based onboarding yet.
  needsOnboarding,

  /// User cancelled Google sign-in dialog.
  cancelled,
}

class AuthResult {
  final AuthFlowStatus status;
  final User? user;
  final String? role;
  final String? errorMessage;

  const AuthResult({
    required this.status,
    this.user,
    this.role,
    this.errorMessage,
  });
}

class AuthService {
  AuthService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Web OAuth Client ID from android/app/google-services.json (client_type: 3).
  static const String _googleServerClientId =
      '722574462779-qbeoh901murnan6kbb8n4lgfmggaqpt1.apps.googleusercontent.com';

  static bool _googleInitialized = false;

  static Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: _googleServerClientId,
    );
    _googleInitialized = true;
  }

  static Future<DocumentSnapshot<Map<String, dynamic>>> getUserDoc(
    String uid,
  ) {
    return _firestore.collection('users').doc(uid).get();
  }

  /// Evaluates where an already-signed-in Firebase [User] should go next.
  static Future<AuthResult> evaluateCurrentUser({
    bool checkDeviceTrust = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const AuthResult(status: AuthFlowStatus.cancelled);
    }

    final usesPasswordProvider = user.providerData.any(
      (p) => p.providerId == 'password',
    );

    if (usesPasswordProvider && !user.emailVerified) {
      return AuthResult(
        status: AuthFlowStatus.needsEmailVerification,
        user: user,
      );
    }

    final userDoc = await getUserDoc(user.uid);
    if (!userDoc.exists || userDoc.data() == null) {
      return AuthResult(
        status: AuthFlowStatus.needsProfileSetup,
        user: user,
      );
    }

    final data = userDoc.data()!;
    final role = data['role'] as String?;
    final onboardingCompleted = data['onboardingCompleted'] as bool? ?? true;

    if (role == null || role.isEmpty) {
      return AuthResult(
        status: AuthFlowStatus.needsProfileSetup,
        user: user,
      );
    }

    if (!onboardingCompleted) {
      return AuthResult(
        status: AuthFlowStatus.needsOnboarding,
        user: user,
        role: role,
      );
    }

    if (checkDeviceTrust && usesPasswordProvider) {
      final trusted = await TrustedDeviceService.isDeviceTrusted(user.uid);
      if (!trusted) {
        await TrustedDeviceService.setPendingDeviceTrust(user.uid);
        return AuthResult(
          status: AuthFlowStatus.needsDeviceTrustVerification,
          user: user,
          role: role,
        );
      }
    } else if (usesPasswordProvider) {
      final pending = await TrustedDeviceService.hasPendingDeviceTrust(
        user.uid,
      );
      if (pending) {
        return AuthResult(
          status: AuthFlowStatus.needsDeviceTrustVerification,
          user: user,
          role: role,
        );
      }
    }

    return AuthResult(
      status: AuthFlowStatus.readyForDashboard,
      user: user,
      role: role,
    );
  }

  /// Google Sign-In for both Login and Sign-Up modes.
  ///
  /// When [isSignUpMode] is true and the account already has a profile in
  /// Firestore, signs out and returns [AuthFlowStatus.alreadyRegistered] so the
  /// UI can alert the user and send them to Login.
  static Future<AuthResult> signInWithGoogle({
    required bool isSignUpMode,
  }) async {
    await _ensureGoogleInitialized();

    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        return const AuthResult(
          status: AuthFlowStatus.cancelled,
          errorMessage: 'ไม่สามารถรับ Token จาก Google ได้',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCred = await _auth.signInWithCredential(credential);
      final user = userCred.user;

      if (user == null) {
        return const AuthResult(
          status: AuthFlowStatus.cancelled,
          errorMessage: 'เข้าสู่ระบบด้วย Google ไม่สำเร็จ',
        );
      }

      final userDoc = await getUserDoc(user.uid);
      if (userDoc.exists && userDoc.data() != null) {
        if (isSignUpMode) {
          await signOut();
          return const AuthResult(status: AuthFlowStatus.alreadyRegistered);
        }
        return await evaluateCurrentUser();
      }

      // Brand-new Google user -> proceed to profile setup wizard.
      return AuthResult(
        status: AuthFlowStatus.needsProfileSetup,
        user: user,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return const AuthResult(status: AuthFlowStatus.cancelled);
      }
      return AuthResult(
        status: AuthFlowStatus.cancelled,
        errorMessage: 'เกิดข้อผิดพลาดจาก Google Sign-In: ${e.description ?? e.code.name}',
      );
    }
  }

  /// Creates a new Email/Password account and sends a Firebase verification link.
  static Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      final user = credential.user;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
      }
      return AuthResult(
        status: AuthFlowStatus.needsEmailVerification,
        user: user,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        return const AuthResult(
          status: AuthFlowStatus.alreadyRegistered,
          errorMessage: 'อีเมลนี้ถูกสมัครใช้งานแล้ว กรุณาเข้าสู่ระบบ',
        );
      }
      rethrow;
    }
  }

  /// Signs in with Email & Password and checks email verification + device trust.
  static Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
    return evaluateCurrentUser(checkDeviceTrust: true);
  }

  /// Phone Auth verification wrapper.
  static Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(PhoneAuthCredential credential) onAutoVerified,
    required void Function(FirebaseAuthException error) onFailed,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    int? forceResendingToken,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      forceResendingToken: forceResendingToken,
      verificationCompleted: onAutoVerified,
      verificationFailed: onFailed,
      codeSent: onCodeSent,
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  /// Signs in using a PhoneAuthCredential and checks duplicate vs profile state.
  static Future<AuthResult> signInWithPhoneCredential({
    required PhoneAuthCredential credential,
    required bool isSignUpMode,
  }) async {
    final userCred = await _auth.signInWithCredential(credential);
    final user = userCred.user;
    if (user == null) {
      return const AuthResult(
        status: AuthFlowStatus.cancelled,
        errorMessage: 'ยืนยันเบอร์โทรไม่สำเร็จ',
      );
    }

    final userDoc = await getUserDoc(user.uid);
    if (userDoc.exists && userDoc.data() != null) {
      if (isSignUpMode) {
        await signOut();
        return const AuthResult(status: AuthFlowStatus.alreadyRegistered);
      }
      return await evaluateCurrentUser();
    }

    return AuthResult(
      status: AuthFlowStatus.needsProfileSetup,
      user: user,
    );
  }

  /// Reloads Firebase user to check if verification link has been clicked.
  static Future<bool> reloadAndCheckEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  static Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  /// Sends a Firebase password reset email.
  static Future<void> sendPasswordResetEmail(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  /// Saves completed Step 1–3 profile data to Firestore.
  static Future<void> saveUserProfile({
    required User user,
    required String fullName,
    required String nickname,
    required String role,
    required String school,
    required String province,
    String? level,
    String? subject,
    List<String>? teachingGrades,
  }) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final email = user.email ?? '';
    final phone = user.phoneNumber ?? '';
    final fallbackUsername = nickname.trim().isNotEmpty
        ? nickname.trim()
        : (email.isNotEmpty ? email.split('@').first : phone);

    final userData = <String, dynamic>{
      'uid': user.uid,
      'name': fullName.trim(),
      'nickname': nickname.trim(),
      'username': fallbackUsername,
      'email': email,
      'phone': phone,
      'role': role,
      'school': school.trim(),
      'schoolName': school.trim(), // Compatibility with existing v1 ProfileScreen
      'province': province.trim(),
      'avatarEmoji': role == 'teacher' ? '🧑‍🏫' : '🧑‍🎓',
      'onboardingCompleted': false,
      'createdAt': FieldValue.serverTimestamp(),
      if (role == 'student') ...{
        'level': level,
      } else ...{
        'subject': subject?.trim() ?? '',
        'teachingGrades': teachingGrades ?? <String>[],
      },
    };

    await docRef.set(userData, SetOptions(merge: true));
  }

  static Future<void> markOnboardingCompleted(String uid) async {
    await _firestore.collection('users').doc(uid).set(
      {'onboardingCompleted': true},
      SetOptions(merge: true),
    );
  }

  static Future<void> signOut() async {
    await TrustedDeviceService.clearPendingDeviceTrust();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Ignore if Google Sign-In wasn't initialized or used in this session.
    }
    await _auth.signOut();
  }
}
