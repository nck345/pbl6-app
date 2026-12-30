import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/sos_dialog.dart';
import 'admin_ai_fall_screen.dart';
import 'admin_ai_model_screen.dart';
import 'admin_ai_train_screen.dart';
import 'admin_ai_vlm_screen.dart';
import 'admin_hw_audio_screen.dart';
import 'admin_hw_conn_screen.dart';
import 'admin_hw_imu_screen.dart';
import 'admin_logs_screen.dart';
import 'admin_test_live_screen.dart';
import 'admin_test_sim_screen.dart';
import 'alerts_screen.dart';
import 'map_screen.dart';
import 'user_home_screen.dart';
import 'user_settings_screen.dart';

class HomeShell extends StatefulWidget {
  final AppState state;

  const HomeShell({super.key, required this.state});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final Set<String> _openGroups = {'cfg', 'cfg_ai'};

  static const _titles = {
    'user_home': 'Trang chủ',
    'map': 'Bản đồ',
    'alr': 'Cảnh báo & Té ngã',
    'user_cfg': 'Cài đặt',
    'cfg_ai_model': 'Mô hình & Tracking',
    'cfg_ai_train': 'Fine-tuning YOLO',
    'cfg_ai_vlm': 'VLM mô tả cảnh',
    'cfg_ai_fall': 'Phát hiện té ngã',
    'cfg_hw_conn': 'Cảm biến & Kết nối',
    'cfg_hw_audio': 'Âm thanh & Giọng nói',
    'cfg_hw_imu': 'Cảm biến IMU',
    'test_live': 'Giám sát trực tiếp',
    'test_sim': 'Mô phỏng kịch bản',
    'log': 'Nhật ký',
  };

  Widget _bodyFor(String tab, bool isAdmin) {
    switch (tab) {
      case 'user_home':
        return UserHomeScreen(state: widget.state);
      case 'map':
        return MapScreen(state: widget.state);
      case 'alr':
        return AlertsScreen(state: widget.state);
      case 'user_cfg':
        return UserSettingsScreen(state: widget.state);
      case 'cfg_ai_model':
        return isAdmin ? AdminAiModelScreen(state: widget.state) : UserHomeScreen(state: widget.state);
      case 'cfg_ai_train':
        return isAdmin ? AdminAiTrainScreen(state: widget.state) : UserHomeScreen(state: widget.state);
      case 'cfg_ai_vlm':
        return isAdmin ? AdminAiVlmScreen(state: widget.state) : UserHomeScreen(state: widget.state);
      case 'cfg_ai_fall':
        return isAdmin ? AdminAiFallScreen(state: widget.state) : UserHomeScreen(state: widget.state);
      case 'cfg_hw_conn':
        return isAdmin ? AdminHwConnScreen(state: widget.state) : UserHomeScreen(state: widget.state);
      case 'cfg_hw_audio':
        return isAdmin ? AdminHwAudioScreen(state: widget.state) : UserHomeScreen(state: widget.state);
      case 'cfg_hw_imu':
        return isAdmin ? AdminHwImuScreen(state: widget.state) : UserHomeScreen(state: widget.state);
      case 'test_live':
        return isAdmin ? AdminTestLiveScreen(state: widget.state) : UserHomeScreen(state: widget.state);
      case 'test_sim':
        return isAdmin ? AdminTestSimScreen(state: widget.state) : UserHomeScreen(state: widget.state);
      case 'log':
        return isAdmin ? AdminLogsScreen(state: widget.state) : UserHomeScreen(state: widget.state);
      default:
        return isAdmin ? AdminAiModelScreen(state: widget.state) : UserHomeScreen(state: widget.state);
    }
  }

  Widget _buildAdminDrawer(BuildContext context) {
    final s = widget.state;
    final dk = Theme.of(context).brightness == Brightness.dark;
    final openBg = dk ? AppPalette.navOpenBgDark : AppPalette.navOpenBgLight;
    final openTx = dk ? AppPalette.navOpenTxDark : AppPalette.navOpenTxLight;
    final lineCol = dk ? const Color(0x4094A3B8) : const Color(0xFFE2E8F0);
    final childActBg = dk ? const Color(0x2694A3B8) : const Color(0xFFF1F5F9);
    final errCnt = s.tel.hwErrorCount;

    void selectTab(String tab) {
      Navigator.of(context).pop();
      s.setTab(tab);
    }

    Widget parentBtn(String id, IconData? ico, String label, {bool nested = false, int badge = 0, bool hasAct = false}) {
      final isOpen = _openGroups.contains(id);
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() {
          if (isOpen) {
            _openGroups.remove(id);
          } else {
            _openGroups.add(id);
          }
        }),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: nested ? 10 : 12, vertical: nested ? 8 : 10),
          decoration: BoxDecoration(
            color: (isOpen || hasAct) ? (nested ? openBg.withValues(alpha: dk ? 0.14 : 0.65) : openBg) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              if (ico != null) ...[
                Icon(ico, size: 18, color: (isOpen || hasAct) ? openTx : null),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: nested ? 13 : 13.5,
                    fontWeight: (isOpen || hasAct) ? FontWeight.w700 : FontWeight.w600,
                    color: (isOpen || hasAct) ? openTx : null,
                  ),
                ),
              ),
              if (badge > 0)
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: AppPalette.dngDark, borderRadius: BorderRadius.circular(999)),
                  child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                ),
              Icon(
                isOpen ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right,
                size: 18,
                color: (isOpen || hasAct) ? openTx : Colors.grey,
              ),
            ],
          ),
        ),
      );
    }

    Widget treeChildren(List<Widget> children) {
      return Padding(
        padding: const EdgeInsets.only(left: 16, top: 3, bottom: 3),
        child: Column(
          children: List.generate(children.length, (i) {
            final isLast = i == children.length - 1;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 14,
                    child: CustomPaint(painter: _TreeLinePainter(lineCol, isLast)),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 1.5),
                      child: children[i],
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      );
    }

    Widget childItem(String tab, String label, {int badge = 0}) {
      final act = s.activeTab == tab;
      return InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () => selectTab(tab),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: act ? childActBg : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 13, fontWeight: act ? FontWeight.w700 : FontWeight.w500),
                ),
              ),
              if (badge > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: AppPalette.dngDark, borderRadius: BorderRadius.circular(999)),
                  child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
      );
    }

    final aiAct = const {'cfg_ai_model', 'cfg_ai_train', 'cfg_ai_vlm', 'cfg_ai_fall'}.contains(s.activeTab);
    final hwAct = const {'cfg_hw_conn', 'cfg_hw_audio', 'cfg_hw_imu'}.contains(s.activeTab);
    final testAct = const {'test_live', 'map', 'alr', 'test_sim'}.contains(s.activeTab);

    return Drawer(
      width: 290,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: const LinearGradient(colors: [Color(0xFF06B6D4), AppPalette.pri2]),
                    ),
                    child: const Icon(Icons.visibility_outlined, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('BlindNav Admin', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        Text('Quản trị kỹ thuật', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  parentBtn('cfg', Icons.settings_outlined, 'Cấu hình', badge: errCnt, hasAct: aiAct || hwAct),
                  if (_openGroups.contains('cfg'))
                    treeChildren([
                      Column(
                        children: [
                          parentBtn('cfg_ai', null, 'AI', nested: true, hasAct: aiAct),
                          if (_openGroups.contains('cfg_ai'))
                            treeChildren([
                              childItem('cfg_ai_model', 'Mô hình & Tracking'),
                              childItem('cfg_ai_train', 'Fine-tuning YOLO'),
                              childItem('cfg_ai_vlm', 'VLM mô tả cảnh'),
                              childItem('cfg_ai_fall', 'Phát hiện té ngã'),
                            ]),
                        ],
                      ),
                      Column(
                        children: [
                          parentBtn('cfg_hw', null, 'Phần cứng', nested: true, badge: errCnt, hasAct: hwAct),
                          if (_openGroups.contains('cfg_hw'))
                            treeChildren([
                              childItem('cfg_hw_conn', 'Cảm biến & Kết nối'),
                              childItem('cfg_hw_audio', 'Âm thanh & Giọng nói'),
                              childItem('cfg_hw_imu', 'Cảm biến IMU'),
                            ]),
                        ],
                      ),
                    ]),
                  const SizedBox(height: 4),
                  parentBtn('test', Icons.science_outlined, 'Kiểm thử', hasAct: testAct),
                  if (_openGroups.contains('test'))
                    treeChildren([
                      childItem('test_live', 'Giám sát trực tiếp'),
                      childItem('map', 'Bản đồ'),
                      childItem('alr', 'Cảnh báo & Té ngã', badge: s.tel.unackedAlerts),
                      childItem('test_sim', 'Mô phỏng kịch bản'),
                    ]),
                  const SizedBox(height: 4),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => selectTab('log'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: s.activeTab == 'log' ? openBg : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.terminal_outlined, size: 18, color: s.activeTab == 'log' ? openTx : null),
                          const SizedBox(width: 10),
                          Text(
                            'Nhật ký',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: s.activeTab == 'log' ? FontWeight.w700 : FontWeight.w600,
                              color: s.activeTab == 'log' ? openTx : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: SectionCard(
                padding: const EdgeInsets.all(11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(s.user?.displayName ?? '--', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                        const TagBadge('ADMIN', kind: TagKind.warn),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Thiết bị: ${s.tel.deviceName}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    Text(
                      'Kết nối: ${s.wsConnected ? 'ONLINE' : 'Đang thử lại...'}',
                      style: TextStyle(fontSize: 11, color: s.wsConnected ? AppPalette.ok : AppPalette.wrn),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: () async {
                        try {
                          await s.api.postJson('/api/hardware/reconnect');
                          if (context.mounted) showAppSnack(context, 'Đã kiểm tra lại phần cứng.');
                        } catch (e) {
                          if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                        }
                      },
                      child: const Text('Kết nối lại phần cứng', style: TextStyle(fontSize: 12)),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton(
                      onPressed: s.logout,
                      child: const Text('Đăng xuất', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final isAdmin = s.user?.isAdmin == true;
    final hwErr = isAdmin ? s.tel.hwErrorCount : 0;
    final sosActive = s.currentSosKey.isNotEmpty;
    final statusBadge = !s.wsConnected
        ? const TagBadge('Mất kết nối', kind: TagKind.err)
        : (s.tel.emergency
            ? const TagBadge('KHẨN CẤP', kind: TagKind.err)
            : (isAdmin && hwErr > 0
                ? TagBadge('$hwErr lỗi', kind: TagKind.err)
                : (!isAdmin && (s.tel.cameraIsError(false) || s.tel.imu['status'] == 'error' || s.tel.ultrasonic['status'] == 'error')
                    ? const TagBadge('Lỗi thiết bị', kind: TagKind.err)
                    : TagBadge(isAdmin ? 'Ổn định' : 'An toàn', kind: TagKind.ok))));

    const userTabs = ['user_home', 'map', 'alr', 'user_cfg'];
    final userIdx = userTabs.indexOf(s.activeTab).clamp(0, 3);

    return Stack(
      children: [
        Scaffold(
          drawer: isAdmin ? _buildAdminDrawer(context) : null,
          appBar: AppBar(
            title: Text(_titles[s.activeTab] ?? 'BlindNav'),
            actions: [
              if (sosActive || s.tel.emergency)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppPalette.dng,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                    ),
                    onPressed: () {
                      if (sosActive) {
                        s.reopenSosDialog();
                      } else {
                        s.setTab(isAdmin ? 'cfg_ai_fall' : 'alr');
                      }
                    },
                    child: const Text('SOS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                  ),
                ),
              Padding(padding: const EdgeInsets.only(right: 4), child: statusBadge),
              IconButton(
                onPressed: s.toggleTheme,
                icon: Icon(s.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 20),
                tooltip: s.isDark ? 'Chế độ Sáng' : 'Chế độ Tối',
              ),
            ],
          ),
          body: Column(
            children: [
              if (isAdmin && hwErr > 0)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  color: AppPalette.dng.withValues(alpha: 0.12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Có $hwErr thiết bị phần cứng đang lỗi.',
                          style: const TextStyle(color: AppPalette.dng, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      TextButton(
                        onPressed: () => s.setTab('cfg_hw_conn'),
                        child: const Text('Xem chi tiết', style: TextStyle(fontSize: 12, color: AppPalette.dng)),
                      ),
                    ],
                  ),
                ),
              Expanded(child: _bodyFor(s.activeTab, isAdmin)),
            ],
          ),
          bottomNavigationBar: isAdmin
              ? null
              : NavigationBar(
                  selectedIndex: userIdx,
                  onDestinationSelected: (i) => s.setTab(userTabs[i]),
                  destinations: [
                    const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Trang chủ'),
                    const NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Bản đồ'),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: s.tel.unackedAlerts > 0,
                        label: Text('${s.tel.unackedAlerts}'),
                        child: const Icon(Icons.warning_amber_outlined),
                      ),
                      label: 'Cảnh báo',
                    ),
                    const NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Cài đặt'),
                  ],
                ),
        ),
        if (s.shouldShowSosDialog) SosOverlay(state: s),
      ],
    );
  }
}

class _TreeLinePainter extends CustomPainter {
  final Color color;
  final bool isLast;
  const _TreeLinePainter(this.color, this.isLast);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    final x = 4.0;
    if (isLast) {
      final midY = size.height / 2;
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x, midY - 6)
        ..quadraticBezierTo(x, midY, x + 6, midY)
        ..lineTo(size.width, midY);
      canvas.drawPath(path, p);
    } else {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
  }

  @override
  bool shouldRepaint(covariant _TreeLinePainter old) => old.color != color || old.isLast != isLast;
}
