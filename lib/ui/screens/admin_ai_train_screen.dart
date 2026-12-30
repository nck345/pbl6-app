import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class AdminAiTrainScreen extends StatefulWidget {
  final AppState state;

  const AdminAiTrainScreen({super.key, required this.state});

  @override
  State<AdminAiTrainScreen> createState() => _AdminAiTrainScreenState();
}

class _AdminAiTrainScreenState extends State<AdminAiTrainScreen> {
  final _picker = ImagePicker();
  final _classesCtrl = TextEditingController();
  final _promptsCtrl = TextEditingController();
  final _epochsCtrl = TextEditingController(text: '30');
  List<XFile> _images = [];
  String? _modelId;
  int _imgsz = 320;
  bool _uploading = false;
  int _previewIdx = 0;
  String? _reviewJobId;

  static const _activeStatuses = {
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

  static const _statusLabels = {
    'queued': 'Đang chờ',
    'uploading_kaggle': 'Đang đẩy dữ liệu',
    'kaggle_cpu_autolabel': 'Đang gán nhãn',
    'extracting': 'Tự gán nhãn ảnh',
    'awaiting_review': 'Chờ kiểm tra nhãn',
    'uploading_kaggle_gpu': 'Đang gửi GPU',
    'kaggle_gpu_queued': 'Chờ GPU',
    'training': 'Đang huấn luyện',
    'downloading_artifact': 'Đang tải model',
    'completed': 'Hoàn tất',
    'cancelled': 'Đã hủy',
    'failed': 'Thất bại',
  };

  @override
  void dispose() {
    _classesCtrl.dispose();
    _promptsCtrl.dispose();
    _epochsCtrl.dispose();
    super.dispose();
  }

  List<String> _splitLines(String raw) => raw
      .split(RegExp(r'[\n,]'))
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  Future<void> _pickImages() async {
    try {
      final picked = await _picker.pickMultiImage(imageQuality: 92);
      if (picked.isNotEmpty && mounted) {
        setState(() => _images = picked);
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _startTrain(String modelId) async {
    if (_images.isEmpty) {
      showAppSnack(context, 'Vui lòng chọn ít nhất 1 ảnh.', isWarn: true);
      return;
    }
    if (modelId.isEmpty) {
      showAppSnack(context, 'Chưa có checkpoint gốc để fine-tune.', isWarn: true);
      return;
    }
    final newClasses = _splitLines(_classesCtrl.text);
    final prompts = _splitLines(_promptsCtrl.text);
    final epochs = (int.tryParse(_epochsCtrl.text.trim()) ?? 30).clamp(1, 200);
    setState(() => _uploading = true);
    try {
      final res = await widget.state.api.uploadTrainingJob(
        imagePaths: _images.map((e) => e.path).toList(),
        modelId: modelId,
        epochs: epochs,
        imgsz: _imgsz,
        newClasses: newClasses,
        textPrompts: prompts,
      );
      if (res['job'] is Map) {
        widget.state.activeJob = Map<String, dynamic>.from(res['job'] as Map);
      }
      widget.state.ensureTrainingPoll();
      if (mounted) {
        setState(() => _images = []);
        showAppSnack(context, 'Đã gửi tác vụ fine-tuning chạy nền.');
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _sendReview(String jobId, bool approved) async {
    try {
      await widget.state.api.postJson(
        '/api/training/jobs/${Uri.encodeComponent(jobId)}/review',
        {'approved': approved},
      );
      await widget.state.pollTrainingJob();
      if (mounted) {
        showAppSnack(context, approved ? 'Đã duyệt nhãn, bắt đầu huấn luyện GPU.' : 'Đã hủy tác vụ fine-tuning.');
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final ids = s.trainingModels.map((m) => (m['id'] ?? '').toString()).toList();
    final selId = (_modelId != null && ids.contains(_modelId))
        ? _modelId!
        : (ids.isNotEmpty ? ids.first : '');
    final job = s.activeJob;
    final status = (job?['status'] ?? '').toString();
    final isActive = _activeStatuses.contains(status);
    final prog = ((job?['progress'] is num) ? (job!['progress'] as num).toDouble() : 0.0).clamp(0.0, 100.0);
    final jobId = (job?['id'] ?? '').toString();
    final imgCount = (job?['image_count'] is num) ? (job!['image_count'] as num).toInt() : 0;
    if (status == 'awaiting_review' && _reviewJobId != jobId) {
      _reviewJobId = jobId;
      _previewIdx = 0;
    } else if (status != 'awaiting_review') {
      _reviewJobId = null;
    }
    final logs = (job?['logs'] as List? ?? []).map((e) => e.toString()).toList();
    final metrics = (job?['metrics'] is Map)
        ? Map<String, dynamic>.from(job!['metrics'] as Map)
        : const <String, dynamic>{};
    final classNames = (job?['class_names'] as List? ?? []).map((e) => e.toString()).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: 'Fine-tuning YOLO',
          trailing: TagBadge(s.trainingBackend.toUpperCase(), kind: s.trainingAvailable ? TagKind.info : TagKind.err),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!s.trainingAvailable)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: ErrorBox(
                    title: 'Chưa sẵn sàng fine-tuning',
                    message: 'Backend báo chưa đủ điều kiện hoặc thiếu cấu hình huấn luyện trên Pi.',
                  ),
                ),
              const Text('Checkpoint gốc', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              InputDecorator(
                decoration: const InputDecoration(),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    isDense: true,
                    value: selId.isEmpty ? null : selId,
                    hint: const Text('Chưa có checkpoint'),
                    items: s.trainingModels
                        .map((m) => DropdownMenuItem<String>(
                              value: (m['id'] ?? '').toString(),
                              child: Text((m['name'] ?? m['label'] ?? m['id'] ?? '').toString(), overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _modelId = v),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _uploading ? null : _pickImages,
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(_images.isEmpty ? 'Chọn ảnh' : 'Đã chọn ${_images.length} ảnh'),
                    ),
                  ),
                  if (_images.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed: () => setState(() => _images = []),
                      icon: const Icon(Icons.clear, size: 18),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _classesCtrl,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Nhãn lớp mới (cách nhau bằng dấu phẩy hoặc xuống dòng)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _promptsCtrl,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Text prompts tiếng Anh để tự gán nhãn',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _epochsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Epochs'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Kích thước ảnh'),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          isExpanded: true,
                          isDense: true,
                          value: _imgsz,
                          items: const [
                            DropdownMenuItem(value: 320, child: Text('320')),
                            DropdownMenuItem(value: 640, child: Text('640')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _imgsz = v);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: (!s.trainingAvailable || isActive || _uploading) ? null : () => _startTrain(selId),
                icon: _uploading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.play_arrow, size: 19),
                label: Text(_uploading ? 'Đang tải ảnh lên...' : 'Bắt đầu fine-tuning'),
              ),
            ],
          ),
        ),
        if (job != null) ...[
          const SizedBox(height: 12),
          SectionCard(
            title: 'Trạng thái tác vụ',
            trailing: TagBadge(
              _statusLabels[status] ?? status,
              kind: status == 'completed'
                  ? TagKind.ok
                  : (status == 'failed'
                      ? TagKind.err
                      : (status == 'cancelled' ? TagKind.warn : TagKind.info)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LinearProgressIndicator(value: prog / 100.0, minHeight: 8, borderRadius: BorderRadius.circular(99)),
                const SizedBox(height: 8),
                Text(
                  job['error'] != null && job['error'].toString().isNotEmpty
                      ? '${job['message'] ?? ''} ${job['error']}'
                      : (job['message'] ?? '').toString(),
                  style: const TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    TagBadge('Tiến độ: ${prog.round()}%', kind: TagKind.neutral),
                    TagBadge('Epoch: ${job['epoch'] ?? 0}/${job['epochs'] ?? 0}', kind: TagKind.neutral),
                    if ((job['model_name'] ?? '').toString().isNotEmpty)
                      TagBadge('Gốc: ${job['model_name']}', kind: TagKind.neutral),
                    if ((job['trained_model_id'] ?? '').toString().isNotEmpty)
                      TagBadge('Mới: ${job['trained_model_id']}', kind: TagKind.ok),
                    for (final e in metrics.entries)
                      TagBadge('${e.key}: ${AppConst.fmtNum(e.value, 4)}', kind: TagKind.info),
                  ],
                ),
                if (job['activation'] == 'activated')
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text('Model mới đã được nạp vào pipeline.', style: TextStyle(color: AppPalette.ok, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                if (job['activation'] == 'failed')
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('Lỗi nạp model mới: ${job['activation_error'] ?? ''}', style: const TextStyle(color: AppPalette.dng, fontSize: 12)),
                  ),
                if (logs.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    height: 150,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF040711),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SingleChildScrollView(
                      reverse: true,
                      child: SelectableText(
                        logs.join('\n'),
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: Color(0xFFCBD5E1)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (status == 'awaiting_review' && jobId.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionCard(
            title: 'Kiểm tra nhãn tự động',
            trailing: TagBadge(imgCount > 0 ? '${_previewIdx + 1}/$imgCount' : '0/0', kind: TagKind.warn),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (classNames.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      classNames.asMap().entries.map((e) => '${e.key}: ${e.value}').join(' | '),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                if (imgCount > 0)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      '${AppConst.baseUrl}/api/training/jobs/${Uri.encodeComponent(jobId)}/preview/$_previewIdx',
                      headers: s.api.authHeaders(),
                      height: 220,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox(
                        height: 120,
                        child: Center(child: Text('Không tải được ảnh xem trước.')),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: _previewIdx > 0 ? () => setState(() => --_previewIdx) : null,
                      child: const Text('Trước'),
                    ),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: _previewIdx < imgCount - 1 ? () => setState(() => ++_previewIdx) : null,
                      child: const Text('Sau'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(foregroundColor: AppPalette.dng),
                        onPressed: () => _sendReview(jobId, false),
                        child: const Text('Hủy tác vụ'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _sendReview(jobId, true),
                        child: const Text('Duyệt & Huấn luyện'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
