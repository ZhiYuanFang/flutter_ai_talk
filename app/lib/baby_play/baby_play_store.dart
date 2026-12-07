import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/edge_dock_geometry.dart';
import 'baby_play_models.dart';

const _kModeKey = 'baby_play_v1_mode';
const _kAutoNextKey = 'baby_play_v1_auto_next';
const _kBgColorKey = 'baby_play_v1_bg_color';
const _kDisabledBuiltinKey = 'baby_play_v1_disabled_builtin';
const _kCustomTracksKey = 'baby_play_v1_custom_tracks';
const _kIdlePolicyKey = 'baby_play_v1_idle_policy';
const _kDockEdgeKey = 'baby_play_v1_dock_edge';
const _kDockAlongKey = 'baby_play_v1_dock_along';
const _kDockFloatingKey = 'baby_play_v1_dock_floating';
const _kDockFreeXKey = 'baby_play_v1_dock_free_x';
const _kDockFreeYKey = 'baby_play_v1_dock_free_y';

/// 娱乐球默认：左缘居中 peek（错开广场右缘）。
const kBabyPlayDockDefaultEdge = DockEdge.left;
const kBabyPlayDockDefaultAlong = 0.5;

class BabyPlayDockSnapshot {
  const BabyPlayDockSnapshot.edge({
    required this.edge,
    required this.along,
  }) : freeCenter = null;

  const BabyPlayDockSnapshot.free({
    required this.freeCenter,
  })  : edge = kBabyPlayDockDefaultEdge,
        along = kBabyPlayDockDefaultAlong;

  final DockEdge edge;
  final double along;
  final Offset? freeCenter;

  bool get isFloating => freeCenter != null;
}

class BabyPlayPreferences {
  const BabyPlayPreferences({
    required this.mode,
    required this.autoNext,
    required this.bgColor,
    required this.idlePolicy,
    required this.disabledBuiltinIds,
    required this.customTracks,
  });

  final BabyPlayMode mode;
  final bool autoNext;
  final Color bgColor;
  final BabyPlayIdlePolicy idlePolicy;
  final Set<String> disabledBuiltinIds;
  final List<BabyPlayCustomTrack> customTracks;

  BabyPlayPreferences copyWith({
    BabyPlayMode? mode,
    bool? autoNext,
    Color? bgColor,
    BabyPlayIdlePolicy? idlePolicy,
    Set<String>? disabledBuiltinIds,
    List<BabyPlayCustomTrack>? customTracks,
  }) {
    return BabyPlayPreferences(
      mode: mode ?? this.mode,
      autoNext: autoNext ?? this.autoNext,
      bgColor: bgColor ?? this.bgColor,
      idlePolicy: idlePolicy ?? this.idlePolicy,
      disabledBuiltinIds: disabledBuiltinIds ?? this.disabledBuiltinIds,
      customTracks: customTracks ?? this.customTracks,
    );
  }

  static BabyPlayPreferences defaults() => const BabyPlayPreferences(
        mode: kBabyPlayDefaultMode,
        autoNext: kBabyPlayDefaultAutoNext,
        bgColor: kBabyPlayDefaultBgColor,
        idlePolicy: kBabyPlayDefaultIdlePolicy,
        disabledBuiltinIds: {},
        customTracks: [],
      );
}

BabyPlayIdlePolicy _parseIdlePolicy(String? raw) {
  for (final v in BabyPlayIdlePolicy.values) {
    if (v.name == raw) return v;
  }
  return kBabyPlayDefaultIdlePolicy;
}

/// 幼儿娱乐偏好与曲库元数据持久化。
class BabyPlayStore {
  static Future<BabyPlayPreferences> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final modeRaw = prefs.getString(_kModeKey);
    final mode = modeRaw == BabyPlayMode.shuffle.name
        ? BabyPlayMode.shuffle
        : BabyPlayMode.sequential;
    final autoNext = prefs.getBool(_kAutoNextKey) ?? kBabyPlayDefaultAutoNext;
    final colorValue = prefs.getInt(_kBgColorKey);
    final bgColor = colorValue != null
        ? Color(colorValue)
        : kBabyPlayDefaultBgColor;
    final idlePolicy = _parseIdlePolicy(prefs.getString(_kIdlePolicyKey));
    final disabled = prefs.getStringList(_kDisabledBuiltinKey)?.toSet() ??
        <String>{};
    final customRaw = prefs.getString(_kCustomTracksKey);
    final custom = <BabyPlayCustomTrack>[];
    if (customRaw != null && customRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(customRaw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final t = BabyPlayCustomTrack.fromJson(
                item.map((k, v) => MapEntry(k.toString(), v)),
              );
              if (t != null) custom.add(t);
            }
          }
        }
      } catch (_) {
        // 损坏元数据时回退空自定义列表
      }
    }
    return BabyPlayPreferences(
      mode: mode,
      autoNext: autoNext,
      bgColor: bgColor,
      idlePolicy: idlePolicy,
      disabledBuiltinIds: disabled,
      customTracks: custom,
    );
  }

  static Future<void> savePreferences(BabyPlayPreferences p) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kModeKey, p.mode.name);
    await prefs.setBool(_kAutoNextKey, p.autoNext);
    await prefs.setInt(_kBgColorKey, p.bgColor.toARGB32());
    await prefs.setString(_kIdlePolicyKey, p.idlePolicy.name);
    // 清理已废弃的全局录音抬升 key
    await prefs.remove('baby_play_v1_record_sys_vol_boost');
    await prefs.setStringList(
      _kDisabledBuiltinKey,
      p.disabledBuiltinIds.toList()..sort(),
    );
    final list = p.customTracks.map((e) => e.toJson()).toList();
    await prefs.setString(_kCustomTracksKey, jsonEncode(list));
  }

  static Future<BabyPlayDockSnapshot> loadDock() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_kDockFloatingKey) == true) {
      final x = prefs.getDouble(_kDockFreeXKey);
      final y = prefs.getDouble(_kDockFreeYKey);
      if (x != null && y != null && x.isFinite && y.isFinite) {
        return BabyPlayDockSnapshot.free(freeCenter: Offset(x, y));
      }
    }
    final edge =
        parseDockEdge(prefs.getString(_kDockEdgeKey)) ??
        kBabyPlayDockDefaultEdge;
    final alongRaw = prefs.getDouble(_kDockAlongKey);
    final along = alongRaw != null && alongRaw.isFinite
        ? alongRaw.clamp(0.0, 1.0)
        : kBabyPlayDockDefaultAlong;
    return BabyPlayDockSnapshot.edge(edge: edge, along: along);
  }

  static Future<void> saveDockEdge(DockEdge edge, double along) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDockFloatingKey, false);
    await prefs.remove(_kDockFreeXKey);
    await prefs.remove(_kDockFreeYKey);
    await prefs.setString(_kDockEdgeKey, dockEdgeStorageKey(edge));
    await prefs.setDouble(_kDockAlongKey, along.clamp(0.0, 1.0));
  }

  static Future<void> saveDockFree(Offset center) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDockFloatingKey, true);
    await prefs.setDouble(_kDockFreeXKey, center.dx);
    await prefs.setDouble(_kDockFreeYKey, center.dy);
  }
}
