import 'package:material_ui/material_ui.dart';

class SmoothPageTransitionsBuilder extends PageTransitionsBuilder {
  const SmoothPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _buildSmoothPageTransition(animation, secondaryAnimation, child);
  }
}

/// อนิเมชันเปิดหน้าใหม่: หน้าใหม่เลื่อนเข้าจากขวา หน้าเดิมเลื่อนหายไปทางซ้าย + เฟด
Route<T> smoothPageRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 340),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return _buildSmoothPageTransition(animation, secondaryAnimation, child);
    },
  );
}

Widget _buildSmoothPageTransition(
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final inCurve = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  final outCurve = CurvedAnimation(
    parent: secondaryAnimation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  final exitOffset = Tween<Offset>(
    begin: Offset.zero,
    end: const Offset(-0.35, 0),
  ).animate(outCurve);
  final exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(outCurve);
  final enterOffset = Tween<Offset>(
    begin: const Offset(0.28, 0),
    end: Offset.zero,
  ).animate(inCurve);

  return SlideTransition(
    position: exitOffset,
    child: FadeTransition(
      opacity: exitOpacity,
      child: SlideTransition(
        position: enterOffset,
        child: FadeTransition(opacity: inCurve, child: child),
      ),
    ),
  );
}

/// อนิเมชันสลับแท็บทั่วไป (เฟด + เลื่อนขึ้นเบาๆ)
Widget smoothTabTransitionBuilder(Widget child, Animation<double> animation) {
  final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
  return FadeTransition(
    opacity: curved,
    child: SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.03),
        end: Offset.zero,
      ).animate(curved),
      child: child,
    ),
  );
}

/// อนิเมชันสลับแท็บแบบเลื่อนหาย (หน้าเก่าเลื่อนหายไปทางซ้าย + เฟดออก, หน้าใหม่เลื่อนเข้าจากขวา + เฟดเข้า)
Widget smoothSlideAwayTabTransition(
  Widget child,
  Animation<double> animation,
  Key activeKey,
) {
  final isIncoming = child.key == activeKey;
  final curved = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  final offsetTween = isIncoming
      ? Tween<Offset>(begin: const Offset(0.22, 0), end: Offset.zero)
      : Tween<Offset>(begin: const Offset(-0.22, 0), end: Offset.zero);

  return FadeTransition(
    opacity: curved,
    child: SlideTransition(position: offsetTween.animate(curved), child: child),
  );
}
