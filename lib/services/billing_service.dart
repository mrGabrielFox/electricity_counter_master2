import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/invoice.dart';
import '../model/rental_agreement.dart';
import '../model/service.dart';
import '../model/meter.dart';
import '../model/property.dart';
import 'firebase_service.dart';

class BillingService {
  final FirebaseService _firebaseService = FirebaseService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _generateInvoiceId(String rentalAgreementId, DateTime periodStart) {
    final period =
        '${periodStart.year}${periodStart.month.toString().padLeft(2, '0')}';
    return 'inv_${rentalAgreementId}_$period';
  }

  String _generateItemId(String type, String referenceId) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '${type}_${referenceId}_$timestamp';
  }

  // ГЕНЕРАЦИЯ ПРЕДВАРИТЕЛЬНОГО СЧЕТА ДЛЯ ДОГОВОРА
  Future<Invoice?> generatePreliminaryInvoice(
    String rentalAgreementId,
    DateTime periodStart,
    DateTime periodEnd,
  ) async {
    try {
      print(
          '🟢 ГЕНЕРАЦИЯ ПРЕДВАРИТЕЛЬНОГО СЧЕТА ДЛЯ ДОГОВОРА: $rentalAgreementId');
      print('📅 Период: $periodStart - $periodEnd');

      // 1. ПОЛУЧАЕМ ДОГОВОР АРЕНДЫ
      final agreement = await _getRentalAgreement(rentalAgreementId);
      if (agreement == null) {
        print('❌ Договор не найден: $rentalAgreementId');
        return null;
      }

      // 2. ПОЛУЧАЕМ НЕДВИЖИМОСТЬ
      final property = await _getProperty(agreement.propertyId);
      if (property == null) {
        print('❌ Недвижимость не найдена: ${agreement.propertyId}');
        return null;
      }

      // 3. ПРОВЕРЯЕМ, НЕТ ЛИ УЖЕ ПРЕДВАРИТЕЛЬНОГО СЧЕТА НА ЭТОТ ПЕРИОД
      final existingInvoice = await _getExistingPreliminaryInvoice(
          rentalAgreementId, periodStart, periodEnd);

      if (existingInvoice != null) {
        print('ℹ️ Предварительный счет уже существует: ${existingInvoice.id}');
        // ВОЗВРАЩАЕМ СУЩЕСТВУЮЩИЙ СЧЕТ ВМЕСТО NULL
        return existingInvoice;
      }

      // 4. СОЗДАЕМ БАЗОВЫЙ СЧЕТ С АРЕНДНОЙ ПЛАТОЙ
      final List<InvoiceItem> items = [];

      // Добавляем арендную плату
      items.add(InvoiceItem(
        id: _generateItemId('rent', agreement.id),
        name: 'Арендная плата',
        type: 'rent',
        amount: agreement.rentAmount,
        description:
            'За период ${_formatDate(periodStart)} - ${_formatDate(periodEnd)}',
        period: '${_formatDate(periodStart)} - ${_formatDate(periodEnd)}',
        referenceId: agreement.id,
        sourceType: 'rent',
        isAutoAdded: true,
      ));

      // 5. ДОБАВЛЯЕМ ЕЖЕМЕСЯЧНЫЕ УСЛУГИ
      final monthlyServices = await _getMonthlyServicesForProperty(property.id);
      print('📊 Найдено ежемесячных услуг: ${monthlyServices.length}');

      for (final service in monthlyServices) {
        if (service.shouldIncludeInInvoice(periodStart, periodEnd)) {
          items.add(InvoiceItem(
            id: _generateItemId('service', service.id),
            name: service.name,
            type: 'service',
            amount: service.amount,
            description: service.description,
            period: '${_formatDate(periodStart)} - ${_formatDate(periodEnd)}',
            referenceId: service.id,
            sourceType: 'service',
            isAutoAdded: true,
          ));
          print('✅ Добавлена услуга: ${service.name} - ${service.amount} ₽');
        }
      }

      // 6. ДОБАВЛЯЕМ ПОКАЗАНИЯ СЧЕТЧИКОВ (если есть) - ИСПРАВЛЕННЫЙ МЕТОД
      final meterItems =
          await _getMeterReadingsForPeriod(property.id, periodStart, periodEnd);
      items.addAll(meterItems);
      print('📊 Добавлено показаний счетчиков: ${meterItems.length}');

      // 7. РАССЧИТЫВАЕМ ОБЩУЮ СУММУ
      final totalAmount = items.fold(0.0, (sum, item) => sum + item.total);

      // 8. ОПРЕДЕЛЯЕМ ДАТУ ОПЛАТЫ (по договору или по умолчанию 10 число)
      final dueDate =
          DateTime(periodEnd.year, periodEnd.month, agreement.paymentDay);

      // 9. СОЗДАЕМ ПРЕДВАРИТЕЛЬНЫЙ СЧЕТ С ЧЕЛОВЕКО-ЧИТАЕМЫМ ID
      final invoiceId = _generateInvoiceId(rentalAgreementId, periodStart);

      final invoice = Invoice(
        id: invoiceId,
        propertyId: property.id,
        rentalAgreementId: agreement.id,
        tenantId: agreement.tenantId,
        periodStart: periodStart,
        periodEnd: periodEnd,
        dueDate: dueDate,
        totalAmount: totalAmount,
        status: 'draft',
        items: items,
        createdAt: DateTime.now(),
        isDraft: true,
        invoiceType: 'preliminary',
        version: 1,
      );

      // 10. СОХРАНЯЕМ В FIRESTORE
      await _firebaseService.createInvoice(invoice);

      print('✅ Предварительный счет создан: ${invoice.id}');
      print('💰 Сумма: $totalAmount ₽, Позиций: ${items.length}');

      // Логируем все позиции
      for (final item in items) {
        print('   📝 ${item.name}: ${item.total} ₽ (${item.type})');
      }

      return invoice;
    } catch (e) {
      print('❌ Ошибка генерации предварительного счета: $e');
      return null;
    }
  }

// ОБНОВЛЯЕМ метод _getExistingPreliminaryInvoice - ДОБАВЛЯЕМ ПРАВИЛЬНУЮ ФИЛЬТРАЦИЮ
  Future<Invoice?> _getExistingPreliminaryInvoice(String rentalAgreementId,
      DateTime periodStart, DateTime periodEnd) async {
    try {
      final snapshot = await _firestore
          .collection('invoices')
          .where('rentalAgreementId', isEqualTo: rentalAgreementId)
          .where('isDraft', isEqualTo: true)
          .where('invoiceType', isEqualTo: 'preliminary')
          .get();

      for (final doc in snapshot.docs) {
        final invoice = Invoice.fromMap(doc.data());
        // Сравниваем периоды по месяцам и годам
        if (invoice.periodStart.year == periodStart.year &&
            invoice.periodStart.month == periodStart.month &&
            invoice.periodEnd.year == periodEnd.year &&
            invoice.periodEnd.month == periodEnd.month) {
          return invoice;
        }
      }

      return null;
    } catch (e) {
      print('❌ Ошибка проверки существующего счета: $e');
      return null;
    }
  }

// ОБНОВЛЯЕМ метод _getMeterReadingsForPeriod - ИСПРАВЛЯЕМ ПОЛУЧЕНИЕ СЧЕТЧИКОВ
  // ЗАМЕНЯЕМ метод _getMeterReadingsForPeriod
  // ЗАМЕНЯЕМ метод _getMeterReadingsForPeriod - ИСПОЛЬЗУЕМ FirebaseService
  Future<List<InvoiceItem>> _getMeterReadingsForPeriod(
      String propertyId, DateTime periodStart, DateTime periodEnd) async {
    try {
      final List<InvoiceItem> items = [];

      print(
          '🔍 ПОИСК ПОКАЗАНИЙ СЧЕТЧИКОВ ДЛЯ ПЕРИОДА: $periodStart - $periodEnd');

      // ИСПОЛЬЗУЕМ FirebaseService для получения счетчиков
      final meters =
          await _firebaseService.getPropertyMetersStream(propertyId).first;
      print(
          '📊 Найдено активных счетчиков через FirebaseService: ${meters.length}');

      for (final meter in meters) {
        print('🔍 Анализ счетчика: ${meter.name} (${meter.type})');
        print('   - Текущие показания: ${meter.currentReading}');
        print('   - Предыдущие показания: ${meter.previousReading}');
        print('   - Потребление: ${meter.consumption}');
        print('   - Дата последнего показания: ${meter.lastReadingDate}');
        print('   - Тариф: ${meter.tariff} ₽/${meter.unit}');
        print('   - Активен: ${meter.isActive}');

        // ПРОСТАЯ ЛОГИКА: добавляем счетчик если он активен и есть потребление
        if (meter.isActive && meter.consumption > 0) {
          final cost = meter.consumption * meter.tariff;

          items.add(InvoiceItem(
            id: _generateItemId('meter', meter.id),
            name: '${meter.type} (${meter.name})',
            type: 'counter',
            amount: cost,
            description:
                'Потребление: ${meter.consumption.toStringAsFixed(2)} ${meter.unit} × ${meter.tariff} ₽/${meter.unit}',
            period: '${_formatDate(periodStart)} - ${_formatDate(periodEnd)}',
            referenceId: meter.id,
            sourceType: 'meter',
            isAutoAdded: true,
          ));
          print('✅ ДОБАВЛЕН счетчик: ${meter.name} - $cost ₽');
        } else {
          if (!meter.isActive) {
            print('ℹ️ Счетчик ${meter.name} не активен');
          } else {
            print(
                'ℹ️ Счетчик ${meter.name} не имеет потребления: ${meter.consumption}');
          }
        }
      }

      print('📋 ИТОГО добавлено счетчиков: ${items.length}');
      return items;
    } catch (e) {
      print('❌ Ошибка получения показаний счетчиков: $e');
      return [];
    }
  }

  // ФИНАЛИЗАЦИЯ ПРЕДВАРИТЕЛЬНОГО СЧЕТА
  // ОБНОВЛЯЕМ метод finalizeInvoice - ИСПОЛЬЗУЕМ ПРАВИЛЬНЫЙ ПОИСК
  Future<bool> finalizeInvoice(String invoiceId) async {
    try {
      print('🟢 ФИНАЛИЗАЦИЯ СЧЕТА: $invoiceId');

      // 1. ПОЛУЧАЕМ ПРЕДВАРИТЕЛЬНЫЙ СЧЕТ
      final preliminaryInvoice = await _getInvoice(invoiceId);
      if (preliminaryInvoice == null) {
        print('❌ Счет не найден: $invoiceId');
        return false;
      }

      if (!preliminaryInvoice.isPreliminary) {
        print('❌ Счет уже финализирован: $invoiceId');
        return false;
      }

      print('📊 Финализация счета:');
      print('   - ID: ${preliminaryInvoice.id}');
      print(
          '   - Период: ${preliminaryInvoice.periodStart} - ${preliminaryInvoice.periodEnd}');
      print('   - Сумма: ${preliminaryInvoice.totalAmount} ₽');
      print('   - Позиций: ${preliminaryInvoice.items.length}');

      // 2. ФИНАЛИЗИРУЕМ СЧЕТ
      final finalizedInvoice = preliminaryInvoice.finalize();
      await _firebaseService.updateInvoice(finalizedInvoice);

      // 3. ОБНОВЛЯЕМ УСЛУГИ - ОТМЕЧАЕМ КАК ВЫСТАВЛЕННЫЕ
      await _markServicesAsBilled(finalizedInvoice);

      print('✅ Счет финализирован: $invoiceId');
      return true;
    } catch (e) {
      print('❌ Ошибка финализации счета: $e');
      return false;
    }
  }

  // ОБНОВЛЯЕМ метод getPreliminaryInvoices - ДОБАВЛЯЕМ ПРАВИЛЬНЫЙ ПОИСК
  Future<List<Invoice>> getPreliminaryInvoices(String rentalAgreementId) async {
    try {
      print('🔍 ПОИСК ПРЕДВАРИТЕЛЬНЫХ СЧЕТОВ ДЛЯ ДОГОВОРА: $rentalAgreementId');

      final snapshot = await _firestore
          .collection('invoices')
          .where('rentalAgreementId', isEqualTo: rentalAgreementId)
          .where('isDraft', isEqualTo: true)
          .where('invoiceType', isEqualTo: 'preliminary')
          .orderBy('periodStart', descending: true)
          .get();

      final invoices =
          snapshot.docs.map((doc) => Invoice.fromMap(doc.data())).toList();

      print('📄 Найдено предварительных счетов: ${invoices.length}');
      for (final invoice in invoices) {
        print(
            '   - ${invoice.id}: ${invoice.periodStart} - ${invoice.periodEnd} (${invoice.totalAmount} ₽)');
      }

      return invoices;
    } catch (e) {
      print('❌ Ошибка получения предварительных счетов: $e');
      return [];
    }
  }

  // АВТОМАТИЧЕСКАЯ ГЕНЕРАЦИЯ СЧЕТОВ ПО РАСПИСАНИЮ
  Future<void> autoGenerateInvoices() async {
    try {
      print('🟢 АВТОМАТИЧЕСКАЯ ГЕНЕРАЦИЯ СЧЕТОВ');

      final now = DateTime.now();

      // 1. ПОЛУЧАЕМ ВСЕ АКТИВНЫЕ ДОГОВОРЫ
      final activeAgreements = await _getActiveRentalAgreements();

      print('📊 Найдено активных договоров: ${activeAgreements.length}');

      for (final agreement in activeAgreements) {
        try {
          // 2. ОПРЕДЕЛЯЕМ ТЕКУЩИЙ ПЕРИОД
          final currentPeriod = _getCurrentBillingPeriod(agreement);

          // 3. ГЕНЕРИРУЕМ ПРЕДВАРИТЕЛЬНЫЙ СЧЕТ
          await generatePreliminaryInvoice(
            agreement.id,
            currentPeriod.start,
            currentPeriod.end,
          );

          print('✅ Счет сгенерирован для договора: ${agreement.id}');
        } catch (e) {
          print('❌ Ошибка генерации счета для договора ${agreement.id}: $e');
        }
      }

      print('✅ Автоматическая генерация счетов завершена');
    } catch (e) {
      print('❌ Ошибка автоматической генерации счетов: $e');
    }
  }

  // ОБНОВЛЕНИЕ ПРЕДВАРИТЕЛЬНОГО СЧЕТА С НОВЫМИ ДАННЫМИ
  Future<Invoice?> updatePreliminaryInvoice(
    String invoiceId, {
    List<InvoiceItem>? newItems,
    bool? includeRent,
    bool? includeServices,
    bool? includeMeters,
  }) async {
    try {
      print('🟢 ОБНОВЛЕНИЕ ПРЕДВАРИТЕЛЬНОГО СЧЕТА: $invoiceId');

      final invoice = await _getInvoice(invoiceId);
      if (invoice == null || !invoice.isPreliminary) {
        print('❌ Предварительный счет не найден');
        return null;
      }

      List<InvoiceItem> updatedItems = [];

      // СОХРАНЯЕМ РУЧНЫЕ ПОЗИЦИИ
      final manualItems =
          invoice.items.where((item) => !item.isAutoAdded).toList();
      updatedItems.addAll(manualItems);

      // ДОБАВЛЯЕМ АВТОМАТИЧЕСКИЕ ПОЗИЦИИ ПО НОВЫМ ПРАВИЛАМ
      if (includeRent ?? true) {
        final rentItem = invoice.items.firstWhere(
          (item) => item.type == 'rent',
          orElse: () => InvoiceItem(
            id: 'rent_${DateTime.now().millisecondsSinceEpoch}',
            name: 'Арендная плата',
            type: 'rent',
            amount: 0,
            sourceType: 'rent',
            isAutoAdded: true,
          ),
        );
        updatedItems.add(rentItem);
      }

      if (includeServices ?? true) {
        final serviceItems =
            invoice.items.where((item) => item.type == 'service').toList();
        updatedItems.addAll(serviceItems);
      }

      if (includeMeters ?? true) {
        final meterItems =
            invoice.items.where((item) => item.type == 'counter').toList();
        updatedItems.addAll(meterItems);
      }

      // ДОБАВЛЯЕМ НОВЫЕ РУЧНЫЕ ПОЗИЦИИ
      if (newItems != null) {
        updatedItems.addAll(newItems);
      }

      // ОБНОВЛЯЕМ СЧЕТ
      final updatedInvoice = invoice.updateItems(updatedItems);
      await _firebaseService.updateInvoice(updatedInvoice);

      print('✅ Предварительный счет обновлен: $invoiceId');
      return updatedInvoice;
    } catch (e) {
      print('❌ Ошибка обновления предварительного счета: $e');
      return null;
    }
  }

  // ПОЛУЧЕНИЕ ГРАФИКА ПЛАТЕЖЕЙ ДЛЯ ДОГОВОРА
  Future<List<Invoice>> getPaymentSchedule(String rentalAgreementId) async {
    try {
      print('🟢 ПОЛУЧЕНИЕ ГРАФИКА ПЛАТЕЖЕЙ ДЛЯ ДОГОВОРА: $rentalAgreementId');

      // 1. ПОЛУЧАЕМ ВСЕ СЧЕТА ПО ДОГОВОРУ
      final allInvoices = await _getInvoicesByAgreement(rentalAgreementId);

      // 2. СОРТИРУЕМ ПО ПЕРИОДУ (от старых к новым)
      allInvoices.sort((a, b) => a.periodStart.compareTo(b.periodStart));

      print('📊 Найдено счетов в графике: ${allInvoices.length}');
      return allInvoices;
    } catch (e) {
      print('❌ Ошибка получения графика платежей: $e');
      return [];
    }
  }

  // ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ

  Future<RentalAgreement?> _getRentalAgreement(String agreementId) async {
    try {
      final doc = await _firestore
          .collection('rental_agreements')
          .doc(agreementId)
          .get();
      return doc.exists ? RentalAgreement.fromMap(doc.data()!) : null;
    } catch (e) {
      print('❌ Ошибка получения договора: $e');
      return null;
    }
  }

  Future<Property?> _getProperty(String propertyId) async {
    try {
      final doc =
          await _firestore.collection('properties').doc(propertyId).get();
      return doc.exists ? Property.fromMap(doc.data()!) : null;
    } catch (e) {
      print('❌ Ошибка получения недвижимости: $e');
      return null;
    }
  }

  Future<Invoice?> _getInvoice(String invoiceId) async {
    try {
      final doc = await _firestore.collection('invoices').doc(invoiceId).get();
      return doc.exists ? Invoice.fromMap(doc.data()!) : null;
    } catch (e) {
      print('❌ Ошибка получения счета: $e');
      return null;
    }
  }

  Future<List<Service>> _getMonthlyServicesForProperty(
      String propertyId) async {
    try {
      final snapshot = await _firestore
          .collection('services')
          .where('propertyId', isEqualTo: propertyId)
          .where('isActive', isEqualTo: true)
          .get();

      return snapshot.docs
          .map((doc) => Service.fromMap(doc.data()))
          .where((service) => service.isMonthly)
          .toList();
    } catch (e) {
      print('❌ Ошибка получения услуг: $e');
      return [];
    }
  }

  Future<List<RentalAgreement>> _getActiveRentalAgreements() async {
    try {
      final snapshot = await _firestore
          .collection('rental_agreements')
          .where('status', isEqualTo: 'active')
          .get();

      return snapshot.docs
          .map((doc) => RentalAgreement.fromMap(doc.data()))
          .toList();
    } catch (e) {
      print('❌ Ошибка получения активных договоров: $e');
      return [];
    }
  }

  Future<List<Invoice>> _getInvoicesByAgreement(
      String rentalAgreementId) async {
    try {
      final snapshot = await _firestore
          .collection('invoices')
          .where('rentalAgreementId', isEqualTo: rentalAgreementId)
          .orderBy('periodStart', descending: false)
          .get();

      return snapshot.docs.map((doc) => Invoice.fromMap(doc.data())).toList();
    } catch (e) {
      print('❌ Ошибка получения счетов по договору: $e');
      return [];
    }
  }

  Future<bool> _checkMissingMeterReadings(
      String propertyId, DateTime periodEnd) async {
    try {
      final meters =
          await _firebaseService.getPropertyMetersStream(propertyId).first;
      final activeMeters = meters.where((m) => m.isActive);

      // Проверяем, что у всех счетчиков есть показания за период
      for (final meter in activeMeters) {
        if (meter.lastReadingDate == null ||
            meter.lastReadingDate!.isBefore(periodEnd)) {
          return true;
        }
      }

      return false;
    } catch (e) {
      print('❌ Ошибка проверки показаний счетчиков: $e');
      return true;
    }
  }

  Future<void> _markServicesAsBilled(Invoice invoice) async {
    try {
      for (final item in invoice.items) {
        if (item.type == 'service' && item.referenceId != null) {
          final service = await _getService(item.referenceId!);
          if (service != null) {
            final updatedService = service.markAsBilled(invoice.finalizedAt!);
            await _firebaseService.updateService(updatedService);
          }
        }
      }
    } catch (e) {
      print('❌ Ошибка отметки услуг как выставленных: $e');
    }
  }

  Future<Service?> _getService(String serviceId) async {
    try {
      final doc = await _firestore.collection('services').doc(serviceId).get();
      return doc.exists ? Service.fromMap(doc.data()!) : null;
    } catch (e) {
      print('❌ Ошибка получения услуги: $e');
      return null;
    }
  }

  // ОПРЕДЕЛЕНИЕ ТЕКУЩЕГО БИЛЛИНГ-ПЕРИОДА
  BillingPeriod _getCurrentBillingPeriod(RentalAgreement agreement) {
    final now = DateTime.now();
    final periodStart = DateTime(now.year, now.month, agreement.paymentDay);
    final periodEnd =
        DateTime(now.year, now.month + 1, agreement.paymentDay - 1);

    return BillingPeriod(periodStart, periodEnd);
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }
}

// ВСПОМОГАТЕЛЬНЫЙ КЛАСС ДЛЯ ПЕРИОДОВ
class BillingPeriod {
  final DateTime start;
  final DateTime end;

  BillingPeriod(this.start, this.end);

  @override
  String toString() {
    return '${start.day.toString().padLeft(2, '0')}.${start.month.toString().padLeft(2, '0')} - ${end.day.toString().padLeft(2, '0')}.${end.month.toString().padLeft(2, '0')}';
  }
}
