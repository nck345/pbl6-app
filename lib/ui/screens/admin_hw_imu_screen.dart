import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class AdminHwImuScreen extends StatefulWidget {
  final AppState state;

  const AdminHwImuScreen({super.key, required this.state});

  @override
  State<AdminHwImuScreen> createState() => _AdminHwImuScreenState();
}

class _AdminHwImuScreenState extends State<AdminHwImuScreen> {
  final _heightCtrl = TextEditingController(text: '1.15');
  bool _applyToAi = true;
  bool _flipAiAxis = false;
  String _selectedDir = 'zero';
  final Set<String> _recordedDirs = {};
  String _calStatus = '';
  bool _busy = false;

  static const _dirLabels = [
    ('zero', 'Đứng thẳng'),
    ('front', 'Nghiêng trước'),
    ('back', 'Ngả sau'),
    ('right', 'Nghiêng phải'),
    ('left', 'Nghiêng trái'),
  ];

  @override
  void dispose() {
    _heightCtrl.dispose();
    super.dispose();
  }

  Future<void> _post(String path, Map<String, dynamic> body, String okMsg) async {
    setState(() => _busy = true);
    try {
      final res = await widget.state.api.postJson(path, body);
      if (mounted) {
        if (res['recorded_directions'] is List) {
          _recordedDirs
            ..clear()
            ..addAll((res['recorded_directions'] as List).map((e) => e.toString()));
        }
        setState(() => _calStatus = okMsg);
        showAppSnack(context, okMsg);
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final imu = s.tel.imu;
    final ok = imu['available'] == true || imu['simulated'] == true;
    final stationary = imu['stationary'] == true;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (!ok)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ErrorBox(
              title: 'MPU-6050 chưa sẵn sàng',
              message: (imu['last_error'] ?? imu['message'] ?? 'Không đọc được dữ liệu từ cảm biến I2C.').toString(),
            ),
          ),
        SectionCard(
          title: 'Thông số thô IMU',
          trailing: TagBadge(
            ok ? (stationary ? 'ĐỨNG YÊN' : 'ĐANG CHUYỂN ĐỘNG') : 'MẤT KẾT NỐI',
            kind: ok ? (stationary ? TagKind.ok : TagKind.info) : TagKind.err,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: StatBox(label: 'Pitch', value: '${AppConst.fmtNum(imu['pitch_deg'], 1)}°', isError: !ok)),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'Roll', value: '${AppConst.fmtNum(imu['roll_deg'], 1)}°', isError: !ok)),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'Yaw', value: '${AppConst.fmtNum(imu['yaw_deg'], 1)}°', isError: !ok)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: StatBox(label: 'Cao', value: imu['height_m'] == null ? '--' : '${AppConst.fmtNum(imu['height_m'], 2)} m', isError: !ok)),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: '|a|', value: imu['accel_mag_g'] == null ? '--' : '${AppConst.fmtNum(imu['accel_mag_g'], 2)} g', isError: !ok)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Thao tác nhanh trục & gốc',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Áp dụng gốc 0 vào AI', style: TextStyle(fontSize: 13)),
                value: _applyToAi,
                onChanged: (v) => setState(() => _applyToAi = v ?? false),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Lật trục AI khi đảo chiều dọc', style: TextStyle(fontSize: 13)),
                value: _flipAiAxis,
                onChanged: (v) => setState(() => _flipAiAxis = v ?? false),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonal(
                    onPressed: _busy ? null : () => _post('/api/imu/set_zero', {'apply_to_ai': _applyToAi}, 'Đã đặt gốc 0 hiện tại.'),
                    child: const Text('Đặt gốc 0'),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : () => _post('/api/imu/reset_zero', {}, 'Đã reset gốc 0.'),
                    child: const Text('Reset gốc 0'),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : () => _post('/api/imu/flip_vertical', {'flip_ai_axis': _flipAiAxis}, 'Đã đảo chiều dọc.'),
                    child: const Text('Đảo chiều dọc'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Hiệu chuẩn 5 hướng & độ cao hộp',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _heightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Độ cao hộp đeo tính theo mét'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: _busy
                        ? null
                        : () {
                            final h = double.tryParse(_heightCtrl.text.trim()) ?? 1.15;
                            _post('/api/imu/set_height', {'height_m': h}, 'Đã cập nhật độ cao ${AppConst.fmtNum(h, 2)} m.');
                          },
                    child: const Text('Lưu cao'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _dirLabels.map((d) {
                  final done = _recordedDirs.contains(d.$1);
                  return ChoiceChip(
                    avatar: done ? const Icon(Icons.check, size: 15, color: AppPalette.ok) : null,
                    label: Text(d.$2, style: const TextStyle(fontSize: 12)),
                    selected: _selectedDir == d.$1,
                    onSelected: (_) => setState(() => _selectedDir = d.$1),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () {
                            final h = double.tryParse(_heightCtrl.text.trim()) ?? 1.15;
                            _post(
                              '/api/imu/calibrate_direction',
                              {
                                'direction': _selectedDir,
                                'height_m': _selectedDir == 'zero' ? h : null,
                                'duration_s': 1.2,
                              },
                              'Đã thu mẫu hướng $_selectedDir.',
                            );
                          },
                    child: Text(_busy ? 'Đang lấy mẫu...' : 'Ghi hướng đang chọn'),
                  ),
                  FilledButton.tonal(
                    onPressed: _busy
                        ? null
                        : () {
                            final h = double.tryParse(_heightCtrl.text.trim()) ?? 1.15;
                            _post(
                              '/api/imu/calibrate_direction',
                              {'direction': 'apply', 'height_m': h, 'duration_s': 0.2},
                              'Đã lưu ma trận trục vào AI.',
                            );
                          },
                    child: const Text('Áp dụng ma trận'),
                  ),
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () async {
                            await _post('/api/imu/calibrate_direction', {'direction': 'reset', 'duration_s': 0.1}, 'Đã reset ma trận trục.');
                            if (mounted) {
                              setState(() {
                                _recordedDirs.clear();
                                _selectedDir = 'zero';
                              });
                            }
                          },
                    child: const Text('Reset trục'),
                  ),
                ],
              ),
              if (_calStatus.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_calStatus, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
