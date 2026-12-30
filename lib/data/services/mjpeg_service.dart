import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../core/constants.dart';

class MjpegService {
  final ValueNotifier<Uint8List?> frame = ValueNotifier<Uint8List?>(null);
  final ValueNotifier<bool> hasError = ValueNotifier<bool>(false);
  http.Client? _client;
  StreamSubscription<List<int>>? _sub;
  Timer? _retry;
  bool _running = false;
  String? _token;

  void start(String token) {
    if (_running && _token == token) return;
    stop();
    _token = token;
    _running = true;
    _connect();
  }

  Future<void> _connect() async {
    if (!_running || _token == null || _token!.isEmpty) return;
    _closeStream();
    final client = http.Client();
    _client = client;
    try {
      final req = http.Request(
        'GET',
        Uri.parse('${AppConst.baseUrl}/api/video_feed?t=${DateTime.now().millisecondsSinceEpoch}'),
      );
      req.headers['Authorization'] = 'Bearer $_token';
      final res = await client.send(req).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) {
        hasError.value = true;
        _scheduleRetry();
        return;
      }
      hasError.value = false;
      final buf = BytesBuilder(copy: false);
      var bytes = Uint8List(0);
      _sub = res.stream.listen(
        (chunk) {
          buf.add(chunk);
          bytes = buf.toBytes();
          while (true) {
            final soi = _indexOf(bytes, 0xFF, 0xD8, 0);
            if (soi < 0) {
              if (bytes.length > 200000) {
                buf.clear();
                bytes = Uint8List(0);
              }
              break;
            }
            final eoi = _indexOf(bytes, 0xFF, 0xD9, soi + 2);
            if (eoi < 0) break;
            final end = eoi + 2;
            frame.value = Uint8List.fromList(Uint8List.sublistView(bytes, soi, end));
            final remain = bytes.length - end;
            buf.clear();
            if (remain > 0) {
              final tail = Uint8List.fromList(Uint8List.sublistView(bytes, end));
              buf.add(tail);
              bytes = tail;
            } else {
              bytes = Uint8List(0);
            }
          }
        },
        onError: (_) {
          hasError.value = true;
          _scheduleRetry();
        },
        onDone: () {
          if (_running) {
            hasError.value = true;
            _scheduleRetry();
          }
        },
        cancelOnError: true,
      );
    } catch (_) {
      hasError.value = true;
      _scheduleRetry();
    }
  }

  int _indexOf(Uint8List data, int b0, int b1, int start) {
    final len = data.length - 1;
    for (int i = start; i < len; ++i) {
      if (data[i] == b0 && data[i + 1] == b1) return i;
    }
    return -1;
  }

  void _scheduleRetry() {
    if (!_running) return;
    _retry?.cancel();
    _retry = Timer(const Duration(seconds: 2), _connect);
  }

  void _closeStream() {
    _retry?.cancel();
    _retry = null;
    _sub?.cancel();
    _sub = null;
    _client?.close();
    _client = null;
  }

  void stop() {
    _running = false;
    _token = null;
    _closeStream();
  }

  void dispose() {
    stop();
    frame.dispose();
    hasError.dispose();
  }
}
