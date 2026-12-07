import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'baby_play_files.dart';
import 'baby_play_library.dart';
import 'baby_play_models.dart';
import 'baby_play_store.dart';

final babyPlayPreferencesProvider =
    AsyncNotifierProvider<BabyPlayPreferencesNotifier, BabyPlayPreferences>(
  BabyPlayPreferencesNotifier.new,
);

class BabyPlayPreferencesNotifier
    extends AsyncNotifier<BabyPlayPreferences> {
  @override
  Future<BabyPlayPreferences> build() => BabyPlayStore.loadPreferences();

  Future<void> _persist(BabyPlayPreferences next) async {
    state = AsyncData(next);
    await BabyPlayStore.savePreferences(next);
  }

  Future<void> setMode(BabyPlayMode mode) async {
    final cur = state.asData?.value;
    if (cur == null) return;
    await _persist(cur.copyWith(mode: mode));
  }

  Future<void> setAutoNext(bool value) async {
    final cur = state.asData?.value;
    if (cur == null) return;
    await _persist(cur.copyWith(autoNext: value));
  }

  Future<void> setBgColor(Color color) async {
    final cur = state.asData?.value;
    if (cur == null) return;
    await _persist(cur.copyWith(bgColor: color));
  }

  Future<void> setIdlePolicy(BabyPlayIdlePolicy policy) async {
    final cur = state.asData?.value;
    if (cur == null) return;
    await _persist(cur.copyWith(idlePolicy: policy));
  }

  Future<String?> setCustomSystemVolumeBoost(
    String customId,
    double boost,
  ) async {
    final cur = state.asData?.value;
    if (cur == null) return '加载中，请稍后';
    final idx = cur.customTracks.indexWhere((e) => e.id == customId);
    if (idx < 0) return '未找到该音频';
    final old = cur.customTracks[idx];
    final next = [...cur.customTracks];
    next[idx] = old.copyWith(
      systemVolumeBoost: babyPlayClampSystemVolumeBoost(boost),
    );
    await _persist(cur.copyWith(customTracks: next));
    return null;
  }

  /// 返回 null 成功；非空为拒绝原因文案。
  Future<String?> setCustomEnabled(String customId, bool enabled) async {
    final cur = state.asData?.value;
    if (cur == null) return '加载中，请稍后';
    final idx = cur.customTracks.indexWhere((e) => e.id == customId);
    if (idx < 0) return '未找到该音频';
    final old = cur.customTracks[idx];
    if (old.enabled == enabled) return null;
    if (!enabled &&
        !BabyPlayLibrary.canDisableCustom(
          customId: customId,
          disabledBuiltinIds: cur.disabledBuiltinIds,
          customTracks: cur.customTracks,
        )) {
      return '至少保留一首可用音频';
    }
    final next = [...cur.customTracks];
    next[idx] = old.copyWith(enabled: enabled);
    await _persist(cur.copyWith(customTracks: next));
    return null;
  }

  /// 返回 null 成功；非空为拒绝原因文案。
  Future<String?> setBuiltinEnabled(String builtinId, bool enabled) async {
    final cur = state.asData?.value;
    if (cur == null) return '加载中，请稍后';
    final disabled = {...cur.disabledBuiltinIds};
    if (enabled) {
      disabled.remove(builtinId);
    } else {
      if (!BabyPlayLibrary.canDisableBuiltin(
        builtinId: builtinId,
        disabledBuiltinIds: cur.disabledBuiltinIds,
        customTracks: cur.customTracks,
      )) {
        return '至少保留一首可用音频';
      }
      disabled.add(builtinId);
    }
    await _persist(cur.copyWith(disabledBuiltinIds: disabled));
    return null;
  }

  /// 返回 null 成功；非空为拒绝原因。
  Future<String?> renameCustom(String customId, String newTitle) async {
    final cur = state.asData?.value;
    if (cur == null) return '加载中，请稍后';
    final title = newTitle.trim();
    if (title.isEmpty) return '标题不能为空';
    final idx = cur.customTracks.indexWhere((e) => e.id == customId);
    if (idx < 0) return '未找到该音频';
    final old = cur.customTracks[idx];
    final next = [...cur.customTracks];
    next[idx] = old.copyWith(title: title);
    await _persist(cur.copyWith(customTracks: next));
    return null;
  }

  Future<String?> deleteCustom(String customId) async {
    final cur = state.asData?.value;
    if (cur == null) return '加载中，请稍后';
    if (!BabyPlayLibrary.canDeleteCustom(
      customId: customId,
      disabledBuiltinIds: cur.disabledBuiltinIds,
      customTracks: cur.customTracks,
    )) {
      return '至少保留一首可用音频';
    }
    BabyPlayCustomTrack? removed;
    for (final t in cur.customTracks) {
      if (t.id == customId) {
        removed = t;
        break;
      }
    }
    final nextList =
        cur.customTracks.where((e) => e.id != customId).toList();
    await _persist(cur.copyWith(customTracks: nextList));
    if (removed != null) {
      await BabyPlayFiles.deleteCustomFile(removed);
    }
    return null;
  }

  Future<String?> importAudioFile({
    required String sourcePath,
    required String displayTitle,
  }) async {
    final cur = state.asData?.value;
    if (cur == null) return '加载中，请稍后';
    final ext = sourcePath.contains('.')
        ? '.${sourcePath.split('.').last}'
        : '';
    if (!babyPlayIsAllowedImportExtension(ext)) {
      return '请选择 ${kBabyPlayImportExtensions.join(" / ")} 文件';
    }
    try {
      final track = await BabyPlayFiles.importAudio(
        sourcePath: sourcePath,
        displayTitle: displayTitle,
      );
      await _persist(
        cur.copyWith(customTracks: [...cur.customTracks, track]),
      );
      return null;
    } catch (e) {
      return '导入失败：$e';
    }
  }

  Future<String?> addRecording({
    required String sourcePath,
    required String displayTitle,
  }) async {
    final cur = state.asData?.value;
    if (cur == null) return '加载中，请稍后';
    try {
      final track = await BabyPlayFiles.saveRecording(
        sourcePath: sourcePath,
        displayTitle: displayTitle,
      );
      await _persist(
        cur.copyWith(customTracks: [...cur.customTracks, track]),
      );
      return null;
    } catch (e) {
      return '保存录音失败：$e';
    }
  }
}
