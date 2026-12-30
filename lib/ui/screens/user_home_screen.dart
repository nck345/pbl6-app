import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/mjpeg_view.dart';
import '../widgets/ptt_button.dart';

class UserHomeScreen extends StatefulWidget {
  final AppState state;

  const UserHomeScreen({super.key, required this.state});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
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
      final act = (res['action'] ?? '').toString();
      if (act == 'stopped') {
        showAppSnack(context, 'Đã dừng mô tả.', isWarn: true);
      } else if (act == 'started') {
        showAppSnack(context, 'Đang quan sát xung quanh...');
      } else if ((res['message'] ?? '').toString().isNotEmpty) {
        showAppSnack(context, res['message'].toString(), isError: res['ok'] != true);
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final t = s.tel;
    final camErr = t.cameraIsError(false);
    final vlm = t.vlm;
    final vlmRunning = vlm['running'] == true || vlm['active'] == true;
    final (postureTxt, postureErr) = t.postureState;
    final gpsTxt = t.gpsText;
    final gpsErr = t.gps['status'] == 'error';
    final hasHwErr = camErr || t.imu['status'] == 'error' || t.ultrasonic['status'] == 'error';
    final seen = <String>{};
    final obsRows = <(String, String, bool)>[];
    for (final o in t.obstacles) {
      final nm = AppConst.viObs(o['class_name']?.toString());
      final dir = AppConst.viLane(o['lane']?.toString());
      final k = '$nm|$dir';
      if (seen.add(k)) obsRows.add((nm, dir, o['is_emergency'] == true));
    }
    final safeTag = (t.fall['sos_active'] == true || t.emergency)
        ? const TagBadge('Khẩn cấp', kind: TagKind.err)
        : (hasHwErr
            ? const TagBadge('Lỗi thiết bị', kind: TagKind.err)
            : const TagBadge('An toàn', kind: TagKind.ok));
    final lastCare = (t.caregiverLastMessage['text'] ?? '').toString();
    final lastTts = (t.tts['last_text'] ?? '').toString();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: 'Camera trực tiếp',
          trailing: FilledButton.tonal(
            onPressed: _toggleVlm,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              backgroundColor: vlmRunning ? AppPalette.dng.withValues(alpha: 0.16) : null,
              foregroundColor: vlmRunning ? AppPalette.dng : null,
            ),
            child: Text(vlmRunning ? 'Dừng mô tả' : 'Mô tả xung quanh', style: const TextStyle(fontSize: 12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MjpegView(state: s),
              if (camErr) ...[
                const SizedBox(height: 8),
                ErrorBox(title: 'Camera đang lỗi', message: t.cameraErrorMessage(false)),
              ],
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  children: [
                    TagBadge(
                      camErr && !vlmRunning
                          ? 'Lỗi camera'
                          : (vlmRunning
                              ? 'Đang mô tả'
                              : ((vlm['last_text'] ?? '').toString().isNotEmpty ? 'Đã xong' : 'Sẵn sàng')),
                      kind: camErr && !vlmRunning
                          ? TagKind.err
                          : (vlmRunning ? TagKind.info : ((vlm['last_text'] ?? '').toString().isNotEmpty ? TagKind.ok : TagKind.neutral)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        camErr && !vlmRunning
                            ? 'Không thể mô tả vì camera đang lỗi.'
                            : ((vlm['last_text'] ?? '').toString().isNotEmpty
                                ? vlm['last_text'].toString()
                                : 'Bấm Mô tả xung quanh để nghe cảnh vật trước mặt.'),
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
              if (lastTts.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Lời nhắc gần nhất: "$lastTts"', style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Tình trạng hiện tại',
          trailing: safeTag,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: StatBox(label: 'Tư thế người đeo', value: postureTxt, isError: postureErr)),
                  const SizedBox(width: 10),
                  Expanded(child: StatBox(label: 'Tín hiệu định vị', value: gpsTxt, isError: gpsErr)),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: OutlinedButton.icon(onPressed: () => s.setTab('map'), icon: const Icon(Icons.map_outlined, size: 17), label: const Text('Mở bản đồ'))),
                  const SizedBox(width: 8),
                  Expanded(child: OutlinedButton.icon(onPressed: () => s.setTab('alr'), icon: const Icon(Icons.history, size: 17), label: const Text('Cảnh báo'))),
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
              if (lastCare.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Vừa gửi: "$lastCare"', style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Vật cản xung quanh',
          trailing: TagBadge('${obsRows.length}'),
          child: obsRows.isEmpty
              ? Text(
                  camErr && t.ultrasonic['distance_m'] == null
                      ? 'Không có dữ liệu từ camera và siêu âm.'
                      : 'Chưa phát hiện vật cản.',
                  style: const TextStyle(fontSize: 12.5, color: Colors.grey),
                )
              : Column(
                  children: [
                    for (final row in obsRows)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                        decoration: BoxDecoration(
                          color: row.$3
                              ? AppPalette.dng.withValues(alpha: 0.12)
                              : Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: row.$3 ? AppPalette.dng.withValues(alpha: 0.45) : Colors.black12,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(row.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            Text(row.$2, style: const TextStyle(fontSize: 12, color: Colors.grey)),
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
