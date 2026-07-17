import 'dart:async';
import 'dart:ui';
import 'package:electricity_counter_master2/services/firebase_service.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/rental_agreement.dart';
import '../model/custom_user.dart';
import '../model/property.dart';
import '../model/background.dart';
import '../services/firebase_service.dart';
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';
import 'rental_agreement_details_screen.dart';

class RentalAgreementsScreen extends StatefulWidget {
  final CustomUser user;

  const RentalAgreementsScreen({super.key, required this.user});

  @override
  State<RentalAgreementsScreen> createState() => _RentalAgreementsScreenState();
}

class _RentalAgreementsScreenState extends State<RentalAgreementsScreen> {
  List<RentalAgreement> _agreements = [];
  List<Property> _properties = [];
  bool _isLoading = true;
  String? _errorMessage;
  int _selectedFilter = 0;

  StreamSubscription? _agreementsSubscription;
  StreamSubscription? _propertiesSubscription;

  @override
  void initState() {
    super.initState();
    _setupRealTimeSubscriptions();
  }

  void _setupRealTimeSubscriptions() {
    _agreementsSubscription = FirebaseService()
        .getUserRentalAgreementsStream(widget.user.uid)
        .listen((agreements) {
      if (mounted) {
        setState(() {
          _agreements = agreements;
          _isLoading = false;
        });
      }
    }, onError: (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Ошибка загрузки договоров: $error';
        });
      }
    });

    _propertiesSubscription = FirebaseService()
        .getUserPropertiesStream(widget.user.uid)
        .listen((properties) {
      if (mounted) {
        setState(() => _properties = properties);
      }
    }, onError: (error) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Ошибка загрузки недвижимости: $error';
        });
      }
    });
  }

  List<RentalAgreement> get _filteredAgreements {
    switch (_selectedFilter) {
      case 1:
        return _agreements.where((a) => a.isActive).toList();
      case 2:
        return _agreements.where((a) => a.isPending).toList();
      case 3:
        return _agreements.where((a) => a.isTerminated || a.isExpired).toList();
      default:
        return _agreements;
    }
  }

  Property _getProperty(String propertyId) {
    return _properties.firstWhere((p) => p.id == propertyId,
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
            ));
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
                Text('Договоры аренды', style: AppTheme.titleMedium(context)),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildFilterSegments(context),
                Expanded(child: _buildContent(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSegments(BuildContext context) {
    return Padding(
      padding: AppTheme.screenPadding,
      child: CupertinoSlidingSegmentedControl<int>(
        groupValue: _selectedFilter,
        children: {
          0: Text('Все', style: AppTheme.caption(context)),
          1: Text('Активные', style: AppTheme.caption(context)),
          2: Text('Ожидающие', style: AppTheme.caption(context)),
          3: Text('Завершенные', style: AppTheme.caption(context)),
        },
        onValueChanged: (value) {
          if (value != null) setState(() => _selectedFilter = value);
        },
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

    if (_filteredAgreements.isEmpty) {
      return _buildEmptyState(context);
    }

    return _buildAgreementsList(context);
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
            CupertinoIcons.doc_text,
            size: 64,
            color: AppTheme.textTertiary(context),
          ),
          const SizedBox(height: 16),
          Text(
            _getEmptyStateMessage(),
            style: AppTheme.bodyLarge(context).copyWith(
              color: AppTheme.textTertiary(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _getEmptyStateMessage() {
    switch (_selectedFilter) {
      case 1:
        return 'Нет активных договоров';
      case 2:
        return 'Нет ожидающих подтверждения договоров';
      case 3:
        return 'Нет завершенных договоров';
      default:
        return 'У вас пока нет договоров аренды';
    }
  }

  Widget _buildAgreementsList(BuildContext context) {
    return ListView.builder(
      padding: AppTheme.screenPadding,
      itemCount: _filteredAgreements.length,
      itemBuilder: (context, index) {
        final agreement = _filteredAgreements[index];
        final property = _getProperty(agreement.propertyId);
        return _buildAgreementCard(context, agreement, property);
      },
    );
  }

  Widget _buildAgreementCard(
      BuildContext context, RentalAgreement agreement, Property property) {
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
                      _buildStatusIcon(agreement.status),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              property.name,
                              style: AppTheme.titleSmall(context),
                            ),
                            Text(
                              agreement.tenantInfo.fullName,
                              style: AppTheme.bodyMedium(context),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  '${agreement.rentAmount.toStringAsFixed(0)} ₽/мес',
                                  style: AppTheme.bodyMedium(context).copyWith(
                                    color: AppTheme.successColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${_formatDate(agreement.startDate)} - ${_formatDate(agreement.endDate)}',
                                  style: AppTheme.caption(context),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      _buildStatusBadge(agreement.status),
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
                        icon: CupertinoIcons.eye,
                        text: 'Подробнее',
                        onTap: () => _viewAgreementDetails(agreement, property),
                      ),
                      if (agreement.isPending)
                        _buildActionButton(
                          context: context,
                          icon: CupertinoIcons.pencil,
                          text: 'Редактировать',
                          onTap: () => _editAgreement(agreement),
                        ),
                      if (agreement.isActive)
                        _buildActionButton(
                          context: context,
                          icon: CupertinoIcons.xmark,
                          text: 'Расторгнуть',
                          onTap: () => _terminateAgreement(agreement),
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

  Widget _buildStatusIcon(String status) {
    final (icon, color) = switch (status) {
      'active' => (
          CupertinoIcons.checkmark_alt_circle_fill,
          AppTheme.successColor
        ),
      'pending' => (CupertinoIcons.clock_fill, AppTheme.warningColor),
      'terminated' => (CupertinoIcons.xmark_circle_fill, AppTheme.errorColor),
      _ => (CupertinoIcons.doc_fill, CupertinoColors.systemGrey),
    };

    return Icon(icon, color: color, size: AppTheme.iconSizeLarge);
  }

  Widget _buildStatusBadge(String status) {
    final (text, color) = switch (status) {
      'active' => ('Активен', AppTheme.successColor),
      'pending' => ('Ожидание', AppTheme.warningColor),
      'terminated' => ('Расторгнут', AppTheme.errorColor),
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

  void _viewAgreementDetails(RentalAgreement agreement, Property property) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: RentalAgreementDetailsScreen(
            agreement: agreement,
            property: property,
            user: widget.user,
          ),
        ),
      ),
    );
  }

  void _editAgreement(RentalAgreement agreement) {
    _showMessage(context, 'Редактирование договора в разработке');
  }

  void _terminateAgreement(RentalAgreement agreement) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title:
            Text('Расторгнуть договор?', style: AppTheme.titleMedium(context)),
        content:
            const Text('Вы уверены, что хотите расторгнуть договор аренды?'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Отмена'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Расторгнуть'),
            onPressed: () async {
              Navigator.pop(context);
              await _performTermination(agreement);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _performTermination(RentalAgreement agreement) async {
    try {
      setState(() => _isLoading = true);
      await FirebaseService().terminateRentalAgreement(agreement.id);
      _showMessage(context, 'Договор успешно расторгнут и перемещен в историю');
    } catch (e) {
      _showError(context, 'Ошибка расторжения договора: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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

  @override
  void dispose() {
    _agreementsSubscription?.cancel();
    _propertiesSubscription?.cancel();
    super.dispose();
  }
}
