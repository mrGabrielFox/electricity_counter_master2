import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/notification_model.dart';
import '../model/custom_user.dart';
import '../model/background.dart';
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';

class NotificationsScreen extends StatefulWidget {
  final CustomUser user;

  const NotificationsScreen({super.key, required this.user});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationService _notificationService = NotificationService();
  List<AppNotification> _notifications = [];

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  void _loadNotifications() {
    setState(() {});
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
              onPressed: () => Navigator.pop(context),
              child: Text('Назад', style: AppTheme.bodyLarge(context)),
            ),
            middle: Text('Уведомления', style: AppTheme.titleMedium(context)),
            trailing: _notifications.isNotEmpty
                ? CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _markAllAsRead,
                    child: Text('Прочитать все',
                        style: AppTheme.bodyLarge(context)),
                  )
                : null,
          ),
          child: SafeArea(
            child: StreamBuilder<List<AppNotification>>(
              stream:
                  _notificationService.getUserNotifications(widget.user.uid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _buildErrorState(context, snapshot.error.toString());
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CupertinoActivityIndicator());
                }

                final notifications = snapshot.data ?? [];
                _notifications = notifications;

                if (notifications.isEmpty) {
                  return _buildEmptyState(context);
                }

                return _buildNotificationsList(context, notifications);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String error) {
    return Center(
      child: Padding(
        padding: AppTheme.screenPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.exclamationmark_triangle,
              size: 64,
              color: AppTheme.errorColor,
            ),
            const SizedBox(height: 16),
            Text(
              'Ошибка загрузки уведомлений: $error',
              style: AppTheme.bodyLarge(context),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            CupertinoButton.filled(
              onPressed: _loadNotifications,
              child: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            CupertinoIcons.bell,
            size: 64,
            color: AppTheme.textTertiary(context),
          ),
          const SizedBox(height: 16),
          Text(
            'Нет уведомлений',
            style: AppTheme.bodyLarge(context).copyWith(
              color: AppTheme.textTertiary(context),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Здесь будут появляться важные уведомления',
            style: AppTheme.bodyMedium(context).copyWith(
              color: AppTheme.textTertiary(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationsList(
      BuildContext context, List<AppNotification> notifications) {
    return ListView.builder(
      padding: AppTheme.screenPadding,
      itemCount: notifications.length,
      itemBuilder: (context, index) {
        final notification = notifications[index];
        return _buildNotificationCard(context, notification);
      },
    );
  }

  Widget _buildNotificationCard(
      BuildContext context, AppNotification notification) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            decoration: AppTheme.notificationDecoration(context,
                isUnread: !notification.isRead),
            child: Column(
              children: [
                Padding(
                  padding: AppTheme.cardPadding,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildNotificationIcon(notification.type),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              notification.title,
                              style: AppTheme.titleSmall(context).copyWith(
                                color: !notification.isRead
                                    ? AppTheme.infoColor
                                    : AppTheme.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              notification.message,
                              style: AppTheme.bodyMedium(context),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _formatTime(notification.timestamp),
                              style: AppTheme.caption(context),
                            ),
                          ],
                        ),
                      ),
                      if (!notification.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppTheme.infoColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
                if (notification.actionType != null) ...[
                  Container(
                    height: 1,
                    color: AppTheme.systemGrey5(context),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        if (notification.actionType ==
                            AppNotification.actionViewInvoice)
                          _buildActionButton(
                            context: context,
                            text: 'Посмотреть счет',
                            onTap: () => _handleAction(notification),
                          ),
                        if (notification.actionType ==
                            AppNotification.actionSubmitReadings)
                          _buildActionButton(
                            context: context,
                            text: 'Подать показания',
                            onTap: () => _handleAction(notification),
                          ),
                        if (notification.actionType ==
                            AppNotification.actionViewAgreement)
                          _buildActionButton(
                            context: context,
                            text: 'Посмотреть договор',
                            onTap: () => _handleAction(notification),
                          ),
                        _buildActionButton(
                          context: context,
                          text: 'Прочитано',
                          onTap: () => _markAsRead(notification.id),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationIcon(String type) {
    final (icon, color) = switch (type) {
      AppNotification.counterReminder => (
          CupertinoIcons.barcode,
          AppTheme.warningColor
        ),
      AppNotification.paymentReminder => (
          CupertinoIcons.money_dollar,
          AppTheme.successColor
        ),
      AppNotification.paymentOverdue => (
          CupertinoIcons.exclamationmark_triangle,
          AppTheme.errorColor
        ),
      AppNotification.invoiceCreated => (
          CupertinoIcons.doc_text,
          AppTheme.infoColor
        ),
      AppNotification.invoicePaid => (
          CupertinoIcons.checkmark_alt,
          AppTheme.successColor
        ),
      AppNotification.invitationReceived => (
          CupertinoIcons.person_2,
          AppTheme.accentColor
        ),
      AppNotification.agreementConfirmed => (
          CupertinoIcons.checkmark_seal,
          AppTheme.successColor
        ),
      AppNotification.agreementTerminated => (
          CupertinoIcons.xmark_seal,
          AppTheme.errorColor
        ),
      _ => (CupertinoIcons.bell, CupertinoColors.systemGrey),
    };

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: AppTheme.iconSizeMedium),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required String text,
    required VoidCallback onTap,
  }) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Text(
        text,
        style: AppTheme.caption(context).copyWith(
          color: AppTheme.infoColor,
        ),
      ),
    );
  }

  void _handleAction(AppNotification notification) {
    _markAsRead(notification.id);

    switch (notification.actionType) {
      case AppNotification.actionViewInvoice:
        break;
      case AppNotification.actionSubmitReadings:
        break;
      case AppNotification.actionViewAgreement:
        break;
    }
  }

  Future<void> _markAsRead(String notificationId) async {
    await _notificationService.markAsRead(notificationId);
  }

  Future<void> _markAllAsRead() async {
    await _notificationService.markAllAsRead(widget.user.uid);
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) return 'Только что';
    if (difference.inMinutes < 60) return '${difference.inMinutes} мин назад';
    if (difference.inHours < 24) return '${difference.inHours} ч назад';
    if (difference.inDays < 7) return '${difference.inDays} дн назад';

    return '${timestamp.day.toString().padLeft(2, '0')}.${timestamp.month.toString().padLeft(2, '0')}.${timestamp.year}';
  }
}
