import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';

class RealtimeBus {
  final String url;
  WebSocketChannel? _channel;
  final _controller = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get stream => _controller.stream;

  // Queue messages until a connection is established (prevents lost emits on app start)
  final List<Map<String, dynamic>> _outbox = [];
  bool _connecting = false;

  RealtimeBus(this.url);

  Future<void> connect() async {
    if (_channel != null || _connecting) return;
    _connecting = true;
    try {
      _channel = WebSocketChannel.connect(Uri.parse(url));
      _channel!.stream.listen(
        (data) {
          try {
            final Map<String, dynamic> msg = json.decode(data as String);
            _controller.add(msg);
          } catch (_) {}
        },
        onDone: _reconnect,
        onError: (_) => _reconnect(),
      );
      // Give a moment for socket to be ready, then flush queued messages
      Future.delayed(const Duration(milliseconds: 100), _flushOutbox);
    } finally {
      _connecting = false;
    }
  }

  void _reconnect() {
    _channel = null;
    // Simple backoff
    Future.delayed(const Duration(seconds: 1), () {
      connect();
      // Attempt to flush again shortly after reconnect
      Future.delayed(const Duration(milliseconds: 200), _flushOutbox);
    });
  }

  void _flushOutbox() {
    final c = _channel;
    if (c == null) return;
    for (final msg in _outbox) {
      try {
        c.sink.add(json.encode(msg));
      } catch (_) {}
    }
    _outbox.clear();
  }

  void send(Map<String, dynamic> msg) {
    final c = _channel;
    if (c != null) {
      c.sink.add(json.encode(msg));
    } else {
      _outbox.add(msg);
      // Ensure a connection attempt is in-flight
      connect();
    }
  }

  Future<void> dispose() async {
    await _channel?.sink.close();
    await _controller.close();
    _outbox.clear();
  }
}
