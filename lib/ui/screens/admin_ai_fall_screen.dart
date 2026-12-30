import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class AdminAiFallScreen extends StatefulWidget {
  final AppState state;

  const AdminAiFallScreen({super.key, required this.state});

  @override
  State<AdminAiFallScreen> createState() => _AdminAiFallScreenState();
}

class _AdminAiFallScreenState extends State<AdminAiFallScreen> {
  String? _mode;
  double? _mlThr;
  double? _lowH;
  bool? _lowHEn;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final st = s.settings;
    final imu = s.tel.imu;
    final fall = s.tel.fall;
    final imuOk = imu['available'] == true || imu['simulated'] == true;
    final mode = _mode ?? (st['fall_detect_mode'] ?? 'ml').toString();
    final mlThr = (_mlThr ?? ((st['fall_ml_threshold'] is num) ? (st['fall_ml_threshold'] as num).toDouble() : 0.60)).clamp(0.1, 0.99);
    final lowH = (_lowH ?? ((st['fall_low_height_m'] is num) ? (st['fall_low_height_m'] as num).toDouble() : 0.50)).clamp(0.1, 2.0);
    final lowHEn = _lowHEn ?? (st['fall_low_height_enabled'] != false);
    final curH = imu['height_m'] is num ? (imu['height_m'] as num).toDouble() : null;
    final barPct = curH == null ? 0.0 : (curH / 2.0).clamp(0.0, 1.0);
    final thrPct = (lowH / 2.0).clamp(0.0, 1.0);
    final sosActive = fall['sos_active'] == true;
    final fallState = sosActive
        ? const TagBadge('ĐANG BÁO TÉ NGÃ', kind: TagKind.err)
        : (imuOk
            ? const TagBadge('ĐANG GIÁM SÁT', kind: TagKind.ok)
            : const TagBadge('MẤT CẢM BIẾN', kind: TagKind.err));

    Future<void> saveAll() async {
      try {
        await s.updateSettings({
          'fall_detect_mode': mode,
          'fall_ml_threshold': double.parse(mlThr.toStringAsFixed(2)),
          'fall_low_height_m': double.parse(lowH.toStringAsFixed(2)),
          'fall_low_height_enabled': lowHEn,
        });
        if (context.mounted) showAppSnack(context, 'Đã lưu thông số phát hiện té ngã.');
      } catch (e) {
        if (context.mounted) showAppSnack(context, e.toString(), isError: true);
      }
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (!imuOk)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ErrorBox(
              title: 'MPU-6050 chưa kết nối',
              message: (imu['last_error'] ?? imu['message'] ?? 'Không có dữ liệu độ cao và gia tốc.').toString(),
            ),
          ),
        SectionCard(
          title: 'Độ cao hộp đeo hiện tại',
          trailing: fallState,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    curH == null ? '--' : '${AppConst.fmtNum(curH, 2)} m',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  Text(
                    'Ngưỡng thấp: ${AppConst.fmtNum(lowH, 2)} m',
                    style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (_, box) {
                  final w = box.maxWidth;
                  return SizedBox(
                    height: 18,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 10,
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: barPct,
                          child: Container(
                            height: 10,
                            decoration: BoxDecoration(
                              color: (curH != null && lowHEn && curH < lowH) ? AppPalette.dng : AppPalette.ok,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        if (lowHEn)
                          Positioned(
                            left: (w * thrPct - 1.5).clamp(0.0, w - 3),
                            child: Container(width: 3, height: 18, color: AppPalette.wrn),
                          ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: StatBox(label: 'Xác suất ML', value: AppConst.fmtNum(fall['ml_prob'], 2))),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'Trạng thái', value: (fall['state'] ?? '--').toString())),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Thông số thuật toán té ngã',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Chế độ phát hiện', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              InputDecorator(
                decoration: const InputDecoration(),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    isDense: true,
                    value: const ['ml', 'rule', 'hybrid'].contains(mode) ? mode : 'ml',
                    items: const [
                      DropdownMenuItem(value: 'ml', child: Text('ML Model')),
                      DropdownMenuItem(value: 'rule', child: Text('Ngưỡng vật lý')),
                      DropdownMenuItem(value: 'hybrid', child: Text('Kết hợp ML + Vật lý')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _mode = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Ngưỡng xác suất ML', style: TextStyle(fontWeight: FontWeight.w600)),
                  TagBadge(AppConst.fmtNum(mlThr, 2), kind: TagKind.info),
                ],
              ),
              Slider(
                value: mlThr,
                min: 0.1,
                max: 0.99,
                divisions: 89,
                onChanged: (v) => setState(() => _mlThr = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Kích hoạt cảnh báo độ cao thấp', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                value: lowHEn,
                onChanged: (v) => setState(() => _lowHEn = v),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Ngưỡng độ cao té ngã', style: TextStyle(fontWeight: FontWeight.w600)),
                  TagBadge('${AppConst.fmtNum(lowH, 2)} m', kind: TagKind.warn),
                ],
              ),
              Slider(
                value: lowH,
                min: 0.1,
                max: 2.0,
                divisions: 38,
                onChanged: lowHEn ? (v) => setState(() => _lowH = v) : null,
              ),
              const SizedBox(height: 6),
              FilledButton(onPressed: saveAll, child: const Text('Lưu thông số té ngã')),
            ],
          ),
        ),
      ],
    );
  }
}
