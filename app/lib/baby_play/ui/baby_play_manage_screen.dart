import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:record/record.dart';

import '../../data/client_usage_events.dart';
import '../../providers/client_usage_provider.dart';
import '../../ui/widgets/app_toast.dart';
import '../baby_play_files.dart';
import '../baby_play_library.dart';
import '../baby_play_models.dart';
import '../baby_play_provider.dart';
import '../baby_play_record_config.dart';
import '../baby_play_store.dart';
import '../baby_play_system_volume_session.dart';
import '../baby_play_volume.dart';

/// 幼儿娱乐中心管理页。
class BabyPlayManageScreen extends ConsumerStatefulWidget {
  const BabyPlayManageScreen({super.key});

  @override
  ConsumerState<BabyPlayManageScreen> createState() =>
      _BabyPlayManageScreenState();
}

class _BabyPlayManageScreenState extends ConsumerState<BabyPlayManageScreen> {
  final _recorder = AudioRecorder();
  final _previewPlayer = AudioPlayer();
  var _recording = false;
  String? _recordingPath;
  String? _previewId;

  @override
  void dispose() {
    unawaited(_previewPlayer.dispose());
    unawaited(_recorder.dispose());
    unawaited(BabyPlaySystemVolumeSession.instance.disposeListener());
    super.dispose();
  }

  Future<void> _syncPreviewSystemVolume(BabyPlayTrack track) async {
    await BabyPlaySystemVolumeSession.instance.applyForTrack(
      babyPlaySystemVolumeBoostFor(track),
    );
  }

  void _report(ClientUsageEvent event) {
    unawaited(ref.read(clientUsageReporterProvider).reportEvent(event));
  }

  Future<void> _stopPreview() async {
    try {
      await _previewPlayer.stop();
    } catch (_) {}
    await BabyPlaySystemVolumeSession.instance.onNonRecordPlaybackOrStop();
    if (mounted) setState(() => _previewId = null);
  }

  Future<void> _togglePreviewTrack(BabyPlayTrack track) async {
    if (_previewId == track.id) {
      await _stopPreview();
      return;
    }
    try {
      await _previewPlayer.stop();
      await babyPlayApplyVolume(_previewPlayer, track);
      await _syncPreviewSystemVolume(track);
      final source = track is BabyPlayBuiltinRef
          ? AssetSource(track.assetPath)
          : DeviceFileSource(
              await BabyPlayFiles.absolutePathFor(
                (track as BabyPlayCustomRef).track.relativePath,
              ),
            );
      await _previewPlayer.play(source);
      if (!mounted) return;
      setState(() => _previewId = track.id);
      _report(ClientUsageEvents.babyPlayPreviewStart(track.title));
      _previewPlayer.onPlayerComplete.first.then((_) async {
        await BabyPlaySystemVolumeSession.instance.onNonRecordPlaybackOrStop();
        if (mounted && _previewId == track.id) {
          setState(() => _previewId = null);
        }
      });
    } catch (_) {
      showAppToast('试听失败', tone: AppToastTone.error);
      await _stopPreview();
    }
  }

  Future<void> _renameCustom(BabyPlayCustomTrack track) async {
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => _RenameTrackDialog(initialTitle: track.title),
    );
    if (title == null || !mounted) return;
    final err = await ref
        .read(babyPlayPreferencesProvider.notifier)
        .renameCustom(track.id, title);
    if (!mounted) return;
    if (err != null) {
      showAppToast(err, tone: AppToastTone.error);
    } else {
      _report(ClientUsageEvents.babyPlayRenameOk(title.trim()));
      showAppToast('已重命名', tone: AppToastTone.success);
    }
  }

  Future<void> _deleteCustom(BabyPlayCustomTrack track) async {
    final err = await ref
        .read(babyPlayPreferencesProvider.notifier)
        .deleteCustom(track.id);
    if (!mounted) return;
    if (err != null) {
      showAppToast(err, tone: AppToastTone.error);
    } else {
      _report(ClientUsageEvents.babyPlayDeleteOk(track.title));
    }
  }

  Future<void> _importAudio() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: kBabyPlayImportExtensions,
      withData: false,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    final path = file.path;
    if (path == null || path.isEmpty) {
      showAppToast('无法读取所选文件', tone: AppToastTone.error);
      return;
    }
    final ext = p.extension(path);
    if (!babyPlayIsAllowedImportExtension(ext)) {
      showAppToast(
        '请选择 ${kBabyPlayImportExtensions.join(" / ")} 文件',
        tone: AppToastTone.error,
      );
      return;
    }
    final title = p.basenameWithoutExtension(file.name);
    final err = await ref
        .read(babyPlayPreferencesProvider.notifier)
        .importAudioFile(sourcePath: path, displayTitle: title);
    if (!mounted) return;
    if (err != null) {
      showAppToast(err, tone: AppToastTone.error);
    } else {
      _report(ClientUsageEvents.babyPlayImportOk);
      showAppToast('已导入 $title', tone: AppToastTone.success);
    }
  }

  Future<void> _toggleRecord() async {
    if (_recording) {
      final path = await _recorder.stop();
      setState(() {
        _recording = false;
        _recordingPath = null;
      });
      if (path == null || path.isEmpty) {
        showAppToast('录音未保存', tone: AppToastTone.error);
        return;
      }
      final now = DateTime.now();
      final title =
          '录音 ${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final err = await ref
          .read(babyPlayPreferencesProvider.notifier)
          .addRecording(sourcePath: path, displayTitle: title);
      if (!mounted) return;
      if (err != null) {
        showAppToast(err, tone: AppToastTone.error);
      } else {
        _report(ClientUsageEvents.babyPlayRecordSaveOk);
        showAppToast('录音已保存', tone: AppToastTone.success);
      }
      return;
    }

    await _stopPreview();
    final hasPerm = await _recorder.hasPermission(request: true);
    if (!hasPerm) {
      showAppToast('需要麦克风权限才能录音', tone: AppToastTone.error);
      return;
    }
    final tmpDir = Directory.systemTemp;
    final outPath = p.join(
      tmpDir.path,
      'baby_play_rec_${DateTime.now().millisecondsSinceEpoch}.m4a',
    );
    await _recorder.start(BabyPlayRecordConfig.fileAac, path: outPath);
    if (!mounted) return;
    setState(() {
      _recording = true;
      _recordingPath = outPath;
    });
    _report(ClientUsageEvents.babyPlayRecordStart);
    showAppToast('正在录音，再次点击结束');
  }

  Future<void> _enterPlay() async {
    _report(ClientUsageEvents.babyPlayEnterPlayTap);
    await _stopPreview();
    if (!mounted) return;
    context.push('/baby-play/play');
  }

  @override
  Widget build(BuildContext context) {
    final asyncPrefs = ref.watch(babyPlayPreferencesProvider);
    return ClientUsageShowOnce(
      event: ClientUsageEvents.babyPlayManageShow,
      child: Scaffold(
        appBar: AppBar(title: const Text('幼儿娱乐中心')),
        body: asyncPrefs.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('加载失败：$e')),
          data: (prefs) => _buildBody(context, prefs),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, BabyPlayPreferences prefs) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = BabyPlayLibrary.enabledTracks(
      disabledBuiltinIds: prefs.disabledBuiltinIds,
      customTracks: prefs.customTracks,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text('播放设置', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<BabyPlayMode>(
          segments: const [
            ButtonSegment(
              value: BabyPlayMode.sequential,
              label: Text('顺序循环'),
              icon: Icon(Icons.repeat),
            ),
            ButtonSegment(
              value: BabyPlayMode.shuffle,
              label: Text('随机播放'),
              icon: Icon(Icons.shuffle),
            ),
          ],
          selected: {prefs.mode},
          onSelectionChanged: (s) {
            final mode = s.first;
            _report(
              mode == BabyPlayMode.shuffle
                  ? ClientUsageEvents.babyPlayModeShuffle
                  : ClientUsageEvents.babyPlayModeSequential,
            );
            unawaited(
              ref.read(babyPlayPreferencesProvider.notifier).setMode(mode),
            );
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('播完自动下一首'),
          value: prefs.autoNext,
          onChanged: (v) {
            _report(
              v
                  ? ClientUsageEvents.babyPlayAutoNextOn
                  : ClientUsageEvents.babyPlayAutoNextOff,
            );
            unawaited(
              ref.read(babyPlayPreferencesProvider.notifier).setAutoNext(v),
            );
          },
        ),
        // ListTile(
        //   contentPadding: EdgeInsets.zero,
        //   title: const Text('娱乐界面空闲'),
        //   subtitle: Text(
        //     prefs.idlePolicy == BabyPlayIdlePolicy.alwaysOn
        //         ? '一直常亮'
        //         : '无操作 ${prefs.idlePolicy.label} 后取消常亮（不停播）',
        //   ),
        //   trailing: DropdownButton<BabyPlayIdlePolicy>(
        //     value: prefs.idlePolicy,
        //     underline: const SizedBox.shrink(),
        //     onChanged: (v) {
        //       if (v == null) return;
        //       unawaited(
        //         ref.read(babyPlayPreferencesProvider.notifier).setIdlePolicy(v),
        //       );
        //     },
        //     items: [
        //       for (final p in BabyPlayIdlePolicy.values)
        //         DropdownMenuItem(value: p, child: Text(p.label)),
        //     ],
        //   ),
        // ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('娱乐界面颜色'),
          trailing: ColorIndicator(
            width: 36,
            height: 36,
            borderRadius: 8,
            color: prefs.bgColor,
            onSelectFocus: false,
            onSelect: () async {
              _report(ClientUsageEvents.babyPlayColorPickerOpen);
              await ColorPicker(
                color: prefs.bgColor,
                onColorChanged: (c) {
                  unawaited(
                    ref
                        .read(babyPlayPreferencesProvider.notifier)
                        .setBgColor(c),
                  );
                },
                pickersEnabled: const {
                  ColorPickerType.both: false,
                  ColorPickerType.primary: true,
                  ColorPickerType.accent: true,
                  ColorPickerType.bw: false,
                  ColorPickerType.custom: false,
                  ColorPickerType.wheel: true,
                },
              ).showPickerDialog(context);
            },
          ),
        ),
        const Divider(height: 32),
        Row(
          children: [
            Expanded(
              child: Text(
                '曲库（可用 ${enabled.length} 首）',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: '导入音频',
              onPressed: _importAudio,
              icon: const Icon(Icons.file_upload_outlined),
            ),
            IconButton(
              tooltip: _recording ? '结束录音' : '录音',
              onPressed: _toggleRecord,
              icon: Icon(
                _recording ? Icons.stop_circle_outlined : Icons.mic_none,
                color: _recording ? scheme.error : null,
              ),
            ),
          ],
        ),
        // Text(
        //   '导入支持 ${kBabyPlayImportExtensions.join(" / ")}；录音默认抬系统音量 20%',
        //   style: Theme.of(context).textTheme.bodySmall?.copyWith(
        //         color: scheme.onSurfaceVariant,
        //       ),
        // ),
        const SizedBox(height: 8),
        ...kBabyPlayBuiltinTracks.map((b) {
          final on = !prefs.disabledBuiltinIds.contains(b.id);
          final previewing = _previewId == b.id;
          return SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: IconButton(
              tooltip: previewing ? '停止试听' : '试听',
              onPressed: () => unawaited(
                _togglePreviewTrack(BabyPlayBuiltinRef(b)),
              ),
              icon: Icon(
                previewing
                    ? Icons.stop_circle_outlined
                    : Icons.play_circle_outline,
              ),
            ),
            title: Text(b.title),
            subtitle: const Text('内置'),
            value: on,
            onChanged: (v) async {
              final err = await ref
                  .read(babyPlayPreferencesProvider.notifier)
                  .setBuiltinEnabled(b.id, v);
              if (err != null && mounted) {
                showAppToast(err, tone: AppToastTone.error);
              } else if (err == null) {
                _report(
                  v
                      ? ClientUsageEvents.babyPlayBuiltinEnable(b.title)
                      : ClientUsageEvents.babyPlayBuiltinDisable(b.title),
                );
              }
            },
          );
        }),
        ...prefs.customTracks.map((c) {
          final kind =
              c.source == BabyPlayCustomSource.record ? '录音' : '导入';
          final previewing = _previewId == c.id;
          final boostPct = (c.systemVolumeBoost * 100).round();
          return Slidable(
            key: ValueKey('baby_play_custom_${c.id}'),
            endActionPane: ActionPane(
              motion: const DrawerMotion(),
              extentRatio: 0.45,
              children: [
                SlidableAction(
                  onPressed: (_) => unawaited(_renameCustom(c)),
                  backgroundColor: scheme.secondaryContainer,
                  foregroundColor: scheme.onSecondaryContainer,
                  icon: Icons.edit_outlined,
                  label: '命名',
                ),
                SlidableAction(
                  onPressed: (_) => unawaited(_deleteCustom(c)),
                  backgroundColor: scheme.errorContainer,
                  foregroundColor: scheme.onErrorContainer,
                  icon: Icons.delete_outline,
                  label: '删除',
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: IconButton(
                    tooltip: previewing ? '停止试听' : '试听',
                    onPressed: () => unawaited(
                      _togglePreviewTrack(BabyPlayCustomRef(c)),
                    ),
                    icon: Icon(
                      previewing
                          ? Icons.stop_circle_outlined
                          : Icons.play_circle_outline,
                    ),
                  ),
                  title: Text(c.title),
                  subtitle: Text('$kind · 抬系统音量 $boostPct%'),
                  value: c.enabled,
                  onChanged: (v) async {
                    final err = await ref
                        .read(babyPlayPreferencesProvider.notifier)
                        .setCustomEnabled(c.id, v);
                    if (err != null && mounted) {
                      showAppToast(err, tone: AppToastTone.error);
                    } else if (err == null) {
                      _report(
                        v
                            ? ClientUsageEvents.babyPlayCustomEnable(c.title)
                            : ClientUsageEvents.babyPlayCustomDisable(c.title),
                      );
                    }
                  },
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 56, right: 8),
                  child: Slider(
                    value: c.systemVolumeBoost,
                    min: kBabyPlayMinSystemVolumeBoost,
                    max: kBabyPlayMaxSystemVolumeBoost,
                    divisions: 10,
                    label: '$boostPct%',
                    onChanged: (v) {
                      unawaited(
                        ref
                            .read(babyPlayPreferencesProvider.notifier)
                            .setCustomSystemVolumeBoost(c.id, v),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        }),
        if (_recordingPath != null && _recording)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '录音中…',
              style: TextStyle(color: scheme.error),
            ),
          ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: enabled.isEmpty ? null : () => unawaited(_enterPlay()),
          icon: const Icon(Icons.toys_outlined),
          label: const Text('进入娱乐界面'),
        ),
      ],
    );
  }
}

/// 重命名弹窗：自行持有 [TextEditingController]，避免 pop 后父级过早 dispose。
class _RenameTrackDialog extends StatefulWidget {
  const _RenameTrackDialog({required this.initialTitle});

  final String initialTitle;

  @override
  State<_RenameTrackDialog> createState() => _RenameTrackDialogState();
}

class _RenameTrackDialogState extends State<_RenameTrackDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('重命名'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: '音频标题'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('保存'),
        ),
      ],
    );
  }
}
