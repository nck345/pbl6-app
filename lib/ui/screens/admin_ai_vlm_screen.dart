import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class AdminAiVlmScreen extends StatefulWidget {
  final AppState state;

  const AdminAiVlmScreen({super.key, required this.state});

  @override
  State<AdminAiVlmScreen> createState() => _AdminAiVlmScreenState();
}

class _AdminAiVlmScreenState extends State<AdminAiVlmScreen> {
  final _urlCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  String _provider = 'openrouter';
  bool _seeded = false;

  @override
  void dispose() {
    _urlCtrl.dispose();
    _modelCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  void _syncFromSettings(Map<String, dynamic> st) {
    if (_seeded || st.isEmpty) return;
    _provider = (st['vlm_provider'] ?? 'openrouter').toString();
    _urlCtrl.text = (st['vlm_url'] ?? 'https://openrouter.ai/api/v1/chat/completions').toString();
    _modelCtrl.text = (st['vlm_model'] ?? 'google/gemma-4-26b-a4b-it:free').toString();
    _pinCtrl.text = (st['vlm_button_pin'] ?? 12).toString();
    _seeded = true;
  }

  void _onProviderChanged(String prov) {
    setState(() {
      _provider = prov;
      if (prov == 'openrouter') {
        if (_urlCtrl.text.trim().isEmpty || _urlCtrl.text.contains('11434') || _urlCtrl.text.contains('modal.run')) {
          _urlCtrl.text = 'https://openrouter.ai/api/v1/chat/completions';
        }
        if (_modelCtrl.text.trim().isEmpty || _modelCtrl.text.trim() == 'qwen2.5vl:3b') {
          _modelCtrl.text = 'google/gemma-4-26b-a4b-it:free';
        }
      } else {
        if (_urlCtrl.text.trim().isEmpty || _urlCtrl.text.contains('openrouter.ai')) {
          _urlCtrl.text = 'http://127.0.0.1:11434';
        }
        if (_modelCtrl.text.trim().isEmpty || _modelCtrl.text.contains(':free') || _modelCtrl.text.contains('gemma-4')) {
          _modelCtrl.text = 'qwen2.5vl:3b';
        }
      }
    });
  }

  Future<void> _save() async {
    final pin = (int.tryParse(_pinCtrl.text.trim()) ?? 12).clamp(2, 27);
    final defUrl = _provider == 'openrouter' ? 'https://openrouter.ai/api/v1/chat/completions' : 'http://127.0.0.1:11434';
    final defMdl = _provider == 'openrouter' ? 'google/gemma-4-26b-a4b-it:free' : 'qwen2.5vl:3b';
    try {
      await widget.state.updateSettings({
        'vlm_provider': _provider,
        'vlm_url': _urlCtrl.text.trim().isEmpty ? defUrl : _urlCtrl.text.trim(),
        'vlm_model': _modelCtrl.text.trim().isEmpty ? defMdl : _modelCtrl.text.trim(),
        'vlm_button_pin': pin,
      });
      if (mounted) showAppSnack(context, 'Đã lưu cấu hình VLM và nút bấm GPIO.');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _toggleTest() async {
    try {
      final res = await widget.state.api.postJson('/api/vlm/describe', {'action': 'toggle'});
      if (!mounted) return;
      showAppSnack(context, (res['message'] ?? 'Đã gửi yêu cầu mô tả VLM.').toString(), isError: res['ok'] != true);
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    _syncFromSettings(s.settings);
    final vlm = s.tel.vlm;
    final keySet = vlm['openrouter_key_set'] == true;
    final running = vlm['running'] == true || vlm['active'] == true;
    final lastText = (vlm['last_text'] ?? '').toString();
    final lastErr = (vlm['last_error'] ?? '').toString();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: 'Cấu hình VLM mô tả cảnh',
          trailing: TagBadge(running ? 'ĐANG CHẠY' : 'SẴN SÀNG', kind: running ? TagKind.info : TagKind.ok),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Nhà cung cấp', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              InputDecorator(
                decoration: const InputDecoration(),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    isDense: true,
                    value: _provider == 'ollama' ? 'ollama' : 'openrouter',
                    items: const [
                      DropdownMenuItem(value: 'openrouter', child: Text('OpenRouter API')),
                      DropdownMenuItem(value: 'ollama', child: Text('Ollama / Endpoint tùy chỉnh')),
                    ],
                    onChanged: (v) {
                      if (v != null) _onProviderChanged(v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (_provider == 'openrouter')
                keySet
                    ? const TagBadge('Đã nhận OPENROUTER_API_KEY trên Pi', kind: TagKind.ok)
                    : const ErrorBox(
                        title: 'Thiếu OPENROUTER_API_KEY',
                        message: 'Chưa tìm thấy biến môi trường hoặc file 3_web_dashboard/.env trên Raspberry Pi.',
                      )
              else
                const Text('Chế độ Ollama không cần OPENROUTER_API_KEY.', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 12),
              TextField(controller: _urlCtrl, decoration: const InputDecoration(labelText: 'Endpoint URL')),
              const SizedBox(height: 10),
              TextField(controller: _modelCtrl, decoration: const InputDecoration(labelText: 'Tên Model VLM')),
              const SizedBox(height: 10),
              TextField(
                controller: _pinCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Chân nút bấm GPIO BCM từ 2 đến 27'),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: FilledButton(onPressed: _save, child: const Text('Lưu cấu hình'))),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        backgroundColor: running ? AppPalette.dng.withValues(alpha: 0.16) : null,
                        foregroundColor: running ? AppPalette.dng : null,
                      ),
                      onPressed: _toggleTest,
                      child: Text(running ? 'Dừng VLM' : 'Thử mô tả ngay'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Kết quả gần nhất',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(lastText.isEmpty ? 'Chưa có mô tả nào.' : lastText, style: const TextStyle(fontSize: 13)),
              if (lastErr.isNotEmpty) ...[
                const SizedBox(height: 8),
                ErrorBox(title: 'Lỗi VLM', message: lastErr),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
