import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class AdminAiModelScreen extends StatefulWidget {
  final AppState state;

  const AdminAiModelScreen({super.key, required this.state});

  @override
  State<AdminAiModelScreen> createState() => _AdminAiModelScreenState();
}

class _AdminAiModelScreenState extends State<AdminAiModelScreen> {
  String? _selModel;
  String? _selTracker;
  double? _conf;
  double? _nms;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final modelIds = s.models.map((m) => (m['id'] ?? '').toString()).toList();
    final curModel = (_selModel != null && modelIds.contains(_selModel))
        ? _selModel!
        : (modelIds.contains(s.activeModelId)
            ? s.activeModelId
            : (modelIds.isNotEmpty ? modelIds.first : ''));
    final trackerIds = s.trackers.map((t) => (t['id'] ?? '').toString()).toList();
    final curTracker = (_selTracker != null && trackerIds.contains(_selTracker))
        ? _selTracker!
        : (trackerIds.contains(s.activeTrackerId)
            ? s.activeTrackerId
            : (trackerIds.isNotEmpty ? trackerIds.first : ''));
    final activeModel = s.tel.model;
    final conf = (_conf ??
            ((s.settings['conf_threshold'] is num)
                ? (s.settings['conf_threshold'] as num).toDouble()
                : 0.50))
        .clamp(0.05, 0.95);
    final nms = (_nms ??
            ((s.settings['nms_threshold'] is num)
                ? (s.settings['nms_threshold'] as num).toDouble()
                : 0.45))
        .clamp(0.10, 0.95);

    Future<void> applySelection() async {
      setState(() => _busy = true);
      try {
        if (curModel.isNotEmpty) {
          await s.api.postJson('/api/models/select', {
            'model_id': curModel,
            'conf_threshold': double.parse(conf.toStringAsFixed(2)),
            'nms_threshold': double.parse(nms.toStringAsFixed(2)),
          });
        }
        if (curTracker.isNotEmpty && curTracker != s.activeTrackerId) {
          await s.api.postJson('/api/trackers/select', {'tracker_id': curTracker});
        }
        await s.loadModelsAndTrackers();
        if (context.mounted) showAppSnack(context, 'Đã áp dụng model và tracker.');
      } catch (e) {
        if (context.mounted) showAppSnack(context, e.toString(), isError: true);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }

    Future<void> saveThresholds() async {
      try {
        await s.updateSettings({
          'conf_threshold': double.parse(conf.toStringAsFixed(2)),
          'nms_threshold': double.parse(nms.toStringAsFixed(2)),
        });
        if (context.mounted) showAppSnack(context, 'Đã lưu ngưỡng Confidence và NMS.');
      } catch (e) {
        if (context.mounted) showAppSnack(context, e.toString(), isError: true);
      }
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: 'Model đang hoạt động',
          trailing: IconButton(
            tooltip: 'Tải lại danh sách',
            onPressed: () async {
              await s.loadModelsAndTrackers();
              if (context.mounted) showAppSnack(context, 'Đã tải lại danh sách model.');
            },
            icon: const Icon(Icons.refresh, size: 20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (activeModel['name'] ?? s.activeModelId).toString().isEmpty
                    ? '--'
                    : (activeModel['name'] ?? s.activeModelId).toString(),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  TagBadge('Runtime: ${activeModel['runtime'] ?? '--'}', kind: TagKind.info),
                  TagBadge('imgsz: ${activeModel['imgsz'] ?? '--'}', kind: TagKind.neutral),
                  TagBadge('Dataset: ${activeModel['dataset'] ?? '--'}', kind: TagKind.neutral),
                  TagBadge('Tracker: ${s.tel.tracker['name'] ?? s.activeTrackerId}', kind: TagKind.ok),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Chọn Model & Tracker',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Model YOLO', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              InputDecorator(
                decoration: const InputDecoration(),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    isDense: true,
                    value: curModel.isEmpty ? null : curModel,
                    hint: const Text('Chưa có model'),
                    items: s.models
                        .map((m) => DropdownMenuItem<String>(
                              value: (m['id'] ?? '').toString(),
                              child: Text(
                                (m['name'] ?? m['label'] ?? m['id'] ?? '').toString(),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _selModel = v),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Thuật toán Tracking', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              InputDecorator(
                decoration: const InputDecoration(),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    isDense: true,
                    value: curTracker.isEmpty ? null : curTracker,
                    hint: const Text('Chưa có tracker'),
                    items: s.trackers
                        .map((t) => DropdownMenuItem<String>(
                              value: (t['id'] ?? '').toString(),
                              child: Text(
                                (t['name'] ?? t['label'] ?? t['id'] ?? '').toString(),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _selTracker = v),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _busy || curModel.isEmpty ? null : applySelection,
                icon: _busy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check, size: 18),
                label: Text(_busy ? 'Đang nạp...' : 'Áp dụng Model & Tracker'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (s.trackers.isNotEmpty) ...[
          SectionCard(
            title: 'Chọn nhanh Tracker',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: s.trackers.map((t) {
                final id = (t['id'] ?? '').toString();
                final act = id == s.activeTrackerId;
                return ChoiceChip(
                  label: Text((t['name'] ?? id).toString()),
                  selected: act,
                  onSelected: (_) async {
                    try {
                      await s.api.postJson('/api/trackers/select', {'tracker_id': id});
                      await s.loadModelsAndTrackers();
                      if (context.mounted) showAppSnack(context, 'Đã chuyển tracker sang ${t['name'] ?? id}.');
                    } catch (e) {
                      if (context.mounted) showAppSnack(context, e.toString(), isError: true);
                    }
                  },
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
        ],
        SectionCard(
          title: 'Ngưỡng nhận diện',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Confidence', style: TextStyle(fontWeight: FontWeight.w600)),
                  TagBadge(AppConst.fmtNum(conf, 2), kind: TagKind.info),
                ],
              ),
              Slider(
                value: conf,
                min: 0.05,
                max: 0.95,
                divisions: 90,
                onChanged: (v) => setState(() => _conf = v),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('NMS IoU', style: TextStyle(fontWeight: FontWeight.w600)),
                  TagBadge(AppConst.fmtNum(nms, 2), kind: TagKind.info),
                ],
              ),
              Slider(
                value: nms,
                min: 0.10,
                max: 0.95,
                divisions: 85,
                onChanged: (v) => setState(() => _nms = v),
              ),
              const SizedBox(height: 6),
              FilledButton.tonal(
                onPressed: saveThresholds,
                child: const Text('Lưu ngưỡng'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
