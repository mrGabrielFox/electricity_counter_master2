import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Colors;
import '../model/meter.dart';
import '../model/background.dart';
import '../services/firebase_service.dart';
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';

class EditMeterScreen extends StatefulWidget {
  final Meter meter;
  final VoidCallback onMeterUpdated;

  const EditMeterScreen({
    super.key,
    required this.meter,
    required this.onMeterUpdated,
  });

  @override
  State<EditMeterScreen> createState() => _EditMeterScreenState();
}

class _EditMeterScreenState extends State<EditMeterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _meterNumberController = TextEditingController();
  final _currentReadingController = TextEditingController();
  final _previousReadingController = TextEditingController();
  final _tariffController = TextEditingController();

  String _selectedType = '';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeForm();
  }

  void _initializeForm() {
    _nameController.text = widget.meter.name;
    _meterNumberController.text = widget.meter.meterNumber;
    _currentReadingController.text =
        widget.meter.currentReading.toStringAsFixed(2);
    _previousReadingController.text =
        widget.meter.previousReading.toStringAsFixed(2);
    _tariffController.text = widget.meter.tariff.toStringAsFixed(2);
    _selectedType = widget.meter.type;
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
                middle: Text('Редактировать счетчик',
                    style: AppTheme.titleMedium(context)),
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
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              context: context,
                              controller: _previousReadingController,
                              label:
                                  'Предыдущие показания (${widget.meter.unit})',
                              placeholder: '0.00',
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Введите показания';
                                }
                                if (double.tryParse(value) == null) {
                                  return 'Введите корректное число';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildTextField(
                              context: context,
                              controller: _currentReadingController,
                              label: 'Текущие показания (${widget.meter.unit})',
                              placeholder: '0.00',
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Введите показания';
                                }
                                if (double.tryParse(value) == null) {
                                  return 'Введите корректное число';
                                }
                                final previous = double.tryParse(
                                        _previousReadingController.text) ??
                                    0;
                                final current = double.tryParse(value) ?? 0;
                                if (current < previous) {
                                  return 'Текущие показания не могут быть меньше предыдущих';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        context: context,
                        controller: _tariffController,
                        label: 'Тариф (₽/${widget.meter.unit})',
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
                      const SizedBox(height: 20),
                      _buildMeterInfo(context),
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

  Widget _buildMeterInfo(BuildContext context) {
    final current = double.tryParse(_currentReadingController.text) ?? 0;
    final previous = double.tryParse(_previousReadingController.text) ?? 0;
    final tariff = double.tryParse(_tariffController.text) ?? 0;
    final consumption = current - previous;
    final cost = consumption * tariff;

    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Расчеты:',
            style: AppTheme.titleSmall(context),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Потребление:', style: AppTheme.bodyMedium(context)),
              Text(
                '${consumption.toStringAsFixed(2)} ${widget.meter.unit}',
                style: AppTheme.bodyMedium(context).copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Стоимость:', style: AppTheme.bodyMedium(context)),
              Text(
                '${cost.toStringAsFixed(2)} ₽',
                style: AppTheme.bodyMedium(context).copyWith(
                  color: AppTheme.successColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (consumption < 0) ...[
            const SizedBox(height: 8),
            Text(
              '⚠️ Потребление не может быть отрицательным',
              style: AppTheme.caption(context).copyWith(
                color: AppTheme.errorColor,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _saveMeter() async {
    if (_formKey.currentState!.validate()) {
      final current = double.tryParse(_currentReadingController.text) ?? 0;
      final previous = double.tryParse(_previousReadingController.text) ?? 0;

      if (current < previous) {
        _showError(
            context, 'Текущие показания не могут быть меньше предыдущих');
        return;
      }

      setState(() => _isLoading = true);

      try {
        final updatedMeter = widget.meter.copyWith(
          name: _nameController.text,
          type: _selectedType,
          meterNumber: _meterNumberController.text,
          currentReading: current,
          previousReading: previous,
          tariff: double.parse(_tariffController.text),
          updatedAt: DateTime.now(),
        );

        await FirebaseService().updateMeter(updatedMeter);
        widget.onMeterUpdated();
        Navigator.pop(context);
      } catch (e) {
        _showError(context, 'Ошибка при обновлении счетчика: $e');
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
    _previousReadingController.dispose();
    _tariffController.dispose();
    super.dispose();
  }
}
