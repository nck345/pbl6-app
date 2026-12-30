import 'dart:async';
import 'package:flutter/foundation.dart';
import '../data/models/app_user.dart';
import '../data/models/telemetry.dart';
import '../data/services/alarm_service.dart';
import '../data/services/api_service.dart';
import '../data/services/mjpeg_service.dart';
import '../data/services/storage_service.dart';
import '../data/services/ws_service.dart';

class FallFocusTarget {
  final double lat;
  final double lng;
  final String place;
  final String atIso;
  final int seq;
  const FallFocusTarget({
    required this.lat,
    required this.lng,
    required this.place,
    required this.atIso,
    required this.seq,
  });
}

class AppState extends ChangeNotifier {
  final StorageService storage = StorageService();
  final ApiService api = ApiService();
  final WsService ws = WsService();
  final MjpegService mjpeg = MjpegService();
  final AlarmService alarm = AlarmService();

  bool booting = true;
  bool isDark = false;
  AppUser? user;
  String authError = '';
  bool authBusy = false;
  bool wsConnected = false;
  String activeTab = 'user_home';

  TelemetryView tel = const TelemetryView({});
  Map<String, dynamic> settings = {};
  List<Map<String, dynamic>> models = const [];
  String activeModelId = '';
  List<Map<String, dynamic>> trackers = const [];
  String activeTrackerId = '';
  List<Map<String, dynamic>> alerts = const [];
  int unackedAlerts = 0;
  List<Map<String, dynamic>> fallHistory = const [];
  List<Map<String, dynamic>> trips = const [];
  List<Map<String, dynamic>> logs = const [];
  List<Map<String, dynamic>> trainingModels = const [];
  String trainingBackend = 'local';
  bool trainingAvailable = false;
  Map<String, dynamic>? activeJob;

  String dismissedSosKey = '';
  int _lastSilenceSeq = 0;
  String _lastSosKey = '';
  int _focusSeq = 0;
  FallFocusTarget? mapFallFocus;

  Timer? _pollTimer;
  Timer? _trainTimer;
  bool _disposed = false;

  AppState() {
    api.onUnauthorized = () => forceLogout('Phiên đăng nhập đã hết hạn.');
    ws.onUnauthorized = () => forceLogout('Phiên đăng nhập đã hết hạn.');
    ws.onStatus = (ok) {
      if (wsConnected != ok) {
        wsConnected = ok;
        _notify();
      }
      if (!ok && user != null) {
        _startFallbackPoll();
      } else if (ok) {
        _pollTimer?.cancel();
        _pollTimer = null;
      }
    };
    ws.onData = _onTelemetry;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> init() async {
    isDark = await storage.getIsDark();
    final tok = await storage.getToken();
    final savedUser = await storage.getUser();
    if (tok != null && savedUser != null) {
      api.token = tok;
      try {
        final me = await api.getJson('/api/auth/me');
        final u = AppUser.fromJson((me['user'] as Map).cast<String, dynamic>());
        await storage.saveSession(tok, u);
        _enterApp(u, tok);
      } catch (_) {
        await storage.clearSession();
        api.token = null;
      }
    }
    booting = false;
    _notify();
  }

  Future<void> toggleTheme() async {
    isDark = !isDark;
    await storage.setIsDark(isDark);
    _notify();
  }

  Future<bool> login(String username, String password) async {
    authBusy = true;
    authError = '';
    _notify();
    try {
      final res = await api.postJson('/api/auth/login', {
        'username': username.trim(),
        'password': password,
      });
      final tok = (res['token'] ?? '').toString();
      final u = AppUser.fromJson((res['user'] as Map).cast<String, dynamic>());
      api.token = tok;
      await storage.saveSession(tok, u);
      _enterApp(u, tok);
      return true;
    } catch (e) {
      authError = e.toString();
      return false;
    } finally {
      authBusy = false;
      _notify();
    }
  }

  Future<bool> quickLogin(String role) async {
    authBusy = true;
    authError = '';
    _notify();
    try {
      final res = await api.postJson('/api/auth/quick-login', {'role': role});
      final tok = (res['token'] ?? '').toString();
      final u = AppUser.fromJson((res['user'] as Map).cast<String, dynamic>());
      api.token = tok;
      await storage.saveSession(tok, u);
      _enterApp(u, tok);
      return true;
    } catch (e) {
      authError = e.toString();
      return false;
    } finally {
      authBusy = false;
      _notify();
    }
  }

  void _enterApp(AppUser u, String tok) {
    user = u;
    activeTab = u.isAdmin ? 'cfg_ai_model' : 'user_home';
    dismissedSosKey = '';
    _lastSosKey = '';
    ws.connect(tok);
    mjpeg.start(tok);
    loadSettings();
    if (u.isAdmin) {
      loadModelsAndTrackers();
      loadTrainingModels();
      pollTrainingJob();
    } else {
      fetchAlerts();
      fetchFallHistory();
    }
    _notify();
  }

  Future<void> logout() async {
    try {
      await api.postJson('/api/auth/logout');
    } catch (_) {}
    await forceLogout('');
  }

  Future<void> forceLogout(String err) async {
    ws.stop();
    mjpeg.stop();
    await alarm.stopSosAlarm();
    _pollTimer?.cancel();
    _pollTimer = null;
    _trainTimer?.cancel();
    _trainTimer = null;
    await storage.clearSession();
    api.token = null;
    user = null;
    wsConnected = false;
    authError = err;
    tel = const TelemetryView({});
    dismissedSosKey = '';
    _lastSosKey = '';
    _notify();
  }

  void _startFallbackPoll() {
    if (_pollTimer != null) return;
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (user == null) return;
      try {
        final res = await api.getJson('/api/status');
        final d = res['data'];
        if (d is Map) _onTelemetry(Map<String, dynamic>.from(d));
      } catch (_) {}
    });
  }

  void _onTelemetry(Map<String, dynamic> payload) {
    final prevSos = tel.fall['sos_active'] == true;
    tel = TelemetryView(payload);
    final fall = tel.fall;
    final sosActive = fall['sos_active'] == true || fall['is_countdown'] == true;
    final ev = fall['sos_event'] is Map
        ? Map<String, dynamic>.from(fall['sos_event'] as Map)
        : const <String, dynamic>{};
    final sosKey = sosActive ? ((ev['timestamp'] ?? 'active').toString()) : '';
    final silSeq = (fall['silence_seq'] is num) ? (fall['silence_seq'] as num).toInt() : 0;

    if (silSeq > _lastSilenceSeq) {
      _lastSilenceSeq = silSeq;
      alarm.stopSosAlarm();
    }

    if (!sosActive) {
      dismissedSosKey = '';
      _lastSosKey = '';
      if (alarm.isPlaying) alarm.stopSosAlarm();
    } else if (sosKey != _lastSosKey) {
      _lastSosKey = sosKey;
      dismissedSosKey = '';
      if (fall['silenced'] != true && fall['acked'] != true) {
        alarm.startSosAlarm();
      }
      if (!prevSos) {
        fetchAlerts();
        fetchFallHistory();
      }
    } else if (fall['silenced'] == true || fall['acked'] == true) {
      if (alarm.isPlaying) alarm.stopSosAlarm();
    }
    _notify();
  }

  String get currentSosKey {
    final fall = tel.fall;
    final sosActive = fall['sos_active'] == true || fall['is_countdown'] == true;
    if (!sosActive) return '';
    final ev = fall['sos_event'] is Map
        ? Map<String, dynamic>.from(fall['sos_event'] as Map)
        : const <String, dynamic>{};
    return (ev['timestamp'] ?? 'active').toString();
  }

  bool get shouldShowSosDialog {
    final k = currentSosKey;
    return k.isNotEmpty && dismissedSosKey != k;
  }

  void dismissSosDialog() {
    dismissedSosKey = currentSosKey;
    alarm.stopSosAlarm();
    _notify();
  }

  void reopenSosDialog() {
    dismissedSosKey = '';
    _notify();
  }

  void setTab(String tab) {
    activeTab = tab;
    if (tab == 'alr') {
      fetchAlerts();
      fetchFallHistory();
    } else if (tab == 'map') {
      fetchTrips();
    } else if (tab == 'cfg_ai_model') {
      loadModelsAndTrackers();
    } else if (tab == 'cfg_ai_train') {
      loadTrainingModels();
      pollTrainingJob();
    } else if (tab == 'log') {
      fetchLogs();
    } else if (const [
      'user_cfg',
      'cfg_hw_conn',
      'cfg_hw_audio',
      'cfg_hw_imu',
      'cfg_ai_vlm',
      'cfg_ai_fall',
    ].contains(tab)) {
      loadSettings();
    }
    _notify();
  }

  void openFallOnMap(double lat, double lng, String place, String atIso) {
    ++_focusSeq;
    mapFallFocus = FallFocusTarget(
      lat: lat,
      lng: lng,
      place: place,
      atIso: atIso,
      seq: _focusSeq,
    );
    activeTab = 'map';
    fetchTrips();
    _notify();
  }

  Future<void> loadSettings() async {
    if (user == null) return;
    try {
      final res = await api.getJson('/api/settings');
      if (res['settings'] is Map) {
        settings = Map<String, dynamic>.from(res['settings'] as Map);
        _notify();
      }
    } catch (_) {}
  }

  Future<void> updateSettings(Map<String, dynamic> patch) async {
    final res = await api.putJson('/api/settings', patch);
    if (res['settings'] is Map) {
      settings = Map<String, dynamic>.from(res['settings'] as Map);
    }
    _notify();
  }

  Future<void> resetSettings() async {
    final res = await api.postJson('/api/settings/reset');
    if (res['settings'] is Map) {
      settings = Map<String, dynamic>.from(res['settings'] as Map);
    }
    _notify();
  }

  Future<void> loadModelsAndTrackers() async {
    if (user?.isAdmin != true) return;
    try {
      final m = await api.getJson('/api/models');
      models = (m['models'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      activeModelId = (m['active_model_id'] ?? '').toString();
    } catch (_) {}
    try {
      final t = await api.getJson('/api/trackers');
      trackers = (t['trackers'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      activeTrackerId = (t['active_tracker_id'] ?? '').toString();
    } catch (_) {}
    _notify();
  }

  Future<void> fetchAlerts() async {
    if (user == null) return;
    try {
      final res = await api.getJson('/api/alerts');
      alerts = (res['items'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      unackedAlerts = (res['unacked'] is num) ? (res['unacked'] as num).toInt() : 0;
      _notify();
    } catch (_) {}
  }

  Future<void> ackAllAlerts() async {
    await api.postJson('/api/alerts/ack');
    await fetchAlerts();
  }

  Future<void> fetchFallHistory() async {
    if (user == null) return;
    try {
      final res = await api.getJson('/api/falls/history?limit=50');
      fallHistory = (res['events'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _notify();
      _resolveFallAddresses();
    } catch (_) {}
  }

  Future<void> _resolveFallAddresses() async {
    final seen = <String>{};
    for (int i = 0; i < fallHistory.length && seen.length < 6; ++i) {
      final ev = fallHistory[i];
      if ((ev['place_name'] ?? '').toString().trim().isNotEmpty) continue;
      final lat = ev['lat'];
      final lng = ev['lng'];
      if (lat is! num || lng is! num) continue;
      final key = '${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}';
      if (seen.contains(key)) continue;
      seen.add(key);
      final cached = api.cachedAddress(lat.toDouble(), lng.toDouble());
      final addr = cached ?? await api.reverseGeocodeVn(lat.toDouble(), lng.toDouble());
      if (addr.isEmpty || _disposed) continue;
      for (final item in fallHistory) {
        if (item['lat'] is num && item['lng'] is num) {
          final k2 = '${(item['lat'] as num).toStringAsFixed(4)},${(item['lng'] as num).toStringAsFixed(4)}';
          if (k2 == key) item['place_name'] = addr;
        }
      }
      _notify();
    }
  }

  Future<void> fetchTrips() async {
    if (user == null) return;
    try {
      final res = await api.getJson('/api/trips?limit=50');
      trips = (res['trips'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _notify();
    } catch (_) {}
  }

  Future<void> fetchLogs({String source = 'all', String level = 'all'}) async {
    if (user?.isAdmin != true) return;
    try {
      final q = '/api/logs?source=${Uri.encodeQueryComponent(source)}&level=${Uri.encodeQueryComponent(level)}&limit=180';
      final res = await api.getJson(q);
      logs = (res['logs'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _notify();
    } catch (_) {}
  }

  Future<void> clearLogs() async {
    await api.deleteJson('/api/logs');
    await fetchLogs();
  }

  Future<void> loadTrainingModels() async {
    if (user?.isAdmin != true) return;
    try {
      final res = await api.getJson('/api/training/models');
      trainingBackend = (res['backend'] ?? 'local').toString();
      trainingAvailable = res['training_available'] == true;
      trainingModels = (res['models'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _notify();
    } catch (_) {}
  }

  static const _activeTrainStatuses = {
    'queued',
    'uploading_kaggle',
    'kaggle_cpu_autolabel',
    'extracting',
    'awaiting_review',
    'uploading_kaggle_gpu',
    'kaggle_gpu_queued',
    'training',
    'downloading_artifact',
  };

  Future<void> pollTrainingJob() async {
    if (user?.isAdmin != true) return;
    try {
      final id = activeJob?['id']?.toString();
      Map<String, dynamic>? job;
      if (id != null && id.isNotEmpty) {
        final r = await api.getJson('/api/training/jobs/${Uri.encodeComponent(id)}');
        if (r['job'] is Map) job = Map<String, dynamic>.from(r['job'] as Map);
      } else {
        final r = await api.getJson('/api/training/jobs');
        final list = (r['jobs'] as List? ?? []);
        if (list.isNotEmpty && list.first is Map) {
          job = Map<String, dynamic>.from(list.first as Map);
        }
      }
      if (job == null) return;
      activeJob = job;
      _notify();
      final status = (job['status'] ?? '').toString();
      if (_activeTrainStatuses.contains(status)) {
        _trainTimer ??= Timer.periodic(const Duration(seconds: 2), (_) => pollTrainingJob());
      } else {
        _trainTimer?.cancel();
        _trainTimer = null;
        if (status == 'completed') loadModelsAndTrackers();
      }
    } catch (_) {}
  }

  void ensureTrainingPoll() {
    _trainTimer ??= Timer.periodic(const Duration(seconds: 2), (_) => pollTrainingJob());
  }

  @override
  void dispose() {
    _disposed = true;
    ws.stop();
    mjpeg.dispose();
    alarm.dispose();
    _pollTimer?.cancel();
    _trainTimer?.cancel();
    api.dispose();
    super.dispose();
  }
}
