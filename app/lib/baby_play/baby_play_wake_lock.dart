import '../ui/prediction_wake_lock.dart';

/// 幼儿娱乐页常亮：委托 [PredictionWakeLock.setBabyPlay]，避免与预测页互斥踩踏。
abstract final class BabyPlayWakeLock {
  static Future<void> setHold(bool hold) =>
      PredictionWakeLock.setBabyPlay(hold);
}
