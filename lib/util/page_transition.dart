import 'package:material_ui/material_ui.dart';

/// อนิเมชันเปิดหน้าใหม่: หน้าใหม่เลื่อนเข้าจากขวา หน้าเดิมเลื่อนหายไปทางซ้าย + เฟด
Route<T> smoothPageRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 340),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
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

      // หน้านี้กำลังจะถูกหน้าใหม่ทับ → เลื่อนหายไปทางซ้าย + เฟดออก
      final exitOffset = Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.35, 0),
      ).animate(outCurve);
      final exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(outCurve);

      // หน้าใหม่เลื่อนเข้าจากขวา + เฟดเข้า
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
    },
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
