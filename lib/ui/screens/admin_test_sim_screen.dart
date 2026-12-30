import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class AdminTestSimScreen extends StatefulWidget {
  final AppState state;

  const AdminTestSimScreen({super.key, required this.state});

  @override
  State<AdminTestSimScreen> createState() => _AdminTestSimScreenState();
}

class _AdminTestSimScreenState extends State<AdminTestSimScreen> {
  final _ttsCtrl = TextEditingController();

  @override
  void dispose() {
    _ttsCtrl.dispose();
    super.dispose();
  }

  Future<void> _setScenario(String sc) async {
    try {
      await widget.state.api.postJson('/api/hardware/simulate', {'scenario': sc});
      if (mounted) showAppSnack(context, 'Đã chuyển kịch bản: $sc');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _speak(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    try {
      await widget.state.api.postJson('/api/tts', {'text': clean});
      if (mounted) showAppSnack(context, 'Đã phát TTS thử nghiệm.');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final sc = s.tel.scenario;
    final camMode = (s.tel.hardware['camera']?['mode'] ?? 'camera').toString();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (sc != 'real')
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppPalette.wrn.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppPalette.wrn.withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Đang chạy mô phỏng kịch bản: $sc',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () => _setScenario('real'),
                  child: const Text('Thoát mô phỏng'),
                ),
              ],
            ),
          ),
        SectionCard(
          title: 'Mô phỏng kịch bản cảm biến',
          trailing: TagBadge(sc == 'real' ? 'PHẦN CỨNG THẬT' : 'MÔ PHỎNG', kind: sc == 'real' ? TagKind.ok : TagKind.warn),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonal(onPressed: () => _setScenario('real'), child: const Text('Chế độ thật')),
                  FilledButton.tonal(onPressed: () => _setScenario('normal'), child: const Text('Đi bình thường')),
                  FilledButton.tonal(onPressed: () => _setScenario('emergency'), child: const Text('Vật cản khẩn cấp')),
                  FilledButton.tonal(onPressed: () => _setScenario('invisible'), child: const Text('Vật cản trong suốt')),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppPalette.dng),
                onPressed: () async {
                  try {
                    await s.api.postJson('/api/sos/simulate', {'action': 'fall'});
                    if (context.mounted) showAppSnack(context, 'Đã kích hoạt mô phỏng té ngã.');
                  } catch (e) {
                    if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                  }
                },
                icon: const Icon(Icons.warning_amber, size: 18),
                label: const Text('Mô phỏng té ngã SOS'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final next = camMode == 'video' ? 'camera' : 'video';
                  try {
                    await s.api.postJson('/api/hardware/camera/source', {'mode': next});
                    if (context.mounted) showAppSnack(context, next == 'video' ? 'Đã chuyển sang video mẫu.' : 'Đã chuyển về camera thật.');
                  } catch (e) {
                    if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                  }
                },
                icon: const Icon(Icons.movie_outlined, size: 18),
                label: Text(camMode == 'video' ? 'Tắt video mẫu, dùng camera thật' : 'Bật video mẫu để test'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Thử nghiệm giọng nói TTS',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ttsCtrl,
                      decoration: const InputDecoration(hintText: 'Nhập nội dung đọc thử...'),
                      onSubmitted: _speak,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: () => _speak(_ttsCtrl.text), child: const Text('Đọc')),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final q in const ['Có người phía trước', 'Có cột bên phải', 'Có cầu thang'])
                    ActionChip(label: Text(q, style: const TextStyle(fontSize: 11.5)), onPressed: () => _speak(q)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
