import 'package:flutter/services.dart';

class AppSound {
  /// เสียงคลิกเบาๆ + สั่นนิดหน่อยตอนกดปุ่ม
  static void tap() {
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.lightImpact();
  }

  /// เสียง/แรงสั่นตอนกดบันทึก ส่งข้อความ หรือทำรายการสำเร็จ
  static void success() {
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.mediumImpact();
  }
}
