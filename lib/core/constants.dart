import 'package:flutter/material.dart';

class AppConst {
  static const String baseUrl = 'https://web.nguyendanh.dpdns.org';
  static const String wsBaseUrl = 'wss://web.nguyendanh.dpdns.org';
  static const String appName = 'BlindNav';
  static const Map<String, String> viObsNames = {
    'person': 'Người',
    'bike': 'Xe đạp',
    'bicycle': 'Xe đạp',
    'car': 'Ô tô',
    'motorcycle': 'Xe máy',
    'bus': 'Xe buýt',
    'truck': 'Xe tải',
    'train': 'Tàu',
    'stairs': 'Cầu thang',
    'manhole': 'Hố ga',
    'electrical pole': 'Cột',
    'pole': 'Cột',
    'electrical box': 'Tủ điện',
    'guard rail': 'Lan can',
    'fence': 'Hàng rào',
    'road barrier': 'Rào chắn',
    'board': 'Bảng',
    'traffic cone': 'Cọc chắn',
    'traffic sign': 'Biển báo',
    'teraffic barrel': 'Thùng chắn',
    'traffic barrel': 'Thùng chắn',
    'fire hydrant': 'Trụ nước',
    'dustbin': 'Thùng rác',
    'bench': 'Ghế dài',
    'chair': 'Ghế',
    'couch': 'Ghế dài',
    'dining table': 'Bàn',
    'table': 'Bàn',
    'door': 'Cửa',
    'bed': 'Giường',
    'tree': 'Cây',
    'plant pot': 'Chậu cây',
    'potted plant': 'Chậu cây',
    'bicycle rack': 'Giá xe',
    'dog': 'Chó',
    'cat': 'Mèo',
    'backpack': 'Ba lô',
    'suitcase': 'Vali',
    'obstacle': 'Vật cản',
    'vật cản': 'Vật cản',
    'vật cản (siêu âm)': 'Vật cản',
  };

  static String viObs(String? raw) {
    final key = (raw ?? '').trim().toLowerCase();
    return viObsNames[key] ?? (raw == 'FALL_SOS' ? 'Té ngã khẩn cấp' : 'Vật cản');
  }

  static String viLane(String? lane) {
    switch ((lane ?? '').toLowerCase()) {
      case 'left':
        return 'Bên trái';
      case 'right':
        return 'Bên phải';
      default:
        return 'Trước mặt';
    }
  }

  static String fmtNum(dynamic v, [int digits = 2]) {
    if (v == null) return '--';
    final n = v is num ? v.toDouble() : double.tryParse(v.toString());
    if (n == null || !n.isFinite) return '--';
    return n.toStringAsFixed(digits);
  }

  static DateTime? parseIso(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return DateTime.parse(raw.trim()).toUtc();
    } catch (_) {
      return null;
    }
  }

  static String formatVnTime(String? raw) {
    final utc = parseIso(raw);
    if (utc == null) return (raw == null || raw.isEmpty) ? '--' : raw;
    final vn = utc.add(const Duration(hours: 7));
    const weekdays = [
      'Thứ Hai',
      'Thứ Ba',
      'Thứ Tư',
      'Thứ Năm',
      'Thứ Sáu',
      'Thứ Bảy',
      'Chủ Nhật',
    ];
    final wd = weekdays[vn.weekday - 1];
    final hh = vn.hour.toString().padLeft(2, '0');
    final mm = vn.minute.toString().padLeft(2, '0');
    final ss = vn.second.toString().padLeft(2, '0');
    final dd = vn.day.toString().padLeft(2, '0');
    final mo = vn.month.toString().padLeft(2, '0');
    return '$hh:$mm:$ss, $wd $dd/$mo/${vn.year}';
  }

  static String formatRelative(String? raw) {
    final utc = parseIso(raw);
    if (utc == null) return '';
    final diff = DateTime.now().toUtc().difference(utc);
    if (diff.inSeconds < 60) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    return '${diff.inDays} ngày trước';
  }
}

class AppPalette {
  static const pri = Color(0xFF0284C7);
  static const priDark = Color(0xFF22D3EE);
  static const pri2 = Color(0xFF2563EB);
  static const ok = Color(0xFF059669);
  static const okDark = Color(0xFF10B981);
  static const wrn = Color(0xFFD97706);
  static const wrnDark = Color(0xFFF59E0B);
  static const dng = Color(0xFFDC2626);
  static const dngDark = Color(0xFFEF4444);
  static const navOpenBgLight = Color(0xFFEFF6FF);
  static const navOpenTxLight = Color(0xFF2563EB);
  static const navOpenBgDark = Color(0x2E3B82F6);
  static const navOpenTxDark = Color(0xFF60A5FA);
}
