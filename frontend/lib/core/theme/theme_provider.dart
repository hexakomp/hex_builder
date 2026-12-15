import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/storage_service.dart';

/// StateNotifier to manage theme mode (light / dark) with persistent storage.
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final StorageService _storageService;

  ThemeModeNotifier({StorageService? storageService})
      : _storageService = storageService ?? StorageService.instance,
        super(_getInitialThemeMode(storageService ?? StorageService.instance));

  static ThemeMode _getInitialThemeMode(StorageService storageService) {
    try {
      final isDark = storageService.isDarkMode();
      if (isDark == null) {
        return ThemeMode.light;
      }
      return isDark ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      return ThemeMode.light;
    }
  }

  void toggleTheme() {
    final newMode = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = newMode;
    try {
      _storageService.setDarkMode(newMode == ThemeMode.dark);
    } catch (_) {}
  }

  void setThemeMode(ThemeMode mode) {
    state = mode;
    try {
      _storageService.setDarkMode(mode == ThemeMode.dark);
    } catch (_) {}
  }
}

/// Provider exposing current ThemeMode.
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});
