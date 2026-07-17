import 'package:flutter/cupertino.dart';
import 'package:electricity_counter_master2/services/telegram_service.dart';

class TelegramSafeArea extends StatelessWidget {
  final Widget child;
  final bool enableTop;
  final bool enableBottom;
  final bool enableLeft;
  final bool enableRight;

  const TelegramSafeArea({
    Key? key,
    required this.child,
    this.enableTop = true,
    this.enableBottom = true,
    this.enableLeft = true,
    this.enableRight = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (TelegramService.isTelegramWebApp) {
      try {
        final safeArea = TelegramService.getSafeAreaInsets();
        return Padding(
          padding: EdgeInsets.only(
            top: enableTop ? safeArea.top : 0,
            bottom: enableBottom ? safeArea.bottom : 0,
            left: enableLeft ? safeArea.left : 0,
            right: enableRight ? safeArea.right : 0,
          ),
          child: child,
        );
      } catch (e) {
        // В случае ошибки используем стандартный SafeArea
        return SafeArea(
          top: enableTop,
          bottom: enableBottom,
          left: enableLeft,
          right: enableRight,
          child: child,
        );
      }
    } else {
      // В обычном режиме используем стандартный SafeArea
      return SafeArea(
        top: enableTop,
        bottom: enableBottom,
        left: enableLeft,
        right: enableRight,
        child: child,
      );
    }
  }
}
