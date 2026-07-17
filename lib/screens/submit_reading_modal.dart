import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/meter.dart';
import '../model/background.dart';
import '../services/firebase_service.dart';
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';

class SubmitReadingModal extends StatefulWidget {
  final Meter meter;
  final VoidCallback onReadingSubmitted;

  const SubmitReadingModal({
    super.key,
    required this.meter,
    required this.onReadingSubmitted,
  });

  @override
  State<SubmitReadingModal> createState() => _SubmitReadingModalState();
}

class _SubmitReadingModalState extends State<SubmitReadingModal> {
  final _readingController = TextEditingController();
  bool _isLoading = false;
  double? _newReading;

  @override
  void initState() {
    super.initState();
    _readingController.text = widget.meter.currentReading.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final currentReading = widget.meter.currentReading;
    final consumption = (_newReading ?? currentReading) - currentReading;
    final cost = consumption * widget.meter.tariff;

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
                  onPressed: _isLoading ? null : () => Navigator.pop(context),
                  child: Text('Отмена', style: AppTheme.bodyLarge(context)),
                ),
                middle: Text('Подать показания',
                    style: AppTheme.titleMedium(context)),
                trailing: CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: _isLoading ? null : _submitReading,
                  child: _isLoading
                      ? const CupertinoActivityIndicator()
                      : Text('Сохранить', style: AppTheme.bodyLarge(context)),
                ),
              ),
              child: SafeArea(
                child: ListView(
                  padding: AppTheme.screenPadding,
                  children: [
                    _buildMeterInfo(context),
                    const SizedBox(height: 20),
                    _buildReadingInput(context),
                    const SizedBox(height: 20),
                    if (_newReading != null)
                      _buildCalculationInfo(context, consumption, cost),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMeterInfo(BuildContext context) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.meter.name,
            style: AppTheme.titleMedium(context),
          ),
          const SizedBox(height: 4),
          Text(
            '№ ${widget.meter.meterNumber} • ${widget.meter.type}',
            style: AppTheme.bodyMedium(context),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Текущие показания:', style: AppTheme.bodyMedium(context)),
              Text(
                '${widget.meter.currentReading.toStringAsFixed(2)} ${widget.meter.unit}',
                style: AppTheme.bodyMedium(context)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Тариф:', style: AppTheme.bodyMedium(context)),
              Text(
                '${widget.meter.tariff.toStringAsFixed(2)} ₽/${widget.meter.unit}',
                style: AppTheme.bodyMedium(context)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReadingInput(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Новые показания',
          style: AppTheme.titleSmall(context),
        ),
        const SizedBox(height: 8),
        CupertinoTextField(
          controller: _readingController,
          placeholder: 'Введите новые показания',
          keyboardType: TextInputType.number,
          padding: AppTheme.textFieldPadding,
          decoration: AppTheme.textFieldDecoration(context),
          onChanged: (value) {
            final reading = double.tryParse(value);
            setState(() {
              _newReading = reading;
            });
          },
        ),
        const SizedBox(height: 8),
        if (_newReading != null && _newReading! < widget.meter.currentReading)
          Text(
            '⚠️ Новые показания не могут быть меньше текущих',
            style: AppTheme.caption(context).copyWith(
              color: AppTheme.errorColor,
            ),
          ),
      ],
    );
  }

  Widget _buildCalculationInfo(
      BuildContext context, double consumption, double cost) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Расчет:',
            style: AppTheme.titleSmall(context),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Потребление:', style: AppTheme.bodyMedium(context)),
              Text(
                '${consumption.toStringAsFixed(2)} ${widget.meter.unit}',
                style: AppTheme.bodyMedium(context)
                    .copyWith(fontWeight: FontWeight.w600),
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
          if (consumption == 0) ...[
            const SizedBox(height: 8),
            Text(
              'Показания не изменились',
              style: AppTheme.caption(context).copyWith(
                color: AppTheme.textTertiary(context),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _submitReading() async {
    final newReading = double.tryParse(_readingController.text);

    if (newReading == null) {
      _showError(context, 'Введите корректные показания');
      return;
    }

    if (newReading < widget.meter.currentReading) {
      _showError(context, 'Новые показания не могут быть меньше текущих');
      return;
    }

    if (newReading == widget.meter.currentReading) {
      _showError(context, 'Показания не изменились');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseService().submitMeterReading(widget.meter.id, newReading);
      widget.onReadingSubmitted();
      Navigator.pop(context);
      _showSuccessMessage(context, 'Показания успешно поданы');
    } catch (e) {
      _showError(context, 'Ошибка при подаче показаний: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSuccessMessage(BuildContext context, String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Успешно'),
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
    _readingController.dispose();
    super.dispose();
  }
}
