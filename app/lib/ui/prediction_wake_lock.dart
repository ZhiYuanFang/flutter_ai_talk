import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// 预测页 / 幼儿娱乐屏幕常亮：各占一个原因，任一仍需要则保持点亮。
class PredictionWakeLock {
  PredictionWakeLock._();

  static var _immersive = false;
  static var _thinking = false;
  static var _babyPlay = false;

  /// 横屏沉浸投屏是否要求常亮。
  static Future<void> setImmersive(bool hold) => _set(immersive: hold);

  /// 语音思考窗是否要求常亮。
  static Future<void> setThinking(bool hold) => _set(thinking: hold);

  /// 幼儿娱乐全屏页是否要求常亮。
  static Future<void> setBabyPlay(bool hold) => _set(babyPlay: hold);

  static Future<void> _set({
    bool? immersive,
    bool? thinking,
    bool? babyPlay,
  }) async {
    if (immersive != null) _immersive = immersive;
    if (thinking != null) _thinking = thinking;
    if (babyPlay != null) _babyPlay = babyPlay;
    if (kIsWeb) return;
    try {
      if (_immersive || _thinking || _babyPlay) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {
      // 平台失败不阻断会话；下次原因变化再试。
    }
  }
}
