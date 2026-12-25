import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/auth_gate.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _settleController;
  late final AnimationController _blastController;

  late final Animation<double> _logoFadeIn;
  late final Animation<double> _logoPulse;
  late final Animation<double> _logoShrink;
  late final Animation<double> _logoExpand;
  late final Animation<double> _textFadeIn;
  late final Animation<double> _fadeOut;

  bool _isSettled = false;

  @override
  void initState() {
    super.initState();

    _settleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _blastController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _logoFadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _settleController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );
    _textFadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _settleController,
        curve: const Interval(0.2, 0.7, curve: Curves.easeIn),
      ),
    );
    _logoPulse = TweenSequence([
      TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: 1.08), weight: 50),
      TweenSequenceItem(tween: Tween<double>(begin: 1.08, end: 1.0), weight: 50),
    ]).animate(
      CurvedAnimation(
        parent: _settleController,
        curve: const Interval(0.5, 1.0, curve: Curves.easeInOut),
      ),
    );

    _logoShrink = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(
        parent: _blastController,
        curve: const Interval(0.0, 0.2, curve: Curves.easeOut),
      ),
    );
    _logoExpand = Tween<double>(begin: 1.0, end: 42.0).animate(
      CurvedAnimation(
        parent: _blastController,
        curve: const Interval(0.2, 1.0, curve: Curves.fastOutSlowIn),
      ),
    );
    _fadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _blastController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _settleController.forward();
    _settleController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _isSettled = true);
        Timer(const Duration(milliseconds: 350), () {
          if (mounted) _blastController.forward();
        });
      }
    });

    _blastController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (_, _, _) => const AuthGate(),
            transitionDuration: const Duration(milliseconds: 300),
            transitionsBuilder: (_, animation, _, child) {
              return FadeTransition(opacity: animation, child: child);
            },
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _settleController.dispose();
    _blastController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: Center(
          child: _isSettled
              ? ScaleTransition(
                  scale: _logoExpand,
                  child: FadeTransition(
                    opacity: _fadeOut,
                    child: ScaleTransition(
                      scale: _logoShrink,
                      child: _buildLogo(),
                    ),
                  ),
                )
              : FadeTransition(
                  opacity: _logoFadeIn,
                  child: ScaleTransition(
                    scale: _logoPulse,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildLogo(),
                        const SizedBox(height: 24),
                        FadeTransition(
                          opacity: _textFadeIn,
                          child: const Column(
                            children: [
                              Text(
                                'Project in My Pocket',
                                style: TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'โครงงานในกระเป๋า',
                                style: TextStyle(
                                  fontSize: 15,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 116,
      height: 116,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Icon(
        Icons.school_rounded,
        size: 64,
        color: AppColors.primary,
      ),
    );
  }
}
