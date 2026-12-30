import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class AdminHwAudioScreen extends StatefulWidget {
  final AppState state;

  const AdminHwAudioScreen({super.key, required this.state});

  @override
  State<AdminHwAudioScreen> createState() => _AdminHwAudioScreenState();
}

class _AdminHwAudioScreenState extends State<AdminHwAudioScreen> {
  final _ttsCtrl = TextEditingController(text: 'Xin chào, đây là kiểm tra loa BlindNav');
  double? _vol;
  double? _cooldown;
  bool? _ttsEn;

  @override
  void dispose() {
    _ttsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final st = s.settings;
    final vol = (_vol ?? ((st['speaker_volume'] is num) ? (st['speaker_volume'] as num).toDouble() : 100.0)).clamp(0.0, 100.0);
    final cooldown = (_cooldown ?? ((st['tts_cooldown_s'] is num) ? (st['tts_cooldown_s'] as num).toDouble() : 3.0)).clamp(1.0, 30.0);
    final ttsEn = _ttsEn ?? (st['tts_enabled'] != false);
    final lastTts = (s.tel.tts['last_text'] ?? '').toString();

    Future<void> save() async {
      try {
        await s.updateSettings({
          'speaker_volume': vol.round(),
          'tts_enabled': ttsEn,
          'tts_cooldown_s': double.parse(cooldown.toStringAsFixed(1)),
        });
        if (context.mounted) showAppSnack(context, 'Đã lưu cấu hình âm thanh.');
      } catch (e) {
        if (context.mounted) showAppSnack(context, e.toString(), isError: true);
      }
    }

    Future<void> testSpeak() async {
      final txt = _ttsCtrl.text.trim();
      if (txt.isEmpty) return;
      try {
        await s.api.postJson('/api/tts', {'text': txt});
        if (context.mounted) showAppSnack(context, 'Đã gửi câu thử ra loa trên Pi.');
      } catch (e) {
        if (context.mounted) showAppSnack(context, e.toString(), isError: true);
      }
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: 'Âm thanh & Giọng nói',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Âm lượng loa trên hộp', style: TextStyle(fontWeight: FontWeight.w600)),
                  TagBadge('${vol.round()}%', kind: TagKind.info),
                ],
              ),
              Slider(
                value: vol,
                min: 0,
                max: 100,
                divisions: 20,
                onChanged: (v) => setState(() => _vol = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Bật hướng dẫn giọng nói TTS', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Tự động đọc vật cản và cảnh báo cho người đeo', style: TextStyle(fontSize: 12)),
                value: ttsEn,
                onChanged: (v) => setState(() => _ttsEn = v),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Thời gian nghỉ giữa 2 câu', style: TextStyle(fontWeight: FontWeight.w600)),
                  TagBadge('${AppConst.fmtNum(cooldown, 1)} s', kind: TagKind.neutral),
                ],
              ),
              Slider(
                value: cooldown,
                min: 1.0,
                max: 30.0,
                divisions: 58,
                onChanged: (v) => setState(() => _cooldown = v),
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: save, child: const Text('Lưu cấu hình âm thanh')),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Kiểm tra loa nhanh',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _ttsCtrl,
                decoration: const InputDecoration(labelText: 'Câu cần đọc thử'),
                onSubmitted: (_) => testSpeak(),
              ),
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: testSpeak,
                icon: const Icon(Icons.volume_up_outlined, size: 18),
                label: const Text('Phát thử qua loa Pi'),
              ),
              if (lastTts.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Câu phát gần nhất: "$lastTts"', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
