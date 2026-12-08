import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 装饰假波形：占满父宽；仅 [active] 时动画，否则静止。
class BabyPlayWaveBars extends StatefulWidget {
  const BabyPlayWaveBars({
    super.key,
    required this.color,
    required this.active,
    this.seed = 0,
  });

  final Color color;
  final bool active;
  final int seed;

  @override
  State<BabyPlayWaveBars> createState() => _BabyPlayWaveBarsState();
}

class _BabyPlayWaveBarsState extends State<BabyPlayWaveBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _sync();
  }

  @override
  void didUpdateWidget(covariant BabyPlayWaveBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  void _sync() {
    if (widget.active) {
      if (!_ctrl.isAnimating) _ctrl.repeat();
    } else {
      _ctrl.stop();
      _ctrl.value = 0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return CustomPaint(
          painter: _WavePainter(
            t: widget.active ? _ctrl.value : 0,
            color: widget.color,
            active: widget.active,
            seed: widget.seed,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.t,
    required this.color,
    required this.active,
    required this.seed,
  });

  final double t;
  final Color color;
  final bool active;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    const barW = 3.0;
    const gap = 3.0;
    final n = math.max(4, (size.width / (barW + gap)).floor());
    final paint = Paint()..color = color;
    final midY = size.height / 2;
    final maxH = size.height * (active ? 0.92 : 0.4);
    final minH = size.height * (active ? 0.18 : 0.22);
    final phase = active ? t * math.pi * 2 : 0.0;

    for (var i = 0; i < n; i++) {
      final x = i * (barW + gap) + barW / 2;
      if (x > size.width) break;
      final double h;
      if (active) {
        final wobble = math.sin(phase + i * 0.55 + seed * 0.7);
        final wobble2 = math.cos(phase * 1.3 + i * 0.31 + seed);
        h = minH +
            (maxH - minH) * (0.55 + 0.45 * wobble).clamp(0.0, 1.0) *
                (0.7 + 0.3 * wobble2).clamp(0.0, 1.0);
      } else {
        // 静止：按 seed+i 固定高度，无时间抖动
        final fixed = 0.35 +
            0.65 *
                (0.5 +
                    0.5 *
                        math.sin(i * 0.9 + seed * 1.7));
        h = minH + (maxH - minH) * fixed.clamp(0.0, 1.0);
      }
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, midY), width: barW, height: h),
        const Radius.circular(1.5),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.color != color ||
      oldDelegate.active != active ||
      oldDelegate.seed != seed;
}
