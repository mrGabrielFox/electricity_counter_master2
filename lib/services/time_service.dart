import 'dart:convert';
import 'package:http/http.dart' as http;

class TimeService {
  static const String _localTimeServerUrl = 'http://localhost:8080/api/time';
  static const String _fallbackTimeServerUrl =
      'https://time-server-e9ede.web.app/api/fake-time';

  static final Map<String, DateTime> _cache = {};
  static DateTime? _lastServerTime;

  // ПОЛУЧЕНИЕ ВРЕМЕНИ С ЛОКАЛЬНОГО СЕРВЕРА
  static Future<DateTime> getServerTime() async {
    try {
      // Кэшируем запросы на 30 секунд
      final cacheKey = 'server_time_${DateTime.now().minute}';
      if (_cache.containsKey(cacheKey)) {
        return _cache[cacheKey]!;
      }

      print('🕒 ЗАПРОС ВРЕМЕНИ С ЛОКАЛЬНОГО СЕРВЕРА...');

      // Пробуем локальный сервер сначала
      final response = await http.get(
        Uri.parse(_localTimeServerUrl),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final serverTime = DateTime.parse(data['iso']);

        _cache[cacheKey] = serverTime;
        _lastServerTime = serverTime;

        print('✅ Локальное время сервера получено: $serverTime');
        return serverTime;
      } else {
        throw Exception('Локальный сервер вернул HTTP ${response.statusCode}');
      }
    } catch (e) {
      print('⚠️ Локальный сервер недоступен, пробуем запасной: $e');
      return _getFallbackTime();
    }
  }

  // ЗАПАСНОЙ МЕТОД ДЛЯ ПОЛУЧЕНИЯ ВРЕМЕНИ
  static Future<DateTime> _getFallbackTime() async {
    try {
      print('🕒 ЗАПРОС ВРЕМЕНИ С ЗАПАСНОГО СЕРВЕРА...');

      final response = await http.get(
        Uri.parse(_fallbackTimeServerUrl),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final serverTime = DateTime(
          data['year'] ?? DateTime.now().year,
          data['month'] ?? DateTime.now().month,
          data['day'] ?? DateTime.now().day,
          data['hour'] ?? DateTime.now().hour,
          data['minute'] ?? DateTime.now().minute,
          data['second'] ?? DateTime.now().second,
        );

        _lastServerTime = serverTime;

        print('✅ Запасное время сервера получено: $serverTime');
        return serverTime;
      } else {
        throw Exception('Запасной сервер вернул HTTP ${response.statusCode}');
      }
    } catch (e) {
      print('⚠️ Все серверы недоступны, используем локальное время: $e');
      final localTime = DateTime.now();
      _lastServerTime = localTime;
      return localTime;
    }
  }

  // ПРОВЕРКА НУЖНО ЛИ АВТО-ФОРМИРОВАНИЕ СЧЕТОВ (12:00)
  static Future<bool> shouldAutoGenerateInvoices() async {
    try {
      final serverTime = await getServerTime();

      // Проверяем 12:00 дня
      final shouldGenerate = serverTime.hour == 12 && serverTime.minute == 0;

      if (shouldGenerate) {
        print('🔄 ПРОВЕРКА АВТО-ГЕНЕРАЦИИ: 12:00 - время формировать счета');
      }

      return shouldGenerate;
    } catch (e) {
      print('❌ Ошибка проверки авто-генерации: $e');
      return false;
    }
  }

  // ПРОВЕРКА ПРОСРОЧКИ ПОДАЧИ ПОКАЗАНИЙ
  static Future<bool> isMeterReadingOverdue(DateTime deadline) async {
    try {
      final serverTime = await getServerTime();
      final isOverdue = serverTime.isAfter(deadline);

      if (isOverdue) {
        print('⚠️ Подача показаний просрочена: $deadline');
      }

      return isOverdue;
    } catch (e) {
      print('❌ Ошибка проверки просрочки показаний: $e');
      return DateTime.now().isAfter(deadline);
    }
  }

  // ПРОВЕРКА ПРОСРОЧКИ ОПЛАТЫ СЧЕТА
  static Future<bool> isInvoiceOverdue(DateTime dueDate) async {
    try {
      final serverTime = await getServerTime();
      final isOverdue = serverTime.isAfter(dueDate);

      if (isOverdue) {
        print('⚠️ Счет просрочен: $dueDate');
      }

      return isOverdue;
    } catch (e) {
      print('❌ Ошибка проверки просрочки счета: $e');
      return DateTime.now().isAfter(dueDate);
    }
  }

  // ПОЛУЧЕНИЕ ТЕКУЩЕГО ПЕРИОДА ДЛЯ ДОГОВОРА
  static Future<BillingPeriod> getCurrentBillingPeriod(
    int paymentDay, {
    DateTime? customTime,
  }) async {
    try {
      final serverTime = customTime ?? await getServerTime();

      // Определяем начало периода (paymentDay текущего месяца)
      DateTime periodStart;
      DateTime periodEnd;

      if (serverTime.day >= paymentDay) {
        // Текущий месяц
        periodStart = DateTime(serverTime.year, serverTime.month, paymentDay);
        periodEnd = DateTime(serverTime.year, serverTime.month + 1, paymentDay)
            .subtract(const Duration(days: 1));
      } else {
        // Предыдущий месяц
        periodStart =
            DateTime(serverTime.year, serverTime.month - 1, paymentDay);
        periodEnd = DateTime(serverTime.year, serverTime.month, paymentDay)
            .subtract(const Duration(days: 1));
      }

      return BillingPeriod(periodStart, periodEnd);
    } catch (e) {
      print('❌ Ошибка определения периода: $e');
      // Fallback на текущий месяц
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, paymentDay);
      final end = DateTime(now.year, now.month + 1, paymentDay)
          .subtract(const Duration(days: 1));
      return BillingPeriod(start, end);
    }
  }

  // ПРОВЕРКА ЕЖЕЧАСНЫХ СОБЫТИЙ
  static Future<HourlyEvents> checkHourlyEvents() async {
    try {
      final serverTime = await getServerTime();

      return HourlyEvents(
        shouldGenerateInvoices: serverTime.hour == 12 && serverTime.minute == 0,
        shouldAddPenalties: serverTime.hour == 0 && serverTime.minute == 0,
        shouldSendMorningReminders:
            serverTime.hour == 6 && serverTime.minute == 0,
        shouldSendEveningReminders:
            serverTime.hour == 18 && serverTime.minute == 0,
        currentTime: serverTime,
      );
    } catch (e) {
      print('❌ Ошибка проверки часовых событий: $e');
      final now = DateTime.now();
      return HourlyEvents(
        shouldGenerateInvoices: now.hour == 12 && now.minute == 0,
        shouldAddPenalties: now.hour == 0 && now.minute == 0,
        shouldSendMorningReminders: now.hour == 6 && now.minute == 0,
        shouldSendEveningReminders: now.hour == 18 && now.minute == 0,
        currentTime: now,
      );
    }
  }

  // ТЕСТИРОВАНИЕ ПОДКЛЮЧЕНИЯ К СЕРВЕРУ ВРЕМЕНИ
  static Future<TimeServerTestResult> testTimeServerConnection() async {
    try {
      print('🧪 ТЕСТИРОВАНИЕ ПОДКЛЮЧЕНИЯ К СЕРВЕРАМ ВРЕМЕНИ...');

      // Тест локального сервера
      final localStartTime = DateTime.now();
      final localResponse = await http
          .get(
            Uri.parse(_localTimeServerUrl),
          )
          .timeout(const Duration(seconds: 3));
      final localEndTime = DateTime.now();

      final localPing = localEndTime.difference(localStartTime).inMilliseconds;
      final localSuccess = localResponse.statusCode == 200;

      DateTime? localTime;
      if (localSuccess) {
        final data = json.decode(localResponse.body);
        localTime = DateTime.parse(data['iso']);
      }

      // Тест запасного сервера
      DateTime? fallbackTime;
      bool fallbackSuccess = false;
      int fallbackPing = 0;

      try {
        final fallbackStartTime = DateTime.now();
        final fallbackResponse = await http
            .get(
              Uri.parse(_fallbackTimeServerUrl),
            )
            .timeout(const Duration(seconds: 5));
        final fallbackEndTime = DateTime.now();

        fallbackPing =
            fallbackEndTime.difference(fallbackStartTime).inMilliseconds;
        fallbackSuccess = fallbackResponse.statusCode == 200;

        if (fallbackSuccess) {
          final data = json.decode(fallbackResponse.body);
          fallbackTime = DateTime(
            data['year'] ?? DateTime.now().year,
            data['month'] ?? DateTime.now().month,
            data['day'] ?? DateTime.now().day,
            data['hour'] ?? DateTime.now().hour,
            data['minute'] ?? DateTime.now().minute,
            data['second'] ?? DateTime.now().second,
          );
        }
      } catch (e) {
        print('⚠️ Запасной сервер недоступен: $e');
      }

      return TimeServerTestResult(
        localServerAvailable: localSuccess,
        localServerTime: localTime,
        localServerPing: localPing,
        fallbackServerAvailable: fallbackSuccess,
        fallbackServerTime: fallbackTime,
        fallbackServerPing: fallbackPing,
        localTime: DateTime.now(),
      );
    } catch (e) {
      print('❌ Ошибка тестирования серверов времени: $e');
      return TimeServerTestResult(
        localServerAvailable: false,
        localServerTime: null,
        localServerPing: 0,
        fallbackServerAvailable: false,
        fallbackServerTime: null,
        fallbackServerPing: 0,
        localTime: DateTime.now(),
      );
    }
  }

  // ПОЛУЧЕНИЕ ПОСЛЕДНЕГО ИЗВЕСТНОГО ВРЕМЕНИ СЕРВЕРА
  static DateTime? getLastKnownServerTime() {
    return _lastServerTime;
  }

  // ОЧИСТКА КЭША (для тестирования)
  static void clearCache() {
    _cache.clear();
  }
}

// РЕЗУЛЬТАТ ТЕСТИРОВАНИЯ СЕРВЕРА ВРЕМЕНИ
class TimeServerTestResult {
  final bool localServerAvailable;
  final DateTime? localServerTime;
  final int localServerPing;
  final bool fallbackServerAvailable;
  final DateTime? fallbackServerTime;
  final int fallbackServerPing;
  final DateTime localTime;

  TimeServerTestResult({
    required this.localServerAvailable,
    required this.localServerTime,
    required this.localServerPing,
    required this.fallbackServerAvailable,
    required this.fallbackServerTime,
    required this.fallbackServerPing,
    required this.localTime,
  });

  @override
  String toString() {
    return '''TimeServerTestResult:
    Локальный сервер: ${localServerAvailable ? '✅ Доступен' : '❌ Недоступен'}
    - Время: ${localServerTime ?? 'N/A'}
    - Пинг: ${localServerPing}ms
    
    Запасной сервер: ${fallbackServerAvailable ? '✅ Доступен' : '❌ Недоступен'}
    - Время: ${fallbackServerTime ?? 'N/A'}
    - Пинг: ${fallbackServerPing}ms
    
    Локальное время устройства: $localTime''';
  }
}

// КЛАСС ДЛЯ ЧАСОВЫХ СОБЫТИЙ
class HourlyEvents {
  final bool shouldGenerateInvoices;
  final bool shouldAddPenalties;
  final bool shouldSendMorningReminders;
  final bool shouldSendEveningReminders;
  final DateTime currentTime;

  HourlyEvents({
    required this.shouldGenerateInvoices,
    required this.shouldAddPenalties,
    required this.shouldSendMorningReminders,
    required this.shouldSendEveningReminders,
    required this.currentTime,
  });

  @override
  String toString() {
    return '''HourlyEvents:
    - Генерация счетов: $shouldGenerateInvoices
    - Начисление пеней: $shouldAddPenalties
    - Утренние напоминания: $shouldSendMorningReminders
    - Вечерние напоминания: $shouldSendEveningReminders
    - Текущее время: $currentTime''';
  }
}

// КЛАСС ПЕРИОДА
class BillingPeriod {
  final DateTime start;
  final DateTime end;

  BillingPeriod(this.start, this.end);

  @override
  String toString() {
    return '${start.day.toString().padLeft(2, '0')}.${start.month.toString().padLeft(2, '0')} - ${end.day.toString().padLeft(2, '0')}.${end.month.toString().padLeft(2, '0')}';
  }

  String get formatted {
    return '${start.day.toString().padLeft(2, '0')}.${start.month.toString().padLeft(2, '0')}.${start.year} - ${end.day.toString().padLeft(2, '0')}.${end.month.toString().padLeft(2, '0')}.${end.year}';
  }
}
