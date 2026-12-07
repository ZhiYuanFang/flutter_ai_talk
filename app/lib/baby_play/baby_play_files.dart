import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'baby_play_models.dart';

/// 自定义音频文件落盘（导入 / 录音）。
abstract final class BabyPlayFiles {
  static Future<Directory> _audioDir() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(root.path, 'baby_play', 'audio'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<String> absolutePathFor(String relativePath) async {
    final root = await getApplicationDocumentsDirectory();
    return p.join(root.path, relativePath);
  }

  /// 将本地白名单音频复制进应用目录。
  static Future<BabyPlayCustomTrack> importAudio({
    required String sourcePath,
    required String displayTitle,
  }) async {
    final ext = p.extension(sourcePath).toLowerCase();
    if (!babyPlayIsAllowedImportExtension(ext)) {
      throw ArgumentError(
        '仅支持 ${kBabyPlayImportExtensions.join(" / ")}',
      );
    }
    final dir = await _audioDir();
    final id = const Uuid().v4();
    final fileName = '$id$ext';
    final dest = File(p.join(dir.path, fileName));
    await File(sourcePath).copy(dest.path);
    final relative = p.join('baby_play', 'audio', fileName);
    return BabyPlayCustomTrack(
      id: id,
      title: displayTitle,
      relativePath: relative.replaceAll('\\', '/'),
      source: BabyPlayCustomSource.import,
      systemVolumeBoost: kBabyPlayDefaultImportSystemVolumeBoost,
      enabled: true,
    );
  }

  /// 录音落盘：平台友好扩展名（如 m4a）。
  static Future<BabyPlayCustomTrack> saveRecording({
    required String sourcePath,
    required String displayTitle,
  }) async {
    final dir = await _audioDir();
    final id = const Uuid().v4();
    var ext = p.extension(sourcePath).toLowerCase();
    if (ext.isEmpty) ext = '.m4a';
    final fileName = '$id$ext';
    final dest = File(p.join(dir.path, fileName));
    await File(sourcePath).copy(dest.path);
    try {
      final src = File(sourcePath);
      if (await src.exists() && src.path != dest.path) {
        await src.delete();
      }
    } catch (_) {}
    final relative = p.join('baby_play', 'audio', fileName);
    return BabyPlayCustomTrack(
      id: id,
      title: displayTitle,
      relativePath: relative.replaceAll('\\', '/'),
      source: BabyPlayCustomSource.record,
      systemVolumeBoost: kBabyPlayDefaultRecordSystemVolumeBoost,
      enabled: true,
    );
  }

  static Future<void> deleteCustomFile(BabyPlayCustomTrack track) async {
    try {
      final abs = await absolutePathFor(track.relativePath);
      final f = File(abs);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
