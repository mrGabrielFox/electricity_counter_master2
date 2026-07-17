import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/custom_user.dart';
import '../services/state_manager.dart';
import 'phone_auth_screen.dart';
import 'email_auth_screen.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Вход в Рабочую область'),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                CupertinoIcons.house_alt,
                size: 80,
                color: CupertinoColors.systemBlue,
              ),
              const SizedBox(height: 20),
              Text(
                'Рабочая область',
                style:
                    CupertinoTheme.of(context).textTheme.navLargeTitleTextStyle,
              ),
              const SizedBox(height: 8),
              Text(
                'Автоматизация аренды недвижимости',
                style: TextStyle(
                  color: CupertinoColors.systemGrey,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              _buildEmailAuthButton(context),
              const SizedBox(height: 12),
              _buildPhoneAuthButton(context),
              const SizedBox(height: 12),
              _buildTelegramAuthButton(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmailAuthButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton.filled(
        onPressed: () => _startEmailAuth(context),
        child: const Text('Войти по email'),
      ),
    );
  }

  Widget _buildPhoneAuthButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton.filled(
        onPressed: () => _startPhoneAuth(context),
        color: CupertinoColors.systemBlue,
        child: const Text('Войти по номеру телефона'),
      ),
    );
  }

  Widget _buildTelegramAuthButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton.filled(
        onPressed: () => _handleTelegramAuth(context),
        color: CupertinoColors.systemBlue,
        child: const Text('Войти через Telegram'),
      ),
    );
  }

  void _startEmailAuth(BuildContext context) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => const EmailAuthScreen(),
      ),
    );
  }

  void _startPhoneAuth(BuildContext context) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => const PhoneAuthScreen(),
      ),
    );
  }

  void _handleTelegramAuth(BuildContext context) async {
    try {
      // Получаем данные из Telegram WebApp
      final telegramUser = await _getTelegramUserFromInitData();

      // Создаем анонимного пользователя в Firebase Auth
      final userCredential = await FirebaseAuth.instance.signInAnonymously();
      final firebaseUser = userCredential.user!;

      // Создаем кастомного пользователя с правильными данными
      final customUser = CustomUser(
        uid: firebaseUser.uid,
        name: telegramUser['firstName']!,
        surname: telegramUser['lastName'] ?? '',
        email: telegramUser['username'] != null
            ? '${telegramUser['username']}@telegram'
            : '${telegramUser['id']}@telegram',
        phone: telegramUser['phone'] ?? 'Не указан',
        status: 'Арендодатель',
        telegramData: TelegramData(
          telegramId: telegramUser['id']!,
          username: telegramUser['username'],
          firstName: telegramUser['firstName']!,
          lastName: telegramUser['lastName'],
        ),
        createdAt: DateTime.now(),
      );

      // Сохраняем пользователя в Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid)
          .set(customUser.toMap());

      // Сохраняем в состоянии приложения
      final appState = Provider.of<AppStateManager>(context, listen: false);
      appState.setUser(customUser);
    } catch (e) {
      _showErrorMessage(context, 'Ошибка авторизации через Telegram: $e');
    }
  }

  Future<Map<String, String?>> _getTelegramUserFromInitData() async {
    // В реальном Telegram Mini App данные приходят в initData
    // Сейчас используем тестовые данные, но с правильной структурой
    return {
      'id': 'tg_${DateTime.now().millisecondsSinceEpoch}',
      'firstName': 'Telegram',
      'lastName': 'User',
      'username': 'telegram_user',
      'phone': '+79998887766',
    };
  }

  void _showErrorMessage(BuildContext context, String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Ошибка'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
