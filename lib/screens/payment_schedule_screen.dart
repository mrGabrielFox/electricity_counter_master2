// lib/screens/payment_schedule_screen.dart - НОВЫЙ ФАЙЛ

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/invoice.dart';
import '../model/rental_agreement.dart';
import '../model/property.dart';
import '../model/custom_user.dart';
import '../services/billing_service.dart';
import '../services/firebase_service.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';

class PaymentScheduleScreen extends StatefulWidget {
  final CustomUser user;
  final RentalAgreement agreement;
  final Property property;

  const PaymentScheduleScreen({
    super.key,
    required this.user,
    required this.agreement,
    required this.property,
  });

  @override
  State<PaymentScheduleScreen> createState() => _PaymentScheduleScreenState();
}

class _PaymentScheduleScreenState extends State<PaymentScheduleScreen> {
  final BillingService _billingService = BillingService();
  List<Invoice> _invoices = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadPaymentSchedule();
  }

  Future<void> _loadPaymentSchedule() async {
    try {
      final schedule =
          await _billingService.getPaymentSchedule(widget.agreement.id);
      setState(() {
        _invoices = schedule;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Ошибка загрузки графика платежей: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return TelegramSafeArea(
      child: CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          leading: CupertinoButton(
            padding: EdgeInsets.zero,
            child: const Text('Назад'),
            onPressed: () => Navigator.pop(context),
          ),
          middle: const Text('График платежей'),
        ),
        child: SafeArea(
          child: _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CupertinoActivityIndicator());
    }

    if (_errorMessage != null) {
      return _buildErrorState();
    }

    if (_invoices.isEmpty) {
      return _buildEmptyState();
    }

    return _buildScheduleTable();
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.exclamationmark_triangle,
              size: 64,
              color: CupertinoColors.systemRed,
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            CupertinoButton(
              onPressed: _loadPaymentSchedule,
              child: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            CupertinoIcons.calendar,
            size: 64,
            color: CupertinoColors.systemGrey,
          ),
          const SizedBox(height: 16),
          const Text('Нет данных о платежах'),
          const SizedBox(height: 16),
          CupertinoButton(
            onPressed: () {
              // TODO: Генерация предварительного счета
            },
            child: const Text('Создать первый счет'),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleTable() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildHeaderCard(),
        const SizedBox(height: 16),
        ..._invoices.map(_buildInvoiceRow),
      ],
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.property.name,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Арендатор: ${widget.agreement.tenantInfo.fullName}',
            style: TextStyle(
              color: CupertinoColors.systemGrey,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Платеж ${widget.agreement.paymentDay} числа каждого месяца',
            style: TextStyle(
              color: CupertinoColors.systemGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceRow(Invoice invoice) {
    final isCurrent = invoice.isPreliminary;
    final isFuture = invoice.periodStart.isAfter(DateTime.now());

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isCurrent ? CupertinoColors.systemBlue : Colors.transparent,
          width: isCurrent ? 2 : 0,
        ),
      ),
      child: Row(
        children: [
          // Индикатор статуса
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: _getStatusColor(invoice),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),

          // Информация о периоде
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_formatDate(invoice.periodStart)} - ${_formatDate(invoice.periodEnd)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getStatusText(invoice),
                  style: TextStyle(
                    color: _getStatusColor(invoice),
                    fontSize: 14,
                  ),
                ),
                if (invoice.isOverdue) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Просрочен на ${invoice.daysOverdue} дн.',
                    style: const TextStyle(
                      color: CupertinoColors.systemRed,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Сумма
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${invoice.totalAmount.toStringAsFixed(0)} ₽',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (invoice.paidAmount > 0) ...[
                const SizedBox(height: 2),
                Text(
                  'Оплачено: ${invoice.paidAmount.toStringAsFixed(0)} ₽',
                  style: TextStyle(
                    color: CupertinoColors.systemGreen,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(Invoice invoice) {
    if (invoice.isPaid) return CupertinoColors.systemGreen;
    if (invoice.isOverdue) return CupertinoColors.systemRed;
    if (invoice.isPreliminary) return CupertinoColors.systemBlue;
    if (invoice.isPending) return CupertinoColors.systemOrange;
    return CupertinoColors.systemGrey;
  }

  String _getStatusText(Invoice invoice) {
    if (invoice.isPaid) return 'Оплачен';
    if (invoice.isOverdue) return 'Просрочен';
    if (invoice.isPreliminary) return 'Предварительный';
    if (invoice.isPending) return 'Ожидает оплаты';
    if (invoice.isPartiallyPaid) return 'Частично оплачен';
    return invoice.status;
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}';
  }
}
