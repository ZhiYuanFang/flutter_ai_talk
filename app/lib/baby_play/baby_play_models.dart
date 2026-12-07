import 'package:flutter/material.dart';

/// 内置曲目（assets/mp3）。
class BabyPlayBuiltinTrack {
  const BabyPlayBuiltinTrack({
    required this.id,
    required this.title,
    required this.assetPath,
  });

  final String id;
  final String title;

  /// 相对 Flutter assets 根，如 `mp3/小星星.mp3`（配合 AssetSource）。
  final String assetPath;
}

/// 打包内置曲列表。
const kBabyPlayBuiltinTracks = <BabyPlayBuiltinTrack>[
  BabyPlayBuiltinTrack(
    id: 'builtin_xiaoxingxing',
    title: '小星星',
    assetPath: 'mp3/小星星.mp3',
  ),
  BabyPlayBuiltinTrack(
    id: 'builtin_liangzhilaohu',
    title: '两只老虎',
    assetPath: 'mp3/两只老虎.mp3',
  ),
];

enum BabyPlayCustomSource { import, record }

enum BabyPlayMode { sequential, shuffle }

/// 娱乐页空闲取消常亮策略。
enum BabyPlayIdlePolicy {
  minutes3,
  minutes5,
  minutes10,
  alwaysOn,
}

extension BabyPlayIdlePolicyX on BabyPlayIdlePolicy {
  /// null 表示一直常亮。
  Duration? get idleTimeout => switch (this) {
        BabyPlayIdlePolicy.minutes3 => const Duration(minutes: 3),
        BabyPlayIdlePolicy.minutes5 => const Duration(minutes: 5),
        BabyPlayIdlePolicy.minutes10 => const Duration(minutes: 10),
        BabyPlayIdlePolicy.alwaysOn => null,
      };

  String get label => switch (this) {
        BabyPlayIdlePolicy.minutes3 => '3 分钟',
        BabyPlayIdlePolicy.minutes5 => '5 分钟',
        BabyPlayIdlePolicy.minutes10 => '10 分钟',
        BabyPlayIdlePolicy.alwaysOn => '一直常亮',
      };
}

/// 自定义曲元数据（文件在应用文档目录）。
class BabyPlayCustomTrack {
  const BabyPlayCustomTrack({
    required this.id,
    required this.title,
    required this.relativePath,
    required this.source,
    required this.systemVolumeBoost,
    this.enabled = true,
  });

  final String id;
  final String title;
  final String relativePath;
  final BabyPlayCustomSource source;

  /// 播此曲时系统音量相对抬升（0～0.5）。
  final double systemVolumeBoost;

  /// 是否进入娱乐可播列表；禁用仍保留文件与管理项。
  final bool enabled;

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'relativePath': relativePath,
        'source': source.name,
        'systemVolumeBoost': systemVolumeBoost,
        'enabled': enabled,
      };

  static BabyPlayCustomTrack? fromJson(Map<String, Object?> raw) {
    final id = (raw['id'] ?? '').toString().trim();
    final title = (raw['title'] ?? '').toString().trim();
    final relativePath = (raw['relativePath'] ?? '').toString().trim();
    final sourceRaw = (raw['source'] ?? '').toString();
    if (id.isEmpty || title.isEmpty || relativePath.isEmpty) return null;
    final source = switch (sourceRaw) {
      'record' => BabyPlayCustomSource.record,
      _ => BabyPlayCustomSource.import,
    };
    final boostRaw = raw['systemVolumeBoost'];
    final double boost;
    if (boostRaw is num) {
      boost = babyPlayClampSystemVolumeBoost(boostRaw.toDouble());
    } else {
      boost = source == BabyPlayCustomSource.record
          ? kBabyPlayDefaultRecordSystemVolumeBoost
          : kBabyPlayDefaultImportSystemVolumeBoost;
    }
    final enabledRaw = raw['enabled'];
    final enabled = enabledRaw is bool ? enabledRaw : true;
    return BabyPlayCustomTrack(
      id: id,
      title: title,
      relativePath: relativePath,
      source: source,
      systemVolumeBoost: boost,
      enabled: enabled,
    );
  }

  BabyPlayCustomTrack copyWith({
    String? title,
    double? systemVolumeBoost,
    bool? enabled,
  }) =>
      BabyPlayCustomTrack(
        id: id,
        title: title ?? this.title,
        relativePath: relativePath,
        source: source,
        systemVolumeBoost: systemVolumeBoost ?? this.systemVolumeBoost,
        enabled: enabled ?? this.enabled,
      );
}

/// 曲库中可播放项（内置或自定义）。
sealed class BabyPlayTrack {
  const BabyPlayTrack();

  String get id;
  String get title;
}

class BabyPlayBuiltinRef extends BabyPlayTrack {
  const BabyPlayBuiltinRef(this.track);

  final BabyPlayBuiltinTrack track;

  @override
  String get id => track.id;

  @override
  String get title => track.title;

  String get assetPath => track.assetPath;
}

class BabyPlayCustomRef extends BabyPlayTrack {
  const BabyPlayCustomRef(this.track);

  final BabyPlayCustomTrack track;

  @override
  String get id => track.id;

  @override
  String get title => track.title;
}

/// 默认娱乐背景：浅薄荷绿。
const kBabyPlayDefaultBgColor = Color(0xFFB8E8D4);

/// 默认播放偏好。
const kBabyPlayDefaultMode = BabyPlayMode.sequential;
const kBabyPlayDefaultAutoNext = true;
const kBabyPlayDefaultIdlePolicy = BabyPlayIdlePolicy.minutes3;

/// 系统音量相对抬升默认与钳制。
const kBabyPlayDefaultRecordSystemVolumeBoost = 0.2;
const kBabyPlayDefaultImportSystemVolumeBoost = 0.0;
const kBabyPlayMinSystemVolumeBoost = 0.0;
const kBabyPlayMaxSystemVolumeBoost = 0.5;

double babyPlayClampSystemVolumeBoost(double raw) => raw.clamp(
      kBabyPlayMinSystemVolumeBoost,
      kBabyPlayMaxSystemVolumeBoost,
    );

/// @Deprecated 兼容旧名。
double babyPlayClampRecordSystemVolumeBoost(double raw) =>
    babyPlayClampSystemVolumeBoost(raw);

double babyPlaySystemVolumeBoostFor(BabyPlayTrack track) {
  if (track is BabyPlayCustomRef) {
    return babyPlayClampSystemVolumeBoost(track.track.systemVolumeBoost);
  }
  return 0.0;
}

/// 导入白名单（不含点）。
const kBabyPlayImportExtensions = <String>[
  'mp3',
  'm4a',
  'aac',
  'wav',
  'ogg',
  '3gp',
  'caf',
];

bool babyPlayIsAllowedImportExtension(String extWithDot) {
  final e = extWithDot.toLowerCase().replaceFirst(RegExp(r'^\.'), '');
  return kBabyPlayImportExtensions.contains(e);
}
