import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants.dart';
import '../../data/services/ptt_service.dart';
import '../../state/app_state.dart';
import 'common.dart';

class PttButton extends StatefulWidget {
  final AppState state;

  const PttButton({super.key, required this.state});

  @override
  State<PttButton> createState() => _PttButtonState();
}

class _PttButtonState extends State<PttButton> {
  final _ptt = PttService();
  bool _recording = false;
  bool _sending = false;
  int _elapsedMs = 0;
  DateTime? _startedAt;
  Timer? _tickTimer;
  Timer? _maxTimer;
  String _status = 'Nhấn giữ để nói trực tiếp qua loa hộp đeo';

  @override
  void dispose() {
    _tickTimer?.cancel();
    _maxTimer?.cancel();
    if (_recording) _ptt.cancel();
    super.dispose();
  }

  Future<void> _onDown() async {
    if (_recording || _sending) return;
    try {
      final ok = await _ptt.hasPermission();
      if (!ok) {
        final granted = await _ptt.requestPermission();
        if (!mounted) return;
        showAppSnack(
          context,
          granted ? 'Đã cấp quyền micro, nhấn giữ lại để nói.' : 'Chưa được cấp quyền micro.',
          isWarn: granted,
          isError: !granted,
        );
        return;
      }
      await _ptt.start();
      HapticFeedback.mediumImpact();
      _startedAt = DateTime.now();
      setState(() {
        _recording = true;
        _elapsedMs = 0;
        _status = 'Đang thu... 0.0s';
      });
      _tickTimer = Timer.periodic(const Duration(milliseconds: 150), (_) {
        if (!mounted || _startedAt == null) return;
        final ms = DateTime.now().difference(_startedAt!).inMilliseconds;
        setState(() {
          _elapsedMs = ms;
          _status = 'Đang thu... ${(ms / 1000).toStringAsFixed(1)}s';
        });
      });
      _maxTimer = Timer(const Duration(seconds: 30), _onUp);
    } catch (e) {
      if (mounted) {
        setState(() => _status = e.toString());
        showAppSnack(context, e.toString(), isError: true);
      }
    }
  }

  Future<void> _onUp() async {
    if (!_recording) return;
    _tickTimer?.cancel();
    _maxTimer?.cancel();
    _tickTimer = null;
    _maxTimer = null;
    final durMs = _startedAt == null ? _elapsedMs : DateTime.now().difference(_startedAt!).inMilliseconds;
    _startedAt = null;
    setState(() => _recording = false);
    if (durMs < 250) {
      await _ptt.cancel();
      if (mounted) setState(() => _status = 'Nhấn giữ lâu hơn một chút để thu âm.');
      return;
    }
    setState(() {
      _sending = true;
      _status = 'Đang gửi âm thanh...';
    });
    try {
      final wav = await _ptt.stop();
      HapticFeedback.lightImpact();
      if (wav == null || wav.length <= 44) {
        throw Exception('Không thu được âm thanh.');
      }
      await widget.state.api.uploadVoiceMessage(wav);
      if (mounted) {
        setState(() => _status = 'Đã phát qua loa hộp đeo.');
        showAppSnack(context, 'Đã phát giọng nói qua loa trên hộp.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = e.toString());
        showAppSnack(context, e.toString(), isError: true);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = _recording ? AppPalette.dng : AppPalette.pri2;
    return Row(
      children: [
        Listener(
          onPointerDown: (_) => _onDown(),
          onPointerUp: (_) => _onUp(),
          onPointerCancel: (_) => _onUp(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _sending ? Colors.grey : bg,
              borderRadius: BorderRadius.circular(10),
              boxShadow: _recording
                  ? [BoxShadow(color: AppPalette.dng.withValues(alpha: 0.4), blurRadius: 10, spreadRadius: 2)]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_sending)
                  const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                else
                  Icon(_recording ? Icons.graphic_eq : Icons.mic_none, color: Colors.white, size: 18),
                const SizedBox(width: 6),
                Text(
                  _recording ? 'Thả để gửi' : (_sending ? 'Đang gửi...' : 'Giữ để nói'),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(_status, style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
        ),
      ],
    );
  }
}
