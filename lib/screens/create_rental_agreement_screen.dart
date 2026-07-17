import 'dart:ui';

import 'package:electricity_counter_master2/model/invitation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/property.dart';
import '../model/custom_user.dart';
import '../model/rental_agreement.dart';
import '../model/background.dart';
import '../services/firebase_service.dart';
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';

class CreateRentalAgreementScreen extends StatefulWidget {
  final Property property;
  final CustomUser user;

  const CreateRentalAgreementScreen({
    super.key,
    required this.property,
    required this.user,
  });

  @override
  State<CreateRentalAgreementScreen> createState() =>
      _CreateRentalAgreementScreenState();
}

class _CreateRentalAgreementScreenState
    extends State<CreateRentalAgreementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passportNumberController = TextEditingController();
  final _passportIssuedByController = TextEditingController();
  final _registrationAddressController = TextEditingController();

  final _rentAmountController = TextEditingController();
  final _paymentDayController = TextEditingController(text: '1');
  final _meterReadingDayController = TextEditingController(text: '25');
  final _latePaymentPenaltyController = TextEditingController(text: '0.1');
  final _lateMeterPenaltyController = TextEditingController(text: '0.05');

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 365));
  DateTime _birthDate = DateTime.now().subtract(const Duration(days: 365 * 25));
  DateTime _passportIssueDate =
      DateTime.now().subtract(const Duration(days: 365 * 5));

  bool _isLoading = false;
  int _currentStep = 0;

  final Map<String, bool> _permissions = {
    'canViewCounters': true,
    'canSubmitCounters': true,
    'canViewInvoices': true,
    'canViewDocuments': true,
  };

  @override
  void initState() {
    super.initState();
    _rentAmountController.text =
        (widget.property.rentPrice ?? 0).toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return TelegramSafeArea(
      child: Background(
        isDarkTheme: themeProvider.isDarkTheme,
        child: CupertinoPageScaffold(
          backgroundColor: Colors.transparent,
          navigationBar: CupertinoNavigationBar(
            backgroundColor: Colors.transparent,
            leading: CupertinoButton(
              padding: EdgeInsets.zero,
              child: Text('Отмена', style: AppTheme.bodyLarge(context)),
              onPressed: _isLoading ? null : () => Navigator.pop(context),
            ),
            middle: Text(_getStepTitle(), style: AppTheme.titleMedium(context)),
          ),
          child: ClipRect(
            // ДОБАВЛЕНО - обрезка для блюра
            child: BackdropFilter(
              // ДОБАВЛЕНО - блюр эффект
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), // Сила размытия
              child: SafeArea(
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Expanded(
                        child: _buildStepContent(context),
                      ),
                      Container(
                        padding: AppTheme.cardPadding,
                        decoration: BoxDecoration(
                          color: AppTheme.barBackgroundColor(context)
                              .withOpacity(0.8), // Добавляем прозрачность
                          border: Border(
                            top: BorderSide(
                                color: AppTheme.systemGrey5(context)),
                          ),
                        ),
                        child: Row(
                          children: [
                            if (_currentStep > 0) ...[
                              CupertinoButton(
                                onPressed: _previousStep,
                                child: Text('Назад',
                                    style: AppTheme.bodyLarge(context)),
                              ),
                            ],
                            const Spacer(),
                            CupertinoButton.filled(
                              onPressed: _nextStep,
                              child: Text(
                                _currentStep == 3 ? 'Создать' : 'Далее',
                                style: AppTheme.bodyLarge(context).copyWith(
                                  color: CupertinoColors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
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

  String _getStepTitle() {
    return switch (_currentStep) {
      0 => 'Данные арендатора',
      1 => 'Условия аренды',
      2 => 'Права доступа',
      3 => 'Подтверждение',
      _ => 'Новый договор',
    };
  }

  Widget _buildStepContent(BuildContext context) {
    return switch (_currentStep) {
      0 => _buildTenantInfoStep(context),
      1 => _buildRentalTermsStep(context),
      2 => _buildPermissionsStep(context),
      3 => _buildConfirmationStep(context),
      _ => const SizedBox(),
    };
  }

  Widget _buildTenantInfoStep(BuildContext context) {
    return ListView(
      padding: AppTheme.screenPadding,
      children: [
        Text(
          'Личные данные',
          style: AppTheme.titleMedium(context),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                context: context,
                controller: _lastNameController,
                label: 'Фамилия',
                placeholder: 'Иванов',
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите фамилию';
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                context: context,
                controller: _firstNameController,
                label: 'Имя',
                placeholder: 'Иван',
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите имя';
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildTextField(
          context: context,
          controller: _middleNameController,
          label: 'Отчество',
          placeholder: 'Иванович',
        ),
        const SizedBox(height: 16),
        _buildDateField(
          context: context,
          label: 'Дата рождения',
          value: _birthDate,
          onChanged: (date) => setState(() => _birthDate = date),
        ),
        const SizedBox(height: 16),
        Text(
          'Паспортные данные',
          style: AppTheme.titleMedium(context),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context: context,
          controller: _passportNumberController,
          label: 'Серия и номер паспорта',
          placeholder: '4510 123456',
          validator: (value) {
            if (value == null || value.isEmpty)
              return 'Введите паспортные данные';
            return null;
          },
        ),
        const SizedBox(height: 12),
        _buildTextField(
          context: context,
          controller: _passportIssuedByController,
          label: 'Кем выдан',
          placeholder: 'ОУФМС России по г. Москве',
          validator: (value) {
            if (value == null || value.isEmpty)
              return 'Введите кем выдан паспорт';
            return null;
          },
        ),
        const SizedBox(height: 12),
        _buildDateField(
          context: context,
          label: 'Дата выдачи',
          value: _passportIssueDate,
          onChanged: (date) => setState(() => _passportIssueDate = date),
        ),
        const SizedBox(height: 12),
        _buildTextField(
          context: context,
          controller: _registrationAddressController,
          label: 'Адрес регистрации',
          placeholder: 'г. Москва, ул. Ленина, д. 1, кв. 1',
          validator: (value) {
            if (value == null || value.isEmpty)
              return 'Введите адрес регистрации';
            return null;
          },
        ),
        const SizedBox(height: 16),
        Text(
          'Контактные данные',
          style: AppTheme.titleMedium(context),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context: context,
          controller: _phoneController,
          label: 'Телефон',
          placeholder: '+7 (999) 123-45-67',
          keyboardType: TextInputType.phone,
          validator: (value) {
            if (value == null || value.isEmpty) return 'Введите телефон';
            return null;
          },
        ),
        const SizedBox(height: 12),
        _buildTextField(
          context: context,
          controller: _emailController,
          label: 'Email',
          placeholder: 'ivanov@example.com',
          keyboardType: TextInputType.emailAddress,
        ),
      ],
    );
  }

  Widget _buildRentalTermsStep(BuildContext context) {
    return ListView(
      padding: AppTheme.screenPadding,
      children: [
        Text(
          'Условия аренды',
          style: AppTheme.titleMedium(context),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context: context,
          controller: _rentAmountController,
          label: 'Стоимость аренды (₽/мес)',
          placeholder: '30000',
          keyboardType: TextInputType.number,
          validator: (value) {
            if (value == null || value.isEmpty) return 'Введите стоимость';
            if (double.tryParse(value) == null) return 'Введите число';
            return null;
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildDateField(
                context: context,
                label: 'Начало аренды',
                value: _startDate,
                onChanged: (date) => setState(() => _startDate = date),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDateField(
                context: context,
                label: 'Окончание аренды',
                value: _endDate,
                onChanged: (date) => setState(() => _endDate = date),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                context: context,
                controller: _paymentDayController,
                label: 'День оплаты (число)',
                placeholder: '1',
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите день';
                  final day = int.tryParse(value);
                  if (day == null || day < 1 || day > 31)
                    return 'День от 1 до 31';
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                context: context,
                controller: _meterReadingDayController,
                label: 'День подачи счетчиков',
                placeholder: '25',
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите день';
                  final day = int.tryParse(value);
                  if (day == null || day < 1 || day > 31)
                    return 'День от 1 до 31';
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Штрафные санкции (% в день)',
          style: AppTheme.titleSmall(context),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                context: context,
                controller: _latePaymentPenaltyController,
                label: 'За просрочку оплаты',
                placeholder: '0.1',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                context: context,
                controller: _lateMeterPenaltyController,
                label: 'За просрочку счетчиков',
                placeholder: '0.05',
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPermissionsStep(BuildContext context) {
    return ListView(
      padding: AppTheme.screenPadding,
      children: [
        Text(
          'Права доступа арендатора',
          style: AppTheme.titleMedium(context),
        ),
        const SizedBox(height: 16),
        ..._buildPermissionSwitches(context),
      ],
    );
  }

  List<Widget> _buildPermissionSwitches(BuildContext context) {
    return [
      _buildPermissionSwitch(
        context: context,
        title: 'Просмотр счетчиков',
        subtitle: 'Может видеть показания счетчиков',
        value: _permissions['canViewCounters'] ?? false,
        onChanged: (value) =>
            setState(() => _permissions['canViewCounters'] = value),
      ),
      _buildPermissionSwitch(
        context: context,
        title: 'Подача показаний',
        subtitle: 'Может подавать показания счетчиков',
        value: _permissions['canSubmitCounters'] ?? false,
        onChanged: (value) =>
            setState(() => _permissions['canSubmitCounters'] = value),
      ),
      _buildPermissionSwitch(
        context: context,
        title: 'Просмотр счетов',
        subtitle: 'Может видеть счета на оплату',
        value: _permissions['canViewInvoices'] ?? false,
        onChanged: (value) =>
            setState(() => _permissions['canViewInvoices'] = value),
      ),
      _buildPermissionSwitch(
        context: context,
        title: 'Просмотр документов',
        subtitle: 'Может видеть документы по недвижимости',
        value: _permissions['canViewDocuments'] ?? false,
        onChanged: (value) =>
            setState(() => _permissions['canViewDocuments'] = value),
      ),
    ];
  }

  Widget _buildPermissionSwitch({
    required BuildContext context,
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.titleSmall(context),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: AppTheme.bodyMedium(context),
                ),
              ],
            ),
          ),
          CupertinoSwitch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationStep(BuildContext context) {
    final tenantInfo = TenantInfo(
      firstName: _firstNameController.text,
      lastName: _lastNameController.text,
      middleName: _middleNameController.text,
      birthDate: _birthDate,
      passportNumber: _passportNumberController.text,
      passportIssuedBy: _passportIssuedByController.text,
      passportIssueDate: _passportIssueDate,
      registrationAddress: _registrationAddressController.text,
      phone: _phoneController.text,
      email: _emailController.text,
    );

    return ListView(
      padding: AppTheme.screenPadding,
      children: [
        Text(
          'Подтверждение данных',
          style: AppTheme.titleMedium(context),
        ),
        const SizedBox(height: 16),
        _buildConfirmationCard(
          context: context,
          title: 'Арендатор',
          items: [
            'ФИО: ${tenantInfo.fullName}',
            'Телефон: ${tenantInfo.phone}',
            if (tenantInfo.email.isNotEmpty) 'Email: ${tenantInfo.email}',
            'Паспорт: ${tenantInfo.passportNumber}',
          ],
        ),
        const SizedBox(height: 12),
        _buildConfirmationCard(
          context: context,
          title: 'Условия аренды',
          items: [
            'Стоимость: ${_rentAmountController.text} ₽/мес',
            'Период: ${_formatDate(_startDate)} - ${_formatDate(_endDate)}',
            'День оплаты: ${_paymentDayController.text} число',
            'День счетчиков: ${_meterReadingDayController.text} число',
          ],
        ),
        const SizedBox(height: 12),
        _buildConfirmationCard(
          context: context,
          title: 'Права доступа',
          items: [
            if (_permissions['canViewCounters'] == true) '✓ Просмотр счетчиков',
            if (_permissions['canSubmitCounters'] == true) '✓ Подача показаний',
            if (_permissions['canViewInvoices'] == true) '✓ Просмотр счетов',
            if (_permissions['canViewDocuments'] == true)
              '✓ Просмотр документов',
          ],
        ),
      ],
    );
  }

  Widget _buildConfirmationCard({
    required BuildContext context,
    required String title,
    required List<String> items,
  }) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.titleSmall(context),
          ),
          const SizedBox(height: 8),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(item, style: AppTheme.bodyMedium(context)),
              )),
        ],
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

  Widget _buildDateField({
    required BuildContext context,
    required String label,
    required DateTime value,
    required Function(DateTime) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.bodyMedium(context),
        ),
        const SizedBox(height: 4),
        CupertinoButton(
          onPressed: () => _showDatePicker(value, onChanged),
          color: AppTheme.secondarySystemBackground(context),
          padding: AppTheme.textFieldPadding,
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_formatDate(value), style: AppTheme.bodyLarge(context)),
              Icon(
                CupertinoIcons.calendar,
                color: AppTheme.textTertiary(context),
                size: AppTheme.iconSizeMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showDatePicker(DateTime initialDate, Function(DateTime) onChanged) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => Container(
        height: 300,
        color: AppTheme.systemBackground(context),
        child: Column(
          children: [
            Container(
              height: 200,
              child: CupertinoDatePicker(
                initialDateTime: initialDate,
                mode: CupertinoDatePickerMode.date,
                onDateTimeChanged: onChanged,
              ),
            ),
            CupertinoButton(
              child: const Text('Выбрать'),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  void _nextStep() {
    if (_currentStep < 3) {
      if (_validateCurrentStep()) {
        setState(() => _currentStep++);
      }
    } else {
      _createAgreement();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _formKey.currentState!.validate();
      case 1:
        return _formKey.currentState!.validate();
      case 2:
        return true;
      case 3:
        return true;
      default:
        return false;
    }
  }

  Future<void> _createAgreement() async {
    if (!_validateCurrentStep()) return;

    setState(() => _isLoading = true);

    try {
      final tenantInfo = TenantInfo(
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        middleName: _middleNameController.text,
        birthDate: _birthDate,
        passportNumber: _passportNumberController.text,
        passportIssuedBy: _passportIssuedByController.text,
        passportIssueDate: _passportIssueDate,
        registrationAddress: _registrationAddressController.text,
        phone: _phoneController.text,
        email: _emailController.text,
      );

      final agreement = RentalAgreement(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        propertyId: widget.property.id,
        ownerId: widget.user.uid,
        tenantId: '',
        startDate: _startDate,
        endDate: _endDate,
        rentAmount: double.parse(_rentAmountController.text),
        paymentDay: int.parse(_paymentDayController.text),
        meterReadingDay: int.parse(_meterReadingDayController.text),
        latePaymentPenalty: double.parse(_latePaymentPenaltyController.text),
        lateMeterPenalty: double.parse(_lateMeterPenaltyController.text),
        services: [],
        status: 'pending',
        permissions: _permissions,
        tenantInfo: tenantInfo,
        createdAt: DateTime.now(),
      );

      await FirebaseService().createRentalAgreement(agreement);
      await _createInvitationForTenant(agreement);
      Navigator.pop(context);
      _showSuccessMessage(context, 'Договор создан и отправлен арендатору');
    } catch (e) {
      _showError(context, 'Ошибка при создании договора: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _createInvitationForTenant(RentalAgreement agreement) async {
    try {
      final invitation = Invitation(
        id: 'inv_${agreement.id}',
        propertyId: agreement.propertyId,
        ownerId: agreement.ownerId,
        tenantId: '',
        tenantEmail: agreement.tenantInfo.email,
        tenantPhone: agreement.tenantInfo.phone,
        status: 'pending',
        createdAt: DateTime.now(),
        respondedAt: null,
      );

      await FirebaseService().createInvitation(invitation);
    } catch (e) {
      print('Ошибка создания приглашения: $e');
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
    _firstNameController.dispose();
    _lastNameController.dispose();
    _middleNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passportNumberController.dispose();
    _passportIssuedByController.dispose();
    _registrationAddressController.dispose();
    _rentAmountController.dispose();
    _paymentDayController.dispose();
    _meterReadingDayController.dispose();
    _latePaymentPenaltyController.dispose();
    _lateMeterPenaltyController.dispose();
    super.dispose();
  }
}
