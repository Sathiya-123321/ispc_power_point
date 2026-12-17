// lib/services/remote_control_service.dart
// WebSocket server for phone remote control & live polling.
// Uses dart:io HttpServer + WebSocketTransformer (client-only web_socket_channel
// is NOT used for the server side).

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// Commands that a connected phone client can send.
enum RemoteCommand { next, prev, end, vote }

/// A parsed command, optionally carrying a vote option (A/B/C/D).
class RemoteEvent {
  final RemoteCommand command;

  /// Only set when [command] == [RemoteCommand.vote].
  final String? voteOption;

  const RemoteEvent(this.command, {this.voteOption});
}

/// Hosts a tiny HTTP + WebSocket server on port 4040.
///
/// Phones navigate to http://[localIp]:4040 to get a controller page,
/// then upgrade to a WebSocket for real-time commands.
class RemoteControlService {
  static const int _port = 4040;

  HttpServer? _server;
  final _connectedSockets = <WebSocket>[];

  final _commandController = StreamController<RemoteEvent>.broadcast();

  late final String _pairingCode;
  String _localIp = '';
  int _connectionCount = 0;

  final _connectionCountController = StreamController<int>.broadcast();

  RemoteControlService() {
    _pairingCode = _generateCode();
  }

  // ── Public getters ────────────────────────────────────────────────────────

  String get pairingCode => _pairingCode;
  String get localIp => _localIp;
  String get wsUrl => 'ws://$_localIp:$_port';
  String get httpUrl => 'http://$_localIp:$_port';
  int get connectionCount => _connectionCount;

  Stream<RemoteEvent> get commands => _commandController.stream;
  Stream<int> get connectionCounts => _connectionCountController.stream;

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  /// Starts the HTTP/WebSocket server. Throws if it cannot bind.
  Future<void> start() async {
    _localIp = await _getLocalIp();
    _server = await HttpServer.bind(InternetAddress.anyIPv4, _port);
    _serve(_server!);
  }

  /// Stops the server and cleans up.
  Future<void> stop() async {
    for (final ws in List<WebSocket>.from(_connectedSockets)) {
      await ws.close();
    }
    _connectedSockets.clear();
    await _server?.close(force: true);
    _server = null;
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  void _serve(HttpServer server) {
    server.listen(
      (HttpRequest request) async {
        if (WebSocketTransformer.isUpgradeRequest(request)) {
          // WebSocket upgrade
          final ws = await WebSocketTransformer.upgrade(request);
          _onSocketConnected(ws);
        } else {
          // Serve the mobile HTML page
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.html
            ..write(buildMobilePage())
            ..close();
        }
      },
      onError: (_) {
        /* server closed */
      },
    );
  }

  void _onSocketConnected(WebSocket ws) {
    _connectedSockets.add(ws);
    _connectionCount++;
    _connectionCountController.add(_connectionCount);

    ws.listen(
      (data) {
        if (data is String) {
          _handleMessage(data);
        }
      },
      onDone: () {
        _connectedSockets.remove(ws);
        _connectionCount = max(0, _connectionCount - 1);
        _connectionCountController.add(_connectionCount);
      },
      onError: (_) {
        _connectedSockets.remove(ws);
        _connectionCount = max(0, _connectionCount - 1);
        _connectionCountController.add(_connectionCount);
      },
      cancelOnError: true,
    );
  }

  void _handleMessage(String raw) {
    try {
      final Map<String, dynamic> msg = jsonDecode(raw) as Map<String, dynamic>;
      final cmd = msg['cmd'] as String?;
      switch (cmd) {
        case 'next':
          _commandController.add(const RemoteEvent(RemoteCommand.next));
        case 'prev':
          _commandController.add(const RemoteEvent(RemoteCommand.prev));
        case 'end':
          _commandController.add(const RemoteEvent(RemoteCommand.end));
        case 'vote':
          final option = msg['option'] as String?;
          _commandController.add(
            RemoteEvent(RemoteCommand.vote, voteOption: option),
          );
        default:
          break;
      }
    } catch (_) {
      // Ignore malformed messages
    }
  }

  static String _generateCode() {
    final rng = Random.secure();
    return (100000 + rng.nextInt(900000)).toString();
  }

  static Future<String> _getLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) return addr.address;
        }
      }
    } catch (_) {}
    return '127.0.0.1';
  }

  // ── Mobile page ───────────────────────────────────────────────────────────

  /// Returns a self-contained HTML page for the phone browser.
  String buildMobilePage() =>
      '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8"/>
  <meta name="viewport" content="width=device-width,initial-scale=1"/>
  <title>ISPC Remote</title>
  <style>
    *{box-sizing:border-box;margin:0;padding:0}
    body{background:#1A1A2E;color:#fff;font-family:sans-serif;display:flex;
         flex-direction:column;align-items:center;padding:24px;gap:20px}
    h1{font-size:1.6rem;color:#D24726;letter-spacing:.05em}
    .code{font-size:2.2rem;font-weight:bold;letter-spacing:.4em;
          color:#BFDBFF;padding:10px 24px;border:2px solid #BFDBFF;
          border-radius:12px}
    .section{width:100%;max-width:360px}
    h2{font-size:1rem;opacity:.7;margin-bottom:12px;text-align:center}
    .row{display:flex;gap:12px;justify-content:center}
    button{flex:1;padding:22px 0;border:none;border-radius:14px;
           font-size:1.3rem;font-weight:bold;cursor:pointer;
           transition:opacity .15s}
    button:active{opacity:.7}
    .btn-nav{background:#D24726;color:#fff}
    .btn-vote{background:#EAF2FB;color:#1A1A2E}
    #status{font-size:.85rem;opacity:.5;margin-top:8px}
  </style>
</head>
<body>
  <h1>ISPC Remote</h1>
  <div class="code">$_pairingCode</div>

  <div class="section">
    <h2>Navigation</h2>
    <div class="row">
      <button class="btn-nav" onclick="send('prev')">◀ Prev</button>
      <button class="btn-nav" onclick="send('next')">Next ▶</button>
    </div>
  </div>

  <div class="section">
    <h2>Vote</h2>
    <div class="row">
      <button class="btn-vote" onclick="vote('A')">A</button>
      <button class="btn-vote" onclick="vote('B')">B</button>
      <button class="btn-vote" onclick="vote('C')">C</button>
      <button class="btn-vote" onclick="vote('D')">D</button>
    </div>
  </div>

  <div id="status">Connecting…</div>

  <script>
    const host = location.host;
    const ws = new WebSocket('ws://' + host);
    ws.onopen  = () => { document.getElementById('status').textContent = '● Connected'; };
    ws.onclose = () => { document.getElementById('status').textContent = '○ Disconnected'; };
    function send(cmd){ if(ws.readyState===1) ws.send(JSON.stringify({cmd})); }
    function vote(opt){ if(ws.readyState===1) ws.send(JSON.stringify({cmd:'vote',option:opt})); }
  </script>
</body>
</html>''';
}
