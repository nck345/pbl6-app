class TelemetryView {
  final Map<String, dynamic> raw;

  const TelemetryView(this.raw);

  static Map<String, dynamic> _map(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : const {};

  static List<Map<String, dynamic>> _list(dynamic v) {
    if (v is! List) return const [];
    return v
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false);
  }

  String get deviceName => (raw['device_name'] ?? 'BlindNav').toString();
  bool get emergency => raw['emergency'] == true;
  String get emergencyReason => (raw['emergency_reason'] ?? '').toString();
  int get unackedAlerts => (raw['unacked_alerts'] is num)
      ? (raw['unacked_alerts'] as num).toInt()
      : 0;
  double? get fps =>
      raw['fps'] is num ? (raw['fps'] as num).toDouble() : null;
  String get distanceMode =>
      (raw['distance_mode'] ?? 'ultrasonic_only').toString();
  String get scenario => (raw['scenario'] ?? 'real').toString();

  Map<String, dynamic> get freePath => _map(raw['free_path']);
  Map<String, dynamic> get imu => _map(raw['imu']);
  Map<String, dynamic> get fall => _map(raw['fall']);
  Map<String, dynamic> get ultrasonic => _map(raw['ultrasonic']);
  Map<String, dynamic> get gps => _map(raw['gps']);
  Map<String, dynamic> get hardware => _map(raw['hardware']);
  Map<String, dynamic> get system => _map(raw['system']);
  Map<String, dynamic> get model => _map(raw['model']);
  Map<String, dynamic> get tracker => _map(raw['tracker']);
  Map<String, dynamic> get tts => _map(raw['tts']);
  Map<String, dynamic> get vlm => _map(raw['vlm']);
  Map<String, dynamic> get caregiverLastMessage =>
      _map(raw['caregiver_last_message']);
  List<Map<String, dynamic>> get obstacles => _list(raw['obstacles']);
  List<Map<String, dynamic>> get warnings => _list(raw['warnings']);

  List<Map<String, dynamic>> get hwList {
    const keys = ['camera', 'ultrasonic', 'gps', 'mpu6050', 'vlm_button'];
    final out = <Map<String, dynamic>>[];
    for (final k in keys) {
      final item = _map(hardware[k]);
      if (item.isNotEmpty) out.add(item);
    }
    return out;
  }

  int get hwErrorCount =>
      hwList.where((it) => it['status'] == 'error' && it['simulated'] != true).length;

  bool cameraIsError(bool isAdmin) {
    if (isAdmin) {
      final cam = _map(hardware['camera']);
      return cam['mode'] == 'error' || cam['status'] == 'error';
    }
    return raw['camera_status'] == 'error' ||
        raw['camera_mode'] == 'error' ||
        raw['camera_available'] != true;
  }

  String cameraErrorMessage(bool isAdmin) {
    if (isAdmin) {
      final cam = _map(hardware['camera']);
      return (cam['last_error'] ?? cam['message'] ?? 'Không kết nối được camera.').toString();
    }
    return (raw['camera_error'] ?? 'Không kết nối được camera.').toString();
  }

  String get gpsText {
    final hasFix = gps['has_fix'] == true;
    final lat = gps['lat'];
    final lng = gps['lng'];
    if (hasFix && lat != null && lng != null) {
      final sat = (gps['satellites'] is num) ? (gps['satellites'] as num).toInt() : 0;
      return sat >= 6 ? 'Tốt' : 'Yếu';
    }
    if (gps['simulated'] == true && lat != null && lng != null) return 'Mô phỏng';
    if (gps['status'] == 'error') return 'Lỗi định vị';
    return 'Chưa có tín hiệu';
  }

  (String, bool) get postureState {
    if (fall['sos_active'] == true) return ('Cần giúp đỡ', false);
    if (imu['available'] != true && imu['simulated'] != true) {
      return ('Lỗi cảm biến', true);
    }
    final p = ((imu['pitch_deg'] is num) ? (imu['pitch_deg'] as num).toDouble() : 0).abs();
    final r = ((imu['roll_deg'] is num) ? (imu['roll_deg'] as num).toDouble() : 0).abs();
    if (p > 55 || r > 55) return ('Nghiêng mạnh / Nằm', false);
    if (p > 22 || r > 22) return ('Đang cúi / Nghiêng', false);
    return ('Đang đứng thẳng', false);
  }
}
