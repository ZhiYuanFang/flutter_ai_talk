import 'dart:math';

import 'baby_play_models.dart';

/// 空库门闸与取下一首 / 首次随机。
abstract final class BabyPlayLibrary {
  /// 当前启用可播放列表：启用内置（按声明顺序）+ 自定义（队尾顺序）。
  static List<BabyPlayTrack> enabledTracks({
    required Set<String> disabledBuiltinIds,
    required List<BabyPlayCustomTrack> customTracks,
  }) {
    final out = <BabyPlayTrack>[];
    for (final b in kBabyPlayBuiltinTracks) {
      if (!disabledBuiltinIds.contains(b.id)) {
        out.add(BabyPlayBuiltinRef(b));
      }
    }
    for (final c in customTracks) {
      if (c.enabled) {
        out.add(BabyPlayCustomRef(c));
      }
    }
    return out;
  }

  static int enabledCount({
    required Set<String> disabledBuiltinIds,
    required List<BabyPlayCustomTrack> customTracks,
  }) =>
      enabledTracks(
        disabledBuiltinIds: disabledBuiltinIds,
        customTracks: customTracks,
      ).length;

  /// 若禁用该内置曲会导致空库则返回 false。
  static bool canDisableBuiltin({
    required String builtinId,
    required Set<String> disabledBuiltinIds,
    required List<BabyPlayCustomTrack> customTracks,
  }) {
    if (disabledBuiltinIds.contains(builtinId)) return true;
    final next = {...disabledBuiltinIds, builtinId};
    return enabledCount(
          disabledBuiltinIds: next,
          customTracks: customTracks,
        ) >=
        1;
  }

  /// 若删除该自定义曲会导致空库则返回 false。
  static bool canDeleteCustom({
    required String customId,
    required Set<String> disabledBuiltinIds,
    required List<BabyPlayCustomTrack> customTracks,
  }) {
    final next = customTracks.where((e) => e.id != customId).toList();
    return enabledCount(
          disabledBuiltinIds: disabledBuiltinIds,
          customTracks: next,
        ) >=
        1;
  }

  /// 若禁用该自定义曲会导致空库则返回 false。
  static bool canDisableCustom({
    required String customId,
    required Set<String> disabledBuiltinIds,
    required List<BabyPlayCustomTrack> customTracks,
  }) {
    final next = customTracks
        .map((e) => e.id == customId ? e.copyWith(enabled: false) : e)
        .toList();
    return enabledCount(
          disabledBuiltinIds: disabledBuiltinIds,
          customTracks: next,
        ) >=
        1;
  }

  /// 无当前曲时首次开播：随机一首启用曲。
  static BabyPlayTrack? pickFirstRandom(
    List<BabyPlayTrack> enabled, {
    Random? random,
  }) {
    if (enabled.isEmpty) return null;
    final r = random ?? Random();
    return enabled[r.nextInt(enabled.length)];
  }

  /// 按模式取下一首；多曲随机时避免必选当前曲。
  static BabyPlayTrack? resolveNext({
    required List<BabyPlayTrack> enabled,
    required BabyPlayTrack? current,
    required BabyPlayMode mode,
    Random? random,
  }) {
    if (enabled.isEmpty) return null;
    if (current == null) {
      return pickFirstRandom(enabled, random: random);
    }
    final idx = enabled.indexWhere((e) => e.id == current.id);
    if (mode == BabyPlayMode.sequential) {
      if (idx < 0) return enabled.first;
      return enabled[(idx + 1) % enabled.length];
    }
    // shuffle
    if (enabled.length == 1) return enabled.first;
    final r = random ?? Random();
    var nextIdx = r.nextInt(enabled.length);
    if (idx >= 0 && nextIdx == idx) {
      nextIdx = (nextIdx + 1) % enabled.length;
    }
    return enabled[nextIdx];
  }
}
