import 'package:flutter/foundation.dart';

enum ThemeMode { system, light, dark }

class ThemeProvider with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  bool _isDarkTheme = false;
  bool _isInitialized = false;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkTheme => _isDarkTheme;
  bool get isInitialized => _isInitialized;

  ThemeProvider() {
    _initTheme();
  }

  void _initTheme() {
    _updateThemeFromSystem();
    _initSystemThemeListener();
    _isInitialized = true;

    if (kDebugMode) {
      print('Theme initialized: $_themeMode, isDark: $_isDarkTheme');
    }
  }

  void _initSystemThemeListener() {
    PlatformDispatcher.instance.onPlatformBrightnessChanged = () {
      if (_isInitialized && _themeMode == ThemeMode.system) {
        if (kDebugMode) {
          print('System theme changed, updating...');
        }
        _updateThemeFromSystem();
        notifyListeners();
      }
    };
  }

  void _updateThemeFromSystem() {
    final systemBrightness = PlatformDispatcher.instance.platformBrightness;
    final newIsDark = systemBrightness == Brightness.dark;

    if (_isDarkTheme != newIsDark) {
      _isDarkTheme = newIsDark;
      if (kDebugMode) {
        print('System theme updated: isDark = $newIsDark');
      }
    }
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;

    _themeMode = mode;

    switch (mode) {
      case ThemeMode.system:
        _updateThemeFromSystem();
        break;
      case ThemeMode.light:
        _isDarkTheme = false;
        break;
      case ThemeMode.dark:
        _isDarkTheme = true;
        break;
    }

    notifyListeners();

    if (kDebugMode) {
      print('Theme changed to: $mode, isDark: $_isDarkTheme');
    }
  }

  void setLightTheme() => setThemeMode(ThemeMode.light);
  void setDarkTheme() => setThemeMode(ThemeMode.dark);
  void setSystemTheme() => setThemeMode(ThemeMode.system);

  String getCurrentThemeDescription() {
    switch (_themeMode) {
      case ThemeMode.system:
        return _isDarkTheme
            ? 'Системная тёмная тема'
            : 'Системная светлая тема';
      case ThemeMode.light:
        return 'Выбрана светлая тема';
      case ThemeMode.dark:
        return 'Выбрана тёмная тема';
    }
  }

  // Метод для принудительного обновления темы из системы
  void refreshSystemTheme() {
    if (_themeMode == ThemeMode.system) {
      _updateThemeFromSystem();
      notifyListeners();
    }
  }

  // Метод для проверки, используется ли системная тема
  bool get isUsingSystemTheme => _themeMode == ThemeMode.system;

  // Метод для получения текущей яркости
  Brightness get currentBrightness {
    return _isDarkTheme ? Brightness.dark : Brightness.light;
  }
}
