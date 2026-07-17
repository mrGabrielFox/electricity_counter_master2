import 'dart:async';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/rental_agreement.dart';
import '../model/custom_user.dart';
import '../model/background.dart';
import '../services/firebase_service.dart';
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';

class TenantInvitationsScreen extends StatefulWidget {
  final CustomUser user;

  const TenantInvitationsScreen({super.key, required this.user});

  @override
  State<TenantInvitationsScreen> createState() =>
      _TenantInvitationsScreenState();
}

class _TenantInvitationsScreenState extends State<TenantInvitationsScreen> {
  List<RentalAgreement> _invitations = [];
  bool _isLoading = true;
  String? _errorMessage;

  StreamSubscription? _invitationsSubscription;

  @override
  void initState() {
    super.initState();
    _setupInvitationsStream();
  }

  void _setupInvitationsStream() {
    _invitationsSubscription = FirebaseService()
        .getPendingRentalAgreementsStream()
        .listen((allPending) {
      final userInvitations = allPending
          .where((agreement) =>
              agreement.tenantInfo.email == widget.user.email ||
              agreement.tenantInfo.phone == widget.user.phone)
          .toList();

      if (mounted) {
        setState(() {
          _invitations = userInvitations;
          _isLoading = false;
        });
      }
    }, onError: (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Ошибка загрузки приглашений: $error';
        });
      }
    });
  }

  @override
  void dispose() {
    _invitationsSubscription?.cancel();
    super.dispose();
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
              child: Text('Назад', style: AppTheme.bodyLarge(context)),
              onPressed: () => Navigator.pop(context),
            ),
            middle:
                Text('Мои приглашения', style: AppTheme.titleMedium(context)),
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

    if (_errorMessage != null) {
      return _buildErrorState(context);
    }

    if (_invitations.isEmpty) {
      return _buildEmptyState(context);
    }

    return _buildInvitationsList(context);
  }

  Widget _buildErrorState(BuildContext context) {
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
              _errorMessage!,
              style: AppTheme.bodyLarge(context),
              textAlign: TextAlign.center,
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
            CupertinoIcons.mail,
            size: 64,
            color: AppTheme.textTertiary(context),
          ),
          const SizedBox(height: 16),
          Text(
            'У вас нет приглашений',
            style: AppTheme.bodyLarge(context).copyWith(
              color: AppTheme.textTertiary(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildInvitationsList(BuildContext context) {
    return ListView.builder(
      padding: AppTheme.screenPadding,
      itemCount: _invitations.length,
      itemBuilder: (context, index) {
        final invitation = _invitations[index];
        return _buildInvitationCard(context, invitation);
      },
    );
  }

  Widget _buildInvitationCard(
      BuildContext context, RentalAgreement invitation) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            decoration: AppTheme.glassCardWithBlur(context),
            child: Column(
              children: [
                Padding(
                  padding: AppTheme.cardPadding,
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.house_fill,
                        color: AppTheme.infoColor,
                        size: AppTheme.iconSizeLarge,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Приглашение в аренду',
                              style: AppTheme.titleSmall(context),
                            ),
                            Text(
                              invitation.tenantInfo.fullName,
                              style: AppTheme.bodyMedium(context),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  '${invitation.rentAmount.toStringAsFixed(0)} ₽/мес',
                                  style: AppTheme.bodyMedium(context).copyWith(
                                    color: AppTheme.successColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${_formatDate(invitation.startDate)} - ${_formatDate(invitation.endDate)}',
                                  style: AppTheme.caption(context),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      _buildStatusBadge(invitation.status),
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
                        icon: CupertinoIcons.checkmark_alt,
                        text: 'Принять',
                        onTap: () => _acceptInvitation(invitation),
                      ),
                      _buildActionButton(
                        context: context,
                        icon: CupertinoIcons.xmark,
                        text: 'Отклонить',
                        onTap: () => _rejectInvitation(invitation),
                        isDestructive: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final (text, color) = switch (status) {
      'pending' => ('Ожидание', AppTheme.warningColor),
      _ => ('Неизвестно', CupertinoColors.systemGrey),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: AppTheme.statusBadgeDecoration(color),
      child: Text(
        text,
        style: AppTheme.statusBadgeTextStyle(color).copyWith(color: color),
      ),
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

  void _acceptInvitation(RentalAgreement invitation) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title:
            Text('Принять приглашение?', style: AppTheme.titleMedium(context)),
        content: const Text(
            'Вы уверены, что хотите принять это приглашение в аренду?'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Отмена'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            child: const Text('Принять'),
            onPressed: () async {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void _rejectInvitation(RentalAgreement invitation) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text('Отклонить приглашение?',
            style: AppTheme.titleMedium(context)),
        content:
            const Text('Вы уверены, что хотите отклонить это приглашение?'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Отмена'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Отклонить'),
            onPressed: () async {
              Navigator.pop(context);
            },
          ),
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
