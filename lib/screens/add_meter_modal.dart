import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/meter.dart';
import '../model/property.dart';
import '../model/custom_user.dart';
import '../model/background.dart';
import '../services/firebase_service.dart';
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';

class AddMeterModal extends StatefulWidget {
  final Property property;
  final CustomUser user;
  final VoidCallback onMeterCreated;

  const AddMeterModal({
    super.key,
    required this.property,
    required this.user,
    required this.onMeterCreated,
  });

  @override
  State<AddMeterModal> createState() => _AddMeterModalState();
}

class _AddMeterModalState extends State<AddMeterModal> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _meterNumberController = TextEditingController();
  final _currentReadingController = TextEditingController();
  final _tariffController = TextEditingController();

  String _selectedType = MeterTypes.types.first;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _updateDefaultTariff();
  }

  void _updateDefaultTariff() {
    final defaultTariff = MeterTypes.defaultTariffs[_selectedType] ?? 0.0;
    _tariffController.text = defaultTariff.toStringAsFixed(2);
  }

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
                middle:
                    Text('Новый счетчик', style: AppTheme.titleMedium(context)),
                trailing: CupertinoButton(
                  padding: EdgeInsets.zero,
                  child: _isLoading
                      ? const CupertinoActivityIndicator()
                      : Text('Сохранить', style: AppTheme.bodyLarge(context)),
                  onPressed: _isLoading ? null : _saveMeter,
                ),
              ),
              child: SafeArea(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: AppTheme.screenPadding,
                    children: [
                      _buildTypeSelector(context),
                      const SizedBox(height: 16),
                      _buildTextField(
                        context: context,
                        controller: _nameController,
                        label: 'Название счетчика',
                        placeholder: 'Например: Счетчик в ванной',
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Введите название';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        context: context,
                        controller: _meterNumberController,
                        label: 'Серийный номер',
                        placeholder: '123456789',
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Введите серийный номер';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        context: context,
                        controller: _currentReadingController,
                        label:
                            'Текущие показания (${MeterTypes.units[_selectedType] ?? ''})',
                        placeholder: '0.00',
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Введите текущие показания';
                          }
                          if (double.tryParse(value) == null) {
                            return 'Введите корректное число';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        context: context,
                        controller: _tariffController,
                        label:
                            'Тариф (₽/${MeterTypes.units[_selectedType] ?? ''})',
                        placeholder: '0.00',
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Введите тариф';
                          }
                          if (double.tryParse(value) == null) {
                            return 'Введите корректное число';
                          }
                          return null;
                        },
                      ),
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

  Widget _buildTypeSelector(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Тип счетчика',
          style: AppTheme.bodyMedium(context),
        ),
        const SizedBox(height: 4),
        CupertinoSlidingSegmentedControl<String>(
          groupValue: _selectedType,
          children: {
            for (final type in MeterTypes.types)
              type: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(type, style: AppTheme.caption(context)),
              ),
          },
          onValueChanged: (value) {
            if (value != null) {
              setState(() {
                _selectedType = value;
                _updateDefaultTariff();
              });
            }
          },
        ),
      ],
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

  Future<void> _saveMeter() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        final meter = Meter(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: _nameController.text,
          type: _selectedType,
          meterNumber: _meterNumberController.text,
          currentReading: double.parse(_currentReadingController.text),
          previousReading: double.parse(_currentReadingController.text),
          unit: MeterTypes.units[_selectedType] ?? 'ед.',
          tariff: double.parse(_tariffController.text),
          installationDate: DateTime.now(),
          propertyId: widget.property.id,
          ownerId: widget.user.uid,
          isActive: true,
          createdAt: DateTime.now(),
        );

        await FirebaseService().createMeter(meter);
        widget.onMeterCreated();
        Navigator.pop(context);
      } catch (e) {
        _showError(context, 'Ошибка при создании счетчика: $e');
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
    _meterNumberController.dispose();
    _currentReadingController.dispose();
    _tariffController.dispose();
    super.dispose();
  }
}
