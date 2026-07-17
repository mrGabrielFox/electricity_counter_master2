import 'dart:ui';

import 'package:electricity_counter_master2/services/state_manager.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../model/property.dart';
import '../model/background.dart';
import '../services/firebase_service.dart';
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';

class CreatePropertyModal extends StatefulWidget {
  final VoidCallback onPropertyCreated;

  const CreatePropertyModal({super.key, required this.onPropertyCreated});

  @override
  State<CreatePropertyModal> createState() => _CreatePropertyModalState();
}

class _CreatePropertyModalState extends State<CreatePropertyModal> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _cityController = TextEditingController();
  final _streetController = TextEditingController();
  final _houseController = TextEditingController();
  final _apartmentController = TextEditingController();
  // final _rentController = TextEditingController();
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return TelegramSafeArea(
      child: Background(
        isDarkTheme: themeProvider.isDarkTheme,
        child: ClipRect(
          // ДОБАВЛЕНО - блюр эффект
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: CupertinoPageScaffold(
              backgroundColor: Colors.transparent,
              navigationBar: CupertinoNavigationBar(
                backgroundColor: Colors.transparent,
                leading: CupertinoButton(
                  padding: EdgeInsets.zero,
                  child: Text('Отмена', style: AppTheme.bodyLarge(context)),
                  onPressed: _isLoading ? null : () => Navigator.pop(context),
                ),
                middle: Text('Новая недвижимость',
                    style: AppTheme.titleMedium(context)),
                trailing: CupertinoButton(
                  padding: EdgeInsets.zero,
                  child: _isLoading
                      ? const CupertinoActivityIndicator()
                      : Text('Сохранить', style: AppTheme.bodyLarge(context)),
                  onPressed: _isLoading ? null : _saveProperty,
                ),
              ),
              child: SafeArea(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: AppTheme.screenPadding,
                    children: [
                      _buildTextField(
                        context: context,
                        controller: _nameController,
                        label: 'Название объекта',
                        placeholder: 'Например: Квартира на Ленина',
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Введите название';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      // Адрес
                      Text(
                        'Адрес',
                        style: AppTheme.titleMedium(context),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: _buildTextField(
                              context: context,
                              controller: _cityController,
                              label: 'Город',
                              placeholder: 'Москва',
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Введите город';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 3,
                            child: _buildTextField(
                              context: context,
                              controller: _streetController,
                              label: 'Улица',
                              placeholder: 'Ленина',
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Введите улицу';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              context: context,
                              controller: _houseController,
                              label: 'Дом',
                              placeholder: '10',
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Введите номер дома';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTextField(
                              context: context,
                              controller: _apartmentController,
                              label: 'Квартира',
                              placeholder: '25',
                            ),
                          ),
                        ],
                      ),
                      // const SizedBox(height: 16),
                      // _buildTextField(
                      //   context: context,
                      //   controller: _rentController,
                      //   label: 'Стоимость аренды (₽/мес)',
                      //   placeholder: '30000',
                      //   keyboardType: TextInputType.number,
                      //   validator: (value) {
                      //     if (value == null || value.isEmpty) {
                      //       return 'Введите стоимость';
                      //     }
                      //     if (double.tryParse(value) == null) {
                      //       return 'Введите корректную сумму';
                      //     }
                      //     return null;
                      //   },
                      // ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required String placeholder,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.bodyMedium(context),
        ),
        const SizedBox(height: 4),
        CupertinoTextField(
          controller: controller,
          placeholder: placeholder,
          keyboardType: keyboardType,
          padding: AppTheme.textFieldPadding,
          decoration: AppTheme.textFieldDecoration(context),
        ),
      ],
    );
  }

  Future<void> _saveProperty() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        final user = Provider.of<AppStateManager>(context, listen: false).user;
        if (user == null) throw Exception('Пользователь не найден');

        final property = Property(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: _nameController.text,
          city: _cityController.text,
          street: _streetController.text,
          house: _houseController.text,
          apartment: _apartmentController.text,
          // rentPrice: double.parse(_rentController.text),
          rentPrice: null,
          paymentDay: 1,
          imageUrls: [],
          ownerId: user.uid,
          invitedTenants: [],
          status: 'свободно',
          createdAt: DateTime.now(),
        );

        await FirebaseService().createProperty(property);
        widget.onPropertyCreated();
      } catch (e) {
        _showError(context, 'Ошибка при создании: $e');
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showError(BuildContext context, String message) {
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

  @override
  void dispose() {
    _nameController.dispose();
    _cityController.dispose();
    _streetController.dispose();
    _houseController.dispose();
    _apartmentController.dispose();
    // _rentController.dispose();
    super.dispose();
  }
}
