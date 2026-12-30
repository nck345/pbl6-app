import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class AdminHwConnScreen extends StatefulWidget {
  final AppState state;

  const AdminHwConnScreen({super.key, required this.state});

  @override
  State<AdminHwConnScreen> createState() => _AdminHwConnScreenState();
}

class _AdminHwConnScreenState extends State<AdminHwConnScreen> {
  final _nameCtrl = TextEditingController();
  final _emgCtrl = TextEditingController();
  final _trigCtrl = TextEditingController();
  final _echoCtrl = TextEditingController();
  final _gpsPortCtrl = TextEditingController();
  final _gpsBaudCtrl = TextEditingController();
  bool _seeded = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emgCtrl.dispose();
    _trigCtrl.dispose();
    _echoCtrl.dispose();
    _gpsPortCtrl.dispose();
    _gpsBaudCtrl.dispose();
    super.dispose();
  }

  void _sync(Map<String, dynamic> st) {
    if (_seeded || st.isEmpty) return;
    _nameCtrl.text = (st['device_name'] ?? 'BlindNav').toString();
    _emgCtrl.text = (st['emergency_distance_m'] ?? 0.6).toString();
    _trigCtrl.text = (st['ultrasonic_trig_pin'] ?? 27).toString();
    _echoCtrl.text = (st['ultrasonic_echo_pin'] ?? 17).toString();
    _gpsPortCtrl.text = (st['gps_port'] ?? '/dev/serial0').toString();
    _gpsBaudCtrl.text = (st['gps_baudrate'] ?? 9600).toString();
    _seeded = true;
  }

  Future<void> _save() async {
    try {
      await widget.state.updateSettings({
        'device_name': _nameCtrl.text.trim(),
        'emergency_distance_m': double.tryParse(_emgCtrl.text.trim()) ?? 0.6,
        'ultrasonic_trig_pin': int.tryParse(_trigCtrl.text.trim()) ?? 27,
        'ultrasonic_echo_pin': int.tryParse(_echoCtrl.text.trim()) ?? 17,
        'gps_port': _gpsPortCtrl.text.trim(),
        'gps_baudrate': int.tryParse(_gpsBaudCtrl.text.trim()) ?? 9600,
      });
      if (mounted) showAppSnack(context, 'Đã lưu cấu hình cảm biến và kết nối.');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    _sync(s.settings);
    final t = s.tel;
    final distMode = t.distanceMode;
    final usDist = t.ultrasonic['distance_m'] is num ? (t.ultrasonic['distance_m'] as num).toDouble() : null;
    final usPct = usDist == null ? 0.0 : (usDist / 4.0).clamp(0.0, 1.0);
    final camMode = (t.hardware['camera']?['mode'] ?? 'camera').toString();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () async {
                  try {
                    await s.api.postJson('/api/hardware/reconnect');
                    if (context.mounted) showAppSnack(context, 'Đã thử kết nối lại phần cứng.');
                  } catch (e) {
                    if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                  }
                },
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Kết nối lại tất cả'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () async {
                try {
                  await s.resetSettings();
                  _seeded = false;
                  if (mounted) setState(() {});
                  if (context.mounted) showAppSnack(context, 'Đã khôi phục mặc định.');
                } catch (e) {
                  if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Mặc định'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final hw in t.hwList)
          Padding(padding: const EdgeInsets.only(bottom: 10), child: HwCard(data: hw)),
        if (t.warnings.isNotEmpty) ...[
          const SizedBox(height: 2),
          SectionCard(
            title: 'Cảnh báo phần cứng đang hoạt động',
            trailing: TagBadge('${t.warnings.length}', kind: TagKind.warn),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final w in t.warnings)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ErrorBox(
                      title: (w['source'] ?? 'Hệ thống').toString(),
                      message: (w['message'] ?? '').toString(),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        SectionCard(
          title: 'Nguồn camera & Đo khoảng cách',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Camera thật'),
                    selected: camMode == 'camera',
                    onSelected: (_) async {
                      try {
                        await s.api.postJson('/api/hardware/camera/source', {'mode': 'camera'});
                        if (context.mounted) showAppSnack(context, 'Đã chuyển sang camera thật.');
                      } catch (e) {
                        if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                      }
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Chế độ chờ Standby'),
                    selected: camMode == 'standby',
                    onSelected: (_) async {
                      try {
                        await s.api.postJson('/api/hardware/camera/source', {'mode': 'standby'});
                        if (context.mounted) showAppSnack(context, 'Đã chuyển camera sang standby.');
                      } catch (e) {
                        if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Chế độ đo khoảng cách', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in const [
                    ('ultrasonic_only', 'Chỉ siêu âm'),
                    ('camera_only', 'Chỉ camera'),
                    ('auto_fusion', 'Kết hợp'),
                  ])
                    ChoiceChip(
                      label: Text(item.$2),
                      selected: distMode == item.$1,
                      onSelected: (_) async {
                        try {
                          await s.api.postJson('/api/distance/mode', {'mode': item.$1});
                          if (context.mounted) showAppSnack(context, 'Đã đổi chế độ: ${item.$2}.');
                        } catch (e) {
                          if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Đo HC-SR04 hiện tại', style: TextStyle(fontSize: 12)),
                  Text(usDist == null ? '--' : '${AppConst.fmtNum(usDist, 2)} m', style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 4),
              LinearProgressIndicator(value: usPct, minHeight: 8, borderRadius: BorderRadius.circular(99)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Thông số chân GPIO & GPS',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Tên thiết bị')),
              const SizedBox(height: 10),
              TextField(
                controller: _emgCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Ngưỡng khẩn cấp HC-SR04 tính theo mét'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _trigCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'TRIG BCM'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _echoCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'ECHO BCM'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _gpsPortCtrl,
                      decoration: const InputDecoration(labelText: 'Cổng GPS'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _gpsBaudCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Baudrate'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton(onPressed: _save, child: const Text('Lưu cấu hình phần cứng')),
            ],
          ),
        ),
      ],
    );
  }
}
