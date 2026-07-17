// screens/analytics_dashboard.dart
import 'dart:async';

import 'package:electricity_counter_master2/model/notification_model.dart';
import 'package:electricity_counter_master2/screens/notifications_screen.dart';
import 'package:flutter/cupertino.dart';
import '../model/custom_user.dart';
import '../model/property.dart';
import '../model/invoice.dart';
import '../model/rental_agreement.dart';
import '../model/meter.dart';
import '../services/firebase_service.dart';
import '../widgets/telegram_safe_area.dart';

class AnalyticsDashboard extends StatefulWidget {
  final CustomUser user;

  const AnalyticsDashboard({super.key, required this.user});

  @override
  State<AnalyticsDashboard> createState() => _AnalyticsDashboardState();
}

class _AnalyticsDashboardState extends State<AnalyticsDashboard> {
  final FirebaseService _firebaseService = FirebaseService();
  final NotificationService _notificationService = NotificationService();

  List<Property> _properties = [];
  List<Invoice> _invoices = [];
  List<RentalAgreement> _agreements = [];
  List<Meter> _allMeters = [];
  int _unreadNotifications = 0;

  bool _isLoading = true;
  String? _errorMessage;

  StreamSubscription? _propertiesSubscription;
  StreamSubscription? _invoicesSubscription;
  StreamSubscription? _agreementsSubscription;

  @override
  void initState() {
    super.initState();
    _setupRealTimeSubscriptions();
  }

  void _setupRealTimeSubscriptions() {
    _propertiesSubscription = FirebaseService()
        .getUserPropertiesStream(widget.user.uid)
        .listen((properties) {
      if (mounted) {
        setState(() => _properties = properties);
        _subscribeToMeters(properties);
      }
    });

    _invoicesSubscription = FirebaseService()
        .getUserInvoicesStream(widget.user.uid)
        .listen((invoices) {
      if (mounted) setState(() => _invoices = invoices);
    });

    _agreementsSubscription = FirebaseService()
        .getUserRentalAgreementsStream(widget.user.uid)
        .listen((agreements) {
      if (mounted) setState(() => _agreements = agreements);
    });
  }

  void _subscribeToMeters(List<Property> properties) {
    // Сложная логика подписки на все счетчики всех недвижимостей
    // Можно упростить и убрать real-time для счетчиков в аналитике
    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _propertiesSubscription?.cancel();
    _invoicesSubscription?.cancel();
    _agreementsSubscription?.cancel();
    super.dispose();
  }

  // Аналитика
  double get _totalMonthlyIncome {
    final activeAgreements = _agreements.where((a) => a.isActive);
    return activeAgreements.fold(0, (sum, a) => sum + a.rentAmount);
  }

  double get _totalPendingPayments {
    final pendingInvoices =
        _invoices.where((i) => i.isPending || i.isPartiallyPaid);
    return pendingInvoices.fold(0, (sum, i) => sum + i.remainingAmount);
  }

  double get _totalOverduePayments {
    final overdueInvoices = _invoices.where((i) => i.isOverdue);
    return overdueInvoices.fold(0, (sum, i) => sum + i.remainingAmount);
  }

  int get _activePropertiesCount {
    return _agreements.where((a) => a.isActive).length;
  }

  int get _vacantPropertiesCount {
    return _properties.length - _activePropertiesCount;
  }

  int get _metersDueForReading {
    final now = DateTime.now();
    return _allMeters.where((m) {
      final daysSinceLastReading =
          now.difference(m.lastReadingDate ?? m.installationDate).inDays;
      return daysSinceLastReading >= 30; // Счетчики для подачи показаний
    }).length;
  }

  List<Invoice> get _recentInvoices {
    return _invoices.take(5).toList();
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
          middle: const Text('Аналитика'),
          trailing: StreamBuilder<int>(
            stream: _notificationService.getUnreadCount(widget.user.uid),
            builder: (context, snapshot) {
              _unreadNotifications = snapshot.data ?? 0;
              return _unreadNotifications > 0
                  ? Badge(
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        child: const Icon(CupertinoIcons.bell),
                        onPressed: () => _openNotifications(),
                      ),
                    )
                  : CupertinoButton(
                      padding: EdgeInsets.zero,
                      child: const Icon(CupertinoIcons.bell),
                      onPressed: () => _openNotifications(),
                    );
            },
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CupertinoActivityIndicator())
              : _errorMessage != null
                  ? _buildErrorState()
                  : _buildDashboard(),
        ),
      ),
    );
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
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildStatsGrid(),
        const SizedBox(height: 20),
        _buildQuickActions(),
        const SizedBox(height: 20),
        _buildRecentInvoices(),
        const SizedBox(height: 20),
        _buildPropertiesOverview(),
      ],
    );
  }

  Widget _buildStatsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: [
        _buildStatCard(
          title: 'Ежемесячный доход',
          value: '${_totalMonthlyIncome.toStringAsFixed(0)} ₽',
          icon: CupertinoIcons.money_dollar,
          color: CupertinoColors.systemGreen,
        ),
        _buildStatCard(
          title: 'Ожидает оплаты',
          value: '${_totalPendingPayments.toStringAsFixed(0)} ₽',
          icon: CupertinoIcons.clock,
          color: CupertinoColors.systemOrange,
        ),
        _buildStatCard(
          title: 'Просрочено',
          value: '${_totalOverduePayments.toStringAsFixed(0)} ₽',
          icon: CupertinoIcons.exclamationmark_triangle,
          color: CupertinoColors.systemRed,
        ),
        _buildStatCard(
          title: 'Активных объектов',
          value: '$_activePropertiesCount',
          subtitle: 'Свободно: $_vacantPropertiesCount',
          icon: CupertinoIcons.house,
          color: CupertinoColors.systemBlue,
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              if (_unreadNotifications > 0 && title == 'Уведомления')
                Badge(
                  child: const SizedBox(width: 8, height: 8),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: CupertinoColors.systemGrey,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: CupertinoColors.systemGrey2,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Быстрые действия',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [
            _buildQuickAction(
              icon: CupertinoIcons.plus,
              title: 'Добавить недвижимость',
              onTap: () => _showCreatePropertyModal(),
            ),
            _buildQuickAction(
              icon: CupertinoIcons.money_dollar,
              title: 'Создать счет',
              onTap: () => _showCreateInvoiceModal(),
            ),
            _buildQuickAction(
              icon: CupertinoIcons.person_2,
              title: 'Сдать в аренду',
              onTap: () => _showCreateAgreementModal(),
            ),
            _buildQuickAction(
              icon: CupertinoIcons.barcode,
              title: 'Счетчики',
              onTap: () => _openMetersScreen(),
            ),
            _buildQuickAction(
              icon: CupertinoIcons.doc_text,
              title: 'Договоры',
              onTap: () => _openAgreementsScreen(),
            ),
            _buildQuickAction(
              icon: CupertinoIcons.chart_bar,
              title: 'Отчеты',
              onTap: () => _showReports(),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return CupertinoButton(
      onPressed: onTap,
      padding: EdgeInsets.zero,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: CupertinoColors.secondarySystemBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24, color: CupertinoColors.systemBlue),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentInvoices() {
    if (_recentInvoices.isEmpty) {
      return const SizedBox();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Последние счета',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        ..._recentInvoices.map((invoice) => _buildInvoiceItem(invoice)),
      ],
    );
  }

  Widget _buildInvoiceItem(Invoice invoice) {
    final property = _properties.firstWhere(
      (p) => p.id == invoice.propertyId,
      orElse: () => Property(
        id: '',
        name: 'Неизвестно',
        city: '',
        street: '',
        house: '',
        apartment: '',
        rentPrice: 0,
        paymentDay: 1,
        imageUrls: [],
        ownerId: '',
        invitedTenants: [],
        status: 'свободно',
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: invoice.isOverdue
                  ? CupertinoColors.systemRed
                  : invoice.isPaid
                      ? CupertinoColors.systemGreen
                      : CupertinoColors.systemOrange,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  property.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${invoice.totalAmount.toStringAsFixed(0)} ₽ • ${_formatDate(invoice.periodStart)}',
                  style: TextStyle(
                    color: CupertinoColors.systemGrey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            _getInvoiceStatusText(invoice),
            style: TextStyle(
              color: _getInvoiceStatusColor(invoice),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPropertiesOverview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Обзор недвижимости',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CupertinoColors.secondarySystemBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _buildPropertyStat(
                  'Всего объектов', _properties.length.toString()),
              const SizedBox(height: 8),
              _buildPropertyStat(
                  'Сдано в аренду', _activePropertiesCount.toString()),
              const SizedBox(height: 8),
              _buildPropertyStat('Свободно', _vacantPropertiesCount.toString()),
              const SizedBox(height: 8),
              _buildPropertyStat(
                  'Счетчиков для подачи', _metersDueForReading.toString()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPropertyStat(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  String _getInvoiceStatusText(Invoice invoice) {
    return switch (invoice.status) {
      'paid' => 'Оплачен',
      'pending' when invoice.isOverdue => 'Просрочен',
      'pending' => 'Ожидает',
      'partially_paid' => 'Частично',
      _ => invoice.status,
    };
  }

  Color _getInvoiceStatusColor(Invoice invoice) {
    return switch (invoice.status) {
      'paid' => CupertinoColors.systemGreen,
      'pending' when invoice.isOverdue => CupertinoColors.systemRed,
      'pending' => CupertinoColors.systemOrange,
      'partially_paid' => CupertinoColors.systemYellow,
      _ => CupertinoColors.systemGrey,
    };
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}';
  }

  void _openNotifications() {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: NotificationsScreen(user: widget.user),
        ),
      ),
    );
  }

  void _showCreatePropertyModal() {
    // TODO: Реализовать открытие модалки создания недвижимости
  }

  void _showCreateInvoiceModal() {
    // TODO: Реализовать открытие модалки создания счета
  }

  void _showCreateAgreementModal() {
    // TODO: Реализовать открытие модалки создания договора
  }

  void _openMetersScreen() {
    // TODO: Реализовать навигацию к счетчикам
  }

  void _openAgreementsScreen() {
    // TODO: Реализовать навигацию к договорам
  }

  void _showReports() {
    // TODO: Реализовать показ отчетов
  }
}

// Вспомогательный виджет для бейджа
class Badge extends StatelessWidget {
  final Widget child;
  final String? count;

  const Badge({super.key, required this.child, this.count});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -4,
          right: -4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: const BoxDecoration(
              color: CupertinoColors.systemRed,
              shape: BoxShape.circle,
            ),
            child: count != null
                ? Text(
                    count!,
                    style: const TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : const SizedBox(width: 8, height: 8),
          ),
        ),
      ],
    );
  }
}
