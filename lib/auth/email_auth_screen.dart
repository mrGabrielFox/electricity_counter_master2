import 'package:flutter/cupertino.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/custom_user.dart';
import '../services/state_manager.dart';

class EmailAuthScreen extends StatefulWidget {
  const EmailAuthScreen({super.key});

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _surnameController = TextEditingController();
  bool _isLoading = false;
  bool _isLogin = true;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Text('Назад'),
          onPressed: _isLoading ? null : () => Navigator.pop(context),
        ),
        middle: Text(_isLogin ? 'Вход по email' : 'Регистрация'),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    if (!_isLogin) ...[
                      _buildTextField(
                        controller: _nameController,
                        placeholder: 'Имя',
                        icon: CupertinoIcons.person,
                      ),
                      const SizedBox(height: 12),
                      _buildTextField(
                        controller: _surnameController,
                        placeholder: 'Фамилия',
                        icon: CupertinoIcons.person,
                      ),
                      const SizedBox(height: 12),
                    ],
                    _buildTextField(
                      controller: _emailController,
                      placeholder: 'Email',
                      icon: CupertinoIcons.mail,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _passwordController,
                      placeholder: 'Пароль',
                      icon: CupertinoIcons.lock,
                      obscureText: true,
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      _buildError(),
                    ],
                    const SizedBox(height: 20),
                    _buildSubmitButton(),
                    const SizedBox(height: 16),
                    _buildToggleAuthButton(),
                  ],
                ),
              ),
              if (_isLoading) const CupertinoActivityIndicator(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String placeholder,
    required IconData icon,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return CupertinoTextField(
      controller: controller,
      placeholder: placeholder,
      keyboardType: keyboardType,
      obscureText: obscureText,
      padding: const EdgeInsets.all(16),
      prefix: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Icon(icon, color: CupertinoColors.systemGrey),
      ),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground,
        border: Border.all(color: CupertinoColors.systemGrey5),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CupertinoColors.systemRed.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CupertinoColors.systemRed.withOpacity(0.3)),
      ),
      child: Text(
        _errorMessage!,
        style: TextStyle(
          color: CupertinoColors.systemRed,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton.filled(
        onPressed: _isLoading ? null : _handleSubmit,
        child: Text(_isLogin ? 'Войти' : 'Зарегистрироваться'),
      ),
    );
  }

  Widget _buildToggleAuthButton() {
    return CupertinoButton(
      onPressed: _isLoading ? null : _toggleAuthMode,
      child: Text(
        _isLogin
            ? 'Нет аккаунта? Зарегистрироваться'
            : 'Уже есть аккаунт? Войти',
        style: TextStyle(
          color: CupertinoColors.systemBlue,
        ),
      ),
    );
  }

  void _toggleAuthMode() {
    setState(() {
      _isLogin = !_isLogin;
      _errorMessage = null;
      _nameController.clear();
      _surnameController.clear();
    });
  }

  Future<void> _handleSubmit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'Заполните все поля');
      return;
    }

    if (!_isLogin &&
        (_nameController.text.isEmpty || _surnameController.text.isEmpty)) {
      setState(() => _errorMessage = 'Заполните имя и фамилию');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (_isLogin) {
        await _signInWithEmail(email, password);
      } else {
        await _registerWithEmail(email, password);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = _getAuthErrorMessage(e);
      });
    }
  }

  Future<void> _signInWithEmail(String email, String password) async {
    final UserCredential userCredential =
        await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    await _loadUserData(userCredential.user!);
  }

  Future<void> _registerWithEmail(String email, String password) async {
    final UserCredential userCredential =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    await _createUser(userCredential.user!, email);
  }

  Future<void> _createUser(User firebaseUser, String email) async {
    final customUser = CustomUser(
      uid: firebaseUser.uid,
      name: _nameController.text.trim(),
      surname: _surnameController.text.trim(),
      email: email,
      phone: 'Не указан',
      status: 'Арендодатель',
      createdAt: DateTime.now(),
    );

    await FirebaseFirestore.instance
        .collection('users')
        .doc(firebaseUser.uid)
        .set(customUser.toMap());

    final appState = Provider.of<AppStateManager>(context, listen: false);
    appState.setUser(customUser);

    setState(() => _isLoading = false);

    // ✅ ИСПРАВЛЕНО: Просто закрываем экран, AuthWrapper автоматически переключится на Dashboard
    if (mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _loadUserData(User firebaseUser) async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid)
          .get();

      if (userDoc.exists) {
        final customUser = CustomUser.fromMap(userDoc.data()!);
        final appState = Provider.of<AppStateManager>(context, listen: false);
        appState.setUser(customUser);

        setState(() => _isLoading = false);

        // ✅ ИСПРАВЛЕНО: Просто закрываем экран, AuthWrapper автоматически переключится на Dashboard
        if (mounted) {
          Navigator.pop(context);
        }
      } else {
        // Если пользователь есть в Auth, но нет в Firestore - создаем
        await _createUser(firebaseUser, firebaseUser.email!);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Ошибка загрузки данных пользователя: $e';
      });
    }
  }

  String _getAuthErrorMessage(dynamic error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Неверный формат email';
        case 'user-disabled':
          return 'Аккаунт заблокирован';
        case 'user-not-found':
          return 'Пользователь не найден';
        case 'wrong-password':
          return 'Неверный пароль';
        case 'email-already-in-use':
          return 'Email уже используется';
        case 'weak-password':
          return 'Пароль слишком слабый';
        default:
          return 'Ошибка авторизации: ${error.message}';
      }
    }
    return 'Ошибка: $error';
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _surnameController.dispose();
    super.dispose();
  }
}
