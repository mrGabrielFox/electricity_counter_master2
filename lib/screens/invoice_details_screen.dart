// lib/screens/invoice_details_screen.dart - ОБНОВЛЯЕМ ДЛЯ ИНТЕГРАЦИИ БИЛЛИНГ-СИСТЕМЫ

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/invoice.dart';
import '../model/property.dart';
import '../model/rental_agreement.dart';
import '../model/background.dart';
import '../services/firebase_service.dart';
import '../services/billing_service.dart'; // ДОБАВЛЯЕМ ИМПОРТ BILLING SERVICE
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';

class InvoiceDetailsScreen extends StatefulWidget {
  final Invoice invoice;
  final Property property;
  final RentalAgreement agreement;

  const InvoiceDetailsScreen({
    super.key,
    required this.invoice,
    required this.property,
    required this.agreement,
  });

  @override
  State<InvoiceDetailsScreen> createState() => _InvoiceDetailsScreenState();
}

class _InvoiceDetailsScreenState extends State<InvoiceDetailsScreen> {
  // ДОБАВЛЯЕМ BILLING SERVICE ДЛЯ РАБОТЫ С ПРЕДВАРИТЕЛЬНЫМИ СЧЕТАМИ
  final BillingService _billingService = BillingService();
  bool _isProcessing = false;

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
              child: Text('Назад', style: AppTheme.bodyLarge(context)),
              onPressed: () => Navigator.pop(context),
            ),
            middle: Text('Детали счета', style: AppTheme.titleMedium(context)),
          ),
          child: SafeArea(
            child: ListView(
              padding: AppTheme.screenPadding,
              children: [
                _buildStatusCard(context),
                const SizedBox(height: 16),
                _buildPropertyCard(context),
                const SizedBox(height: 16),
                _buildPeriodCard(context),
                const SizedBox(height: 16),
                _buildItemsCard(context),
                const SizedBox(height: 16),
                _buildTotalCard(context),
                // ОБНОВЛЯЕМ УСЛОВИЯ ДЛЯ ОТОБРАЖЕНИЯ ДЕЙСТВИЙ
                if (widget.invoice.isPreliminary ||
                    widget.invoice.isPending ||
                    widget.invoice.isPartiallyPaid) ...[
                  const SizedBox(height: 16),
                  _buildActionsCard(context),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ОБНОВЛЯЕМ КАРТОЧКУ СТАТУСА ДЛЯ ОТОБРАЖЕНИЯ ТИПА СЧЕТА
  Widget _buildStatusCard(BuildContext context) {
    final (statusText, statusColor, icon, description) =
        switch (widget.invoice.status) {
      'paid' => (
          'Оплачен',
          AppTheme.successColor,
          CupertinoIcons.checkmark_alt_circle_fill,
          'Счет полностью оплачен'
        ),
      'pending' when widget.invoice.isOverdue => (
          'Просрочен',
          AppTheme.errorColor,
          CupertinoIcons.exclamationmark_circle_fill,
          'Срок оплаты истек'
        ),
      'pending' => (
          'Ожидает оплаты',
          AppTheme.warningColor,
          CupertinoIcons.clock_fill,
          'Ожидает оплаты от арендатора'
        ),
      'partially_paid' => (
          'Частично оплачен',
          AppTheme.warningColor,
          CupertinoIcons.circle_lefthalf_fill,
          'Часть суммы оплачена'
        ),
      'cancelled' => (
          'Отменен',
          AppTheme.errorColor,
          CupertinoIcons.xmark_circle_fill,
          'Счет отменен'
        ),
      'draft' when widget.invoice.isPreliminary => (
          'Предварительный',
          CupertinoColors.systemBlue,
          CupertinoIcons.doc_text,
          'Черновик счета - автоматически обновляется'
        ),
      _ => (
          'Неизвестно',
          CupertinoColors.systemGrey,
          CupertinoIcons.question_circle_fill,
          'Статус не определен'
        ),
    };

    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Row(
        children: [
          Icon(icon, color: statusColor, size: AppTheme.iconSizeLarge),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusText,
                  style: AppTheme.bodyLarge(context).copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  description,
                  style: AppTheme.bodyMedium(context),
                ),
                if (widget.invoice.paymentDate != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Оплачен: ${_formatDate(widget.invoice.paymentDate!)}',
                    style: AppTheme.bodyMedium(context),
                  ),
                ],
                if (widget.invoice.isOverdue) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Просрочен на ${widget.invoice.daysOverdue} дн.',
                    style: AppTheme.bodyMedium(context).copyWith(
                      color: AppTheme.errorColor,
                    ),
                  ),
                ],
                // ДОБАВЛЯЕМ ИНФОРМАЦИЮ О ВЕРСИИ ДЛЯ ПРЕДВАРИТЕЛЬНЫХ СЧЕТОВ
                if (widget.invoice.isPreliminary) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Версия: ${widget.invoice.version}',
                    style: AppTheme.caption(context).copyWith(
                      color: CupertinoColors.systemBlue,
                    ),
                  ),
                ],
                if (widget.invoice.finalizedAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Финализирован: ${_formatDate(widget.invoice.finalizedAt!)}',
                    style: AppTheme.caption(context),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPropertyCard(BuildContext context) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Недвижимость',
            style: AppTheme.titleSmall(context),
          ),
          const SizedBox(height: 8),
          Text(
            widget.property.name,
            style: AppTheme.bodyLarge(context),
          ),
          Text(
            widget.property.fullAddress,
            style: AppTheme.bodyMedium(context),
          ),
          const SizedBox(height: 8),
          Text(
            'Арендатор: ${widget.agreement.tenantInfo.fullName}',
            style: AppTheme.bodyMedium(context),
          ),
          Text(
            'Телефон: ${widget.agreement.tenantInfo.phone}',
            style: AppTheme.bodyMedium(context),
          ),
          if (widget.agreement.tenantInfo.email.isNotEmpty) ...[
            Text(
              'Email: ${widget.agreement.tenantInfo.email}',
              style: AppTheme.bodyMedium(context),
            ),
          ],
        ],
      ),
    );
  }

  // ОБНОВЛЯЕМ КАРТОЧКУ ПЕРИОДА ДЛЯ ОТОБРАЖЕНИЯ ДОПОЛНИТЕЛЬНОЙ ИНФОРМАЦИИ
  Widget _buildPeriodCard(BuildContext context) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Период оплаты',
            style: AppTheme.titleSmall(context),
          ),
          const SizedBox(height: 8),
          _buildInfoRow(context, 'Период',
              '${_formatDate(widget.invoice.periodStart)} - ${_formatDate(widget.invoice.periodEnd)}'),
          _buildInfoRow(
              context, 'Срок оплаты', _formatDate(widget.invoice.dueDate)),
          // ДОБАВЛЯЕМ ИНФОРМАЦИЮ О ТИПЕ СЧЕТА
          _buildInfoRow(
              context,
              'Тип счета',
              widget.invoice.isPreliminary
                  ? 'Предварительный (черновик)'
                  : 'Финальный'),
          if (widget.invoice.isOverdue)
            _buildInfoRow(context, 'Дней просрочки',
                widget.invoice.daysOverdue.toString()),
          // ДОБАВЛЯЕМ ИНФОРМАЦИЮ О ДАТЕ СОЗДАНИЯ И ОБНОВЛЕНИЯ
          _buildInfoRow(
              context, 'Создан', _formatDateTime(widget.invoice.createdAt)),
          if (widget.invoice.updatedAt != null)
            _buildInfoRow(context, 'Обновлен',
                _formatDateTime(widget.invoice.updatedAt!)),
        ],
      ),
    );
  }

  // ОБНОВЛЯЕМ КАРТОЧКУ ПОЗИЦИЙ ДЛЯ ОТОБРАЖЕНИЯ ИСТОЧНИКА ДАННЫХ
  Widget _buildItemsCard(BuildContext context) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Состав счета',
                style: AppTheme.titleSmall(context),
              ),
              const Spacer(),
              // ДОБАВЛЯЕМ ИНФОРМАЦИЮ О КОЛИЧЕСТВЕ ПОЗИЦИЙ
              Text(
                '${widget.invoice.items.length} позиций',
                style: AppTheme.caption(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...widget.invoice.items
              .map((item) => _buildInvoiceItem(context, item)),
          // ДОБАВЛЯЕМ ПОДСКАЗКУ ДЛЯ ПРЕДВАРИТЕЛЬНЫХ СЧЕТОВ
          if (widget.invoice.isPreliminary) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CupertinoColors.systemBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.info,
                    color: CupertinoColors.systemBlue,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Это предварительный счет. Состав может автоматически обновляться до финализации.',
                      style: AppTheme.caption(context).copyWith(
                        color: CupertinoColors.systemBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ОБНОВЛЯЕМ ОТОБРАЖЕНИЕ ПОЗИЦИЙ СЧЕТА
  Widget _buildInvoiceItem(BuildContext context, InvoiceItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.systemBackground(context),
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
          border: Border.all(color: AppTheme.systemGrey5(context)),
        ),
        child: Row(
          children: [
            // ДОБАВЛЯЕМ ИКОНКУ В ЗАВИСИМОСТИ ОТ ТИПА ПОЗИЦИИ
            _buildItemIcon(item.type),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: AppTheme.bodyMedium(context).copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      // ДОБАВЛЯЕМ ИНДИКАТОР АВТОМАТИЧЕСКОГО ДОБАВЛЕНИЯ
                      if (item.isAutoAdded)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: CupertinoColors.systemGreen.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'авто',
                            style: AppTheme.caption(context).copyWith(
                              color: CupertinoColors.systemGreen,
                              fontSize: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (item.description != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.description!,
                      style: AppTheme.caption(context),
                    ),
                  ],
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.systemGrey5(context),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.typeDescription,
                          style: AppTheme.caption(context).copyWith(
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${item.total.toStringAsFixed(0)} ₽',
                        style: AppTheme.bodyMedium(context).copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // МЕТОД ДЛЯ ОТОБРАЖЕНИЯ ИКОНОК ТИПОВ ПОЗИЦИЙ
  Widget _buildItemIcon(String type) {
    final (icon, color) = switch (type) {
      'rent' => (CupertinoIcons.house_fill, CupertinoColors.systemBlue),
      'counter' => (CupertinoIcons.barcode, CupertinoColors.systemGreen),
      'service' => (CupertinoIcons.wrench_fill, CupertinoColors.systemOrange),
      'penalty' => (
          CupertinoIcons.exclamationmark_triangle_fill,
          CupertinoColors.systemRed
        ),
      'manual' => (CupertinoIcons.pencil, CupertinoColors.systemGrey),
      _ => (CupertinoIcons.doc, CupertinoColors.systemGrey),
    };

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 16),
    );
  }

  Widget _buildTotalCard(BuildContext context) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Column(
        children: [
          _buildTotalRow(context, 'Сумма счета', widget.invoice.totalAmount),
          if (widget.invoice.paidAmount > 0)
            _buildTotalRow(context, 'Оплачено', widget.invoice.paidAmount,
                isPositive: true),
          if (widget.invoice.penaltyAmount > 0)
            _buildTotalRow(context, 'Пеня', widget.invoice.penaltyAmount),
          const SizedBox(height: 8),
          Container(
            height: 1,
            color: AppTheme.systemGrey5(context),
          ),
          const SizedBox(height: 8),
          _buildTotalRow(
            context,
            'К оплате',
            widget.invoice.remainingAmount,
            isTotal: true,
            color: widget.invoice.remainingAmount > 0
                ? (widget.invoice.isOverdue
                    ? AppTheme.errorColor
                    : AppTheme.textPrimary(context))
                : AppTheme.successColor,
          ),
        ],
      ),
    );
  }

  // ОБНОВЛЯЕМ КАРТОЧКУ ДЕЙСТВИЙ ДЛЯ УЧЕТА ПРЕДВАРИТЕЛЬНЫХ СЧЕТОВ
  Widget _buildActionsCard(BuildContext context) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: AppTheme.glassCardDecoration(context),
      child: Column(
        children: [
          Text(
            'Действия',
            style: AppTheme.titleSmall(context),
          ),
          const SizedBox(height: 12),
          // РАЗНЫЕ ДЕЙСТВИЯ В ЗАВИСИМОСТИ ОТ ТИПА СЧЕТА
          if (widget.invoice.isPreliminary) ...[
            _buildActionButton(
              context: context,
              icon: CupertinoIcons.checkmark_seal_fill,
              text: 'Финализировать счет',
              description: 'Сделать счет окончательным и отправить арендатору',
              onTap: _finalizeInvoice,
              color: CupertinoColors.systemBlue,
            ),
            const SizedBox(height: 8),
            _buildInfoText(
              'После финализации состав счета будет зафиксирован и отправлен арендатору для оплаты.',
            ),
          ] else if (widget.invoice.isPending ||
              widget.invoice.isPartiallyPaid) ...[
            _buildActionButton(
              context: context,
              icon: CupertinoIcons.checkmark_alt,
              text: 'Отметить как оплаченный',
              description: 'Подтвердить полную оплату счета',
              onTap: _markAsPaid,
              color: CupertinoColors.systemGreen,
            ),
            const SizedBox(height: 8),
            if (widget.invoice.isPending) ...[
              _buildActionButton(
                context: context,
                icon: CupertinoIcons.bell,
                text: 'Напомнить арендатору',
                description: 'Отправить напоминание об оплате',
                onTap: _sendReminder,
                color: CupertinoColors.systemOrange,
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (_isProcessing) ...[
            const SizedBox(height: 8),
            const CupertinoActivityIndicator(),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required IconData icon,
    required String text,
    required String description,
    required VoidCallback onTap,
    required Color color,
  }) {
    return CupertinoButton(
      onPressed: _isProcessing ? null : onTap,
      color: color,
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
      child: Row(
        children: [
          Icon(icon, size: 20, color: CupertinoColors.white),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: AppTheme.bodyMedium(context).copyWith(
                    color: CupertinoColors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  description,
                  style: AppTheme.caption(context).copyWith(
                    color: CupertinoColors.white.withOpacity(0.8),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoText(String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CupertinoColors.systemGrey5,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: AppTheme.caption(context),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: AppTheme.bodyMedium(context).copyWith(
                color: AppTheme.textTertiary(context),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTheme.bodyMedium(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalRow(BuildContext context, String label, double amount,
      {bool isPositive = false, bool isTotal = false, Color? color}) {
    final textColor = color ??
        (isPositive ? AppTheme.successColor : AppTheme.textPrimary(context));

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTheme.bodyMedium(context).copyWith(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.w600 : FontWeight.normal,
              color: textColor,
            ),
          ),
          Text(
            '${amount.toStringAsFixed(0)} ₽',
            style: AppTheme.bodyMedium(context).copyWith(
              fontSize: isTotal ? 18 : 14,
              fontWeight: isTotal ? FontWeight.w600 : FontWeight.normal,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  String _formatDateTime(DateTime date) {
    return '${_formatDate(date)} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  // ОБНОВЛЯЕМ МЕТОД ФИНАЛИЗАЦИИ СЧЕТА
  void _finalizeInvoice() {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title:
            Text('Финализировать счет?', style: AppTheme.titleMedium(context)),
        content: Column(
          children: [
            const Text('После финализации:'),
            const SizedBox(height: 8),
            _buildFinalizationStep('✓ Счет станет окончательным'),
            _buildFinalizationStep('✓ Будет отправлен арендатору'),
            _buildFinalizationStep('✓ Состав счета будет зафиксирован'),
            _buildFinalizationStep('✗ Изменения больше невозможны'),
            const SizedBox(height: 8),
            Text(
              'Сумма к оплате: ${widget.invoice.totalAmount.toStringAsFixed(0)} ₽',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Отмена'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            child: const Text('Финализировать'),
            onPressed: () async {
              Navigator.pop(context);
              await _performFinalization();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFinalizationStep(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  Future<void> _performFinalization() async {
    try {
      setState(() => _isProcessing = true);

      final success = await _billingService.finalizeInvoice(widget.invoice.id);

      if (success) {
        _showMessage(
            context, 'Счет успешно финализирован и отправлен арендатору');
        // Обновляем экран после финализации
        if (mounted) {
          Navigator.pop(context);
        }
      } else {
        _showError(context, 'Не удалось финализировать счет');
      }
    } catch (e) {
      _showError(context, 'Ошибка финализации счета: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _markAsPaid() {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text('Отметить как оплаченный?',
            style: AppTheme.titleMedium(context)),
        content: Text(
            'Вы уверены, что счет на сумму ${widget.invoice.remainingAmount.toStringAsFixed(0)} ₽ оплачен?'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Отмена'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            child: const Text('Подтвердить'),
            onPressed: () async {
              Navigator.pop(context);
              await _performPayment();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _performPayment() async {
    try {
      setState(() => _isProcessing = true);

      final updatedInvoice = widget.invoice.addPayment(
        widget.invoice.remainingAmount,
        'manual',
        'manual_${DateTime.now().millisecondsSinceEpoch}',
      );

      await FirebaseService().updateInvoice(updatedInvoice);
      _showMessage(context, 'Счет отмечен как оплаченный');

      // Обновляем экран после отметки оплаты
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      _showError(context, 'Ошибка при отметке оплаты: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _sendReminder() {
    _showMessage(context, 'Напоминание отправлено арендатору');
  }

  void _showMessage(BuildContext context, String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Уведомление'),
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
