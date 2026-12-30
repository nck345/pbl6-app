import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class AdminLogsScreen extends StatefulWidget {
  final AppState state;

  const AdminLogsScreen({super.key, required this.state});

  @override
  State<AdminLogsScreen> createState() => _AdminLogsScreenState();
}

class _AdminLogsScreenState extends State<AdminLogsScreen> {
  final _searchCtrl = TextEditingController();
  String _source = 'all';
  String _level = 'all';
  bool _paused = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_paused && mounted) {
        widget.state.fetchLogs(source: _source, level: _level);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final q = _searchCtrl.text.trim().toLowerCase();
    final total = s.logs.length;
    final warns = s.logs.where((l) => l['lv'] == 'WARN').length;
    final errs = s.logs.where((l) => l['lv'] == 'ERR').length;
    final shown = q.isEmpty
        ? s.logs
        : s.logs.where((l) => '${l['ts']} ${l['src']} ${l['lv']} ${l['msg']}'.toLowerCase().contains(q)).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: StatBox(label: 'Tổng dòng', value: '$total')),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'WARN', value: '$warns')),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'ERR', value: '$errs', isError: errs > 0)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: InputDecorator(
                      decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          isDense: true,
                          value: _source,
                          items: const [
                            DropdownMenuItem(value: 'all', child: Text('Tất cả nguồn')),
                            DropdownMenuItem(value: 'SYSTEM', child: Text('SYSTEM')),
                            DropdownMenuItem(value: 'AI_YOLO', child: Text('AI_YOLO')),
                            DropdownMenuItem(value: 'HC-SR04', child: Text('HC-SR04')),
                            DropdownMenuItem(value: 'GPS', child: Text('GPS')),
                            DropdownMenuItem(value: 'MPU6050', child: Text('MPU6050')),
                            DropdownMenuItem(value: 'VLM', child: Text('VLM')),
                            DropdownMenuItem(value: 'AUDIO_TTS', child: Text('AUDIO_TTS')),
                            DropdownMenuItem(value: 'GPIO_BTN', child: Text('GPIO_BTN')),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _source = v);
                            s.fetchLogs(source: _source, level: _level);
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InputDecorator(
                      decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          isDense: true,
                          value: _level,
                          items: const [
                            DropdownMenuItem(value: 'all', child: Text('Tất cả mức')),
                            DropdownMenuItem(value: 'INFO', child: Text('INFO')),
                            DropdownMenuItem(value: 'WARN', child: Text('WARN')),
                            DropdownMenuItem(value: 'ERR', child: Text('ERR')),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _level = v);
                            s.fetchLogs(source: _source, level: _level);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      decoration: const InputDecoration(hintText: 'Lọc theo nội dung...', isDense: true),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: _paused ? 'Tiếp tục' : 'Tạm dừng',
                    onPressed: () => setState(() => _paused = !_paused),
                    icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
                  ),
                  IconButton(
                    tooltip: 'Sao chép log',
                    onPressed: () async {
                      final txt = shown.map((l) => '[${l['ts']}] [${l['src']}] [${l['lv']}] ${l['msg']}').join('\n');
                      await Clipboard.setData(ClipboardData(text: txt));
                      if (context.mounted) showAppSnack(context, 'Đã sao chép ${shown.length} dòng log.');
                    },
                    icon: const Icon(Icons.copy_outlined, size: 20),
                  ),
                  IconButton(
                    tooltip: 'Xóa log',
                    onPressed: () async {
                      try {
                        await s.clearLogs();
                        if (context.mounted) showAppSnack(context, 'Đã xóa nhật ký.');
                      } catch (e) {
                        if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                      }
                    },
                    icon: const Icon(Icons.delete_outline, color: AppPalette.dng, size: 20),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF040711),
              borderRadius: BorderRadius.circular(12),
            ),
            child: shown.isEmpty
                ? const Center(child: Text('Không có dòng nhật ký phù hợp.', style: TextStyle(color: Colors.white54)))
                : ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (_, i) {
                      final l = shown[i];
                      final lv = (l['lv'] ?? '').toString();
                      final lvCol = lv == 'ERR'
                          ? const Color(0xFFFCA5A5)
                          : (lv == 'WARN' ? const Color(0xFFFCD34D) : const Color(0xFF38BDF8));
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text.rich(
                          TextSpan(
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 11, height: 1.35, color: Color(0xFFE2E8F0)),
                            children: [
                              TextSpan(text: '[${l['ts'] ?? ''}] ', style: const TextStyle(color: Colors.white38)),
                              TextSpan(text: '${l['src'] ?? ''} ', style: const TextStyle(color: Color(0xFFA5B4FC))),
                              TextSpan(text: '$lv ', style: TextStyle(color: lvCol, fontWeight: FontWeight.w700)),
                              TextSpan(text: (l['msg'] ?? '').toString()),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
