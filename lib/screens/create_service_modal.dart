import 'dart:ui';

import 'package:electricity_counter_master2/services/firebase_service.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/service.dart';
import '../model/property.dart';
import '../model/custom_user.dart';
import '../model/background.dart';
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';

class CreateServiceModal extends StatefulWidget {
  final CustomUser user;
  final Property property;
  final Service? service;
  final VoidCallback onServiceCreated;

  const CreateServiceModal({
    super.key,
    required this.user,
    required this.property,
    this.service,
    required this.onServiceCreated,
  });

  @override
  State<CreateServiceModal> createState() => _CreateServiceModalState();
}

class _CreateServiceModalState extends State<CreateServiceModal> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();

  ServiceType _selectedType = ServiceType.monthly;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    // Если редактируем существующую услугу - заполняем поля
    if (widget.service != null) {
      _nameController.text = widget.service!.name;
      _descriptionController.text = widget.service!.description;
      _amountController.text = widget.service!.amount.toStringAsFixed(0);
      _selectedType = widget.service!.type;
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isEditing = widget.service != null;

    return TelegramSafeArea(
      child: Background(
        isDarkTheme: themeProvider.isDarkTheme,
        child: ClipRect(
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
                middle: Text(
                  isEditing ? 'Редактировать услугу' : 'Новая услуга',
                  style: AppTheme.titleMedium(context),
                ),
                trailing: CupertinoButton(
                  padding: EdgeInsets.zero,
                  child: _isLoading
                      ? const CupertinoActivityIndicator()
                      : Text(isEditing ? 'Сохранить' : 'Создать',
                          style: AppTheme.bodyLarge(context)),
                  onPressed: _isLoading ? null : _createOrUpdateService,
                ),
              ),
              child: SafeArea(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: AppTheme.screenPadding,
                    children: [
                      _buildNameField(context),
                      const SizedBox(height: 16),
                      _buildAmountField(context),
                      const SizedBox(height: 16),
                      _buildTypeSelector(context),
                      const SizedBox(height: 16),
                      _buildDescriptionField(context),
                      const SizedBox(height: 16),
                      _buildPropertyInfo(context),
                      const SizedBox(height: 32),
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

  Widget _buildNameField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Название услуги',
          style: AppTheme.bodyMedium(context),
        ),
        const SizedBox(height: 4),
        CupertinoTextField(
          controller: _nameController,
          placeholder: 'Например: Уборка территории',
          padding: AppTheme.textFieldPadding,
          decoration: AppTheme.textFieldDecoration(context),
        ),
      ],
    );
  }

  Widget _buildAmountField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Стоимость (₽)',
          style: AppTheme.bodyMedium(context),
        ),
        const SizedBox(height: 4),
        CupertinoTextField(
          controller: _amountController,
          placeholder: '0',
          keyboardType: TextInputType.number,
          padding: AppTheme.textFieldPadding,
          decoration: AppTheme.textFieldDecoration(context),
        ),
      ],
    );
  }

  Widget _buildTypeSelector(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Тип услуги',
          style: AppTheme.bodyMedium(context),
        ),
        const SizedBox(height: 8),
        Container(
          padding: AppTheme.cardPadding,
          decoration: AppTheme.glassCardDecoration(context),
          child: Column(
            children: [
              _buildTypeOption(
                context: context,
                type: ServiceType.monthly,
                isSelected: _selectedType == ServiceType.monthly,
                onTap: () =>
                    setState(() => _selectedType = ServiceType.monthly),
              ),
              Container(
                height: 1,
                color: AppTheme.systemGrey5(context),
              ),
              _buildTypeOption(
                context: context,
                type: ServiceType.oneTime,
                isSelected: _selectedType == ServiceType.oneTime,
                onTap: () =>
                    setState(() => _selectedType = ServiceType.oneTime),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTypeOption({
    required BuildContext context,
    required ServiceType type,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return CupertinoButton(
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(
            isSelected ? CupertinoIcons.checkmark_alt : null,
            color: isSelected ? AppTheme.successColor : Colors.transparent,
            size: AppTheme.iconSizeMedium,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type.label,
                  style: AppTheme.bodyMedium(context).copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  type == ServiceType.monthly
                      ? 'Добавляется автоматически в каждый период'
                      : 'Добавляется только при ручном выборе',
                  style: AppTheme.caption(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Описание услуги',
          style: AppTheme.bodyMedium(context),
        ),
        const SizedBox(height: 4),
        CupertinoTextField(
          controller: _descriptionController,
          placeholder: 'Подробное описание услуги...',
          maxLines: 3,
          padding: AppTheme.textFieldPadding,
          decoration: AppTheme.textFieldDecoration(context),
        ),
      ],
    );
  }

  Widget _buildPropertyInfo(BuildContext context) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.home,
            size: AppTheme.iconSizeMedium,
            color: AppTheme.textTertiary(context),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Недвижимость',
                  style: AppTheme.bodyMedium(context),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.property.name,
                  style: AppTheme.caption(context),
                ),
                Text(
                  widget.property.fullAddress,
                  style: AppTheme.caption(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createOrUpdateService() async {
    // РУЧНАЯ ВАЛИДАЦИЯ вместо validator
    if (_nameController.text.isEmpty) {
      _showError(context, 'Введите название услуги');
      return;
    }

    if (_amountController.text.isEmpty) {
      _showError(context, 'Введите стоимость услуги');
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null) {
      _showError(context, 'Введите корректную сумму');
      return;
    }

    if (amount <= 0) {
      _showError(context, 'Стоимость должна быть больше 0');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final service = Service(
        id: widget.service?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        amount: amount,
        type: _selectedType,
        propertyId: widget.property.id,
        createdBy: widget.user.uid,
        createdAt: widget.service?.createdAt ?? DateTime.now(),
        isActive: true,
      );

      if (widget.service != null) {
        await FirebaseService().updateService(service);
      } else {
        await FirebaseService().createService(service);
      }

      widget.onServiceCreated();
      Navigator.pop(context);
    } catch (e) {
      _showError(context, 'Ошибка сохранения услуги: $e');
    } finally {
      setState(() => _isLoading = false);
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
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }
}
