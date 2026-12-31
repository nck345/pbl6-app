import 'package:flutter/material.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class UserSettingsScreen extends StatefulWidget {
  final AppState state;

  const UserSettingsScreen({super.key, required this.state});

  @override
  State<UserSettingsScreen> createState() => _UserSettingsScreenState();
}

class _UserSettingsScreenState extends State<UserSettingsScreen> {
  double? _localVol;
  double? _localEmgDist;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final vol = _localVol ??
        ((s.settings['speaker_volume'] is num)
            ? (s.settings['speaker_volume'] as num).toDouble()
            : 100.0);
    final emgDist = _localEmgDist ??
        ((s.settings['emergency_distance_m'] is num)
            ? (s.settings['emergency_distance_m'] as num).toDouble()
            : 1.0);
    final ttsEnabled = s.settings['tts_enabled'] != false;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: 'Cài đặt đơn giản',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Âm lượng loa trên hộp', style: TextStyle(fontWeight: FontWeight.w700)),
                  TagBadge('${vol.round()}%', kind: TagKind.info),
                ],
              ),
              Slider(
                value: vol.clamp(0, 100),
                min: 0,
                max: 100,
                divisions: 20,
                onChanged: (v) => setState(() => _localVol = v),
                onChangeEnd: (v) async {
                  try {
                    await s.updateSettings({'speaker_volume': v.round()});
                    if (context.mounted) showAppSnack(context, 'Đã lưu âm lượng loa.');
                  } catch (e) {
                    if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                  } finally {
                    if (mounted) setState(() => _localVol = null);
                  }
                },
              ),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Khoảng cách cảnh báo', style: TextStyle(fontWeight: FontWeight.w700)),
                  TagBadge('${emgDist.clamp(0.2, 3.5).toStringAsFixed(2)} m', kind: TagKind.warn),
                ],
              ),
              const SizedBox(height: 2),
              const Text(
                'Phát tiếng bíp khẩn cấp khi vật cản gần hơn ngưỡng này (0.20 - 3.50 m)',
                style: TextStyle(fontSize: 12),
              ),
              Slider(
                value: emgDist.clamp(0.2, 3.5),
                min: 0.2,
                max: 3.5,
                divisions: 66,
                onChanged: (v) => setState(() => _localEmgDist = v),
                onChangeEnd: (v) async {
                  final rounded = double.parse(v.toStringAsFixed(2));
                  try {
                    await s.updateSettings({'emergency_distance_m': rounded});
                    if (context.mounted) {
                      showAppSnack(context, 'Đã lưu khoảng cách cảnh báo: ${rounded.toStringAsFixed(2)} m.');
                    }
                  } catch (e) {
                    if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                  } finally {
                    if (mounted) setState(() => _localEmgDist = null);
                  }
                },
              ),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Hướng dẫn bằng giọng nói', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Tự động đọc tên vật cản và hướng cho người đeo', style: TextStyle(fontSize: 12)),
                value: ttsEnabled,
                onChanged: (v) async {
                  try {
                    await s.updateSettings({'tts_enabled': v});
                    if (context.mounted) {
                      showAppSnack(context, v ? 'Đã bật hướng dẫn giọng nói.' : 'Đã tắt hướng dẫn giọng nói.');
                    }
                  } catch (e) {
                    if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                  }
                },
              ),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Chế độ tối', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Chuyển đổi giữa nền sáng và nền tối', style: TextStyle(fontSize: 12)),
                value: s.isDark,
                onChanged: (_) => s.toggleTheme(),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.user?.displayName ?? 'Người thân', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Thiết bị: ${s.tel.deviceName}'),
                trailing: OutlinedButton.icon(
                  onPressed: s.logout,
                  icon: const Icon(Icons.logout, size: 17),
                  label: const Text('Đăng xuất'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
