import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/app_user.dart';

class StorageService {
  static const _kToken = 'bn_token';
  static const _kUser = 'bn_user';
  static const _kDark = 'bn_dark';

  Future<String?> getToken() async {
    final sp = await SharedPreferences.getInstance();
    final tok = sp.getString(_kToken);
    return (tok == null || tok.isEmpty) ? null : tok;
  }

  Future<AppUser?> getUser() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_kUser);
    if (raw == null || raw.isEmpty) return null;
    try {
      return AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(String token, AppUser user) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kToken, token);
    await sp.setString(_kUser, jsonEncode(user.toJson()));
  }

  Future<void> clearSession() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_kToken);
    await sp.remove(_kUser);
  }

  Future<bool> getIsDark() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getBool(_kDark) ?? false;
  }

  Future<void> setIsDark(bool val) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_kDark, val);
  }
}
