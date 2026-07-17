import 'dart:async';

import 'package:electricity_counter_master2/services/firebase_service.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/service.dart';
import '../model/property.dart';
import '../model/custom_user.dart';
import '../model/background.dart';
import '../services/firebase_service.dart';
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';
import 'create_service_modal.dart';

class ServicesScreen extends StatefulWidget {
  final CustomUser user;
  final List<Property> properties;

  const ServicesScreen({
    super.key,
    required this.user,
    required this.properties,
  });

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  // ДОБАВЛЯЕМ ОБЪЯВЛЕНИЯ ПЕРЕМЕННЫХ
  List<Service> _services = [];
  bool _isLoading = true;

  Property get _selectedProperty => widget.properties.first;
  StreamSubscription? _servicesSubscription;

  @override
  void initState() {
    super.initState();
    _subscribeToServices();
  }

  void _subscribeToServices() {
    _servicesSubscription = FirebaseService()
        .getPropertyServicesStream(_selectedProperty.id)
        .listen((services) {
      if (mounted) {
        setState(() {
          _services = services;
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _servicesSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ДОБАВЛЯЕМ ПОЛУЧЕНИЕ themeProvider
    final themeProvider = Provider.of<ThemeProvider>(context);

    return TelegramSafeArea(
      child: Background(
        isDarkTheme: themeProvider.isDarkTheme,
        child: CupertinoPageScaffold(
          navigationBar: CupertinoNavigationBar(
            leading: CupertinoButton(
              padding: EdgeInsets.zero,
              child: Text('Назад', style: AppTheme.bodyLarge(context)),
              onPressed: () => Navigator.pop(context),
            ),
            middle: Text('Услуги - ${_selectedProperty.name}',
                style: AppTheme.titleMedium(context)),
            trailing: CupertinoButton(
              padding: EdgeInsets.zero,
              child: Icon(CupertinoIcons.plus, size: AppTheme.iconSizeLarge),
              onPressed: () => _showCreateServiceModal(context),
            ),
          ),
          child: SafeArea(
            child: _buildContent(context),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CupertinoActivityIndicator());
    }

    if (_services.isEmpty) {
      return _buildEmptyState(context);
    }

    return _buildServicesList(context);
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            CupertinoIcons.wrench,
            size: 64,
            color: AppTheme.textTertiary(context),
          ),
          const SizedBox(height: 16),
          Text(
            'Нет услуг для выбранной недвижимости',
            style: AppTheme.bodyLarge(context).copyWith(
              color: AppTheme.textTertiary(context),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          CupertinoButton.filled(
            onPressed: () => _showCreateServiceModal(context),
            child: const Text('Создать услугу'),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesList(BuildContext context) {
    return ListView.builder(
      padding: AppTheme.screenPadding,
      itemCount: _services.length,
      itemBuilder: (context, index) {
        final service = _services[index];
        return _buildServiceCard(context, service);
      },
    );
  }

  Widget _buildServiceCard(BuildContext context, Service service) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppTheme.glassCardDecoration(context),
      child: Column(
        children: [
          Padding(
            padding: AppTheme.cardPadding,
            child: Row(
              children: [
                _buildServiceIcon(service.type),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.name,
                        style: AppTheme.titleSmall(context),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        service.description,
                        style: AppTheme.bodyMedium(context),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: service.isMonthly
                                  ? AppTheme.infoColor.withOpacity(0.2)
                                  : AppTheme.successColor.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              service.type.label,
                              style: AppTheme.caption(context).copyWith(
                                color: service.isMonthly
                                    ? AppTheme.infoColor
                                    : AppTheme.successColor,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${service.amount.toStringAsFixed(0)} ₽',
                            style: AppTheme.titleSmall(context).copyWith(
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
          Container(
            height: 1,
            color: AppTheme.systemGrey5(context),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildActionButton(
                  context: context,
                  icon: CupertinoIcons.info,
                  text: 'Подробнее',
                  onTap: () => _showServiceDetails(context, service),
                ),
                _buildActionButton(
                  context: context,
                  icon: CupertinoIcons.pencil,
                  text: 'Редактировать',
                  onTap: () => _editService(context, service),
                ),
                _buildActionButton(
                  context: context,
                  icon: CupertinoIcons.trash,
                  text: 'Удалить',
                  onTap: () => _deleteService(context, service),
                  isDestructive: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceIcon(ServiceType type) {
    return Icon(
      type == ServiceType.monthly ? CupertinoIcons.clock : CupertinoIcons.star,
      size: AppTheme.iconSizeLarge,
      color: type == ServiceType.monthly
          ? AppTheme.infoColor
          : AppTheme.successColor,
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required IconData icon,
    required String text,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? AppTheme.errorColor : AppTheme.infoColor;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Column(
        children: [
          Icon(icon, color: color, size: AppTheme.iconSizeMedium),
          const SizedBox(height: 4),
          Text(
            text,
            style: AppTheme.caption(context).copyWith(color: color),
          ),
        ],
      ),
    );
  }

  void _showCreateServiceModal(BuildContext context) {
    // Убираем проверку на null, так как _selectedProperty всегда есть
    showCupertinoModalPopup(
      context: context,
      builder: (context) => TelegramSafeArea(
        enableBottom: true,
        child: CreateServiceModal(
          user: widget.user,
          property: _selectedProperty,
          onServiceCreated: () {
            Navigator.pop(context);
            _showMessage(context, 'Услуга создана');
          },
        ),
      ),
    );
  }

  void _editService(BuildContext context, Service service) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => TelegramSafeArea(
        enableBottom: true,
        child: CreateServiceModal(
          user: widget.user,
          property: _selectedProperty, // используем текущую недвижимость
          service: service,
          onServiceCreated: () {
            Navigator.pop(context);
            _showMessage(context, 'Услуга обновлена');
          },
        ),
      ),
    );
  }

  void _deleteService(BuildContext context, Service service) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text('Удалить услугу?', style: AppTheme.titleMedium(context)),
        content:
            Text('Вы уверены, что хотите удалить услугу "${service.name}"?'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Отмена'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Удалить'),
            onPressed: () async {
              Navigator.pop(context);
              try {
                await FirebaseService().deleteService(service.id);
                _showMessage(context, 'Услуга удалена');
              } catch (e) {
                _showError(context, 'Ошибка удаления: $e');
              }
            },
          ),
        ],
      ),
    );
  }

  void _showServiceDetails(BuildContext context, Service service) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(service.name, style: AppTheme.titleMedium(context)),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            _buildDetailRow('Тип:', service.type.label),
            _buildDetailRow(
                'Стоимость:', '${service.amount.toStringAsFixed(0)} ₽'),
            _buildDetailRow('Описание:', service.description),
            _buildDetailRow('Недвижимость:', _selectedProperty.name),
            _buildDetailRow('Создана:', _formatDate(service.createdAt)),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Закрыть'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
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
