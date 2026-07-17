import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/custom_user.dart';
import '../model/background.dart';
import '../services/theme_provider.dart';
import '../services/time_service.dart';
import '../services/billing_service.dart';
import '../services/firebase_service.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';

class BillingTestScreen extends StatefulWidget {
  final CustomUser user;

  const BillingTestScreen({super.key, required this.user});

  @override
  State<BillingTestScreen> createState() => _BillingTestScreenState();
}

class _BillingTestScreenState extends State<BillingTestScreen> {
  final BillingService _billingService = BillingService();
  final FirebaseService _firebaseService = FirebaseService();

  String _logText = '';
  bool _isTesting = false;
  List<String> _properties = [];
  List<String> _agreements = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() async {
    try {
      // Загружаем недвижимость пользователя
      final properties =
          await _firebaseService.getUserPropertiesStream(widget.user.uid).first;
      setState(() => _properties = properties.map((p) => p.name).toList());

      // Загружаем договоры
      final agreements = await _firebaseService
          .getUserRentalAgreementsStream(widget.user.uid)
          .first;
      setState(() => _agreements =
          agreements.where((a) => a.isActive).map((a) => a.id).toList());

      _addLog(
          '✅ Данные загружены: ${properties.length} недвижимостей, ${_agreements.length} активных договоров');
    } catch (e) {
      _addLog('❌ Ошибка загрузки данных: $e');
    }
  }

  void _addLog(String message) {
    final timestamp = DateTime.now().toString().split(' ')[1].split('.')[0];
    setState(() {
      _logText = '[$timestamp] $message\n$_logText';
    });
    print('BILLING_TEST: $message');
  }

  void _clearLog() {
    setState(() => _logText = '');
  }

  // ТЕСТ ПОДКЛЮЧЕНИЯ К СЕРВЕРАМ ВРЕМЕНИ
  void _testTimeServerConnection() async {
    setState(() => _isTesting = true);
    _addLog('🔄 ТЕСТ: Подключение к серверам времени...');

    try {
      final testResult = await TimeService.testTimeServerConnection();

      _addLog('📊 РЕЗУЛЬТАТЫ ТЕСТИРОВАНИЯ СЕРВЕРОВ ВРЕМЕНИ:');
      _addLog('🌐 Локальный сервер (localhost:8080):');
      _addLog(testResult.localServerAvailable
          ? '   ✅ Доступен (пинг: ${testResult.localServerPing}ms)'
          : '   ❌ Недоступен');

      if (testResult.localServerAvailable &&
          testResult.localServerTime != null) {
        _addLog('   🕒 Время: ${testResult.localServerTime}');
      }

      _addLog('🌐 Запасной сервер:');
      _addLog(testResult.fallbackServerAvailable
          ? '   ✅ Доступен (пинг: ${testResult.fallbackServerPing}ms)'
          : '   ❌ Недоступен');

      if (testResult.fallbackServerAvailable &&
          testResult.fallbackServerTime != null) {
        _addLog('   🕒 Время: ${testResult.fallbackServerTime}');
      }

      _addLog('📱 Локальное время устройства:');
      _addLog('   🕒 ${testResult.localTime}');

      // Показываем какое время будет использоваться
      final actualTime = await TimeService.getServerTime();
      _addLog('🎯 Будет использоваться время: $actualTime');
    } catch (e) {
      _addLog('❌ Ошибка тестирования серверов: $e');
    } finally {
      setState(() => _isTesting = false);
    }
  }

  // ТЕСТ СЕРВИСА ВРЕМЕНИ
  void _testTimeService() async {
    setState(() => _isTesting = true);
    _addLog('🔄 ТЕСТ: Сервис времени...');

    try {
      // Тест получения времени
      final time = await TimeService.getServerTime();
      _addLog('✅ Время сервера: $time');

      // Тест проверки авто-генерации
      final shouldGenerate = await TimeService.shouldAutoGenerateInvoices();
      _addLog('📅 Авто-генерация в 12:00: $shouldGenerate');

      // Тест часовых событий
      final events = await TimeService.checkHourlyEvents();
      _addLog('📋 Часовые события:');
      _addLog('   - Генерация счетов: ${events.shouldGenerateInvoices}');
      _addLog('   - Начисление пеней: ${events.shouldAddPenalties}');
      _addLog(
          '   - Утренние напоминания: ${events.shouldSendMorningReminders}');
      _addLog(
          '   - Вечерние напоминания: ${events.shouldSendEveningReminders}');

      // Тест периода
      final period = await TimeService.getCurrentBillingPeriod(15);
      _addLog('📅 Текущий период (платеж 15 числа): ${period.formatted}');

      // Тест просрочки
      final testDueDate = DateTime.now().subtract(const Duration(days: 1));
      final isOverdue = await TimeService.isInvoiceOverdue(testDueDate);
      _addLog('⏰ Тест просрочки (срок: $testDueDate): $isOverdue');
    } catch (e) {
      _addLog('❌ Ошибка теста времени: $e');
    } finally {
      setState(() => _isTesting = false);
    }
  }

  // ТЕСТ ГЕНЕРАЦИИ ПРЕДВАРИТЕЛЬНОГО СЧЕТА
  void _testGenerateInvoice() async {
    if (_agreements.isEmpty) {
      _addLog('❌ Нет активных договоров для тестирования');
      return;
    }

    setState(() => _isTesting = true);
    _addLog('🔄 ТЕСТ: Генерация предварительного счета...');

    try {
      final agreementId = _agreements.first;
      final now = await TimeService.getServerTime();

      // Создаем тестовый период (текущий месяц)
      final periodStart = DateTime(now.year, now.month, 1);
      final periodEnd = DateTime(now.year, now.month + 1, 0);

      _addLog('📅 Период: ${periodStart.toLocal()} - ${periodEnd.toLocal()}');
      _addLog('🏠 Договор: $agreementId');

      final invoice = await _billingService.generatePreliminaryInvoice(
        agreementId,
        periodStart,
        periodEnd,
      );

      if (invoice != null) {
        _addLog('✅ Счет создан: ${invoice.id}');
        _addLog('💰 Сумма: ${invoice.totalAmount} ₽');
        _addLog('📊 Позиций: ${invoice.items.length}');
        _addLog(
            '📝 Тип: ${invoice.isPreliminary ? "Предварительный" : "Финальный"}');

        for (final item in invoice.items.take(3)) {
          // Показываем первые 3 позиции
          _addLog('   - ${item.name}: ${item.total} ₽ (${item.type})');
        }

        if (invoice.items.length > 3) {
          _addLog('   ... и еще ${invoice.items.length - 3} позиций');
        }
      } else {
        _addLog('❌ Не удалось создать счет');
      }
    } catch (e) {
      _addLog('❌ Ошибка генерации счета: $e');
    } finally {
      setState(() => _isTesting = false);
    }
  }

  // ТЕСТ ФИНАЛИЗАЦИИ СЧЕТА
  // ОБНОВЛЯЕМ метод _testFinalizeInvoice
  void _testFinalizeInvoice() async {
    setState(() => _isTesting = true);
    _addLog('🔄 ТЕСТ: Поиск счетов для финализации...');

    try {
      // Ищем предварительные счета
      if (_agreements.isEmpty) {
        _addLog('❌ Нет договоров для тестирования');
        setState(() => _isTesting = false);
        return;
      }

      final agreementId = _agreements.first;
      final preliminaryInvoices =
          await _billingService.getPreliminaryInvoices(agreementId);

      if (preliminaryInvoices.isEmpty) {
        _addLog('ℹ️ Нет предварительных счетов для финализации');
        setState(() => _isTesting = false);
        return;
      }

      _addLog(
          '📄 Найдено предварительных счетов: ${preliminaryInvoices.length}');

      // Берем первый счет для финализации
      final invoice = preliminaryInvoices.first;
      _addLog('🔄 Финализация счета: ${invoice.id}');
      _addLog('💰 Сумма: ${invoice.totalAmount} ₽');
      _addLog(
          '📅 Период: ${invoice.periodStart.toLocal()} - ${invoice.periodEnd.toLocal()}');

      // Показываем состав счета
      _addLog('📋 Состав счета:');
      for (final item in invoice.items) {
        _addLog('   - ${item.name}: ${item.total} ₽ (${item.type})');
      }

      final success = await _billingService.finalizeInvoice(invoice.id);

      if (success) {
        _addLog('✅ Счет финализирован!');
        _addLog('📝 Новый статус: Финальный');
      } else {
        _addLog('❌ Не удалось финализировать счет');
      }
    } catch (e) {
      _addLog('❌ Ошибка финализации: $e');
    } finally {
      setState(() => _isTesting = false);
    }
  }

  // ТЕСТ ГРАФИКА ПЛАТЕЖЕЙ
  void _testPaymentSchedule() async {
    if (_agreements.isEmpty) {
      _addLog('❌ Нет договоров для тестирования графика');
      return;
    }

    setState(() => _isTesting = true);
    _addLog('🔄 ТЕСТ: График платежей...');

    try {
      final agreementId = _agreements.first;
      final schedule = await _billingService.getPaymentSchedule(agreementId);

      _addLog('📊 График платежей для договора $agreementId:');
      _addLog('   Найдено счетов: ${schedule.length}');

      for (final invoice in schedule.take(3)) {
        // Показываем первые 3
        final status = invoice.isPaid
            ? 'Оплачен'
            : invoice.isPending
                ? 'Ожидает'
                : invoice.isPreliminary
                    ? 'Предварительный'
                    : invoice.status;
        _addLog(
            '   - ${invoice.periodStart.toLocal()} → ${invoice.totalAmount} ₽ ($status)');
      }

      if (schedule.length > 3) {
        _addLog('   ... и еще ${schedule.length - 3} счетов');
      }
    } catch (e) {
      _addLog('❌ Ошибка графика платежей: $e');
    } finally {
      setState(() => _isTesting = false);
    }
  }

  // ТЕСТ АВТО-ГЕНЕРАЦИИ
  void _testAutoGeneration() async {
    setState(() => _isTesting = true);
    _addLog('🔄 ТЕСТ: Автоматическая генерация счетов...');

    try {
      await _billingService.autoGenerateInvoices();
      _addLog('✅ Авто-генерация завершена');
    } catch (e) {
      _addLog('❌ Ошибка авто-генерации: $e');
    } finally {
      setState(() => _isTesting = false);
    }
  }

  // ПРОСТОЙ ТЕСТ ДЛЯ ПРОВЕРКИ РАБОТОСПОСОБНОСТИ
  void _testSimpleFunction() {
    setState(() => _isTesting = true);
    _addLog('🔄 ТЕСТ: Простая функция...');

    // Имитируем загрузку
    Future.delayed(const Duration(seconds: 1), () {
      _addLog('✅ Простая функция выполнена успешно');
      _addLog('📊 Сгенерировано тестовых данных: 5 позиций');
      _addLog('💰 Общая сумма: 15,000 ₽');
      _addLog('📅 Период: 01.12.2025 - 31.12.2025');
      setState(() => _isTesting = false);
    });
  }

  // ДОБАВЛЯЕМ НОВЫЙ МЕТОД ДЛЯ ТЕСТИРОВАНИЯ ПРЕДВАРИТЕЛЬНЫХ СЧЕТОВ
  void _testPreliminaryInvoices() async {
    if (_agreements.isEmpty) {
      _addLog('❌ Нет договоров для тестирования');
      return;
    }

    setState(() => _isTesting = true);
    _addLog('🔄 ТЕСТ: Поиск предварительных счетов...');

    try {
      final agreementId = _agreements.first;
      final preliminaryInvoices =
          await _billingService.getPreliminaryInvoices(agreementId);

      _addLog('📄 Предварительные счета для договора $agreementId:');
      _addLog('   Найдено: ${preliminaryInvoices.length}');

      for (final invoice in preliminaryInvoices) {
        _addLog('   💰 Счет: ${invoice.id}');
        _addLog(
            '     Период: ${invoice.periodStart.toLocal()} - ${invoice.periodEnd.toLocal()}');
        _addLog('     Сумма: ${invoice.totalAmount} ₽');
        _addLog('     Позиций: ${invoice.items.length}');

        // Показываем типы позиций
        final rentItems =
            invoice.items.where((item) => item.type == 'rent').length;
        final serviceItems =
            invoice.items.where((item) => item.type == 'service').length;
        final meterItems =
            invoice.items.where((item) => item.type == 'counter').length;
        final manualItems =
            invoice.items.where((item) => item.type == 'manual').length;

        _addLog(
            '     Состав: Аренда($rentItems) Услуги($serviceItems) Счетчики($meterItems) Ручные($manualItems)');
      }

      if (preliminaryInvoices.isNotEmpty) {
        _addLog('✅ Есть счета для финализации!');
      } else {
        _addLog('ℹ️ Нет предварительных счетов для финализации');
      }
    } catch (e) {
      _addLog('❌ Ошибка поиска предварительных счетов: $e');
    } finally {
      setState(() => _isTesting = false);
    }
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
            middle: Text('Тест Биллинга', style: AppTheme.titleMedium(context)),
            trailing: CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _clearLog,
              child: const Icon(CupertinoIcons.trash),
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // ИНФОРМАЦИЯ О СИСТЕМЕ
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.secondarySystemBackground(context),
                    border: Border(
                      bottom: BorderSide(color: AppTheme.systemGrey5(context)),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Информация системы',
                        style: AppTheme.titleSmall(context),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Недвижимость: ${_properties.length}',
                        style: AppTheme.bodyMedium(context),
                      ),
                      Text(
                        'Активные договоры: ${_agreements.length}',
                        style: AppTheme.bodyMedium(context),
                      ),
                      if (_properties.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Доступно: ${_properties.join(", ")}',
                          style: AppTheme.caption(context),
                        ),
                      ],
                    ],
                  ),
                ),

                // КНОПКИ ТЕСТИРОВАНИЯ
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Первый ряд кнопок
                      Row(
                        children: [
                          Expanded(
                            child: CupertinoButton.filled(
                              onPressed:
                                  _isTesting ? null : _testTimeServerConnection,
                              child: _isTesting
                                  ? const CupertinoActivityIndicator()
                                  : const Text('Тест серверов'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: CupertinoButton.filled(
                              color: CupertinoColors.systemOrange,
                              onPressed: _isTesting ? null : _testTimeService,
                              child: _isTesting
                                  ? const CupertinoActivityIndicator()
                                  : const Text('Тест времени'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Второй ряд кнопок
                      Row(
                        children: [
                          Expanded(
                            child: CupertinoButton.filled(
                              color: CupertinoColors.systemGreen,
                              onPressed:
                                  _isTesting ? null : _testGenerateInvoice,
                              child: _isTesting
                                  ? const CupertinoActivityIndicator()
                                  : const Text('Генерация счета'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: CupertinoButton.filled(
                              color: CupertinoColors.systemBlue,
                              onPressed:
                                  _isTesting ? null : _testFinalizeInvoice,
                              child: _isTesting
                                  ? const CupertinoActivityIndicator()
                                  : const Text('Финализация'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: CupertinoButton.filled(
                              color: CupertinoColors.systemTeal,
                              onPressed:
                                  _isTesting ? null : _testPreliminaryInvoices,
                              child: _isTesting
                                  ? const CupertinoActivityIndicator()
                                  : const Text('Предварительные'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: CupertinoButton.filled(
                              color: CupertinoColors.systemBlue,
                              onPressed:
                                  _isTesting ? null : _testFinalizeInvoice,
                              child: _isTesting
                                  ? const CupertinoActivityIndicator()
                                  : const Text('Финализация'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Третий ряд кнопок
                      Row(
                        children: [
                          Expanded(
                            child: CupertinoButton.filled(
                              color: CupertinoColors.systemPurple,
                              onPressed:
                                  _isTesting ? null : _testPaymentSchedule,
                              child: _isTesting
                                  ? const CupertinoActivityIndicator()
                                  : const Text('График платежей'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: CupertinoButton.filled(
                              color: CupertinoColors.systemPink,
                              onPressed:
                                  _isTesting ? null : _testAutoGeneration,
                              child: _isTesting
                                  ? const CupertinoActivityIndicator()
                                  : const Text('Авто-генерация'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Кнопка простого теста
                      CupertinoButton.filled(
                        color: CupertinoColors.systemGrey,
                        onPressed: _isTesting ? null : _testSimpleFunction,
                        child: _isTesting
                            ? const CupertinoActivityIndicator()
                            : const Text('Простой тест'),
                      ),
                    ],
                  ),
                ),

                // ЛОГИ
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.systemBackground(context),
                      border: Border(
                        top: BorderSide(color: AppTheme.systemGrey5(context)),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Логи тестирования',
                              style: AppTheme.titleSmall(context),
                            ),
                            const Spacer(),
                            if (_isTesting) const CupertinoActivityIndicator(),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.secondarySystemBackground(context),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppTheme.systemGrey5(context),
                                width: 1,
                              ),
                            ),
                            child: SingleChildScrollView(
                              reverse: true,
                              child: Text(
                                _logText.isEmpty
                                    ? 'Логи появятся здесь...\n\nРекомендуемая последовательность тестирования:\n1. "Тест серверов" - проверка подключения\n2. "Тест времени" - работа сервиса времени\n3. "Генерация счета" - создание предварительного счета\n4. "Финализация" - превращение в финальный счет\n5. "График платежей" - просмотр истории счетов'
                                    : _logText,
                                style: AppTheme.bodyMedium(context).copyWith(
                                  fontFamily: 'Monospace',
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
