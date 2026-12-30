import 'package:flutter/material.dart';
import '../../core/constants.dart';

enum TagKind { neutral, ok, warn, err, info }

class TagBadge extends StatelessWidget {
  final String text;
  final TagKind kind;

  const TagBadge(this.text, {super.key, this.kind = TagKind.neutral});

  @override
  Widget build(BuildContext context) {
    final dk = Theme.of(context).brightness == Brightness.dark;
    Color bg;
    Color fg;
    switch (kind) {
      case TagKind.ok:
        bg = AppPalette.ok.withValues(alpha: 0.14);
        fg = dk ? AppPalette.okDark : AppPalette.ok;
      case TagKind.warn:
        bg = AppPalette.wrn.withValues(alpha: 0.15);
        fg = dk ? AppPalette.wrnDark : AppPalette.wrn;
      case TagKind.err:
        bg = AppPalette.dng.withValues(alpha: 0.15);
        fg = dk ? AppPalette.dngDark : AppPalette.dng;
      case TagKind.info:
        bg = AppPalette.pri.withValues(alpha: 0.14);
        fg = dk ? AppPalette.priDark : AppPalette.pri;
      case TagKind.neutral:
        bg = (dk ? Colors.white : Colors.black).withValues(alpha: 0.06);
        fg = dk ? const Color(0xFFCBD5E1) : const Color(0xFF334155);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const SectionCard({
    super.key,
    this.title,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null || trailing != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    if (title != null)
                      Expanded(
                        child: Text(
                          title!,
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ?trailing,
                  ],
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

class ErrorBox extends StatelessWidget {
  final String title;
  final String message;

  const ErrorBox({super.key, required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    final dk = Theme.of(context).brightness == Brightness.dark;
    final fg = dk ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626);
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppPalette.dng.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppPalette.dng.withValues(alpha: 0.42)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 18, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: fg)),
                if (message.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(message, style: TextStyle(fontSize: 12, color: fg)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StatBox extends StatelessWidget {
  final String label;
  final String value;
  final bool isError;

  const StatBox({
    super.key,
    required this.label,
    required this.value,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final dk = Theme.of(context).brightness == Brightness.dark;
    final bg = dk ? const Color(0xFF050912) : const Color(0xFFF8FAFF);
    final bd = dk ? const Color(0x2994A3B8) : const Color(0x1F0F172A);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: bd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isError ? (dk ? const Color(0xFFFCA5A5) : AppPalette.dng) : null,
            ),
          ),
        ],
      ),
    );
  }
}

void showAppSnack(BuildContext context, String msg, {bool isError = false, bool isWarn = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(msg),
      backgroundColor: isError
          ? AppPalette.dng
          : (isWarn ? AppPalette.wrn : AppPalette.ok),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ),
  );
}

class HwCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const HwCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final isOk = data['status'] == 'ok' && data['available'] == true && data['simulated'] != true;
    final isSim = data['simulated'] == true;
    final isWarn = data['status'] == 'warning';
    final badge = isOk
        ? const TagBadge('HOẠT ĐỘNG', kind: TagKind.ok)
        : (isSim
            ? const TagBadge('MÔ PHỎNG', kind: TagKind.warn)
            : (isWarn
                ? const TagBadge('CHỜ TÍN HIỆU', kind: TagKind.warn)
                : const TagBadge('LỖI', kind: TagKind.err)));
    final borderCol = isOk
        ? AppPalette.ok.withValues(alpha: 0.45)
        : (isSim || isWarn
            ? AppPalette.wrn.withValues(alpha: 0.45)
            : AppPalette.dng.withValues(alpha: 0.55));
    const hidden = {'name', 'status', 'available', 'simulated', 'message', 'last_error', 'fallback_video'};
    final extras = data.entries.where((e) => !hidden.contains(e.key)).toList();
    final msg = (data['message'] ?? 'Không có thông tin.').toString();
    final err = (data['last_error'] ?? '').toString();

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (data['name'] ?? '--').toString(),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
              ),
              badge,
            ],
          ),
          const SizedBox(height: 6),
          Text(msg, style: const TextStyle(fontSize: 12)),
          if (err.isNotEmpty && err != msg)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                err,
                style: const TextStyle(fontSize: 11.5, color: AppPalette.dng),
              ),
            ),
          if (extras.isNotEmpty) const Divider(height: 14),
          for (final e in extras.take(6))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1.5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(e.key, style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
                  Flexible(
                    child: Text(
                      (e.value == null || e.value.toString().isEmpty) ? '--' : e.value.toString(),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
