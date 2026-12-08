import 'package:flutter/material.dart';

enum BabyPlayOrbPhase { idle, loading, playing, paused }

/// 立体状态圆钮：无播出声时心跳；按住放大停心跳；抬起触发播停回调。
class BabyPlayStatusOrb extends StatefulWidget {
  const BabyPlayStatusOrb({
    super.key,
    required this.phase,
    required this.fill,
    required this.onFill,
    this.onToggle,
    this.size = 96,
  });

  final BabyPlayOrbPhase phase;
  final Color fill;
  final Color onFill;
  /// 抬起时调用（与全屏松手同一播停入口）；loading 时调用方自行忽略。
  final VoidCallback? onToggle;
  final double size;

  @override
  State<BabyPlayStatusOrb> createState() => _BabyPlayStatusOrbState();
}

class _BabyPlayStatusOrbState extends State<BabyPlayStatusOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _beat;
  var _pressed = false;

  bool get _shouldBeat =>
      !_pressed &&
      widget.phase != BabyPlayOrbPhase.playing &&
      widget.phase != BabyPlayOrbPhase.loading;

  @override
  void initState() {
    super.initState();
    _beat = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _syncBeat();
  }

  @override
  void didUpdateWidget(covariant BabyPlayStatusOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.phase != widget.phase) _syncBeat();
  }

  void _syncBeat() {
    if (_shouldBeat) {
      if (!_beat.isAnimating) _beat.repeat(reverse: true);
    } else {
      _beat.stop();
      _beat.value = 0.5;
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  void _onDown(PointerDownEvent _) {
    setState(() => _pressed = true);
    _beat.stop();
  }

  void _onUp(PointerUpEvent _) {
    if (!_pressed) return;
    setState(() => _pressed = false);
    _syncBeat();
    widget.onToggle?.call();
  }

  void _onCancel(PointerCancelEvent _) {
    if (!_pressed) return;
    setState(() => _pressed = false);
    _syncBeat();
  }

  @override
  Widget build(BuildContext context) {
    final base = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _beat, curve: Curves.easeInOut),
    );
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onDown,
      onPointerUp: _onUp,
      onPointerCancel: _onCancel,
      child: AnimatedBuilder(
        animation: _beat,
        builder: (context, child) {
          final s = _pressed ? 1.18 : (_shouldBeat ? base.value : 1.0);
          return Transform.scale(scale: s, child: child);
        },
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.35, -0.4),
              radius: 0.95,
              colors: [
                Color.lerp(widget.fill, Colors.white, 0.35)!,
                widget.fill,
                Color.lerp(widget.fill, Colors.black, 0.22)!,
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: widget.fill.withValues(alpha: 0.35),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(child: _glyph()),
        ),
      ),
    );
  }

  Widget _glyph() {
    switch (widget.phase) {
      case BabyPlayOrbPhase.playing:
        return Icon(Icons.pause_rounded, size: widget.size * 0.42, color: widget.onFill);
      case BabyPlayOrbPhase.loading:
        return SizedBox(
          width: widget.size * 0.36,
          height: widget.size * 0.36,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: widget.onFill,
          ),
        );
      case BabyPlayOrbPhase.paused:
      case BabyPlayOrbPhase.idle:
        return Icon(Icons.play_arrow_rounded, size: widget.size * 0.5, color: widget.onFill);
    }
  }
}
