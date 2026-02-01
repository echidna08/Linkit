import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_constants.dart';

// 테마 모드 Provider
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  late Box _settingsBox;

  ThemeModeNotifier() : super(ThemeMode.system);

  Future<void> init() async {
    _settingsBox = await Hive.openBox(AppConstants.settingsBoxName);
    final savedTheme = _settingsBox.get('themeMode', defaultValue: 'system');
    state = _getThemeModeFromString(savedTheme);
  }

  ThemeMode _getThemeModeFromString(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  String _getStringFromThemeMode(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      default:
        return 'system';
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await _settingsBox.put('themeMode', _getStringFromThemeMode(mode));
  }

  Future<void> toggleTheme() async {
    final newMode = state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    await setThemeMode(newMode);
  }
}

// 링크 열기 설정 Provider (외부 브라우저 vs 인앱 웹뷰)
final openInExternalBrowserProvider = StateNotifierProvider<OpenInExternalBrowserNotifier, bool>((ref) {
  return OpenInExternalBrowserNotifier();
});

class OpenInExternalBrowserNotifier extends StateNotifier<bool> {
  late Box _settingsBox;

  OpenInExternalBrowserNotifier() : super(true);

  Future<void> init() async {
    _settingsBox = await Hive.openBox(AppConstants.settingsBoxName);
    state = _settingsBox.get('openInExternalBrowser', defaultValue: true);
  }

  Future<void> setOpenInExternalBrowser(bool value) async {
    state = value;
    await _settingsBox.put('openInExternalBrowser', value);
  }
}
