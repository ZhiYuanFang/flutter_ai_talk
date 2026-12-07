import 'package:audioplayers/audioplayers.dart';

import 'baby_play_models.dart';

/// 播放器幅度：录音与其它曲一律 1.0（响度靠系统音量会话抬升）。
double babyPlayVolumeForTrack(BabyPlayTrack track) => 1.0;

Future<void> babyPlayApplyVolume(AudioPlayer player, BabyPlayTrack track) {
  return player.setVolume(babyPlayVolumeForTrack(track));
}
