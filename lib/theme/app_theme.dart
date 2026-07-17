import 'package:flutter/cupertino.dart';
import 'dart:ui';

import 'package:flutter/material.dart';

class AppTheme {
  // ============ ЦВЕТА ============

  // Основные системные цвета
  static Color primaryColor(BuildContext context) =>
      CupertinoTheme.of(context).primaryColor;
  static Color scaffoldBackgroundColor(BuildContext context) =>
      CupertinoTheme.of(context).scaffoldBackgroundColor;
  static Color barBackgroundColor(BuildContext context) =>
      CupertinoTheme.of(context).barBackgroundColor;

  // Семантические цвета
  static const Color successColor = CupertinoColors.systemGreen;
  static const Color warningColor = CupertinoColors.systemOrange;
  static const Color errorColor = CupertinoColors.systemRed;
  static const Color infoColor = CupertinoColors.systemBlue;
  static const Color accentColor = CupertinoColors.systemTeal;

  // Текстовые цвета
  static Color textPrimary(BuildContext context) =>
      CupertinoTheme.of(context).textTheme.textStyle.color!;
  static Color textSecondary(BuildContext context) =>
      CupertinoColors.secondaryLabel.resolveFrom(context);
  static Color textTertiary(BuildContext context) =>
      CupertinoColors.tertiaryLabel.resolveFrom(context);

  // Фоновые цвета
  static Color systemBackground(BuildContext context) =>
      CupertinoColors.systemBackground.resolveFrom(context);
  static Color secondarySystemBackground(BuildContext context) =>
      CupertinoColors.secondarySystemBackground.resolveFrom(context);
  static Color systemGrey5(BuildContext context) =>
      CupertinoColors.systemGrey5.resolveFrom(context);
  static Color systemGrey6(BuildContext context) =>
      CupertinoColors.systemGrey6.resolveFrom(context);

  // ============ ТИПОГРАФИКА ============

  static TextStyle headlineLarge(BuildContext context) {
    return CupertinoTheme.of(context).textTheme.navLargeTitleTextStyle.copyWith(
          fontSize: 34,
          fontWeight: FontWeight.w700,
        );
  }

  static TextStyle headlineMedium(BuildContext context) {
    return CupertinoTheme.of(context).textTheme.navTitleTextStyle.copyWith(
          fontSize: 28,
          fontWeight: FontWeight.w600,
        );
  }

  static TextStyle titleLarge(BuildContext context) {
    return CupertinoTheme.of(context).textTheme.textStyle.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w600,
        );
  }

  static TextStyle titleMedium(BuildContext context) {
    return CupertinoTheme.of(context).textTheme.textStyle.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
        );
  }

  static TextStyle titleSmall(BuildContext context) {
    return CupertinoTheme.of(context).textTheme.textStyle.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w500,
        );
  }

  static TextStyle bodyLarge(BuildContext context) {
    return CupertinoTheme.of(context).textTheme.textStyle.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.normal,
        );
  }

  static TextStyle bodyMedium(BuildContext context) {
    return CupertinoTheme.of(context).textTheme.textStyle.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.normal,
          color: textSecondary(context),
        );
  }

  static TextStyle bodySmall(BuildContext context) {
    return CupertinoTheme.of(context).textTheme.textStyle.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.normal,
          color: textTertiary(context),
        );
  }

  static TextStyle caption(BuildContext context) {
    return CupertinoTheme.of(context).textTheme.textStyle.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.normal,
          color: textTertiary(context),
        );
  }

  // ============ ДЕКОРАЦИИ КАРТОЧЕК ============

  static BoxDecoration glassCardDecoration(BuildContext context) {
    final isDark = CupertinoTheme.of(context).brightness == Brightness.dark;

    return BoxDecoration(
      color: isDark
          ? systemBackground(context).withOpacity(0.7)
          : systemBackground(context).withOpacity(0.8),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: isDark
            ? systemGrey5(context).withOpacity(0.3)
            : systemGrey5(context).withOpacity(0.2),
        width: 0.5,
      ),
      boxShadow: [
        BoxShadow(
          color: isDark
              ? Colors.black.withOpacity(0.3)
              : Colors.grey.withOpacity(0.2),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  static BoxDecoration glassCardWithBlur(BuildContext context) {
    final isDark = CupertinoTheme.of(context).brightness == Brightness.dark;

    return BoxDecoration(
      color: isDark
          ? systemBackground(context).withOpacity(0.6)
          : systemBackground(context).withOpacity(0.7),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: isDark
            ? systemGrey5(context).withOpacity(0.2)
            : systemGrey5(context).withOpacity(0.1),
        width: 0.5,
      ),
    );
  }

  // Для навбара с блюр-эффектом
  static BoxDecoration glassNavBarDecoration(BuildContext context) {
    final isDark = CupertinoTheme.of(context).brightness == Brightness.dark;

    return BoxDecoration(
      color: barBackgroundColor(context).withOpacity(0.98),
      border: Border(
        bottom: BorderSide(
          color: isDark ? systemGrey5(context) : systemGrey5(context),
          width: 0.5,
        ),
      ),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          barBackgroundColor(context).withOpacity(0.98),
          barBackgroundColor(context).withOpacity(0.0),
        ],
      ),
    );
  }

  // ============ БЕЙДЖИ СТАТУСОВ ============

  static BoxDecoration statusBadgeDecoration(Color color) {
    return BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(8),
    );
  }

  static TextStyle statusBadgeTextStyle(Color color) {
    return const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
    );
  }

  // ============ ОТСТУПЫ И РАЗМЕРЫ ============

  static const EdgeInsets screenPadding = EdgeInsets.all(16);
  static const EdgeInsets cardPadding = EdgeInsets.all(16);
  static const EdgeInsets sectionPadding = EdgeInsets.symmetric(vertical: 8);
  static const EdgeInsets buttonPadding =
      EdgeInsets.symmetric(horizontal: 16, vertical: 12);
  static const EdgeInsets textFieldPadding = EdgeInsets.all(12);

  static const double borderRadiusSmall = 8;
  static const double borderRadiusMedium = 12;
  static const double borderRadiusLarge = 16;

  static const double iconSizeSmall = 16;
  static const double iconSizeMedium = 20;
  static const double iconSizeLarge = 24;

  // ============ АНИМАЦИИ ============

  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Curve animationCurve = Curves.easeInOut;

  // ============ ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ============

  static bool isDarkMode(BuildContext context) {
    return CupertinoTheme.of(context).brightness == Brightness.dark;
  }

  static Color adaptiveColor(BuildContext context, Color light, Color dark) {
    return isDarkMode(context) ? dark : light;
  }

  // ============ СПЕЦИАЛЬНЫЕ СТИЛИ ДЛЯ КОМПОНЕНТОВ ============

  // Стиль для текстовых полей
  static BoxDecoration textFieldDecoration(BuildContext context) {
    return BoxDecoration(
      color: secondarySystemBackground(context),
      border: Border.all(color: systemGrey5(context)),
      borderRadius: BorderRadius.circular(borderRadiusSmall),
    );
  }

  // Стиль для кнопок действий
  static BoxDecoration actionButtonDecoration(BuildContext context,
      {bool isDestructive = false}) {
    final color = isDestructive ? errorColor : infoColor;
    return BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(borderRadiusSmall),
      border: Border.all(color: color.withOpacity(0.3)),
    );
  }

  // Стиль для карточек уведомлений
  static BoxDecoration notificationDecoration(BuildContext context,
      {bool isUnread = false}) {
    if (isUnread) {
      return BoxDecoration(
        color: infoColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(borderRadiusLarge),
        border: Border.all(color: infoColor.withOpacity(0.3)),
      );
    }

    return glassCardDecoration(context);
  }

  // Стиль для разделителей
  static BoxDecoration dividerDecoration(BuildContext context) {
    return BoxDecoration(
      color: systemGrey5(context),
    );
  }

  // Стиль для прогресс-баров
  static BoxDecoration progressDecoration(BuildContext context) {
    return BoxDecoration(
      color: systemGrey5(context),
      borderRadius: BorderRadius.circular(borderRadiusSmall),
    );
  }

  static BoxDecoration progressValueDecoration(BuildContext context) {
    return BoxDecoration(
      color: successColor,
      borderRadius: BorderRadius.circular(borderRadiusSmall),
    );
  }

  // ============ ТЕНИ ============

  static List<BoxShadow> cardShadow(BuildContext context) {
    final isDark = isDarkMode(context);
    return [
      BoxShadow(
        color: isDark
            ? Colors.black.withOpacity(0.3)
            : Colors.grey.withOpacity(0.2),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ];
  }

  static List<BoxShadow> subtleShadow(BuildContext context) {
    final isDark = isDarkMode(context);
    return [
      BoxShadow(
        color: isDark
            ? Colors.black.withOpacity(0.2)
            : Colors.grey.withOpacity(0.1),
        blurRadius: 5,
        offset: const Offset(0, 2),
      ),
    ];
  }
}
