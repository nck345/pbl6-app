import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class AlertsScreen extends StatelessWidget {
  final AppState state;

  const AlertsScreen({super.key, required this.state});

  Widget _alertCard(BuildContext context, Map<String, dynamic> a) {
    final rawSnap = (a['snapshot'] ?? '').toString();
    final snapUrl = rawSnap.isEmpty
        ? ''
        : (rawSnap.startsWith('http') || rawSnap.startsWith('data:')
            ? rawSnap
            : '${AppConst.baseUrl}$rawSnap');
    final isDng = a['level'] == 'dng';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDng ? AppPalette.dng.withValues(alpha: 0.4) : Colors.black12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (snapUrl.isNotEmpty && !snapUrl.startsWith('data:'))
            SizedBox(
              height: 150,
              child: Image.network(
                snapUrl,
                headers: state.api.authHeaders(),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Center(child: Text('Không tải được ảnh')),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${AppConst.viObs(a['class_name']?.toString())}${a['distance_m'] != null ? ' (${AppConst.fmtNum(a['distance_m'], 1)} m)' : ''}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    ),
                    TagBadge((a['ts'] ?? '--').toString(), kind: isDng ? TagKind.err : TagKind.warn),
                  ],
                ),
                const SizedBox(height: 4),
                Text((a['message'] ?? '').toString(), style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = state;
    final pending = s.alerts.where((a) => a['acked'] != true).toList();

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([s.fetchAlerts(), s.fetchFallHistory()]);
      },
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          SectionCard(
            title: 'Cảnh báo chờ xem',
            trailing: FilledButton.tonal(
              onPressed: () async {
                try {
                  await s.ackAllAlerts();
                  if (context.mounted) showAppSnack(context, 'Đã đánh dấu tất cả cảnh báo là đã xem.');
                } catch (e) {
                  if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Đánh dấu đã xem', style: TextStyle(fontSize: 12)),
            ),
            child: pending.isEmpty
                ? const Text('Không có cảnh báo đang chờ xem.', style: TextStyle(color: Colors.grey, fontSize: 12.5))
                : Column(children: [for (final a in pending) _alertCard(context, a)]),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Lịch sử té ngã',
            trailing: TextButton(onPressed: s.fetchFallHistory, child: const Text('Tải lại')),
            child: s.fallHistory.isEmpty
                ? const Text('Chưa có sự kiện té ngã nào.', style: TextStyle(color: Colors.grey, fontSize: 12.5))
                : Column(
                    children: [
                      for (final ev in s.fallHistory) _fallCard(context, ev),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Lịch sử cảnh báo & ảnh chụp',
            child: s.alerts.isEmpty
                ? const Text('Chưa có cảnh báo nào được ghi nhận.', style: TextStyle(color: Colors.grey, fontSize: 12.5))
                : Column(children: [for (final a in s.alerts) _alertCard(context, a)]),
          ),
        ],
      ),
    );
  }

  Widget _fallCard(BuildContext context, Map<String, dynamic> ev) {
    final hasCoord = ev['lat'] is num && ev['lng'] is num;
    final lat = hasCoord ? (ev['lat'] as num).toDouble() : 0.0;
    final lng = hasCoord ? (ev['lng'] as num).toDouble() : 0.0;
    final atIso = (ev['at'] ?? '').toString();
    final place = (ev['place_name'] ?? '').toString().trim().isNotEmpty
        ? ev['place_name'].toString()
        : (hasCoord ? 'Đang tìm địa chỉ...' : 'Chưa có tín hiệu GPS');
    final rel = AppConst.formatRelative(atIso);
    final acked = ev['acked'] == true;

    void goMap() {
      if (!hasCoord) {
        showAppSnack(context, 'Sự kiện này chưa có tọa độ GPS.', isWarn: true);
        return;
      }
      state.openFallOnMap(lat, lng, place, atIso);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: goMap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(AppConst.formatVnTime(atIso), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    if (rel.isNotEmpty)
                      Text(rel, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppPalette.pri)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(place, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  hasCoord ? 'Tọa độ: ${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}' : 'Không có tọa độ để định vị',
                  style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TagBadge(acked ? 'Đã xem' : 'Chưa xem', kind: acked ? TagKind.ok : TagKind.err),
              if (hasCoord)
                FilledButton.tonal(
                  onPressed: goMap,
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), minimumSize: Size.zero),
                  child: const Text('Xem bản đồ', style: TextStyle(fontSize: 11.5)),
                ),
              if (hasCoord)
                OutlinedButton(
                  onPressed: () => launchUrl(
                    Uri.parse('https://www.google.com/maps?q=$lat,$lng'),
                    mode: LaunchMode.externalApplication,
                  ),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), minimumSize: Size.zero),
                  child: const Text('Google Maps', style: TextStyle(fontSize: 11.5)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
