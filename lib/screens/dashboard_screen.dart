import 'dart:async';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:electricity_counter_master2/main.dart';
import 'package:electricity_counter_master2/screens/analytics_dashboard.dart';
import 'package:electricity_counter_master2/screens/billing_test_screen.dart';
import 'package:electricity_counter_master2/screens/create_rental_agreement_screen.dart';
import 'package:electricity_counter_master2/screens/edit_property_screen.dart';
import 'package:electricity_counter_master2/screens/invoices_screen.dart';
import 'package:electricity_counter_master2/screens/property_meters_screen.dart';
import 'package:electricity_counter_master2/screens/rental_agreements_screen.dart';
import 'package:electricity_counter_master2/screens/rental_agreement_details_screen.dart';
import 'package:electricity_counter_master2/screens/services_screen.dart';
import 'package:electricity_counter_master2/services/state_manager.dart';
import 'package:electricity_counter_master2/services/theme_provider.dart';
import 'package:electricity_counter_master2/theme/app_theme.dart';
import 'package:electricity_counter_master2/theme/theme_selector.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../model/property.dart';
import '../model/custom_user.dart';
import '../model/rental_agreement.dart';
import '../services/firebase_service.dart';
import '../services/telegram_service.dart';
import '../widgets/telegram_safe_area.dart';
import 'create_property_modal.dart';

class DashboardScreen extends StatefulWidget {
  final CustomUser user;

  const DashboardScreen({super.key, required this.user});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Property> _userProperties = [];
  List<Property> _rentedProperties = [];
  List<RentalAgreement> _pendingInvitations = [];

  bool _isLoadingUserProperties = true;
  bool _isLoadingRentedProperties = true;
  bool _isLoadingInvitations = true;

  bool _showMoreMenu = false;

  String? _errorMessage;
  double _navBarHeight = 0;
  final ScrollController _scrollController = ScrollController();

  StreamSubscription? _propertiesSubscription;
  StreamSubscription? _rentedPropertiesSubscription;
  StreamSubscription? _invitationsSubscription;

  @override
  void initState() {
    super.initState();
    _setupRealTimeSubscriptions();
    _scrollController.addListener(_handleScroll);

    if (TelegramService.isTelegramWebApp) {
      Future.delayed(Duration(milliseconds: 100), _setupTelegramIntegration);
    }
  }

  void _setupRealTimeSubscriptions() {
    // Подписка на свою недвижимость
    _propertiesSubscription = FirebaseService()
        .getUserPropertiesStream(widget.user.uid)
        .listen((properties) {
      if (mounted) {
        setState(() {
          _userProperties = properties;
          _isLoadingUserProperties = false;
        });
        _checkAllDataLoaded();
      }
    }, onError: (error) {
      if (mounted) {
        setState(() {
          _isLoadingUserProperties = false;
          _errorMessage = 'Ошибка загрузки недвижимости: $error';
        });
      }
    });

    // Подписка на арендованную недвижимость
    _rentedPropertiesSubscription = FirebaseService()
        .getTenantRentalAgreementsStream(widget.user.uid)
        .listen((agreements) async {
      final activeAgreements = agreements.where((a) => a.isActive).toList();

      if (activeAgreements.isEmpty) {
        if (mounted) {
          setState(() {
            _rentedProperties = [];
            _isLoadingRentedProperties = false;
          });
          _checkAllDataLoaded();
        }
        return;
      }

      final List<Property> rentedProperties = [];
      for (final agreement in activeAgreements) {
        try {
          final property = await _getPropertyById(agreement.propertyId);
          if (property != null) rentedProperties.add(property);
        } catch (e) {
          print('Ошибка загрузки недвижимости ${agreement.propertyId}: $e');
        }
      }

      if (mounted) {
        setState(() {
          _rentedProperties = rentedProperties;
          _isLoadingRentedProperties = false;
        });
        _checkAllDataLoaded();
      }
    }, onError: (error) {
      if (mounted) {
        setState(() {
          _isLoadingRentedProperties = false;
          _errorMessage = 'Ошибка загрузки договоров аренды: $error';
        });
      }
    });

    // Подписка на приглашения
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
          _pendingInvitations = userInvitations;
          _isLoadingInvitations = false;
        });
        _checkAllDataLoaded();
      }
    }, onError: (error) {
      if (mounted) {
        setState(() {
          _isLoadingInvitations = false;
          _errorMessage = 'Ошибка загрузки приглашений: $error';
        });
      }
    });
  }

  void _checkAllDataLoaded() {
    if (!_isLoadingUserProperties &&
        !_isLoadingRentedProperties &&
        !_isLoadingInvitations) {
      print('🎯 Все данные загружены!');
    }
  }

  Future<Property?> _getPropertyById(String propertyId) async {
    try {
      final propertyDoc = await FirebaseFirestore.instance
          .collection('properties')
          .doc(propertyId)
          .get();
      if (propertyDoc.exists) return Property.fromMap(propertyDoc.data()!);
      return null;
    } catch (e) {
      print('Ошибка получения недвижимости $propertyId: $e');
      return null;
    }
  }

  void _setupTelegramIntegration() {
    try {
      TelegramService.enableClosingConfirmation();
    } catch (e) {
      print('Error setting up Telegram integration: $e');
    }
  }

  void _handleScroll() {
    // Закрываем меню при скролле
    if (_showMoreMenu) {}
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _propertiesSubscription?.cancel();
    _rentedPropertiesSubscription?.cancel();
    _invitationsSubscription?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTelegram = TelegramService.isTelegramWebApp;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Основной контент
          Container(
            margin: EdgeInsets.only(top: _navBarHeight),
            child: _buildContent(context),
          ),

          // Навбар с эффектом стекла
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildGlassNavBar(context, isTelegram),
          ),
        ],
      ),
    );
  }

  // Widget _buildContent(BuildContext context) {
  //   if (_isLoadingUserProperties ||
  //       _isLoadingRentedProperties ||
  //       _isLoadingInvitations) {
  //     return _buildLoadingState(context);
  //   }

  //   if (_errorMessage != null) {
  //     return _buildErrorState(context);
  //   }

  //   return _buildDashboardContent(context);
  // }

  Widget _buildContent(BuildContext context) {
    return GestureDetector(
      child: _buildContentWidget(context),
    );
  }

  Widget _buildContentWidget(BuildContext context) {
    if (_isLoadingUserProperties ||
        _isLoadingRentedProperties ||
        _isLoadingInvitations) {
      return _buildLoadingState(context);
    }

    if (_errorMessage != null) {
      return _buildErrorState(context);
    }

    return _buildDashboardContent(context);
  }

  Widget _buildDashboardContent(BuildContext context) {
    return ListView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 20, bottom: 16),
      children: [
        // Приглашения
        if (_pendingInvitations.isNotEmpty) ...[
          _buildInvitationsSection(context),
          const SizedBox(height: 16),
        ],
        // Собственная недвижимость
        if (_userProperties.isNotEmpty) ...[
          Padding(
            padding: AppTheme.screenPadding,
            // child: Text(
            //   'Моя недвижимость',
            //   style: AppTheme.titleMedium(context),
            // ),
          ),
          const SizedBox(height: 12),
          ..._userProperties
              .map((property) =>
                  _buildPropertyCard(context, property, isOwned: true))
              .toList(),
          const SizedBox(height: 16),
        ],
        // Арендованная недвижимость
        if (_rentedProperties.isNotEmpty) ...[
          Padding(
            padding: AppTheme.screenPadding,
            // child: Text(
            //   'Арендуемая недвижимость',
            //   style: AppTheme.titleMedium(context),
            // ),
          ),
          const SizedBox(height: 12),
          ..._rentedProperties
              .map((property) =>
                  _buildPropertyCard(context, property, isOwned: false))
              .toList(),
        ],
        // Пустое состояние
        if (_userProperties.isEmpty &&
            _rentedProperties.isEmpty &&
            _pendingInvitations.isEmpty)
          _buildEmptyState(context),
      ],
    );
  }

  Widget _buildInvitationsSection(BuildContext context) {
    return Padding(
      padding: AppTheme.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Приглашения в аренду',
              style: AppTheme.titleMedium(context),
            ),
          ),
          ..._pendingInvitations
              .map((invitation) => _buildInvitationCard(context, invitation))
              .toList(),
        ],
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height - _navBarHeight,
      child: const Center(child: CupertinoActivityIndicator()),
    );
  }

  Widget _buildGlassNavBar(BuildContext context, bool isTelegram) {
    final double navBarHeight = 56.0;
    final textColor = AppTheme.textPrimary(context);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
        child: Container(
          height: navBarHeight,
          decoration: AppTheme.glassNavBarDecoration(context),
          child: SafeArea(
            bottom: false,
            top: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Недвижимость',
                      style: AppTheme.titleMedium(context),
                    ),
                  ),
                  if (isTelegram) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Icon(
                        CupertinoIcons.paperplane_fill,
                        size: AppTheme.iconSizeMedium,
                        color: textColor,
                      ),
                    ),
                  ],
                  // Кнопка счетов
                  CupertinoButton(
                    padding: const EdgeInsets.only(right: 8),
                    minSize: 44,
                    onPressed: _openInvoicesScreen,
                    child: Icon(CupertinoIcons.money_dollar,
                        size: AppTheme.iconSizeMedium, color: textColor),
                  ),
                  // Кнопка договоров
                  CupertinoButton(
                    padding: const EdgeInsets.only(right: 8),
                    minSize: 44,
                    onPressed: _openRentalAgreements,
                    child: Icon(CupertinoIcons.doc_text,
                        size: AppTheme.iconSizeMedium, color: textColor),
                  ),
                  // Кнопка добавления
                  CupertinoButton(
                    padding: const EdgeInsets.only(right: 8),
                    minSize: 44,
                    onPressed: () => _showCreatePropertyModal(context),
                    child: Icon(CupertinoIcons.plus_circle,
                        size: AppTheme.iconSizeLarge, color: textColor),
                  ),
                  // Аналитика
                  CupertinoButton(
                    padding: const EdgeInsets.only(right: 8),
                    minSize: 44,
                    child: Icon(CupertinoIcons.chart_bar,
                        size: AppTheme.iconSizeMedium, color: textColor),
                    onPressed: _openAnalyticsDashboard,
                  ),
                  // КНОПКА МЕНЮ
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minSize: 44,
                    onPressed: _toggleMoreMenu,
                    child: Icon(CupertinoIcons.ellipsis_circle,
                        size: AppTheme.iconSizeLarge, color: textColor),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _toggleMoreMenu() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Дополнительные функции'),
        message: const Text('Выберите действие'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _showThemeSelector(context);
            },
            child: const Text('Сменить тему'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _openBillingTest();
            },
            child: const Text('Тест биллинга'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _showMessage('Раздел настроек в разработке');
            },
            child: const Text('Настройки'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
      ),
    );
  }

  void _openBillingTest() {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: BillingTestScreen(user: widget.user),
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height - _navBarHeight,
      child: Center(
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
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.house,
              size: 64,
              color: AppTheme.textTertiary(context),
            ),
            const SizedBox(height: 16),
            Text(
              'Добавьте свою первую недвижимость',
              style: AppTheme.bodyLarge(context).copyWith(
                color: AppTheme.textTertiary(context),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            CupertinoButton.filled(
              onPressed: () => _showCreatePropertyModal(context),
              child: const Text('Добавить недвижимость'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPropertyCard(BuildContext context, Property property,
      {required bool isOwned}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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
                        color: isOwned
                            ? AppTheme.infoColor
                            : AppTheme.successColor,
                        size: AppTheme.iconSizeLarge,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              property.name,
                              style: AppTheme.titleMedium(context),
                            ),
                            Text(
                              property.fullAddress,
                              style: AppTheme.bodyMedium(context),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                // Text(
                                //   '${property.rentPrice.toStringAsFixed(0)} ₽/мес',
                                //   style: AppTheme.bodyMedium(context).copyWith(
                                //     color: AppTheme.successColor,
                                //     fontWeight: FontWeight.w600,
                                //   ),
                                // ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: AppTheme.statusBadgeDecoration(
                                    isOwned
                                        ? AppTheme.infoColor
                                        : AppTheme.successColor,
                                  ),
                                  child: Text(
                                    isOwned ? 'Владелец' : 'Арендатор',
                                    style: AppTheme.statusBadgeTextStyle(
                                      isOwned
                                          ? AppTheme.infoColor
                                          : AppTheme.successColor,
                                    ).copyWith(
                                      color: isOwned
                                          ? AppTheme.infoColor
                                          : AppTheme.successColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      _buildStatusBadge(property.status),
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
                        icon: CupertinoIcons.barcode,
                        text: 'Счетчики',
                        onTap: () => _openMetersScreen(property),
                      ),
                      if (isOwned) ...[
                        if (property.status == 'свободно')
                          _buildActionButton(
                            context: context,
                            icon: CupertinoIcons.person_2,
                            text: 'Сдать в аренду',
                            onTap: () => _createRentalAgreement(property),
                          ),
                        _buildActionButton(
                          context: context,
                          icon: CupertinoIcons.pencil,
                          text: 'Редактировать',
                          onTap: () => _editProperty(property),
                        ),
                        _buildActionButton(
                          context: context,
                          icon: CupertinoIcons.wrench,
                          text: 'Услуги',
                          onTap: () => _navigateToServices(context, property),
                        ),
                        _buildActionButton(
                          context: context,
                          icon: CupertinoIcons.trash,
                          text: 'Удалить',
                          onTap: () => _deleteProperty(property),
                          isDestructive: true,
                        ),
                      ] else ...[
                        _buildActionButton(
                          context: context,
                          icon: CupertinoIcons.eye,
                          text: 'Подробнее',
                          onTap: () => _viewPropertyDetails(property),
                        ),
                        _buildActionButton(
                          context: context,
                          icon: CupertinoIcons.doc_text,
                          text: 'Договор',
                          onTap: () => _viewRentalAgreement(property),
                        ),
                      ],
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

  void _navigateToServices(BuildContext context, Property property) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => ServicesScreen(
          user: widget.user,
          properties: [property], // передаем ТОЛЬКО эту недвижимость
        ),
      ),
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
                        CupertinoIcons.mail,
                        color: AppTheme.warningColor,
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
                      _buildStatusBadge('Ожидание'),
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
                        onTap: () => _viewInvitationDetails(invitation),
                      ),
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
    final Color color;
    final String text;

    switch (status) {
      case 'свободно':
      case 'Ожидание':
        color = AppTheme.warningColor;
        text = 'Ожидание';
        break;
      case 'арендовано':
        color = AppTheme.successColor;
        text = 'Арендовано';
        break;
      default:
        color = CupertinoColors
            .systemGrey; // Используем конкретный цвет вместо AppTheme.textTertiary
        text = 'Неизвестно';
    }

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

  // Остальные методы (_showCreatePropertyModal, _openMetersScreen, и т.д.)
  // остаются без изменений по логике, но могут быть адаптированы под новую тему

  void _showCreatePropertyModal(BuildContext context) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => TelegramSafeArea(
        enableBottom: true,
        child: CreatePropertyModal(
          onPropertyCreated: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _openMetersScreen(Property property) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: PropertyMetersScreen(
            property: property,
            user: widget.user,
          ),
        ),
      ),
    );
  }

  void _editProperty(Property property) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: EditPropertyScreen(
            property: property,
            onPropertyUpdated: () {},
          ),
        ),
      ),
    );
  }

  void _deleteProperty(Property property) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title:
            Text('Удалить недвижимость?', style: AppTheme.titleMedium(context)),
        content: Text('Вы уверены, что хотите удалить "${property.name}"?',
            style: AppTheme.bodyMedium(context)),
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
              await _performDelete(property);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _performDelete(Property property) async {
    try {
      await FirebaseService().deleteProperty(property.id);
      _showSuccessMessage('Недвижимость "${property.name}" удалена');
    } catch (e) {
      _showErrorMessage('Ошибка при удалении: $e');
    }
  }

  void _createRentalAgreement(Property property) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: CreateRentalAgreementScreen(
            property: property,
            user: widget.user,
          ),
        ),
      ),
    );
  }

  void _openRentalAgreements() {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: RentalAgreementsScreen(user: widget.user),
        ),
      ),
    );
  }

  void _openInvoicesScreen() {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: InvoicesScreen(user: widget.user),
        ),
      ),
    );
  }

  void _openAnalyticsDashboard() {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: AnalyticsDashboard(user: widget.user),
        ),
      ),
    );
  }

  void _viewInvitationDetails(RentalAgreement invitation) {
    final property = _userProperties.firstWhere(
      (p) => p.id == invitation.propertyId,
      orElse: () => Property(
        id: invitation.propertyId,
        name: 'Загрузка...',
        city: '',
        street: '',
        house: '',
        apartment: '',
        paymentDay: 1,
        imageUrls: [],
        ownerId: '',
        invitedTenants: [],
        status: 'свободно',
      ),
    );

    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: RentalAgreementDetailsScreen(
            agreement: invitation,
            property: property,
            user: widget.user,
          ),
        ),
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
              await _performAcceptance(invitation);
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
              await _performRejection(invitation);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _performAcceptance(RentalAgreement invitation) async {
    try {
      final updatedAgreement = invitation.copyWith(
        status: 'active',
        tenantId: widget.user.uid,
        confirmedAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await FirebaseService().updateRentalAgreement(updatedAgreement);
      await _updatePropertyStatus(invitation.propertyId, 'арендовано');

      _showSuccessMessage(
          'Приглашение принято! Теперь у вас есть доступ к недвижимости.');
      if (mounted) {
        setState(() {
          _pendingInvitations.removeWhere((inv) => inv.id == invitation.id);
        });
      }
    } catch (e) {
      _showErrorMessage('Ошибка при принятии приглашения: $e');
    }
  }

  Future<void> _updatePropertyStatus(String propertyId, String status) async {
    try {
      final propertyDoc = await FirebaseFirestore.instance
          .collection('properties')
          .doc(propertyId)
          .get();

      if (propertyDoc.exists) {
        final property = Property.fromMap(propertyDoc.data()!);
        final updatedProperty = property.copyWith(status: status);
        await FirebaseService().updateProperty(updatedProperty);
      }
    } catch (e) {
      print('Ошибка обновления статуса недвижимости: $e');
    }
  }

  Future<void> _performRejection(RentalAgreement invitation) async {
    try {
      final updatedAgreement = invitation.copyWith(
        status: 'rejected',
        updatedAt: DateTime.now(),
      );
      await FirebaseService().updateRentalAgreement(updatedAgreement);
      _showSuccessMessage('Приглашение отклонено');
    } catch (e) {
      _showErrorMessage('Ошибка при отклонении приглашения: $e');
    }
  }

  void _viewPropertyDetails(Property property) {
    _showMessage('Просмотр деталей недвижимости');
  }

  void _viewRentalAgreement(Property property) {
    _showMessage('Просмотр договора аренды');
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

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  void _showSuccessMessage(String message) {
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

  void _showErrorMessage(String message) {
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

  void _logout() {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Выход из аккаунта'),
        content: const Text('Вы уверены, что хотите выйти из аккаунта?'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Отмена'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Выйти'),
            onPressed: () async {
              Navigator.pop(context);
              await _performLogout();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _performLogout() async {
    try {
      showCupertinoDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const CupertinoAlertDialog(
          content: Padding(
            padding: EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CupertinoActivityIndicator(),
                SizedBox(height: 16),
                Text('Выход из аккаунта...'),
              ],
            ),
          ),
        ),
      );

      await FirebaseService().signOut();

      if (mounted) Navigator.pop(context);

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          CupertinoPageRoute(
            builder: (context) => MultiProvider(
              providers: [
                ChangeNotifierProvider(create: (context) => ThemeProvider()),
                ChangeNotifierProvider(create: (context) => AppStateManager()),
                Provider(create: (context) => FirebaseService()),
              ],
              child: const MyApp(),
            ),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showErrorMessage('Ошибка при выходе: $e');
    }
  }

  void _showThemeSelector(BuildContext context) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => Container(
        height: 300,
        decoration: BoxDecoration(
          color: AppTheme.barBackgroundColor(context),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Container(
                padding: AppTheme.cardPadding,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: AppTheme.systemGrey5(context),
                      width: 0.5,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Выбор темы',
                        style: AppTheme.titleMedium(context),
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minSize: 44,
                      child: const Text('Готово'),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Expanded(
                child: SingleChildScrollView(
                  padding: AppTheme.screenPadding,
                  child: ThemeSelector(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mediaQuery = MediaQuery.of(context);
    final padding = mediaQuery.padding;
    final isTelegram = TelegramService.isTelegramWebApp;
    _navBarHeight = padding.top + (isTelegram ? 52 : 48);
  }
}
