import 'package:record/record.dart';

/// 幼儿娱乐录音配置：AAC + AGC；非 ASR PCM。
abstract final class BabyPlayRecordConfig {
  static const fileAac = RecordConfig(
    encoder: AudioEncoder.aacLc,
    autoGain: true,
    noiseSuppress: false,
    echoCancel: false,
    androidConfig: AndroidRecordConfig(
      audioSource: AndroidAudioSource.mic,
    ),
  );
}
