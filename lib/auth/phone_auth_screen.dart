// ignore_for_file: use_build_context_synchronously

import 'package:flutter/cupertino.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/custom_user.dart';
import '../services/state_manager.dart';

class PhoneAuthScreen extends StatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  String _verificationId = '';
  bool _isCodeSent = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Назад'),
        ),
        middle: Text(_isCodeSent ? 'Введите код' : 'Введите номер'),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              if (!_isCodeSent) _buildPhoneInput(),
              if (_isCodeSent) _buildCodeInput(),
              if (_errorMessage != null) _buildError(),
              const SizedBox(height: 20),
              _buildSubmitButton(),
              if (_isLoading) ...[
                const SizedBox(height: 20),
                const CupertinoActivityIndicator(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneInput() {
    return Column(
      children: [
        CupertinoTextField(
          controller: _phoneController,
          placeholder: '+7 (999) 123-45-67',
          keyboardType: TextInputType.phone,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CupertinoColors.secondarySystemBackground,
            border: Border.all(color: CupertinoColors.systemGrey5),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Мы отправим SMS с кодом подтверждения',
          style: TextStyle(
            color: CupertinoColors.systemGrey,
            fontSize: 14,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildCodeInput() {
    return Column(
      children: [
        CupertinoTextField(
          controller: _codeController,
          placeholder: '000000',
          keyboardType: TextInputType.number,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CupertinoColors.secondarySystemBackground,
            border: Border.all(color: CupertinoColors.systemGrey5),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Введите 6-значный код из SMS',
          style: TextStyle(
            color: CupertinoColors.systemGrey,
            fontSize: 14,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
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
        child: Text(_isCodeSent ? 'Подтвердить' : 'Получить код'),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_isCodeSent) {
      await _sendVerificationCode();
    } else {
      await _verifyCode();
    }
  }

  Future<void> _sendVerificationCode() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      setState(() => _errorMessage = 'Введите номер телефона');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone,
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _signInWithCredential(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'Ошибка верификации: ${e.message}';
          });
        },
        codeSent: (String verificationId, int? resendToken) {
          setState(() {
            _verificationId = verificationId;
            _isCodeSent = true;
            _isLoading = false;
          });
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Ошибка: $e';
      });
    }
  }

  Future<void> _verifyCode() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _errorMessage = 'Введите код из SMS');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: code,
      );
      await _signInWithCredential(credential);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Неверный код. Попробуйте еще раз.';
      });
    }
  }

  Future<void> _signInWithCredential(PhoneAuthCredential credential) async {
    try {
      final UserCredential userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

      await _createOrUpdateUser(userCredential.user!);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Ошибка входа: $e';
      });
    }
  }

  Future<void> _createOrUpdateUser(User firebaseUser) async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid)
          .get();

      CustomUser customUser;

      if (userDoc.exists) {
        customUser = CustomUser.fromMap(userDoc.data()!);
      } else {
        customUser = CustomUser.fromFirebaseUser(
          firebaseUser,
          name: firebaseUser.displayName?.split(' ').first ?? 'Имя',
          surname: firebaseUser.displayName?.split(' ').last ?? 'Фамилия',
          phone: _phoneController.text,
          status: 'Арендодатель',
        );

        await FirebaseFirestore.instance
            .collection('users')
            .doc(firebaseUser.uid)
            .set(customUser.toMap());
      }

      final appState = Provider.of<AppStateManager>(context, listen: false);
      appState.setUser(customUser);

      setState(() => _isLoading = false);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Ошибка создания пользователя: $e';
      });
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }
}
