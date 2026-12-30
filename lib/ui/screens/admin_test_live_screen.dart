import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/mjpeg_view.dart';
import '../widgets/ptt_button.dart';
import '../widgets/radar_widget.dart';

class AdminTestLiveScreen extends StatefulWidget {
  final AppState state;

  const AdminTestLiveScreen({super.key, required this.state});

  @override
  State<AdminTestLiveScreen> createState() => _AdminTestLiveScreenState();
}

class _AdminTestLiveScreenState extends State<AdminTestLiveScreen> {
  final _msg = TextEditingController();

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  Future<void> _sendMsg(String txt) async {
    final clean = txt.trim();
    if (clean.isEmpty) return;
    try {
      await widget.state.api.postJson('/api/caregiver/message', {'text': clean, 'mode': 'text'});
      _msg.clear();
      if (mounted) showAppSnack(context, 'Đã gửi lời nhắc tới hộp đeo.');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _toggleVlm() async {
    try {
      final res = await widget.state.api.postJson('/api/vlm/describe', {'action': 'toggle'});
      if (!mounted) return;
      showAppSnack(context, (res['message'] ?? 'Đã gửi lệnh VLM.').toString(), isError: res['ok'] != true);
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final t = s.tel;
    final camErr = t.cameraIsError(true);
    final vlm = t.vlm;
    final vlmRunning = vlm['running'] == true || vlm['active'] == true;
    final (postureTxt, postureErr) = t.postureState;
    final sys = t.system;
    final fp = t.freePath;
    final usDist = t.ultrasonic['distance_m'];
    final usErr = t.ultrasonic['status'] == 'error';
    final sat = t.gps['satellites'];
    final inferMs = t.raw['infer_ms'] ?? t.model['infer_ms'];
    final trackMs = t.raw['track_ms'] ?? t.tracker['track_ms'];
    final safeTag = (t.fall['sos_active'] == true || t.emergency)
        ? const TagBadge('Khẩn cấp', kind: TagKind.err)
        : (t.hwErrorCount > 0
            ? TagBadge('${t.hwErrorCount} lỗi phần cứng', kind: TagKind.err)
            : const TagBadge('Ổn định', kind: TagKind.ok));

    final obsRows = t.obstacles.map((o) {
      final nm = AppConst.viObs(o['class_name']?.toString());
      final dir = AppConst.viLane(o['lane']?.toString());
      final dist = o['distance_m'] is num ? '${AppConst.fmtNum(o['distance_m'], 2)} m' : '--';
      return (nm, dir, dist, o['is_emergency'] == true);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: 'Camera trực tiếp',
          trailing: FilledButton.tonal(
            onPressed: _toggleVlm,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              backgroundColor: vlmRunning ? AppPalette.dng.withValues(alpha: 0.16) : null,
              foregroundColor: vlmRunning ? AppPalette.dng : null,
            ),
            child: Text(vlmRunning ? 'Dừng VLM' : 'Mô tả xung quanh', style: const TextStyle(fontSize: 12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MjpegView(state: s),
              if (camErr) ...[
                const SizedBox(height: 8),
                ErrorBox(title: 'Camera đang lỗi', message: t.cameraErrorMessage(true)),
              ],
              if ((vlm['last_text'] ?? '').toString().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('VLM: ${vlm['last_text']}', style: const TextStyle(fontSize: 12.5)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Thông số phần cứng & AI',
          trailing: safeTag,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: StatBox(label: 'FPS', value: AppConst.fmtNum(t.fps, 1))),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'Infer', value: inferMs == null ? '--' : '${AppConst.fmtNum(inferMs, 0)} ms')),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'Track', value: trackMs == null ? '--' : '${AppConst.fmtNum(trackMs, 1)} ms')),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: StatBox(label: 'HC-SR04', value: usDist == null ? '--' : '${AppConst.fmtNum(usDist, 2)} m', isError: usErr)),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'Tư thế', value: postureTxt, isError: postureErr)),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'Vệ tinh', value: sat == null ? '--' : '$sat')),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: StatBox(label: 'CPU', value: sys['cpu_percent'] == null ? '--' : '${AppConst.fmtNum(sys['cpu_percent'], 0)}%')),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'RAM', value: sys['ram_percent'] == null ? '--' : '${AppConst.fmtNum(sys['ram_percent'], 0)}%')),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'Temp', value: sys['temp_c'] == null ? '--' : '${AppConst.fmtNum(sys['temp_c'], 1)}°C')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Radar & Khoảng cách 3 làn',
          child: Column(
            children: [
              RadarWidget(obstacles: t.obstacles),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: StatBox(label: 'Trái', value: fp['left_m'] == null ? '--' : '${AppConst.fmtNum(fp['left_m'], 2)} m')),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'Giữa', value: fp['center_m'] == null ? '--' : '${AppConst.fmtNum(fp['center_m'], 2)} m')),
                  const SizedBox(width: 8),
                  Expanded(child: StatBox(label: 'Phải', value: fp['right_m'] == null ? '--' : '${AppConst.fmtNum(fp['right_m'], 2)} m')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Nhắc giọng nói cho người đeo',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msg,
                      decoration: const InputDecoration(hintText: 'Nhập lời nhắn ngắn...'),
                      onSubmitted: _sendMsg,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: () => _sendMsg(_msg.text), child: const Text('Gửi')),
                ],
              ),
              const SizedBox(height: 10),
              PttButton(state: s),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final q in const ['Dừng lại chờ chút nhé', 'Cẩn thận phía trước', 'Về nhà thôi nhé'])
                    ActionChip(label: Text(q, style: const TextStyle(fontSize: 11.5)), onPressed: () => _sendMsg(q)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Vật cản phát hiện',
          trailing: TagBadge('${obsRows.length}'),
          child: obsRows.isEmpty
              ? const Text('Chưa phát hiện vật cản.', style: TextStyle(fontSize: 12.5, color: Colors.grey))
              : Column(
                  children: [
                    for (final row in obsRows)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                        decoration: BoxDecoration(
                          color: row.$4 ? AppPalette.dng.withValues(alpha: 0.12) : Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: row.$4 ? AppPalette.dng.withValues(alpha: 0.45) : Colors.black12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(row.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            Text('${row.$2} | ${row.$3}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
