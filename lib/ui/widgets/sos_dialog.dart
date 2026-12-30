import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import 'common.dart';

class SosOverlay extends StatelessWidget {
  final AppState state;

  const SosOverlay({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final fall = state.tel.fall;
    final ev = fall['sos_event'] is Map
        ? Map<String, dynamic>.from(fall['sos_event'] as Map)
        : const <String, dynamic>{};
    final gp = ev['gps'] is Map ? Map<String, dynamic>.from(ev['gps'] as Map) : const <String, dynamic>{};
    final im = ev['imu'] is Map ? Map<String, dynamic>.from(ev['imu'] as Map) : const <String, dynamic>{};
    final lat = gp['lat'];
    final lng = gp['lon'] ?? gp['lng'];
    final mapsUrl = (gp['maps_url'] ?? '').toString();
    final isAcked = fall['acked'] == true;
    final isSilenced = fall['silenced'] == true;
    final gpsMeta = (lat != null && lng != null)
        ? '${AppConst.fmtNum(lat, 5)}, ${AppConst.fmtNum(lng, 5)}'
        : 'Không có tọa độ GPS';
    final snapPath = (ev['snapshot_path'] ?? '/api/sos/latest_image').toString();
    final snapUrl = '${AppConst.baseUrl}$snapPath?t=${Uri.encodeQueryComponent((ev['timestamp'] ?? '1').toString())}';

    return Positioned.fill(
      child: GestureDetector(
        onTap: state.dismissSosDialog,
        child: Container(
          color: const Color(0xCC0C0408),
          padding: const EdgeInsets.all(18),
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: Container(
                constraints: const BoxConstraints(maxWidth: 460),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2B0A10), Color(0xFF0F0A16)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppPalette.dngDark, width: 2),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'CẢNH BÁO TÉ NGÃ KHẨN CẤP',
                                  style: TextStyle(color: Color(0xFFFECACA), fontSize: 16.5, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Lúc ${AppConst.formatVnTime(ev['timestamp']?.toString())}${isSilenced ? ' · Đã tắt âm trên hộp' : ''}',
                                  style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(color: AppPalette.dngDark, shape: BoxShape.circle),
                            child: const Text('SOS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5)),
                          ),
                          IconButton(
                            onPressed: state.dismissSosDialog,
                            icon: const Icon(Icons.close, color: Colors.white),
                            tooltip: 'Đóng để xem mục khác',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: SizedBox(
                          height: 190,
                          child: ColoredBox(
                            color: const Color(0xFF05070E),
                            child: Image.network(
                              snapUrl,
                              headers: state.api.authHeaders(),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Center(
                                child: Text('Không có ảnh hiện trường', style: TextStyle(color: Colors.white60)),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.black38,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Text(
                          state.user?.isAdmin == true
                              ? 'GPS: $gpsMeta | Va đập: ${AppConst.fmtNum(im['impact_g'], 2)}g | Nghiêng: ${AppConst.fmtNum(im['tilt_change_deg'], 1)}°'
                              : 'Vị trí: $gpsMeta${isAcked ? ' · Đã xác nhận' : ''}',
                          style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          if (mapsUrl.isNotEmpty)
                            FilledButton.icon(
                              onPressed: () => launchUrl(Uri.parse(mapsUrl), mode: LaunchMode.externalApplication),
                              icon: const Icon(Icons.map, size: 17),
                              label: const Text('Google Maps'),
                            ),
                          if (!isAcked)
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: AppPalette.ok),
                              onPressed: () async {
                                try {
                                  await state.api.postJson('/api/sos/ack', {});
                                  await state.alarm.stopSosAlarm();
                                  if (context.mounted) showAppSnack(context, 'Đã xác nhận nhận tín hiệu.');
                                } catch (e) {
                                  if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                                }
                              },
                              child: const Text('Đã nhận tín hiệu'),
                            ),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white38)),
                            onPressed: state.dismissSosDialog,
                            child: const Text('Thoát để xem khác'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: AppPalette.dng),
                            onPressed: () async {
                              try {
                                await state.api.postJson('/api/sos/cancel');
                                state.dismissSosDialog();
                                if (context.mounted) showAppSnack(context, 'Đã hủy cảnh báo.');
                              } catch (e) {
                                if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                              }
                            },
                            child: const Text('Hủy cảnh báo'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
