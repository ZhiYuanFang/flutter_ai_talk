import 'package:flutter/material.dart';

/// 相对背景自动选深/浅前景（与主题 `_readableOn` 同策略）。
Color babyPlayReadableOn(Color background) {
  final bgL = background.computeLuminance();
  final light = Colors.white.withValues(alpha: 0.87);
  final dark = Colors.black.withValues(alpha: 0.87);
  final contrastLight = (light.computeLuminance() - bgL).abs();
  final contrastDark = (dark.computeLuminance() - bgL).abs();
  return contrastLight >= contrastDark ? light : dark;
}
