import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../core/constants.dart';

class WsService {
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _retryTimer;
  bool _disposed = false;
  String? _token;

  void Function(Map<String, dynamic> payload)? onData;
  void Function(bool connected)? onStatus;
  void Function()? onUnauthorized;

  void connect(String token) {
    _disposed = false;
    _token = token;
    _open();
  }

  void _open() {
    _closeInner();
    final tok = _token;
    if (_disposed || tok == null || tok.isEmpty) return;
    final wsUri = Uri.parse(
      '${AppConst.wsBaseUrl}/ws/telemetry?token=${Uri.encodeQueryComponent(tok)}',
    );
    try {
      final ch = WebSocketChannel.connect(wsUri);
      _channel = ch;
      onStatus?.call(true);
      _sub = ch.stream.listen(
        (event) {
          try {
            final parsed = jsonDecode(event.toString());
            if (parsed is Map<String, dynamic>) onData?.call(parsed);
          } catch (_) {}
        },
        onError: (_) {
          onStatus?.call(false);
          _scheduleRetry();
        },
        onDone: () {
          final code = ch.closeCode;
          onStatus?.call(false);
          if (code == 4401) {
            onUnauthorized?.call();
            return;
          }
          _scheduleRetry();
        },
        cancelOnError: true,
      );
    } catch (_) {
      onStatus?.call(false);
      _scheduleRetry();
    }
  }

  void _scheduleRetry() {
    if (_disposed) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 2), _open);
  }

  void _closeInner() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _sub?.cancel();
    _sub = null;
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }

  void stop() {
    _disposed = true;
    _token = null;
    _closeInner();
  }
}
