// lib/screens/invoices_screen.dart - ОБНОВЛЯЕМ ДЛЯ ИНТЕГРАЦИИ БИЛЛИНГ-СИСТЕМЫ

import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../model/invoice.dart';
import '../model/custom_user.dart';
import '../model/property.dart';
import '../model/rental_agreement.dart';
import '../model/background.dart';
import '../services/firebase_service.dart';
import '../services/billing_service.dart'; // ДОБАВЛЯЕМ ИМПОРТ BILLING SERVICE
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';
import 'invoice_details_screen.dart';
import 'create_invoice_modal.dart';
import 'payment_schedule_screen.dart'; // ДОБАВЛЯЕМ ИМПОРТ ЭКРАНА ГРАФИКА ПЛАТЕЖЕЙ

class InvoicesScreen extends StatefulWidget {
  final CustomUser user;

  const InvoicesScreen({super.key, required this.user});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  List<Invoice> _invoices = [];
  List<Property> _properties = [];
  List<RentalAgreement> _agreements = [];
  bool _isLoading = true;
  String? _errorMessage;
  int _selectedFilter = 0;
  String? _selectedPropertyId;
  int completedSubscriptions = 0;

  // ДОБАВЛЯЕМ BILLING SERVICE
  final BillingService _billingService = BillingService();

  StreamSubscription? _invoicesSubscription;
  StreamSubscription? _propertiesSubscription;
  StreamSubscription? _agreementsSubscription;

  Timer? _loadingTimer;

  @override
  void initState() {
    super.initState();
    _log('InvoicesScreen инициализирован для пользователя: ${widget.user.uid}');
    _setupRealTimeSubscriptions();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setupRealTimeSubscriptions();
    });

    _loadingTimer = Timer(const Duration(seconds: 10), () {
      if (mounted && _isLoading) {
        _log('Таймаут загрузки данных', isError: true);
        setState(() {
          _isLoading = false;
          _errorMessage = 'Превышено время ожидания загрузки данных';
        });
      }
    });
  }

  void _log(String message, {bool isError = false}) {
    final timestamp = DateTime.now().toIso8601String();
    final prefix = isError ? '❌ ОШИБКА' : 'ℹ️ ИНФО';
    print('$prefix [$timestamp] InvoicesScreen: $message');
  }

  void _setupRealTimeSubscriptions() {
    _log('Настройка real-time подписок...');

    int completedSubscriptions = 0;

    void checkAllSubscriptionsComplete() {
      completedSubscriptions++;
      _log('Завершено подписок: $completedSubscriptions из 3');

      if (completedSubscriptions >= 3 && _isLoading) {
        _log('✅ ВСЕ ПОДПИСКИ ЗАВЕРШЕНЫ! Снимаем индикатор загрузки');
        _loadingTimer?.cancel();
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }

    try {
      // ИСПРАВЛЯЕМ: используем универсальный метод получения счетов
      _invoicesSubscription = FirebaseService()
          .getUserInvoicesStreamUniversal(widget.user.uid)
          .listen(
        (invoices) {
          _log('Получены счета: ${invoices.length} шт');
          if (mounted) {
            setState(() {
              _invoices = invoices;
            });
          }
          checkAllSubscriptionsComplete();
        },
        onError: (error) {
          _log('Ошибка получения счетов: $error', isError: true);
          checkAllSubscriptionsComplete();
        },
      );

      _propertiesSubscription =
          FirebaseService().getUserPropertiesStream(widget.user.uid).listen(
        (properties) {
          _log('Получены объекты: ${properties.length} шт');
          if (mounted) {
            setState(() {
              _properties = properties;
            });
          }
          checkAllSubscriptionsComplete();
        },
        onError: (error) {
          _log('Ошибка получения объектов: $error', isError: true);
          checkAllSubscriptionsComplete();
        },
      );

      _agreementsSubscription = FirebaseService()
          .getUserRentalAgreementsStream(widget.user.uid)
          .listen(
        (agreements) {
          _log('Получены договоры: ${agreements.length} шт');
          if (mounted) {
            setState(() {
              _agreements = agreements;
            });
          }
          checkAllSubscriptionsComplete();
        },
        onError: (error) {
          _log('Ошибка получения договоров: $error', isError: true);
          checkAllSubscriptionsComplete();
        },
      );
    } catch (e) {
      _log('Критическая ошибка при настройке подписок: $e', isError: true);
      if (mounted) {
        setState(() {
          _errorMessage = 'Ошибка инициализации';
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _log('InvoicesScreen уничтожается');
    _invoicesSubscription?.cancel();
    _propertiesSubscription?.cancel();
    _agreementsSubscription?.cancel();
    _loadingTimer?.cancel();
    super.dispose();
  }

  // ОБНОВЛЯЕМ ФИЛЬТРАЦИЮ ДЛЯ УЧЕТА ПРЕДВАРИТЕЛЬНЫХ СЧЕТОВ
  List<Invoice> get _filteredInvoices {
    var filtered = _invoices;

    filtered = switch (_selectedFilter) {
      1 => filtered.where((i) => i.isPending || i.isPartiallyPaid).toList(),
      2 => filtered.where((i) => i.isPaid).toList(),
      3 => filtered.where((i) => i.isOverdue).toList(),
      4 => filtered
          .where((i) => i.isPreliminary)
          .toList(), // ДОБАВЛЯЕМ ФИЛЬТР ДЛЯ ПРЕДВАРИТЕЛЬНЫХ СЧЕТОВ
      _ => filtered,
    };

    if (_selectedPropertyId != null) {
      filtered =
          filtered.where((i) => i.propertyId == _selectedPropertyId).toList();
      _log('Фильтр по объекту $_selectedPropertyId: ${filtered.length} счетов');
    }

    // СОРТИРУЕМ СЧЕТА: сначала предварительные, затем по дате периода
    filtered.sort((a, b) {
      if (a.isPreliminary && !b.isPreliminary) return -1;
      if (!a.isPreliminary && b.isPreliminary) return 1;
      return b.periodStart.compareTo(a.periodStart);
    });

    _log(
        'Фильтрация: выбрано ${filtered.length} из ${_invoices.length} счетов');
    return filtered;
  }

  Property _getProperty(String propertyId) {
    try {
      return _properties.firstWhere((p) => p.id == propertyId, orElse: () {
        _log('Объект не найден: $propertyId', isError: true);
        return Property(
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
        );
      });
    } catch (e) {
      _log('Ошибка получения объекта $propertyId: $e', isError: true);
      return Property(
        id: '',
        name: 'Ошибка загрузки',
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
      );
    }
  }

  RentalAgreement _getAgreement(String agreementId) {
    try {
      return _agreements.firstWhere((a) => a.id == agreementId, orElse: () {
        _log('Договор не найден: $agreementId', isError: true);
        return RentalAgreement(
          id: '',
          propertyId: '',
          ownerId: '',
          tenantId: '',
          startDate: DateTime.now(),
          endDate: DateTime.now(),
          rentAmount: 0,
          paymentDay: 1,
          meterReadingDay: 1,
          latePaymentPenalty: 0,
          lateMeterPenalty: 0,
          services: [],
          status: 'active',
          permissions: {},
          tenantInfo: TenantInfo(
            firstName: '',
            lastName: '',
            middleName: '',
            birthDate: DateTime.now(),
            passportNumber: '',
            passportIssuedBy: '',
            passportIssueDate: DateTime.now(),
            registrationAddress: '',
            phone: '',
            email: '',
          ),
          createdAt: DateTime.now(),
        );
      });
    } catch (e) {
      _log('Ошибка получения договора $agreementId: $e', isError: true);
      return RentalAgreement(
        id: '',
        propertyId: '',
        ownerId: '',
        tenantId: '',
        startDate: DateTime.now(),
        endDate: DateTime.now(),
        rentAmount: 0,
        paymentDay: 1,
        meterReadingDay: 1,
        latePaymentPenalty: 0,
        lateMeterPenalty: 0,
        services: [],
        status: 'active',
        permissions: {},
        tenantInfo: TenantInfo(
          firstName: '',
          lastName: '',
          middleName: '',
          birthDate: DateTime.now(),
          passportNumber: '',
          passportIssuedBy: '',
          passportIssueDate: DateTime.now(),
          registrationAddress: '',
          phone: '',
          email: '',
        ),
        createdAt: DateTime.now(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    _log(
        'Построение интерфейса. Загрузка: $_isLoading, Ошибка: $_errorMessage');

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
              onPressed: () {
                _log('Нажата кнопка назад');
                Navigator.pop(context);
              },
            ),
            middle:
                Text('Счета на оплату', style: AppTheme.titleMedium(context)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ДОБАВЛЯЕМ КНОПКУ ГРАФИКА ПЛАТЕЖЕЙ
                CupertinoButton(
                  padding: const EdgeInsets.only(right: 8),
                  minSize: 44,
                  onPressed: _openPaymentSchedule,
                  child: Icon(CupertinoIcons.calendar,
                      size: AppTheme.iconSizeMedium,
                      color: AppTheme.textPrimary(context)),
                ),
                // КНОПКА СОЗДАНИЯ СЧЕТА
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  child:
                      Icon(CupertinoIcons.plus, size: AppTheme.iconSizeLarge),
                  onPressed: () {
                    _log('Нажата кнопка создания счета');
                    _showCreateInvoiceModal(context);
                  },
                ),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildFilters(context),
                Expanded(child: _buildContent(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilters(BuildContext context) {
    return Padding(
      padding: AppTheme.screenPadding,
      child: Column(
        children: [
          _buildFilterSegments(context),
          const SizedBox(height: 12),
          _buildPropertyFilter(context),
        ],
      ),
    );
  }

  // ОБНОВЛЯЕМ СЕГМЕНТЫ ДОБАВЛЕНИЕМ ФИЛЬТРА ДЛЯ ПРЕДВАРИТЕЛЬНЫХ СЧЕТОВ
  Widget _buildFilterSegments(BuildContext context) {
    return CupertinoSlidingSegmentedControl<int>(
      groupValue: _selectedFilter,
      children: {
        0: Text('Все', style: AppTheme.caption(context)),
        1: Text('Ожидающие', style: AppTheme.caption(context)),
        2: Text('Оплаченные', style: AppTheme.caption(context)),
        3: Text('Просроченные', style: AppTheme.caption(context)),
        4: Text('Предварительные',
            style: AppTheme.caption(context)), // НОВЫЙ ФИЛЬТР
      },
      onValueChanged: (value) {
        if (value != null) {
          _log('Изменен фильтр статуса: $value');
          setState(() => _selectedFilter = value);
        }
      },
    );
  }

  Widget _buildPropertyFilter(BuildContext context) {
    if (_properties.isEmpty) {
      _log('Нет объектов для фильтра');
      return const SizedBox.shrink();
    }

    final Map<String, Widget> children = {
      'all': Text('Все объекты', style: AppTheme.caption(context)),
    };

    for (final property in _properties) {
      children[property.id] = Text(
        property.name,
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
        style: AppTheme.caption(context),
      );
    }

    return CupertinoSlidingSegmentedControl<String>(
      groupValue: _selectedPropertyId ?? 'all',
      children: children,
      onValueChanged: (value) {
        _log('Изменен фильтр объекта: $value');
        setState(() => _selectedPropertyId = value == 'all' ? null : value);
      },
    );
  }

  Widget _buildContent(BuildContext context) {
    _log(
        'Построение контента. Загрузка: $_isLoading, Ошибка: $_errorMessage, Счетов: ${_filteredInvoices.length}');

    if (_isLoading) {
      return const Center(child: CupertinoActivityIndicator());
    }

    if (_errorMessage != null) {
      return _buildErrorState(context);
    }

    if (_filteredInvoices.isEmpty) {
      return _buildEmptyState(context);
    }

    return _buildInvoicesList(context);
  }

  Widget _buildErrorState(BuildContext context) {
    _log('Показ состояния ошибки: $_errorMessage');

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
              _errorMessage ?? 'Неизвестная ошибка',
              style: AppTheme.bodyLarge(context),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            CupertinoButton(
              onPressed: () {
                _log('Повторная попытка загрузки');
                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                });
                _setupRealTimeSubscriptions();
              },
              child: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    _log('Показ пустого состояния');

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            CupertinoIcons.money_dollar,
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
          const SizedBox(height: 16),
          // ДОБАВЛЯЕМ КНОПКУ ДЛЯ АВТОМАТИЧЕСКОЙ ГЕНЕРАЦИИ СЧЕТОВ
          if (_agreements.isNotEmpty && _selectedFilter == 4)
            CupertinoButton.filled(
              onPressed: _generatePreliminaryInvoices,
              child: const Text('Сгенерировать предварительные счета'),
            )
          else
            CupertinoButton.filled(
              onPressed: () {
                _log('Создание счета из пустого состояния');
                _showCreateInvoiceModal(context);
              },
              child: const Text('Создать счет'),
            ),
        ],
      ),
    );
  }

  String _getEmptyStateMessage() {
    return switch (_selectedFilter) {
      1 => 'Нет ожидающих оплаты счетов',
      2 => 'Нет оплаченных счетов',
      3 => 'Нет просроченных счетов',
      4 => 'Нет предварительных счетов',
      _ => 'У вас пока нет счетов',
    };
  }

  Widget _buildInvoicesList(BuildContext context) {
    _log('Построение списка счетов: ${_filteredInvoices.length} элементов');

    return ListView.builder(
      padding: AppTheme.screenPadding,
      itemCount: _filteredInvoices.length,
      itemBuilder: (context, index) {
        final invoice = _filteredInvoices[index];
        final property = _getProperty(invoice.propertyId);
        final agreement = _getAgreement(invoice.rentalAgreementId);
        return _buildInvoiceCard(context, invoice, property, agreement);
      },
    );
  }

  // ОБНОВЛЯЕМ КАРТОЧКУ СЧЕТА ДЛЯ ОТОБРАЖЕНИЯ ТИПА СЧЕТА
  Widget _buildInvoiceCard(BuildContext context, Invoice invoice,
      Property property, RentalAgreement agreement) {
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
                      _buildStatusIcon(invoice.status, invoice.isOverdue,
                          invoice.isPreliminary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  property.name,
                                  style: AppTheme.titleSmall(context),
                                ),
                                if (invoice.isPreliminary) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: CupertinoColors.systemBlue
                                          .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'Черновик',
                                      style: AppTheme.caption(context).copyWith(
                                        color: CupertinoColors.systemBlue,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            Text(
                              '${_formatDate(invoice.periodStart)} - ${_formatDate(invoice.periodEnd)}',
                              style: AppTheme.bodyMedium(context),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  '${invoice.totalAmount.toStringAsFixed(0)} ₽',
                                  style: AppTheme.titleSmall(context).copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (invoice.paidAmount > 0) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    'Оплачено: ${invoice.paidAmount.toStringAsFixed(0)} ₽',
                                    style:
                                        AppTheme.bodyMedium(context).copyWith(
                                      color: AppTheme.successColor,
                                    ),
                                  ),
                                ],
                                if (invoice.penaltyAmount > 0) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    'Пеня: ${invoice.penaltyAmount.toStringAsFixed(0)} ₽',
                                    style:
                                        AppTheme.bodyMedium(context).copyWith(
                                      color: AppTheme.errorColor,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (invoice.isOverdue) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Просрочен на ${invoice.daysOverdue} дн.',
                                style: AppTheme.caption(context).copyWith(
                                  color: AppTheme.errorColor,
                                ),
                              ),
                            ],
                            if (invoice.isPreliminary) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Автоматически обновляется',
                                style: AppTheme.caption(context).copyWith(
                                  color: CupertinoColors.systemBlue,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      _buildStatusBadge(invoice.status, invoice.isOverdue,
                          invoice.isPreliminary),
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
                        onTap: () {
                          _log('Просмотр деталей счета: ${invoice.id}');
                          _viewInvoiceDetails(invoice, property, agreement);
                        },
                      ),
                      if (invoice.isPreliminary)
                        _buildActionButton(
                          context: context,
                          icon: CupertinoIcons.checkmark_seal,
                          text: 'Финализировать',
                          onTap: () {
                            _log(
                                'Финализация предварительного счета: ${invoice.id}');
                            _finalizeInvoice(invoice);
                          },
                        ),
                      if (invoice.isPending || invoice.isPartiallyPaid)
                        _buildActionButton(
                          context: context,
                          icon: CupertinoIcons.checkmark_alt,
                          text: 'Отметить оплату',
                          onTap: () {
                            _log('Отметка оплаты счета: ${invoice.id}');
                            _markAsPaid(invoice);
                          },
                        ),
                      if (invoice.isPending && !invoice.isPreliminary)
                        _buildActionButton(
                          context: context,
                          icon: CupertinoIcons.xmark,
                          text: 'Отменить',
                          onTap: () {
                            _log('Отмена счета: ${invoice.id}');
                            _cancelInvoice(invoice);
                          },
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

  // ОБНОВЛЯЕМ ИКОНКУ СТАТУСА ДЛЯ УЧЕТА ПРЕДВАРИТЕЛЬНЫХ СЧЕТОВ
  Widget _buildStatusIcon(String status, bool isOverdue, bool isPreliminary) {
    if (isPreliminary) {
      return Icon(CupertinoIcons.doc_text,
          color: CupertinoColors.systemBlue, size: AppTheme.iconSizeLarge);
    }

    final (icon, color) = switch (status) {
      'paid' => (
          CupertinoIcons.checkmark_alt_circle_fill,
          AppTheme.successColor
        ),
      'pending' when isOverdue => (
          CupertinoIcons.exclamationmark_circle_fill,
          AppTheme.errorColor
        ),
      'pending' => (CupertinoIcons.clock_fill, AppTheme.warningColor),
      'partially_paid' => (
          CupertinoIcons.circle_lefthalf_fill,
          AppTheme.warningColor
        ),
      'cancelled' => (CupertinoIcons.xmark_circle_fill, AppTheme.errorColor),
      _ => (CupertinoIcons.doc_fill, CupertinoColors.systemGrey),
    };

    return Icon(icon, color: color, size: AppTheme.iconSizeLarge);
  }

  // ОБНОВЛЯЕМ БЕЙДЖ СТАТУСА ДЛЯ УЧЕТА ПРЕДВАРИТЕЛЬНЫХ СЧЕТОВ
  Widget _buildStatusBadge(String status, bool isOverdue, bool isPreliminary) {
    if (isPreliminary) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: AppTheme.statusBadgeDecoration(CupertinoColors.systemBlue),
        child: Text(
          'Черновик',
          style: AppTheme.statusBadgeTextStyle(CupertinoColors.systemBlue)
              .copyWith(color: CupertinoColors.systemBlue),
        ),
      );
    }

    final (text, color) = switch (status) {
      'paid' => ('Оплачен', AppTheme.successColor),
      'pending' when isOverdue => ('Просрочен', AppTheme.errorColor),
      'pending' => ('Ожидает', AppTheme.warningColor),
      'partially_paid' => ('Частично', AppTheme.warningColor),
      'cancelled' => ('Отменен', AppTheme.errorColor),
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

  void _viewInvoiceDetails(
      Invoice invoice, Property property, RentalAgreement agreement) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: InvoiceDetailsScreen(
            invoice: invoice,
            property: property,
            agreement: agreement,
          ),
        ),
      ),
    ).then((_) {
      _log('Возврат с экрана деталей счета');
    });
  }

  // НОВЫЙ МЕТОД: ОТКРЫТИЕ ГРАФИКА ПЛАТЕЖЕЙ
  void _openPaymentSchedule() {
    if (_agreements.isEmpty) {
      _showMessage(context, 'Нет активных договоров для просмотра графика');
      return;
    }

    // Берем первый активный договор для примера
    final activeAgreement = _agreements.firstWhere(
      (a) => a.isActive,
      orElse: () => _agreements.first,
    );

    final property = _getProperty(activeAgreement.propertyId);

    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: PaymentScheduleScreen(
            user: widget.user,
            agreement: activeAgreement,
            property: property,
          ),
        ),
      ),
    );
  }

  void _showCreateInvoiceModal(BuildContext context) {
    _log('Открытие модального окна создания счета');

    showCupertinoModalPopup(
      context: context,
      builder: (context) => TelegramSafeArea(
        enableBottom: true,
        child: CreateInvoiceModal(
          user: widget.user,
          properties: _properties,
          agreements: _agreements,
          onInvoiceCreated: () {
            _log('Счет успешно создан');
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  // НОВЫЙ МЕТОД: ФИНАЛИЗАЦИЯ ПРЕДВАРИТЕЛЬНОГО СЧЕТА
  void _finalizeInvoice(Invoice invoice) {
    _log('Финализация предварительного счета: ${invoice.id}');

    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title:
            Text('Финализировать счет?', style: AppTheme.titleMedium(context)),
        content: const Text(
            'После финализации счет станет окончательным и будет отправлен арендатору для оплаты. Вы не сможете изменить состав счета.'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Отмена'),
            onPressed: () {
              _log('Отмена финализации счета');
              Navigator.pop(context);
            },
          ),
          CupertinoDialogAction(
            child: const Text('Финализировать'),
            onPressed: () async {
              Navigator.pop(context);
              await _performFinalization(invoice);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _performFinalization(Invoice invoice) async {
    try {
      setState(() => _isLoading = true);

      final success = await _billingService.finalizeInvoice(invoice.id);

      if (success) {
        _showMessage(
            context, 'Счет успешно финализирован и отправлен арендатору');
      } else {
        _showError(context, 'Не удалось финализировать счет');
      }
    } catch (e) {
      _showError(context, 'Ошибка финализации счета: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // НОВЫЙ МЕТОД: АВТОМАТИЧЕСКАЯ ГЕНЕРАЦИЯ ПРЕДВАРИТЕЛЬНЫХ СЧЕТОВ
  void _generatePreliminaryInvoices() {
    _log('Запуск автоматической генерации предварительных счетов');

    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title:
            Text('Сгенерировать счета?', style: AppTheme.titleMedium(context)),
        content: const Text(
            'Будут созданы предварительные счета для всех активных договоров на текущий период.'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Отмена'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            child: const Text('Сгенерировать'),
            onPressed: () async {
              Navigator.pop(context);
              await _performAutoGeneration();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _performAutoGeneration() async {
    try {
      setState(() => _isLoading = true);
      await _billingService.autoGenerateInvoices();
      _showMessage(context, 'Предварительные счета успешно сгенерированы');
    } catch (e) {
      _showError(context, 'Ошибка генерации счетов: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _markAsPaid(Invoice invoice) {
    _log('Отметка счета как оплаченного: ${invoice.id}');

    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text('Отметить как оплаченный?',
            style: AppTheme.titleMedium(context)),
        content: Text(
            'Вы уверены, что счет на сумму ${invoice.totalAmount.toStringAsFixed(0)} ₽ оплачен?'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Отмена'),
            onPressed: () {
              _log('Отмена отметки оплаты');
              Navigator.pop(context);
            },
          ),
          CupertinoDialogAction(
            child: const Text('Подтвердить'),
            onPressed: () async {
              Navigator.pop(context);
              await _performPaymentMarking(invoice);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _performPaymentMarking(Invoice invoice) async {
    try {
      final updatedInvoice = invoice.addPayment(
        invoice.remainingAmount,
        'manual',
        'manual_${DateTime.now().millisecondsSinceEpoch}',
      );

      await FirebaseService().updateInvoice(updatedInvoice);
      _showMessage(context, 'Счет отмечен как оплаченный');
    } catch (e) {
      _showError(context, 'Ошибка при отметке оплаты: $e');
    }
  }

  void _cancelInvoice(Invoice invoice) {
    _log('Отмена счета: ${invoice.id}');

    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text('Отменить счет?', style: AppTheme.titleMedium(context)),
        content: const Text('Вы уверены, что хотите отменить этот счет?'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Отмена'),
            onPressed: () {
              _log('Отмена удаления счета');
              Navigator.pop(context);
            },
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Отменить'),
            onPressed: () async {
              Navigator.pop(context);
              await _performCancellation(invoice);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _performCancellation(Invoice invoice) async {
    try {
      final cancelledInvoice = invoice.copyWith(status: 'cancelled');
      await FirebaseService().updateInvoice(cancelledInvoice);
      _showMessage(context, 'Счет отменен');
    } catch (e) {
      _showError(context, 'Ошибка при отмене счета: $e');
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  void _showMessage(BuildContext context, String message) {
    _log('Показ сообщения: $message');

    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Уведомление'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void _showError(BuildContext context, String message) {
    _log('Показ ошибки: $message', isError: true);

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
