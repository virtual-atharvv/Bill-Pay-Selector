import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/game_config.dart';

/// Persisted user preferences, daily round counter, and ad frequency state (§8).
class PrefsService extends ChangeNotifier {
  PrefsService(this._sp, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _rolloverDayIfNeeded(persist: false);
  }

  static const _kSound = 'sound';
  static const _kHaptics = 'haptics';
  static const _kSkin = 'skin';
  static const _kMode = 'mode';
  static const _kLocale = 'locale';
  static const _kRoundsToday = 'roundsToday';
  static const _kRoundsDay = 'roundsDay';
  static const _kRoundsSinceAd = 'roundsSinceAd';
  static const _kLastInterstitialMs = 'lastInterstitialMs';

  final SharedPreferences? _sp;
  final DateTime Function() _now;
  final Map<String, Object> _mem = {};

  static Future<PrefsService> load({DateTime Function()? now}) async {
    final sp = await SharedPreferences.getInstance();
    return PrefsService(sp, now: now);
  }

  /// Creates an in-memory instance for unit/widget tests without platform channels.
  factory PrefsService.inMemory({DateTime Function()? now}) =>
      PrefsService(null, now: now);

  bool get sound => _getBool(_kSound, true);
  bool get haptics => _getBool(_kHaptics, true);
  String get skin => _getString(_kSkin, 'neon');

  GameMode get mode {
    final raw = _getString(_kMode, 'hopAndLock');
    return raw == 'elimination' ? GameMode.elimination : GameMode.hopAndLock;
  }

  /// Default tone is Hinglish ('hi'), toggleable to English ('en') (§3.5).
  String get localeCode => _getString(_kLocale, 'hi');

  int get roundsToday {
    _rolloverDayIfNeeded(persist: true);
    return _getInt(_kRoundsToday, 0);
  }

  int get roundsSinceAd => _getInt(_kRoundsSinceAd, 0);
  int get lastInterstitialMs => _getInt(_kLastInterstitialMs, 0);

  Future<void> setSound(bool value) async {
    await _setBool(_kSound, value);
    notifyListeners();
  }

  Future<void> setHaptics(bool value) async {
    await _setBool(_kHaptics, value);
    notifyListeners();
  }

  Future<void> setMode(GameMode value) async {
    await _setString(
      _kMode,
      value == GameMode.elimination ? 'elimination' : 'hopAndLock',
    );
    notifyListeners();
  }

  Future<void> setLocaleCode(String code) async {
    final normalized = code == 'en' ? 'en' : 'hi';
    await _setString(_kLocale, normalized);
    notifyListeners();
  }

  Future<void> recordCompletedRound() async {
    _rolloverDayIfNeeded(persist: false);
    await _setInt(_kRoundsToday, _getInt(_kRoundsToday, 0) + 1);
    await _setInt(_kRoundsSinceAd, _getInt(_kRoundsSinceAd, 0) + 1);
    notifyListeners();
  }

  Future<void> recordInterstitialShown(int epochMs) async {
    await _setInt(_kRoundsSinceAd, 0);
    await _setInt(_kLastInterstitialMs, epochMs);
    notifyListeners();
  }

  void _rolloverDayIfNeeded({required bool persist}) {
    final today = _todayKey(_now());
    final savedDay = _getString(_kRoundsDay, '');
    if (savedDay != today) {
      _mem[_kRoundsDay] = today;
      _mem[_kRoundsToday] = 0;
      if (persist && _sp != null) {
        _sp.setString(_kRoundsDay, today);
        _sp.setInt(_kRoundsToday, 0);
      }
    }
  }

  static String _todayKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  bool _getBool(String key, bool fallback) {
    if (_sp != null) return _sp.getBool(key) ?? fallback;
    return (_mem[key] as bool?) ?? fallback;
  }

  String _getString(String key, String fallback) {
    if (_sp != null) return _sp.getString(key) ?? fallback;
    return (_mem[key] as String?) ?? fallback;
  }

  int _getInt(String key, int fallback) {
    if (_sp != null) return _sp.getInt(key) ?? fallback;
    return (_mem[key] as int?) ?? fallback;
  }

  Future<void> _setBool(String key, bool value) async {
    _mem[key] = value;
    await _sp?.setBool(key, value);
  }

  Future<void> _setString(String key, String value) async {
    _mem[key] = value;
    await _sp?.setString(key, value);
  }

  Future<void> _setInt(String key, int value) async {
    _mem[key] = value;
    await _sp?.setInt(key, value);
  }
}
