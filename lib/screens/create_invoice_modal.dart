import 'dart:async';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/invoice.dart';
import '../model/property.dart';
import '../model/rental_agreement.dart';
import '../model/custom_user.dart';
import '../model/meter.dart';
import '../model/background.dart';
import '../services/firebase_service.dart';
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';

class CreateInvoiceModal extends StatefulWidget {
  final CustomUser user;
  final List<Property> properties;
  final List<RentalAgreement> agreements;
  final VoidCallback onInvoiceCreated;

  const CreateInvoiceModal({
    super.key,
    required this.user,
    required this.properties,
    required this.agreements,
    required this.onInvoiceCreated,
  });

  @override
  State<CreateInvoiceModal> createState() => _CreateInvoiceModalState();
}

class _CreateInvoiceModalState extends State<CreateInvoiceModal> {
  final _formKey = GlobalKey<FormState>();

  Property? _selectedProperty;
  RentalAgreement? _selectedAgreement;
  List<Meter> _propertyMeters = [];
  List<InvoiceItem> _invoiceItems = [];

  DateTime _periodStart =
      DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _periodEnd =
      DateTime(DateTime.now().year, DateTime.now().month + 1, 0);
  DateTime _dueDate = DateTime(DateTime.now().year, DateTime.now().month, 10);

  bool _isLoading = false;
  bool _includeRent = true;
  bool _includeMeters = true;

  StreamSubscription? _metersSubscription;

  @override
  void initState() {
    super.initState();
    if (widget.properties.isNotEmpty && _selectedProperty == null) {
      _selectedProperty = widget.properties.first;
      _updateAgreementsForProperty();
    }
  }

  void _subscribeToMeters() {
    _metersSubscription?.cancel();

    if (_selectedProperty != null) {
      _metersSubscription = FirebaseService()
          .getPropertyMetersStream(_selectedProperty!.id)
          .listen((meters) {
        if (mounted) {
          setState(() {
            _propertyMeters = meters.where((m) => m.isActive).toList();
          });
          _generateInvoiceItems();
        }
      }, onError: (error) {
        if (mounted) {
          setState(() {
            _propertyMeters = [];
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _metersSubscription?.cancel();
    super.dispose();
  }

  void _updateAgreementsForProperty() {
    if (_selectedProperty != null) {
      final propertyAgreements = widget.agreements
          .where((a) => a.propertyId == _selectedProperty!.id && a.isActive)
          .toList();

      if (propertyAgreements.isNotEmpty) {
        _selectedAgreement = propertyAgreements.first;
        _subscribeToMeters();
      } else {
        _selectedAgreement = null;
        _propertyMeters.clear();
        _metersSubscription?.cancel();
      }
      _generateInvoiceItems();
    }
    setState(() {});
  }

  void _generateInvoiceItems() {
    _invoiceItems.clear();

    // Арендная плата
    if (_includeRent && _selectedAgreement != null) {
      _invoiceItems.add(InvoiceItem(
        id: 'rent_${DateTime.now().millisecondsSinceEpoch}',
        name: 'Арендная плата',
        type: 'rent',
        amount: _selectedAgreement!.rentAmount,
        description:
            'За период ${_formatDate(_periodStart)} - ${_formatDate(_periodEnd)}',
        period: '${_formatDate(_periodStart)} - ${_formatDate(_periodEnd)}',
        referenceId: _selectedAgreement!.id,
      ));
    }

    // Показания счетчиков
    if (_includeMeters) {
      for (final meter in _propertyMeters) {
        if (meter.consumption > 0) {
          _invoiceItems.add(InvoiceItem(
            id: 'meter_${meter.id}',
            name: '${meter.type} (${meter.name})',
            type: 'counter',
            amount: meter.currentCost,
            description:
                'Потребление: ${meter.consumption.toStringAsFixed(2)} ${meter.unit}',
            period: '${_formatDate(_periodStart)} - ${_formatDate(_periodEnd)}',
            referenceId: meter.id,
          ));
        }
      }
    }

    setState(() {});
  }

  void _addManualItem() {
    final newItem = InvoiceItem(
      id: 'manual_${DateTime.now().millisecondsSinceEpoch}',
      name: 'Дополнительная услуга',
      type: 'manual',
      amount: 0,
      description: 'Описание услуги',
    );

    setState(() {
      _invoiceItems.add(newItem);
    });
  }

  void _updateManualItem(
      int index, String name, double amount, String description) {
    setState(() {
      _invoiceItems[index] = _invoiceItems[index].copyWith(
        name: name,
        amount: amount,
        description: description.isNotEmpty ? description : null,
      );
    });
  }

  void _removeItem(int index) {
    setState(() {
      _invoiceItems.removeAt(index);
    });
  }

  void _onPropertyChanged(Property? property) {
    if (property != null) {
      setState(() {
        _selectedProperty = property;
        _selectedAgreement = null;
        _propertyMeters = [];
        _invoiceItems.clear();
      });
      _updateAgreementsForProperty();
    }
  }

  double get _totalAmount {
    return _invoiceItems.fold(0, (sum, item) => sum + item.total);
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
                    Text('Новый счет', style: AppTheme.titleMedium(context)),
                trailing: CupertinoButton(
                  padding: EdgeInsets.zero,
                  child: _isLoading
                      ? const CupertinoActivityIndicator()
                      : Text('Создать', style: AppTheme.bodyLarge(context)),
                  onPressed: _isLoading ? null : _createInvoice,
                ),
              ),
              child: SafeArea(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: AppTheme.screenPadding,
                    children: [
                      _buildPropertySelector(context),
                      const SizedBox(height: 16),
                      _buildAgreementSelector(context),
                      const SizedBox(height: 16),
                      _buildPeriodSelector(context),
                      const SizedBox(height: 16),
                      _buildOptionsSelector(context),
                      const SizedBox(height: 16),
                      _buildItemsList(context),
                      const SizedBox(height: 16),
                      _buildTotalCard(context),
                      const SizedBox(height: 16),
                      _buildAddManualButton(context),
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

  Widget _buildPropertySelector(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Недвижимость',
          style: AppTheme.bodyMedium(context),
        ),
        const SizedBox(height: 4),
        CupertinoSlidingSegmentedControl<Property>(
          groupValue: _selectedProperty,
          children: {
            for (final property in widget.properties)
              property: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(property.name, style: AppTheme.caption(context)),
              ),
          },
          onValueChanged: _onPropertyChanged,
        ),
      ],
    );
  }

  Widget _buildAgreementSelector(BuildContext context) {
    final propertyAgreements = widget.agreements
        .where((a) => a.propertyId == _selectedProperty?.id && a.isActive)
        .toList();

    if (propertyAgreements.isEmpty) {
      return Container(
        padding: AppTheme.cardPadding,
        decoration: BoxDecoration(
          color: AppTheme.errorColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
        ),
        child: Text(
          'Нет активных договоров для выбранной недвижимости',
          style: AppTheme.bodyMedium(context).copyWith(
            color: AppTheme.errorColor,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Договор аренды',
          style: AppTheme.bodyMedium(context),
        ),
        const SizedBox(height: 4),
        CupertinoSlidingSegmentedControl<RentalAgreement>(
          groupValue: _selectedAgreement,
          children: {
            for (final agreement in propertyAgreements)
              agreement: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(agreement.tenantInfo.fullName,
                    style: AppTheme.caption(context)),
              ),
          },
          onValueChanged: (agreement) {
            if (agreement != null) {
              setState(() {
                _selectedAgreement = agreement;
                _generateInvoiceItems();
              });
            }
          },
        ),
      ],
    );
  }

  Widget _buildPeriodSelector(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Период оплаты',
          style: AppTheme.bodyMedium(context),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildDateField(
                context: context,
                label: 'Начало периода',
                value: _periodStart,
                onChanged: (date) => setState(() {
                  _periodStart = date;
                  _generateInvoiceItems();
                }),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDateField(
                context: context,
                label: 'Конец периода',
                value: _periodEnd,
                onChanged: (date) => setState(() {
                  _periodEnd = date;
                  _generateInvoiceItems();
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildDateField(
          context: context,
          label: 'Срок оплаты',
          value: _dueDate,
          onChanged: (date) => setState(() => _dueDate = date),
        ),
      ],
    );
  }

  Widget _buildOptionsSelector(BuildContext context) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Включить в счет:',
            style: AppTheme.bodyMedium(context),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildOptionSwitch(
                  context: context,
                  title: 'Арендная плата',
                  value: _includeRent,
                  onChanged: (value) => setState(() {
                    _includeRent = value;
                    _generateInvoiceItems();
                  }),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildOptionSwitch(
                  context: context,
                  title: 'Коммунальные услуги',
                  value: _includeMeters,
                  onChanged: (value) => setState(() {
                    _includeMeters = value;
                    _generateInvoiceItems();
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOptionSwitch({
    required BuildContext context,
    required String title,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: AppTheme.bodyMedium(context)),
        ),
        CupertinoSwitch(
          value: value,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildItemsList(BuildContext context) {
    if (_invoiceItems.isEmpty) {
      return Container(
        padding: AppTheme.cardPadding,
        decoration: AppTheme.glassCardDecoration(context),
        child: Column(
          children: [
            Icon(
              CupertinoIcons.doc,
              size: 48,
              color: AppTheme.textTertiary(context),
            ),
            const SizedBox(height: 8),
            Text(
              'Добавьте позиции в счет',
              style: AppTheme.bodyMedium(context).copyWith(
                color: AppTheme.textTertiary(context),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: AppTheme.glassCardDecoration(context),
      child: Column(
        children: [
          Padding(
            padding: AppTheme.cardPadding,
            child: Row(
              children: [
                Text(
                  'Позиции счета',
                  style: AppTheme.titleSmall(context),
                ),
                const Spacer(),
                Text(
                  '${_invoiceItems.length} шт.',
                  style: AppTheme.bodyMedium(context),
                ),
              ],
            ),
          ),
          ..._invoiceItems.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            return _buildInvoiceItemCard(context, item, index);
          }),
        ],
      ),
    );
  }

  Widget _buildInvoiceItemCard(
      BuildContext context, InvoiceItem item, int index) {
    final isManual = item.type == 'manual';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: AppTheme.cardPadding,
      decoration: BoxDecoration(
        color: AppTheme.systemBackground(context),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
        border: Border.all(color: AppTheme.systemGrey5(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: AppTheme.bodyMedium(context).copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (item.description != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.description!,
                        style: AppTheme.caption(context),
                      ),
                    ],
                    Text(
                      item.typeDescription,
                      style: AppTheme.caption(context),
                    ),
                  ],
                ),
              ),
              Text(
                '${item.total.toStringAsFixed(0)} ₽',
                style: AppTheme.bodyMedium(context).copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (isManual) ...[
                const SizedBox(width: 8),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minSize: 36,
                  onPressed: () => _editManualItem(context, index),
                  child: Icon(CupertinoIcons.pencil,
                      size: 16, color: AppTheme.infoColor),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minSize: 36,
                  onPressed: () => _removeItem(index),
                  child: Icon(CupertinoIcons.trash,
                      size: 16, color: AppTheme.errorColor),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTotalCard(BuildContext context) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Итого к оплате:',
            style: AppTheme.titleSmall(context),
          ),
          Text(
            '${_totalAmount.toStringAsFixed(0)} ₽',
            style: AppTheme.titleMedium(context).copyWith(
              color: AppTheme.successColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddManualButton(BuildContext context) {
    return CupertinoButton(
      onPressed: _addManualItem,
      color: AppTheme.infoColor,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(CupertinoIcons.plus, size: 18, color: CupertinoColors.white),
          const SizedBox(width: 8),
          Text('Добавить позицию',
              style: AppTheme.bodyMedium(context).copyWith(
                color: CupertinoColors.white,
              )),
        ],
      ),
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
          style: AppTheme.caption(context),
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
              Text(_formatDate(value), style: AppTheme.bodyMedium(context)),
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

  void _editManualItem(BuildContext context, int index) {
    final item = _invoiceItems[index];
    final nameController = TextEditingController(text: item.name);
    final amountController =
        TextEditingController(text: item.amount.toStringAsFixed(0));
    final descriptionController =
        TextEditingController(text: item.description ?? '');

    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title:
            Text('Редактировать позицию', style: AppTheme.titleMedium(context)),
        content: Column(
          children: [
            const SizedBox(height: 16),
            CupertinoTextField(
              controller: nameController,
              placeholder: 'Название',
              padding: AppTheme.textFieldPadding,
              decoration: AppTheme.textFieldDecoration(context),
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: amountController,
              placeholder: 'Сумма',
              keyboardType: TextInputType.number,
              padding: AppTheme.textFieldPadding,
              decoration: AppTheme.textFieldDecoration(context),
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: descriptionController,
              placeholder: 'Описание (необязательно)',
              padding: AppTheme.textFieldPadding,
              decoration: AppTheme.textFieldDecoration(context),
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Отмена'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            child: const Text('Сохранить'),
            onPressed: () {
              final amount = double.tryParse(amountController.text) ?? 0;
              _updateManualItem(
                index,
                nameController.text,
                amount,
                descriptionController.text,
              );
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _createInvoice() async {
    if (_selectedProperty == null) {
      _showError(context, 'Выберите недвижимость');
      return;
    }

    if (_selectedAgreement == null) {
      _showError(context, 'Выберите договор аренды');
      return;
    }

    if (_invoiceItems.isEmpty) {
      _showError(context, 'Добавьте хотя бы одну позицию в счет');
      return;
    }

    if (_totalAmount <= 0) {
      _showError(context, 'Сумма счета должна быть больше 0');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final invoice = Invoice(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        propertyId: _selectedProperty!.id,
        rentalAgreementId: _selectedAgreement!.id,
        tenantId: _selectedAgreement!.tenantId,
        periodStart: _periodStart,
        periodEnd: _periodEnd,
        dueDate: _dueDate,
        totalAmount: _totalAmount,
        status: 'pending',
        items: _invoiceItems,
        createdAt: DateTime.now(),
      );

      await FirebaseService().createInvoice(invoice);
      widget.onInvoiceCreated();
      Navigator.pop(context);
      _showSuccessMessage(context, 'Счет успешно создан');
    } catch (e) {
      _showError(context, 'Ошибка при создании счета: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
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
}
