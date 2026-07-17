// ignore: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:js' as js;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class TelegramService {
  static bool get isWeb => kIsWeb;

  static bool get isTelegramWebApp {
    if (!isWeb) return false;
    try {
      return js.context.hasProperty('Telegram') &&
          js.context['Telegram']['WebApp'] != null;
    } catch (e) {
      return false;
    }
  }

  static dynamic getWebApp() {
    if (!isWeb || !isTelegramWebApp) return null;
    return js.context['Telegram']['WebApp'];
  }

  // Инициализация Telegram Web App
  static void initTelegramWebApp() {
    if (!isTelegramWebApp) return;

    try {
      final webApp = getWebApp();

      // Расширяем на весь экран
      webApp.callMethod('expand');

      // Отключаем свайп вниз для закрытия
      webApp.callMethod('disableVerticalSwipes');

      // Включаем подтверждение закрытия
      webApp.callMethod('enableClosingConfirmation');

      if (kDebugMode) {
        print('Telegram Web App initialized successfully');
      }
      if (kDebugMode) {
        print('Platform: ${getPlatform()}');
      }
      if (kDebugMode) {
        print('Theme: ${isDarkTheme() ? "dark" : "light"}');
      }
      if (kDebugMode) {
        print('Version: ${getVersion()}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing Telegram Web App: $e');
      }
    }
  }

  // Получаем безопасные отступы от Telegram
  static EdgeInsets getSafeAreaInsets() {
    if (!isTelegramWebApp) return EdgeInsets.zero;

    try {
      final webApp = getWebApp();
      final safeArea = webApp['safeArea'] ?? {};

      return EdgeInsets.only(
        top: (safeArea['top'] ?? 0).toDouble(),
        bottom: (safeArea['bottom'] ?? 0).toDouble(),
        left: (safeArea['left'] ?? 0).toDouble(),
        right: (safeArea['right'] ?? 0).toDouble(),
      );
    } catch (e) {
      return EdgeInsets.zero;
    }
  }

  // Получаем цвет фона из Telegram
  static Color getBackgroundColor() {
    if (!isTelegramWebApp) return Colors.white;

    try {
      final webApp = getWebApp();
      final themeParams = webApp['themeParams'] ?? {};

      // Пытаемся получить цвет фона из themeParams
      final bgColor = themeParams['bg_color'];
      if (bgColor != null) {
        return _parseHexColor(bgColor.toString());
      }

      // Если цвет не задан, определяем по теме
      return isDarkTheme() ? Colors.black : Colors.white;
    } catch (e) {
      return Colors.white;
    }
  }

  // Получаем цвет текста из Telegram
  static Color getTextColor() {
    if (!isTelegramWebApp) return Colors.black;

    try {
      final webApp = getWebApp();
      final themeParams = webApp['themeParams'] ?? {};
      final textColor = themeParams['text_color'];

      if (textColor != null) {
        return _parseHexColor(textColor.toString());
      }

      // Если цвет текста не задан, используем противоположный фону
      return isDarkTheme() ? Colors.white : Colors.black;
    } catch (e) {
      return Colors.black;
    }
  }

  // Проверяем, используется ли темная тема в Telegram
  static bool isDarkTheme() {
    if (!isTelegramWebApp) return false;

    try {
      final webApp = getWebApp();

      // Способ 1: Проверяем colorScheme (надежный способ)
      final colorScheme = webApp['colorScheme']?.toString() ?? '';
      if (colorScheme.isNotEmpty) {
        return colorScheme.toLowerCase() == 'dark';
      }

      // Способ 2: Проверяем тему через themeParams
      final themeParams = webApp['themeParams'] ?? {};
      final bgColor = themeParams['bg_color']?.toString() ?? '';

      if (bgColor.isNotEmpty) {
        final color = _parseHexColor(bgColor);
        // Если цвет темный (luminance < 0.5) - считаем тему темной
        return color.computeLuminance() < 0.5;
      }

      return false;
    } catch (e) {
      return false;
    }
  }

  static Color _parseHexColor(String hexColor) {
    try {
      hexColor = hexColor.replaceAll("#", "");
      if (hexColor.length == 6) {
        hexColor = "FF$hexColor";
      }
      return Color(int.parse(hexColor, radix: 16));
    } catch (e) {
      return Colors.black;
    }
  }

  // Получаем данные initData
  static String getInitData() {
    if (!isTelegramWebApp) return '';

    try {
      final webApp = getWebApp();
      return webApp['initData'] ?? '';
    } catch (e) {
      return '';
    }
  }

  // Получаем версию платформы
  static String getPlatform() {
    if (!isTelegramWebApp) return 'unknown';

    try {
      final webApp = getWebApp();
      return webApp['platform'] ?? 'unknown';
    } catch (e) {
      return 'unknown';
    }
  }

  // Получаем версию Web App
  static String getVersion() {
    if (!isTelegramWebApp) return '';

    try {
      final webApp = getWebApp();
      return webApp['version'] ?? '';
    } catch (e) {
      return '';
    }
  }

  // Получаем данные пользователя
  static Map<String, dynamic>? getUserData() {
    if (!isTelegramWebApp) return null;

    try {
      final webApp = getWebApp();
      final initData = webApp['initData'] ?? '';
      final user = webApp['initDataUnsafe']?['user'] ?? {};

      return {
        'initData': initData,
        'user': user,
      };
    } catch (e) {
      return null;
    }
  }

  // Отправляем данные в Telegram
  static void sendData(String data) {
    if (!isTelegramWebApp) return;

    try {
      final webApp = getWebApp();
      webApp.callMethod('sendData', [data]);
    } catch (e) {
      if (kDebugMode) {
        print('Error sending data to Telegram: $e');
      }
    }
  }

  // Показываем подтверждение закрытия
  static void enableClosingConfirmation() {
    if (!isTelegramWebApp) return;

    try {
      final webApp = getWebApp();
      webApp.callMethod('enableClosingConfirmation');
    } catch (e) {
      if (kDebugMode) {
        print('Error enabling closing confirmation: $e');
      }
    }
  }

  // Закрываем Web App
  static void close() {
    if (!isTelegramWebApp) return;

    try {
      final webApp = getWebApp();
      webApp.callMethod('close');
    } catch (e) {
      if (kDebugMode) {
        print('Error closing Telegram Web App: $e');
      }
    }
  }

  // Проверяем, является ли приложение расширенным
  static bool isExpanded() {
    if (!isTelegramWebApp) return true;

    try {
      final webApp = getWebApp();
      return webApp['isExpanded'] ?? true;
    } catch (e) {
      return true;
    }
  }

  // Устанавливаем цвет фона в Telegram
  static void setBackgroundColor(Color color) {
    if (!isTelegramWebApp) return;

    try {
      final webApp = getWebApp();
      final hexColor =
          // ignore: deprecated_member_use
          '#${color.value.toRadixString(16).padLeft(8, '0').substring(2)}';
      webApp.callMethod('setBackgroundColor', [hexColor]);
    } catch (e) {
      if (kDebugMode) {
        print('Error setting background color: $e');
      }
    }
  }
}
