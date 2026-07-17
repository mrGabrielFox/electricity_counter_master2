// screens/rental_agreement_details_screen.dart
import 'package:flutter/cupertino.dart';
import '../model/rental_agreement.dart';
import '../model/property.dart';
import '../model/custom_user.dart';
import '../services/firebase_service.dart';
import '../widgets/telegram_safe_area.dart';

class RentalAgreementDetailsScreen extends StatefulWidget {
  final RentalAgreement agreement;
  final Property property;
  final CustomUser user;

  const RentalAgreementDetailsScreen({
    super.key,
    required this.agreement,
    required this.property,
    required this.user,
  });

  @override
  State<RentalAgreementDetailsScreen> createState() =>
      _RentalAgreementDetailsScreenState();
}

class _RentalAgreementDetailsScreenState
    extends State<RentalAgreementDetailsScreen> {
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
          middle: const Text('Детали договора'),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildStatusCard(),
              const SizedBox(height: 16),
              _buildPropertyCard(),
              const SizedBox(height: 16),
              _buildTenantCard(),
              const SizedBox(height: 16),
              _buildTermsCard(),
              const SizedBox(height: 16),
              _buildPermissionsCard(),
              if (widget.agreement.isPending) ...[
                const SizedBox(height: 16),
                _buildPendingActions(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    final (statusText, statusColor, icon) = switch (widget.agreement.status) {
      'active' => (
          'Активен',
          CupertinoColors.systemGreen,
          CupertinoIcons.checkmark_alt_circle_fill
        ),
      'pending' => (
          'Ожидает подтверждения',
          CupertinoColors.systemOrange,
          CupertinoIcons.clock_fill
        ),
      'terminated' => (
          'Расторгнут',
          CupertinoColors.systemRed,
          CupertinoIcons.xmark_circle_fill
        ),
      _ => (
          'Неизвестно',
          CupertinoColors.systemGrey,
          CupertinoIcons.question_circle_fill
        ),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: statusColor, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (widget.agreement.confirmedAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Подтвержден: ${_formatDate(widget.agreement.confirmedAt!)}',
                    style: TextStyle(
                      color: CupertinoColors.systemGrey,
                      fontSize: 14,
                    ),
                  ),
                ],
                if (widget.agreement.terminatedAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Расторгнут: ${_formatDate(widget.agreement.terminatedAt!)}',
                    style: TextStyle(
                      color: CupertinoColors.systemGrey,
                      fontSize: 14,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPropertyCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Недвижимость',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.property.name,
            style: const TextStyle(fontSize: 16),
          ),
          Text(
            widget.property.fullAddress,
            style: TextStyle(
              color: CupertinoColors.systemGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTenantCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Арендатор',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.agreement.tenantInfo.fullName,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 8),
          _buildInfoRow('Телефон', widget.agreement.tenantInfo.phone),
          if (widget.agreement.tenantInfo.email.isNotEmpty)
            _buildInfoRow('Email', widget.agreement.tenantInfo.email),
          _buildInfoRow('Паспорт', widget.agreement.tenantInfo.passportNumber),
          _buildInfoRow(
              'Кем выдан', widget.agreement.tenantInfo.passportIssuedBy),
          _buildInfoRow('Адрес регистрации',
              widget.agreement.tenantInfo.registrationAddress),
        ],
      ),
    );
  }

  Widget _buildTermsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Условия аренды',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _buildInfoRow('Стоимость',
              '${widget.agreement.rentAmount.toStringAsFixed(0)} ₽/мес'),
          _buildInfoRow('Период',
              '${_formatDate(widget.agreement.startDate)} - ${_formatDate(widget.agreement.endDate)}'),
          _buildInfoRow('День оплаты', '${widget.agreement.paymentDay} число'),
          _buildInfoRow('День подачи счетчиков',
              '${widget.agreement.meterReadingDay} число'),
          _buildInfoRow('Пеня за просрочку оплаты',
              '${(widget.agreement.latePaymentPenalty * 100).toStringAsFixed(1)}% в день'),
          _buildInfoRow('Пеня за просрочку счетчиков',
              '${(widget.agreement.lateMeterPenalty * 100).toStringAsFixed(1)}% в день'),
        ],
      ),
    );
  }

  Widget _buildPermissionsCard() {
    final enabledPermissions = widget.agreement.permissions.entries
        .where((entry) => entry.value == true)
        .map((entry) => _getPermissionDescription(entry.key))
        .toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Права доступа',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (enabledPermissions.isEmpty)
            Text(
              'Нет разрешенных действий',
              style: TextStyle(
                color: CupertinoColors.systemGrey,
              ),
            )
          else
            ...enabledPermissions.map((permission) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.checkmark_alt,
                        color: CupertinoColors.systemGreen,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(permission)),
                    ],
                  ),
                )),
        ],
      ),
    );
  }

  Widget _buildPendingActions() {
    return Column(
      children: [
        CupertinoButton.filled(
          onPressed: _sendReminder,
          child: const Text('Напомнить арендатору'),
        ),
        const SizedBox(height: 8),
        CupertinoButton(
          onPressed: _cancelAgreement,
          color: CupertinoColors.systemRed,
          child: const Text('Отменить договор'),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                color: CupertinoColors.systemGrey,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  String _getPermissionDescription(String permission) {
    return switch (permission) {
      'canViewCounters' => 'Просмотр показаний счетчиков',
      'canSubmitCounters' => 'Подача показаний счетчиков',
      'canViewInvoices' => 'Просмотр счетов на оплату',
      'canViewDocuments' => 'Просмотр документов',
      _ => permission,
    };
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  void _sendReminder() {
    // TODO: Реализовать отправку напоминания
    _showMessage('Напоминание отправлено арендатору');
  }

  void _cancelAgreement() {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Отменить договор?'),
        content:
            const Text('Вы уверены, что хотите отменить этот договор аренды?'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Нет'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Да, отменить'),
            onPressed: () async {
              Navigator.pop(context);
              await _performCancellation();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _performCancellation() async {
    try {
      await FirebaseService().deleteRentalAgreement(widget.agreement.id);
      Navigator.pop(context);
      _showMessage('Договор отменен');
    } catch (e) {
      _showError('Ошибка при отмене договора: $e');
    }
  }

  void _showMessage(String message) {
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

  void _showError(String message) {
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
