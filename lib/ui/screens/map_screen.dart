import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class MapScreen extends StatefulWidget {
  final AppState state;

  const MapScreen({super.key, required this.state});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapCtrl = MapController();
  String _layer = 'g_road';
  bool _lockCenter = true;
  int _lastFocusSeq = 0;
  LatLng? _lastPanned;

  static const _layers = {
    'g_road': ('Đường phố', 'https://mt{s}.google.com/vt/lyrs=m&hl=vi&x={x}&y={y}&z={z}', ['0', '1', '2', '3']),
    'g_sat': ('Vệ tinh', 'https://mt{s}.google.com/vt/lyrs=s&hl=vi&x={x}&y={y}&z={z}', ['0', '1', '2', '3']),
    'g_hybrid': ('Lai', 'https://mt{s}.google.com/vt/lyrs=y&hl=vi&x={x}&y={y}&z={z}', ['0', '1', '2', '3']),
    'carto_dark': ('Tối', 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png', ['a', 'b', 'c', 'd']),
  };

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final g = s.tel.gps;
    final isAdmin = s.user?.isAdmin == true;
    final hasCoords = g['lat'] is num && g['lng'] is num;
    final livePt = hasCoords ? LatLng((g['lat'] as num).toDouble(), (g['lng'] as num).toDouble()) : null;
    final fallPin = s.mapFallFocus;

    if (fallPin != null && fallPin.seq != _lastFocusSeq) {
      _lastFocusSeq = fallPin.seq;
      _lockCenter = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          _mapCtrl.move(LatLng(fallPin.lat, fallPin.lng), 18);
        } catch (_) {}
      });
    } else if (_lockCenter && livePt != null && (_lastPanned == null || _lastPanned!.latitude != livePt.latitude || _lastPanned!.longitude != livePt.longitude)) {
      _lastPanned = livePt;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          _mapCtrl.move(livePt, _mapCtrl.camera.zoom < 15 ? 17 : _mapCtrl.camera.zoom);
        } catch (_) {}
      });
    }

    final trailRaw = g['trail'] as List? ?? const [];
    final trailPts = trailRaw
        .whereType<List>()
        .where((e) => e.length >= 2 && e[0] is num && e[1] is num)
        .map((e) => LatLng((e[0] as num).toDouble(), (e[1] as num).toDouble()))
        .toList();

    final curLayer = _layers[_layer]!;
    final markers = <Marker>[];
    if (livePt != null) {
      markers.add(Marker(
        point: livePt,
        width: 24,
        height: 24,
        child: Container(
          decoration: BoxDecoration(
            color: AppPalette.pri,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
        ),
      ));
    }
    if (fallPin != null) {
      markers.add(Marker(
        point: LatLng(fallPin.lat, fallPin.lng),
        width: 34,
        height: 34,
        child: Container(
          decoration: BoxDecoration(
            color: AppPalette.dngDark,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: const Icon(Icons.warning_amber, color: Colors.white, size: 17),
        ),
      ));
    }

    final showErrOverlay = livePt == null && fallPin == null;
    final gpsMsg = (g['message'] ?? s.tel.hardware['gps']?['message'] ?? 'Chưa có tín hiệu GPS thật.').toString();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: 'Bản đồ vị trí trực tiếp',
          trailing: Wrap(
            spacing: 6,
            children: [
              DropdownButton<String>(
                value: _layer,
                isDense: true,
                underline: const SizedBox.shrink(),
                items: _layers.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value.$1, style: const TextStyle(fontSize: 12))))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _layer = v);
                },
              ),
              IconButton(
                tooltip: _lockCenter ? 'Khóa tâm: BẬT' : 'Khóa tâm: TẮT',
                onPressed: () => setState(() => _lockCenter = !_lockCenter),
                icon: Icon(
                  _lockCenter ? Icons.my_location : Icons.location_searching,
                  color: _lockCenter ? AppPalette.pri : Colors.grey,
                  size: 20,
                ),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isAdmin) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SizedBox(width: 102, child: StatBox(label: 'Trạng thái', value: g['simulated'] == true ? 'MÔ PHỎNG' : (g['has_fix'] == true ? 'FIX OK' : (g['status'] == 'error' ? 'LỖI' : 'CHỜ FIX')))),
                    SizedBox(width: 102, child: StatBox(label: 'Vĩ độ', value: hasCoords ? AppConst.fmtNum(g['lat'], 5) : '--')),
                    SizedBox(width: 102, child: StatBox(label: 'Kinh độ', value: hasCoords ? AppConst.fmtNum(g['lng'], 5) : '--')),
                    SizedBox(width: 90, child: StatBox(label: 'Vệ tinh', value: g['simulated'] == true ? 'Mô phỏng' : '${g['satellites'] ?? 0}')),
                    SizedBox(width: 82, child: StatBox(label: 'HDOP', value: AppConst.fmtNum(g['hdop'], 1))),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              if (fallPin != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppPalette.dng.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppPalette.dng.withValues(alpha: 0.42)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.place, color: AppPalette.dng, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(fallPin.place, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                            Text(AppConst.formatVnTime(fallPin.atIso), style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => launchUrl(
                          Uri.parse('https://www.google.com/maps?q=${fallPin.lat},${fallPin.lng}'),
                          mode: LaunchMode.externalApplication,
                        ),
                        child: const Text('Google Maps', style: TextStyle(fontSize: 11.5)),
                      ),
                    ],
                  ),
                ),
              ],
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 360,
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapCtrl,
                        options: MapOptions(
                          initialCenter: fallPin != null
                              ? LatLng(fallPin.lat, fallPin.lng)
                              : (livePt ?? const LatLng(16.0544, 108.2022)),
                          initialZoom: (fallPin != null || livePt != null) ? 18 : 12,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: curLayer.$2,
                            subdomains: curLayer.$3,
                            userAgentPackageName: 'com.blindnav.pbl6',
                          ),
                          if (trailPts.length >= 2)
                            PolylineLayer(
                              polylines: [
                                Polyline(points: trailPts, color: AppPalette.priDark, strokeWidth: 3.5),
                              ],
                            ),
                          if (markers.isNotEmpty) MarkerLayer(markers: markers),
                        ],
                      ),
                      if (showErrOverlay)
                        Positioned(
                          top: 12,
                          left: 12,
                          right: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xEB7F1D1D),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              gpsMsg,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (livePt != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse('https://www.google.com/maps?q=${livePt.latitude},${livePt.longitude}'),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Mở vị trí hiện tại trên Google Maps'),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Lịch sử di chuyển',
          trailing: TextButton(onPressed: s.fetchTrips, child: const Text('Tải lại')),
          child: s.trips.isEmpty
              ? const Text('Chưa có lịch sử di chuyển.', style: TextStyle(color: Colors.grey, fontSize: 12.5))
              : Column(
                  children: [
                    for (final tr in s.trips)
                      ListTile(
                        dense: true,
                        title: Text('${tr['from_name'] ?? 'Điểm đi'} → ${tr['to_name'] ?? 'Điểm đến'}'),
                        subtitle: Text('${tr['started_at'] ?? '--'} - ${tr['ended_at'] ?? '--'}'),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
