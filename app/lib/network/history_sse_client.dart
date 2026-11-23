import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../api/app_debug_log.dart';
import '../data/feed_repository.dart';

/// 喂养历史 SSE：Bearer + deviceNo，解析 `event: history` data JSON。
class HistorySseClient {
  HistorySseClient({
    required this.url,
    required this.accessTokenProvider,
    required this.deviceNoProvider,
    required this.onApplicationFrame,
    required this.trySilentRefresh,
    required this.onUnauthorizedHardFailure,
    this.channelLabel = 'history-sse',
  });

  final String url;
  final String? Function() accessTokenProvider;
  final String? Function() deviceNoProvider;
  final void Function(Map<String, dynamic> frame) onApplicationFrame;
  final Future<bool> Function() trySilentRefresh;
  final Future<void> Function() onUnauthorizedHardFailure;
  final String channelLabel;

  var _connectionDesired = false;
  var _subscribeActive = false;
  var _ready = false;
  var _phase = HistoryWsPhase.disconnected;
  var _disposed = false;
  var _generation = 0;
  var _retryIndex = 0;
  var _retriesPaused = false;
  http.Client? _httpClient;
  StreamSubscription<List<int>>? _byteSub;
  Timer? _retryTimer;
  final _readyController = StreamController<bool>.broadcast();
  final _phaseController = StreamController<HistoryWsPhase>.broadcast();
  final _rng = Random();

  static const _maxRetries = 5;
  static const _retryBaseMs = 400;

  bool get connectionDesired => _connectionDesired;
  bool get isReady => _ready;
  HistoryWsPhase get phase => _phase;
  Stream<bool> get readyStream => _readyController.stream;
  Stream<HistoryWsPhase> get phaseStream => _phaseController.stream;

  void setSubscribeActive(bool active) {
    _subscribeActive = active;
    if (!active) {
      _cancelRetry();
      _tearDown(emitDisconnected: true);
    } else if (_connectionDesired) {
      _resetRetry();
      unawaited(_ensureConnect());
    }
  }

  void setConnectionDesired(bool desired) {
    final was = _connectionDesired;
    _connectionDesired = desired;
    if (desired) {
      if (!was) _resetRetry();
      unawaited(_ensureConnect());
    } else {
      _cancelRetry();
      _tearDown(emitDisconnected: true);
    }
  }

  void resetStrike() {
    _resetRetry();
    if (_phase == HistoryWsPhase.gaveUp) {
      _emitPhase(HistoryWsPhase.disconnected);
    }
  }

  Future<void> reconnect({bool resetStrike = false}) async {
    if (resetStrike) this.resetStrike();
    _log('manual reconnect resetStrike=$resetStrike phase=$_phase');
    _tearDown(emitDisconnected: false);
    if (_phase == HistoryWsPhase.gaveUp) return;
    await _ensureConnect();
  }

  void onAppLifecycleResumed() {
    if (_phase == HistoryWsPhase.gaveUp) return;
    if (_ready) return;
    if (!_connectionDesired || !_subscribeActive) return;
    if (_retryTimer != null || _byteSub != null) return;
    unawaited(reconnect());
  }

  Future<({bool ready, HistoryWsPhase phase, String detail})>
      waitForReadyOrTerminal({
    Duration timeout = const Duration(seconds: 25),
  }) async {
    if (_ready) {
      return (ready: true, phase: _phase, detail: 'already-ready');
    }
    if (_phase == HistoryWsPhase.gaveUp) {
      return (ready: false, phase: _phase, detail: 'gave-up');
    }
    final completer = Completer<({bool ready, HistoryWsPhase phase, String detail})>();
    late StreamSubscription<bool> readySub;
    late StreamSubscription<HistoryWsPhase> phaseSub;
    Timer? timer;

    void finish(({bool ready, HistoryWsPhase phase, String detail}) r) {
      if (completer.isCompleted) return;
      timer?.cancel();
      readySub.cancel();
      phaseSub.cancel();
      completer.complete(r);
    }

    readySub = readyStream.listen((ok) {
      if (ok) finish((ready: true, phase: _phase, detail: 'ready'));
    });
    phaseSub = phaseStream.listen((p) {
      if (p == HistoryWsPhase.gaveUp) {
        finish((ready: false, phase: p, detail: 'gave-up'));
      }
    });
    timer = Timer(timeout, () {
      finish((ready: _ready, phase: _phase, detail: 'timeout'));
    });
    return completer.future;
  }

  void dispose() {
    _disposed = true;
    setConnectionDesired(false);
    if (!_readyController.isClosed) _readyController.close();
    if (!_phaseController.isClosed) _phaseController.close();
  }

  Future<void> _ensureConnect() async {
    if (_disposed) return;
    if (!_connectionDesired || !_subscribeActive) return;
    if (url.isEmpty) return;
    if (_byteSub != null) return;

    final dn = deviceNoProvider()?.trim() ?? '';
    final token = accessTokenProvider()?.trim() ?? '';
    if (dn.isEmpty || token.isEmpty) {
      _log('skip connect: missing token or deviceNo');
      _scheduleRetry('precondition');
      return;
    }

    final gen = ++_generation;
    _emitPhase(HistoryWsPhase.autoReconnecting);
    _emitReady(false);

    final uri = Uri.parse(url).replace(queryParameters: {
      ...Uri.parse(url).queryParameters,
      'deviceNo': dn,
    });

    final client = http.Client();
    _httpClient = client;
    try {
      final request = http.Request('GET', uri)
        ..headers['Accept'] = 'text/event-stream'
        ..headers['Cache-Control'] = 'no-cache'
        ..headers['Authorization'] = 'Bearer $token';
      final streamed = await client.send(request);
      if (_disposed || gen != _generation || !_connectionDesired) {
        client.close();
        return;
      }

      if (streamed.statusCode == 401) {
        client.close();
        _httpClient = null;
        final ok = await trySilentRefresh();
        if (!ok) {
          await onUnauthorizedHardFailure();
          _connectionDesired = false;
          _emitPhase(HistoryWsPhase.disconnected);
          _emitReady(false);
          return;
        }
        _scheduleRetry('auth-refresh');
        return;
      }

      if (streamed.statusCode != 200) {
        _log('skip connect: http=${streamed.statusCode}');
        client.close();
        _httpClient = null;
        _scheduleRetry('http');
        return;
      }

      _resetRetry();
      _emitReady(true);
      _emitPhase(HistoryWsPhase.ready);
      _log('sse open gen=$gen');

      var buffer = '';
      var currentEvent = '';
      _byteSub = streamed.stream.listen(
        (bytes) {
          if (_disposed || gen != _generation) return;
          buffer += utf8.decode(bytes, allowMalformed: true);
          var lineEnd = 0;
          while ((lineEnd = buffer.indexOf('\n')) != -1) {
            final rawLine = buffer.substring(0, lineEnd);
            buffer = buffer.substring(lineEnd + 1);
            final line = rawLine.endsWith('\r')
                ? rawLine.substring(0, rawLine.length - 1)
                : rawLine;
            if (line.isEmpty) {
              currentEvent = '';
              continue;
            }
            if (line.startsWith(':')) continue; // comment / heartbeat
            if (line.startsWith('event:')) {
              currentEvent = line.substring(6).trim();
              continue;
            }
            if (line.startsWith('data:')) {
              final data = line.substring(5).trim();
              if (data.isEmpty) continue;
              if (currentEvent.isNotEmpty &&
                  currentEvent != 'history' &&
                  currentEvent != 'message' &&
                  currentEvent != 'ping') {
                continue;
              }
              if (currentEvent == 'ping') continue;
              _handleData(data);
            }
          }
        },
        onError: (Object e) {
          _log('sse err=$e');
          _onStreamEnded(gen);
        },
        onDone: () => _onStreamEnded(gen),
        cancelOnError: true,
      );
    } catch (e) {
      _log('sse connect err=$e');
      client.close();
      if (identical(_httpClient, client)) _httpClient = null;
      if (!_disposed && gen == _generation && _connectionDesired) {
        _scheduleRetry('connect');
      }
    }
  }

  void _handleData(String data) {
    try {
      final decoded = jsonDecode(data);
      if (decoded is! Map<String, dynamic>) return;
      onApplicationFrame(decoded);
    } catch (e) {
      _log('sse data parse err=$e');
    }
  }

  void _onStreamEnded(int gen) {
    if (_disposed || gen != _generation) return;
    _byteSub = null;
    _httpClient?.close();
    _httpClient = null;
    _emitReady(false);
    if (_connectionDesired && _subscribeActive) {
      _scheduleRetry('stream-end');
    } else {
      _emitPhase(HistoryWsPhase.disconnected);
    }
  }

  void _scheduleRetry(String reason) {
    if (_disposed || !_connectionDesired || !_subscribeActive) return;
    if (_retriesPaused) return;
    if (_retryIndex >= _maxRetries) {
      _retriesPaused = true;
      _emitPhase(HistoryWsPhase.gaveUp);
      _log('gave up after $_maxRetries ($reason)');
      return;
    }
    if (_retryTimer != null) return;
    _emitPhase(HistoryWsPhase.autoReconnecting);
    final baseMs = min(_retryBaseMs * (1 << _retryIndex), 5000);
    final delay = Duration(milliseconds: baseMs + _rng.nextInt(250));
    _retryIndex++;
    _log('retry reason=$reason attempt=$_retryIndex/$_maxRetries delayMs=${delay.inMilliseconds}');
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      unawaited(_ensureConnect());
    });
  }

  void _resetRetry() {
    _retryIndex = 0;
    _retriesPaused = false;
    _cancelRetry();
  }

  void _cancelRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _tearDown({required bool emitDisconnected}) {
    _generation++;
    _byteSub?.cancel();
    _byteSub = null;
    _httpClient?.close();
    _httpClient = null;
    _emitReady(false);
    if (emitDisconnected) _emitPhase(HistoryWsPhase.disconnected);
  }

  void _emitReady(bool v) {
    if (_ready == v) return;
    _ready = v;
    if (!_readyController.isClosed) _readyController.add(v);
  }

  void _emitPhase(HistoryWsPhase next) {
    if (_phase == next) return;
    _phase = next;
    if (!_phaseController.isClosed) _phaseController.add(next);
  }

  void _log(String msg) => AppDebugLog.wsTransport('$channelLabel $msg');
}
