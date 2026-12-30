import 'package:flutter/services.dart';

class PttService {
  static const _ch = MethodChannel('com.blindnav.pbl6/ptt');

  Future<bool> hasPermission() async => (await _ch.invokeMethod<bool>('hasPermission')) ?? false;

  Future<bool> requestPermission() async => (await _ch.invokeMethod<bool>('requestPermission')) ?? false;

  Future<void> start() async {
    await _ch.invokeMethod<bool>('start');
  }

  Future<Uint8List?> stop() async => _ch.invokeMethod<Uint8List>('stop');

  Future<void> cancel() async {
    await _ch.invokeMethod<void>('cancel');
  }
}
