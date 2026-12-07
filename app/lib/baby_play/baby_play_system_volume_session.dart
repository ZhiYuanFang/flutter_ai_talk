import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';

import 'baby_play_models.dart';

/// 按曲相对抬升系统音量；切曲先还原再按新 Δ 抬。
///
/// iOS / Android 同一实现。管理页试听与娱乐页共用单例。
/// UI 订阅 [volume] / [appliedDelta]，勿再直接 [FlutterVolumeController.addListener]。
class BabyPlaySystemVolumeSession {
  BabyPlaySystemVolumeSession._();

  static final instance = BabyPlaySystemVolumeSession._();

  /// 当前系统媒体音量 0～1（listener + 主动读写刷新）。
  final ValueNotifier<double> volume = ValueNotifier<double>(0);

  /// 本窗口已成功写入的抬升 Δ；未抬升或已还原为 0。
  final ValueNotifier<double> appliedDelta = ValueNotifier<double>(0);

  var _boosted = false;
  var _userTouched = false;
  var _ignoreSelf = false;
  double? _v0;
  double _appliedDelta = 0;
  StreamSubscription<double>? _sub;

  bool get isBoosted => _boosted;

  void _log(String message) {
    if (!kDebugMode) return;
    debugPrint('[BabyPlayVol] $message');
  }

  void _publishVolume(double v) {
    if ((volume.value - v).abs() < 0.0005) return;
    volume.value = v.clamp(0.0, 1.0);
  }

  void _publishAppliedDelta(double d) {
    final next = babyPlayClampSystemVolumeBoost(d);
    if ((appliedDelta.value - next).abs() < 0.0005) return;
    appliedDelta.value = next;
  }

  Future<void> ensureListening() async {
    if (_sub != null) return;
    try {
      await FlutterVolumeController.updateShowSystemUI(false);
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await FlutterVolumeController.setAndroidAudioStream(
          stream: AudioStream.music,
        );
      }
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        await FlutterVolumeController.setIOSAudioSessionCategory(
          category: AudioSessionCategory.playback,
        );
      }
    } catch (e, st) {
      _log('ensureListening setup failed: $e\n$st');
    }
    _sub = FlutterVolumeController.addListener(
      (v) {
        _publishVolume(v);
        if (_ignoreSelf) {
          _ignoreSelf = false;
          return;
        }
        if (_boosted) {
          _userTouched = true;
        }
      },
      emitOnStart: false,
    );
    await refreshVolume();
  }

  Future<void> refreshVolume() async {
    try {
      final v = await FlutterVolumeController.getVolume(
        stream: AudioStream.music,
      );
      if (v != null) _publishVolume(v);
    } catch (e, st) {
      _log('getVolume failed: $e\n$st');
    }
  }

  /// 按当前曲 Δ 应用：先还原（若需要），再抬升。
  Future<void> applyForTrack(double boostDelta) async {
    await ensureListening();
    final delta = babyPlayClampSystemVolumeBoost(boostDelta);
    if (_boosted &&
        !_userTouched &&
        (delta - _appliedDelta).abs() < 0.001) {
      await refreshVolume();
      return;
    }

    await restoreIfNeeded();
    if (delta <= 0) {
      _publishAppliedDelta(0);
      await refreshVolume();
      return;
    }

    double? current;
    try {
      current = await FlutterVolumeController.getVolume(
        stream: AudioStream.music,
      );
    } catch (e, st) {
      _log('applyForTrack getVolume failed: $e\n$st');
      return;
    }
    if (current == null) {
      _log('applyForTrack getVolume returned null');
      return;
    }
    _publishVolume(current);

    final target = (current + delta).clamp(0.0, 1.0);
    if ((target - current).abs() < 0.01) {
      // 已近满格：不假装 _boosted；HUD 仍显示真实音量。
      _log(
        'applyForTrack skipped (near max): current=$current delta=$delta',
      );
      _publishAppliedDelta(0);
      return;
    }

    _v0 = current;
    _userTouched = false;
    _appliedDelta = delta;
    _ignoreSelf = true;
    try {
      await FlutterVolumeController.setVolume(
        target,
        stream: AudioStream.music,
      );
      _boosted = true;
      _publishVolume(target);
      _publishAppliedDelta(delta);
      _log('applyForTrack ok: $current → $target (Δ=$delta)');
    } catch (e, st) {
      _log('applyForTrack setVolume failed: $e\n$st');
      _ignoreSelf = false;
      _v0 = null;
      _appliedDelta = 0;
      _boosted = false;
      _publishAppliedDelta(0);
    }
  }

  Future<void> onNonRecordPlaybackOrStop() => restoreIfNeeded();

  Future<void> restoreIfNeeded() async {
    if (!_boosted) {
      _appliedDelta = 0;
      _publishAppliedDelta(0);
      return;
    }
    final v0 = _v0;
    final touched = _userTouched;
    _boosted = false;
    _userTouched = false;
    _v0 = null;
    _appliedDelta = 0;
    _publishAppliedDelta(0);
    if (touched || v0 == null) {
      _log('restore skipped (touched=$touched v0=$v0)');
      await refreshVolume();
      return;
    }
    _ignoreSelf = true;
    try {
      await FlutterVolumeController.setVolume(
        v0,
        stream: AudioStream.music,
      );
      _publishVolume(v0);
      _log('restore ok → $v0');
    } catch (e, st) {
      _log('restore setVolume failed: $e\n$st');
      _ignoreSelf = false;
    }
  }

  Future<void> disposeListener() async {
    await restoreIfNeeded();
    FlutterVolumeController.removeListener();
    _sub = null;
  }
}
