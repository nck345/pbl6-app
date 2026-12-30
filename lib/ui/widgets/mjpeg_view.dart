import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../state/app_state.dart';

class MjpegView extends StatelessWidget {
  final AppState state;
  final bool allowFullscreen;

  const MjpegView({super.key, required this.state, this.allowFullscreen = true});

  @override
  Widget build(BuildContext context) {
    final isAdmin = state.user?.isAdmin == true;
    final camErr = state.tel.cameraIsError(isAdmin);
    final camErrMsg = state.tel.cameraErrorMessage(isAdmin);
    final camMode = isAdmin
        ? (state.tel.hardware['camera']?['mode'] ?? '').toString()
        : (state.tel.raw['camera_mode'] ?? '').toString();
    final badgeText = camErr
        ? 'LỖI CAMERA'
        : (camMode == 'video'
            ? 'VIDEO MẪU'
            : (camMode == 'standby' ? 'STANDBY' : 'LIVE'));
    final dotColor = camErr
        ? AppPalette.dngDark
        : ((camMode == 'video' || camMode == 'standby')
            ? AppPalette.wrnDark
            : AppPalette.okDark);

    Widget buildStream() {
      return ValueListenableBuilder<Uint8List?>(
        valueListenable: state.mjpeg.frame,
        builder: (context, bytes, _) {
          if (bytes == null || bytes.isEmpty) {
            return ValueListenableBuilder<bool>(
              valueListenable: state.mjpeg.hasError,
              builder: (_, err, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      err ? Icons.videocam_off_outlined : Icons.videocam_outlined,
                      size: 38,
                      color: err ? AppPalette.dngDark : Colors.white54,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      err ? 'Không nhận được luồng camera' : 'Đang kết nối camera...',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
            );
          }
          return Image.memory(
            bytes,
            gaplessPlayback: true,
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
          );
        },
      );
    }

    return AspectRatio(
      aspectRatio: 16 / 10,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: GestureDetector(
          onTap: allowFullscreen
              ? () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        backgroundColor: Colors.black,
                        appBar: AppBar(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          title: const Text('Camera trực tiếp', style: TextStyle(color: Colors.white)),
                        ),
                        body: InteractiveViewer(child: Center(child: buildStream())),
                      ),
                    ),
                  )
              : null,
          child: Container(
            color: const Color(0xFF040711),
            child: Stack(
              fit: StackFit.expand,
              children: [
                buildStream(),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xCC040711),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          badgeText,
                          style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
                if (state.tel.emergency)
                  Positioned(
                    bottom: 10,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppPalette.dng.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          state.tel.fall['sos_active'] == true ? 'CẢNH BÁO TÉ NGÃ' : 'VẬT CẢN QUÁ GẦN',
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                if (camErr && camErrMsg.isNotEmpty)
                  Positioned(
                    bottom: 8,
                    left: 8,
                    right: 8,
                    child: Text(
                      camErrMsg,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 11),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
