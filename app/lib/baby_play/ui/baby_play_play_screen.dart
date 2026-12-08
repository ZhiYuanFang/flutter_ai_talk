import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../ui/widgets/app_toast.dart';
import '../baby_play_contrast.dart';
import '../baby_play_files.dart';
import '../baby_play_library.dart';
import '../baby_play_models.dart';
import '../baby_play_provider.dart';
import '../baby_play_store.dart';
import '../baby_play_system_volume_session.dart';
import '../baby_play_volume.dart';
import '../baby_play_wake_lock.dart';
import 'baby_play_status_orb.dart';
import 'baby_play_wave_bars.dart';

enum _PlayPhase { idle, loading, playing, pausedReady }

/// 幼儿娱乐全屏页：色块 + 跟手球 + 松手播停 + 圆钮/波形。
class BabyPlayPlayScreen extends ConsumerStatefulWidget {
  const BabyPlayPlayScreen({super.key});

  @override
  ConsumerState<BabyPlayPlayScreen> createState() => _BabyPlayPlayScreenState();
}

class _BabyPlayPlayScreenState extends ConsumerState<BabyPlayPlayScreen>
    with WidgetsBindingObserver {
  final _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;

  BabyPlayTrack? _current;
  var _phase = _PlayPhase.idle;
  var _busy = false;
  Offset? _finger;
  DateTime? _firstBackAt;
  Timer? _idleTimer;
  var _wakeHeld = true;

  static const _backWindow = Duration(seconds: 2);
  static const _ballRadius = 36.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(BabyPlayWakeLock.setHold(true));
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
    unawaited(BabyPlaySystemVolumeSession.instance.ensureListening());
    _completeSub = _player.onPlayerComplete.listen((_) {
      unawaited(_onNaturalComplete());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _armIdleTimer();
    });
  }

  String _volumeHudLabel() {
    final session = BabyPlaySystemVolumeSession.instance;
    final pct = (session.volume.value * 100).round();
    final delta = _current == null
        ? 0.0
        : babyPlaySystemVolumeBoostFor(_current!);
    if (delta < 0.005) return '音量 $pct%';
    return '音量 $pct% · +${(delta * 100).round()}%';
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_completeSub?.cancel());
    unawaited(_player.dispose());
    unawaited(BabyPlaySystemVolumeSession.instance.restoreIfNeeded());
    unawaited(BabyPlayWakeLock.setHold(false));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  void _armIdleTimer() {
    _idleTimer?.cancel();
    final prefs = ref.read(babyPlayPreferencesProvider).asData?.value;
    final timeout =
        (prefs?.idlePolicy ?? kBabyPlayDefaultIdlePolicy).idleTimeout;
    if (timeout == null) {
      if (!_wakeHeld) {
        _wakeHeld = true;
        unawaited(BabyPlayWakeLock.setHold(true));
      }
      return;
    }
    _idleTimer = Timer(timeout, () {
      if (!mounted) return;
      _wakeHeld = false;
      unawaited(BabyPlayWakeLock.setHold(false));
    });
  }

  void _onUserActivity() {
    if (!_wakeHeld) {
      _wakeHeld = true;
      unawaited(BabyPlayWakeLock.setHold(true));
    }
    _armIdleTimer();
  }

  Future<void> _syncSystemVolumeFor(BabyPlayTrack track) async {
    await BabyPlaySystemVolumeSession.instance.applyForTrack(
      babyPlaySystemVolumeBoostFor(track),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_phase == _PlayPhase.playing) {
        unawaited(_stopToNextPaused());
      }
    }
  }

  List<BabyPlayTrack> _enabled(BabyPlayPreferences prefs) =>
      BabyPlayLibrary.enabledTracks(
        disabledBuiltinIds: prefs.disabledBuiltinIds,
        customTracks: prefs.customTracks,
      );

  Future<Source> _sourceFor(BabyPlayTrack track) async {
    if (track is BabyPlayBuiltinRef) {
      return AssetSource(track.assetPath);
    }
    if (track is BabyPlayCustomRef) {
      final abs = await BabyPlayFiles.absolutePathFor(track.track.relativePath);
      return DeviceFileSource(abs);
    }
    throw StateError('unknown track');
  }

  Future<void> _setPhase(_PlayPhase phase, {BabyPlayTrack? track}) async {
    if (!mounted) return;
    setState(() {
      _phase = phase;
      if (track != null) _current = track;
    });
  }

  /// 加载并直接播放。
  Future<void> _loadAndPlay(BabyPlayTrack track) async {
    await _setPhase(_PlayPhase.loading, track: track);
    try {
      await _player.stop();
      await babyPlayApplyVolume(_player, track);
      await _syncSystemVolumeFor(track);
      final source = await _sourceFor(track);
      await _player.play(source);
      await _setPhase(_PlayPhase.playing, track: track);
    } catch (_) {
      if (mounted) {
        showAppToast('播放失败', tone: AppToastTone.error);
        await _setPhase(_PlayPhase.idle);
        setState(() => _current = null);
      }
    }
  }

  /// 预加载并进入暂停就绪（无出声）。
  Future<void> _loadAndPauseReady(BabyPlayTrack track) async {
    await _setPhase(_PlayPhase.loading, track: track);
    try {
      await _player.stop();
      await BabyPlaySystemVolumeSession.instance.onNonRecordPlaybackOrStop();
      await babyPlayApplyVolume(_player, track);
      final source = await _sourceFor(track);
      await _player.setSource(source);
      await _player.seek(Duration.zero);
      await _player.pause();
      await _setPhase(_PlayPhase.pausedReady, track: track);
    } catch (_) {
      if (mounted) {
        showAppToast('加载失败', tone: AppToastTone.error);
        await _setPhase(_PlayPhase.idle);
        setState(() => _current = null);
      }
    }
  }

  Future<void> _resumePaused() async {
    if (_current == null) return;
    await _setPhase(_PlayPhase.loading, track: _current);
    try {
      await babyPlayApplyVolume(_player, _current!);
      await _syncSystemVolumeFor(_current!);
      await _player.resume();
      // 若 resume 无效（部分平台 setSource 后需 play），回退 play
      final state = _player.state;
      if (state != PlayerState.playing) {
        final source = await _sourceFor(_current!);
        await _player.play(source);
      }
      await _setPhase(_PlayPhase.playing, track: _current);
    } catch (_) {
      if (_current != null) {
        await _loadAndPlay(_current!);
      }
    }
  }

  BabyPlayTrack? _resolveNextTrack(BabyPlayPreferences prefs) {
    final enabled = _enabled(prefs);
    if (enabled.isEmpty) return null;
    return BabyPlayLibrary.resolveNext(
      enabled: enabled,
      current: _current,
      mode: prefs.mode,
    );
  }

  Future<void> _stopToNextPaused() async {
    final prefs = ref.read(babyPlayPreferencesProvider).asData?.value;
    if (prefs == null) return;
    try {
      await _player.stop();
    } catch (_) {}
    final next = _resolveNextTrack(prefs);
    if (next == null) {
      await _setPhase(_PlayPhase.idle);
      setState(() => _current = null);
      return;
    }
    await _loadAndPauseReady(next);
  }

  Future<void> _onNaturalComplete() async {
    if (_busy) return;
    _busy = true;
    try {
      final prefs = ref.read(babyPlayPreferencesProvider).asData?.value;
      if (prefs == null) return;
      final next = _resolveNextTrack(prefs);
      if (next == null) {
        await _setPhase(_PlayPhase.idle);
        setState(() => _current = null);
        return;
      }
      if (prefs.autoNext) {
        await _loadAndPlay(next);
      } else {
        await _loadAndPauseReady(next);
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _onFingerUp() async {
    if (_busy || _phase == _PlayPhase.loading) return;
    _busy = true;
    try {
      final prefs = ref.read(babyPlayPreferencesProvider).asData?.value;
      if (prefs == null) return;
      final enabled = _enabled(prefs);
      if (enabled.isEmpty) {
        showAppToast('没有可播放的音频', tone: AppToastTone.error);
        return;
      }

      switch (_phase) {
        case _PlayPhase.playing:
          await _stopToNextPaused();
        case _PlayPhase.pausedReady:
          await _resumePaused();
        case _PlayPhase.idle:
          final first = BabyPlayLibrary.pickFirstRandom(enabled);
          if (first == null) return;
          await _loadAndPlay(first);
        case _PlayPhase.loading:
          break;
      }
    } finally {
      _busy = false;
    }
  }

  void _onBack() {
    final now = DateTime.now();
    final first = _firstBackAt;
    if (first != null && now.difference(first) <= _backWindow) {
      if (!mounted) return;
      // canPop:false 时 maybePop 空操作；必须显式 pop。
      context.pop();
      return;
    }
    _firstBackAt = now;
    showAppToast('再按一次退出娱乐');
  }

  String get _pinGuidance {
    if (!kIsWeb && Platform.isIOS) {
      return '防宝宝误退：设置 → 辅助功能 → 打开「引导式访问」';
    }
    return '防宝宝误退：设置打开「屏幕固定」，多任务里点应用图标固定';
  }

  BabyPlayOrbPhase get _orbPhase => switch (_phase) {
        _PlayPhase.playing => BabyPlayOrbPhase.playing,
        _PlayPhase.loading => BabyPlayOrbPhase.loading,
        _PlayPhase.pausedReady => BabyPlayOrbPhase.paused,
        _PlayPhase.idle => BabyPlayOrbPhase.idle,
      };

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(babyPlayPreferencesProvider).asData?.value;
    ref.listen(babyPlayPreferencesProvider, (prev, next) {
      final policy = next.asData?.value.idlePolicy;
      final prevPolicy = prev?.asData?.value.idlePolicy;
      if (policy != null && policy != prevPolicy) {
        _armIdleTimer();
      }
    });
    final bg = prefs?.bgColor ?? kBabyPlayDefaultBgColor;
    final onBg = babyPlayReadableOn(bg);
    final fingerDown = _finger != null;
    final waveActive = _phase == _PlayPhase.playing;
    final chromeOpacity = fingerDown ? 0.0 : 1.0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _onBack();
      },
      child: Scaffold(
        backgroundColor: bg,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) {
                _onUserActivity();
                setState(() => _finger = e.localPosition);
              },
              onPointerMove: (e) {
                _onUserActivity();
                setState(() => _finger = e.localPosition);
              },
              onPointerUp: (e) {
                _onUserActivity();
                setState(() => _finger = null);
                unawaited(_onFingerUp());
              },
              onPointerCancel: (_) {
                _onUserActivity();
                setState(() => _finger = null);
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_finger != null)
                    Positioned(
                      left: _finger!.dx - _ballRadius,
                      top: _finger!.dy - _ballRadius,
                      child: IgnorePointer(
                        child: Container(
                          width: _ballRadius * 2,
                          height: _ballRadius * 2,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: onBg,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: chromeOpacity,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconButton(
                            tooltip: '返回',
                            onPressed: _onBack,
                            icon: Icon(Icons.arrow_back_rounded, color: onBg),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                _pinGuidance,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.25,
                                  color: onBg.withValues(alpha: 0.72),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IgnorePointer(
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 180),
                            opacity: chromeOpacity,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              child: ValueListenableBuilder<double>(
                                valueListenable: BabyPlaySystemVolumeSession
                                    .instance.volume,
                                builder: (context, _, __) {
                                  final volStyle = TextStyle(
                                    fontSize: 15,
                                    color: onBg.withValues(alpha: 0.75),
                                  );
                                  final title = _phase == _PlayPhase.idle
                                      ? '点一下开始'
                                      : (_current?.title ?? '');
                                  final titleStyle = TextStyle(
                                    fontSize:
                                        _phase == _PlayPhase.idle ? 20 : 26,
                                    fontWeight: _phase == _PlayPhase.idle
                                        ? FontWeight.w400
                                        : FontWeight.w600,
                                    color: _phase == _PlayPhase.idle
                                        ? onBg.withValues(alpha: 0.55)
                                        : onBg,
                                  );
                                  return Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        height: 56,
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: BabyPlayWaveBars(
                                                color: onBg.withValues(
                                                  alpha: 0.55,
                                                ),
                                                active: waveActive,
                                                seed: 1,
                                              ),
                                            ),
                                            ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                maxWidth: 160,
                                              ),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                ),
                                                child: Text(
                                                  title,
                                                  textAlign: TextAlign.center,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: titleStyle,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: BabyPlayWaveBars(
                                                color: onBg.withValues(
                                                  alpha: 0.55,
                                                ),
                                                active: waveActive,
                                                seed: 2,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _volumeHudLabel(),
                                        textAlign: TextAlign.center,
                                        style: volStyle,
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 180),
                          opacity: chromeOpacity,
                          child: BabyPlayStatusOrb(
                            phase: _orbPhase,
                            fill: onBg,
                            onFill: bg,
                            onToggle: () => unawaited(_onFingerUp()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
