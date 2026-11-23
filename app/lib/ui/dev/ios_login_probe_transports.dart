import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/env.dart';
import '../../network/history_sse_client.dart';
import '../../providers/session_provider.dart';
import '../../voice/voice_asr_ws_client.dart';

/// 探针页专用传输（不 mount UCG repo，避免 unread/push 副作用）。
class IosLoginProbeTransports {
  HistorySseClient? _historyClient;
  VoiceAsrWsClient? _voiceAsrClient;

  Future<ProbeWsOutcome> connectHistory({
    required WidgetRef ref,
    required String deviceNo,
  }) async {
    if (AppEnv.disablePangbaoWebSocketSpike) {
      return ProbeWsOutcome.skipped('DISABLE_PANGBAO_WS');
    }
    if (AppEnv.historySseUrlEffective.isEmpty) {
      return ProbeWsOutcome.skipped('history sse url empty');
    }
    if (deviceNo.isEmpty) {
      return ProbeWsOutcome.skipped('deviceNo empty');
    }
    _tearDownHistory();
    final client = HistorySseClient(
      url: AppEnv.historySseUrlEffective,
      channelLabel: 'probe-history-sse',
      accessTokenProvider: () => ref.read(sessionProvider).accessToken,
      deviceNoProvider: () => deviceNo,
      onApplicationFrame: (_) {},
      trySilentRefresh: () => ref.read(sessionProvider).trySilentRefresh(),
      onUnauthorizedHardFailure: () async {},
    );
    _historyClient = client;
    client.setSubscribeActive(true);
    client.setConnectionDesired(true);
    return _awaitSseReady(client);
  }

  Future<ProbeWsOutcome> connectVoiceAsr({required String deviceNo}) async {
    if (AppEnv.disablePangbaoWebSocketSpike) {
      return ProbeWsOutcome.skipped('DISABLE_PANGBAO_WS');
    }
    if (AppEnv.wsVoiceAsrUrlEffective.isEmpty) {
      return ProbeWsOutcome.skipped('voice asr url empty');
    }
    if (deviceNo.isEmpty) {
      return ProbeWsOutcome.skipped('deviceNo empty');
    }
    _tearDownVoiceAsr();
    final client = VoiceAsrWsClient(
      wsUrl: AppEnv.wsVoiceAsrUrlEffective,
      deviceNoGetter: () => deviceNo,
    );
    _voiceAsrClient = client;
    final sw = Stopwatch()..start();
    final ok = await client.connect();
    if (ok) {
      return ProbeWsOutcome.ok('ready', sw.elapsedMilliseconds);
    }
    return ProbeWsOutcome.fail('connect failed', sw.elapsedMilliseconds);
  }

  /// UCG chat WS 已拆除；探针保留入口返回 skipped。
  Future<ProbeWsOutcome> connectChat({
    required WidgetRef ref,
    required bool forceIgnoreWxId,
  }) async {
    return ProbeWsOutcome.skipped('ucg-chat-ws-retired');
  }

  Future<ProbeWsOutcome> _awaitSseReady(HistorySseClient client) async {
    final sw = Stopwatch()..start();
    final r = await client.waitForReadyOrTerminal(
      timeout: const Duration(seconds: 15),
    );
    if (r.ready) {
      return ProbeWsOutcome.ok('ready', sw.elapsedMilliseconds);
    }
    return ProbeWsOutcome.fail(
      '${r.detail} phase=${r.phase.name}',
      sw.elapsedMilliseconds,
    );
  }

  void disconnectAll() {
    _tearDownHistory();
    _tearDownVoiceAsr();
  }

  void dispose() => disconnectAll();

  void _tearDownHistory() {
    _historyClient?.setSubscribeActive(false);
    _historyClient?.setConnectionDesired(false);
    _historyClient?.dispose();
    _historyClient = null;
  }

  void _tearDownVoiceAsr() {
    final client = _voiceAsrClient;
    _voiceAsrClient = null;
    if (client != null) {
      unawaited(client.dispose());
    }
  }
}

class ProbeWsOutcome {
  const ProbeWsOutcome._({
    required this.skipped,
    required this.ok,
    required this.elapsedMs,
    this.detail,
  });

  final bool skipped;
  final bool ok;
  final int elapsedMs;
  final String? detail;

  factory ProbeWsOutcome.ok(String detail, int elapsedMs) =>
      ProbeWsOutcome._(skipped: false, ok: true, elapsedMs: elapsedMs, detail: detail);

  factory ProbeWsOutcome.fail(String detail, int elapsedMs) =>
      ProbeWsOutcome._(skipped: false, ok: false, elapsedMs: elapsedMs, detail: detail);

  factory ProbeWsOutcome.skipped(String reason) =>
      ProbeWsOutcome._(skipped: true, ok: true, elapsedMs: 0, detail: reason);
}
