import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import '../services/theme_provider.dart';

class ThemeSelector extends StatelessWidget {
  const ThemeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = CupertinoTheme.of(context);
    final textColor = theme.textTheme.textStyle.color;
    final backgroundColor = theme.barBackgroundColor;
    final isDarkTheme = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDarkTheme
              ? CupertinoColors.separator.darkColor
              : CupertinoColors.systemGrey5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Тема приложения',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildThemeButton(
                  context: context,
                  title: 'Системная',
                  icon: CupertinoIcons.device_phone_portrait,
                  isSelected: themeProvider.themeMode == ThemeMode.system,
                  onTap: () => themeProvider.setSystemTheme(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildThemeButton(
                  context: context,
                  title: 'Светлая',
                  icon: CupertinoIcons.sun_max,
                  isSelected: themeProvider.themeMode == ThemeMode.light,
                  onTap: () => themeProvider.setLightTheme(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildThemeButton(
                  context: context,
                  title: 'Тёмная',
                  icon:
                      CupertinoIcons.moon_fill, // Используем заполненную иконку
                  isSelected: themeProvider.themeMode == ThemeMode.dark,
                  onTap: () => themeProvider.setDarkTheme(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            themeProvider.getCurrentThemeDescription(),
            style: TextStyle(
              fontSize: 12,
              color: isDarkTheme
                  ? CupertinoColors.systemGrey2
                  : CupertinoColors.systemGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeButton({
    required BuildContext context,
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final theme = CupertinoTheme.of(context);
    final textColor = theme.textTheme.textStyle.color;
    final isDarkTheme = theme.brightness == Brightness.dark;

    final backgroundColor = isSelected
        ? CupertinoColors.systemBlue.withOpacity(isDarkTheme ? 0.2 : 0.1)
        : isDarkTheme
            ? CupertinoColors.systemGrey6.darkColor
            : CupertinoColors.secondarySystemBackground;

    final borderColor = isSelected
        ? CupertinoColors.systemBlue
        : isDarkTheme
            ? CupertinoColors.separator.darkColor
            : CupertinoColors.systemGrey5;

    final iconColor = isSelected ? CupertinoColors.systemBlue : textColor;

    final textStyleColor = isSelected ? CupertinoColors.systemBlue : textColor;

    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      onPressed: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: borderColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: iconColor,
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: textStyleColor,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
