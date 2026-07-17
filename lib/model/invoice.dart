// lib/model/invoice.dart - ОБНОВЛЯЕМ МОДЕЛЬ

import 'package:cloud_firestore/cloud_firestore.dart';

class Invoice {
  final String id;
  final String propertyId;
  final String rentalAgreementId;
  final String tenantId;
  final DateTime periodStart;
  final DateTime periodEnd;
  final DateTime dueDate;
  final double totalAmount;
  final double paidAmount;
  final double penaltyAmount;
  final String status;
  final List<InvoiceItem> items;
  final DateTime? paymentDate;
  final String? transactionId;
  final String? paymentMethod;
  final DateTime createdAt;
  final DateTime? updatedAt;

  // НОВЫЕ ПОЛЯ ДЛЯ СИСТЕМЫ ПРЕДВАРИТЕЛЬНЫХ СЧЕТОВ
  final bool isDraft; // true = предварительный, false = финальный
  final DateTime? finalizedAt; // Когда был финализирован
  final String invoiceType; // 'preliminary', 'final'
  final String? parentInvoiceId; // Для версионирования
  final int version; // Версия счета

  Invoice({
    required this.id,
    required this.propertyId,
    required this.rentalAgreementId,
    required this.tenantId,
    required this.periodStart,
    required this.periodEnd,
    required this.dueDate,
    required this.totalAmount,
    this.paidAmount = 0,
    this.penaltyAmount = 0,
    required this.status,
    required this.items,
    this.paymentDate,
    this.transactionId,
    this.paymentMethod,
    required this.createdAt,
    this.updatedAt,

    // Инициализация новых полей
    this.isDraft = false,
    this.finalizedAt,
    this.invoiceType = 'final',
    this.parentInvoiceId,
    this.version = 1,
  });

  // Геттер для проверки типа счета
  bool get isPreliminary => isDraft && invoiceType == 'preliminary';
  bool get isFinal => !isDraft && invoiceType == 'final';

  // Метод для финализации счета
  Invoice finalize() {
    return copyWith(
      isDraft: false,
      finalizedAt: DateTime.now(),
      invoiceType: 'final',
      status: status == 'draft' ? 'pending' : status,
      version: version + 1,
      updatedAt: DateTime.now(),
    );
  }

  // Метод для создания новой версии предварительного счета
  Invoice createNewVersion(List<InvoiceItem> newItems) {
    return copyWith(
      items: newItems,
      totalAmount: newItems.fold(0.0, (sum, item) => sum! + item.total),
      version: version + 1,
      updatedAt: DateTime.now(),
    );
  }

  // Метод для обновления позиций счета
  Invoice updateItems(List<InvoiceItem> newItems) {
    final newTotal = newItems.fold(0.0, (sum, item) => sum + item.total);
    return copyWith(
      items: newItems,
      totalAmount: newTotal,
      updatedAt: DateTime.now(),
    );
  }

  // Остальные методы остаются без изменений...
  double get remainingAmount => totalAmount - paidAmount + penaltyAmount;
  bool get isOverdue => dueDate.isBefore(DateTime.now()) && status != 'paid';
  bool get isPartiallyPaid => paidAmount > 0 && paidAmount < totalAmount;
  int get daysOverdue =>
      isOverdue ? DateTime.now().difference(dueDate).inDays : 0;
  bool get isPaid => status == 'paid';
  bool get isPending => status == 'pending';
  bool get isDraftStatus => status == 'draft';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'propertyId': propertyId,
      'rentalAgreementId': rentalAgreementId,
      'tenantId': tenantId,
      'periodStart': Timestamp.fromDate(periodStart),
      'periodEnd': Timestamp.fromDate(periodEnd),
      'dueDate': Timestamp.fromDate(dueDate),
      'totalAmount': totalAmount,
      'paidAmount': paidAmount,
      'penaltyAmount': penaltyAmount,
      'status': status,
      'items': items.map((item) => item.toMap()).toList(),
      'paymentDate':
          paymentDate != null ? Timestamp.fromDate(paymentDate!) : null,
      'transactionId': transactionId,
      'paymentMethod': paymentMethod,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,

      // НОВЫЕ ПОЛЯ В MAP
      'isDraft': isDraft,
      'finalizedAt':
          finalizedAt != null ? Timestamp.fromDate(finalizedAt!) : null,
      'invoiceType': invoiceType,
      'parentInvoiceId': parentInvoiceId,
      'version': version,
    };
  }

  factory Invoice.fromMap(Map<String, dynamic> map) {
    return Invoice(
      id: map['id'] ?? '',
      propertyId: map['propertyId'] ?? '',
      rentalAgreementId: map['rentalAgreementId'] ?? '',
      tenantId: map['tenantId'] ?? '',
      periodStart: _toDateTime(map['periodStart']),
      periodEnd: _toDateTime(map['periodEnd']),
      dueDate: _toDateTime(map['dueDate']),
      totalAmount: _toDouble(map['totalAmount']),
      paidAmount: _toDouble(map['paidAmount']),
      penaltyAmount: _toDouble(map['penaltyAmount']),
      status: map['status'] ?? 'draft',
      items: _toInvoiceItems(map['items']),
      paymentDate:
          map['paymentDate'] != null ? _toDateTime(map['paymentDate']) : null,
      transactionId: map['transactionId'],
      paymentMethod: map['paymentMethod'],
      createdAt: _toDateTime(map['createdAt']),
      updatedAt:
          map['updatedAt'] != null ? _toDateTime(map['updatedAt']) : null,

      // ЧТЕНИЕ НОВЫХ ПОЛЕЙ ИЗ MAP
      isDraft: map['isDraft'] ?? false,
      finalizedAt:
          map['finalizedAt'] != null ? _toDateTime(map['finalizedAt']) : null,
      invoiceType: map['invoiceType'] ?? 'final',
      parentInvoiceId: map['parentInvoiceId'],
      version: (map['version'] ?? 1).toInt(),
    );
  }

  Invoice copyWith({
    String? id,
    String? propertyId,
    String? rentalAgreementId,
    String? tenantId,
    DateTime? periodStart,
    DateTime? periodEnd,
    DateTime? dueDate,
    double? totalAmount,
    double? paidAmount,
    double? penaltyAmount,
    String? status,
    List<InvoiceItem>? items,
    DateTime? paymentDate,
    String? transactionId,
    String? paymentMethod,
    DateTime? createdAt,
    DateTime? updatedAt,

    // НОВЫЕ ПОЛЯ В COPYWITH
    bool? isDraft,
    DateTime? finalizedAt,
    String? invoiceType,
    String? parentInvoiceId,
    int? version,
  }) {
    return Invoice(
      id: id ?? this.id,
      propertyId: propertyId ?? this.propertyId,
      rentalAgreementId: rentalAgreementId ?? this.rentalAgreementId,
      tenantId: tenantId ?? this.tenantId,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      dueDate: dueDate ?? this.dueDate,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      penaltyAmount: penaltyAmount ?? this.penaltyAmount,
      status: status ?? this.status,
      items: items ?? this.items,
      paymentDate: paymentDate ?? this.paymentDate,
      transactionId: transactionId ?? this.transactionId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,

      // КОПИРОВАНИЕ НОВЫХ ПОЛЕЙ
      isDraft: isDraft ?? this.isDraft,
      finalizedAt: finalizedAt ?? this.finalizedAt,
      invoiceType: invoiceType ?? this.invoiceType,
      parentInvoiceId: parentInvoiceId ?? this.parentInvoiceId,
      version: version ?? this.version,
    );
  }

  // Статические методы-помощники остаются без изменений
  static DateTime _toDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static List<InvoiceItem> _toInvoiceItems(dynamic value) {
    if (value == null) return [];
    if (value is List) {
      return value.map((item) {
        if (item is Map<String, dynamic>) {
          return InvoiceItem.fromMap(item);
        }
        return InvoiceItem(
          id: '',
          name: 'Unknown',
          type: 'unknown',
          amount: 0.0,
          quantity: 1,
        );
      }).toList();
    }
    return [];
  }

  // Метод для добавления платежа
  Invoice addPayment(double amount, String method, String transactionId) {
    final newPaidAmount = paidAmount + amount;
    final newStatus = newPaidAmount >= totalAmount
        ? 'paid'
        : newPaidAmount > 0
            ? 'partially_paid'
            : status;

    return copyWith(
      paidAmount: newPaidAmount,
      status: newStatus,
      paymentDate: DateTime.now(),
      paymentMethod: method,
      transactionId: transactionId,
      updatedAt: DateTime.now(),
    );
  }

  // Метод для добавления пени
  Invoice addPenalty(double penalty) {
    return copyWith(
      penaltyAmount: penaltyAmount + penalty,
      updatedAt: DateTime.now(),
    );
  }
}

class InvoiceItem {
  final String id;
  final String name;
  final String type; // 'rent', 'counter', 'service', 'penalty', 'manual'
  final double amount;
  final int quantity;
  final String? description;
  final String? period;
  final String? referenceId; // ID связанной сущности (meterId, serviceId)

  // НОВЫЕ ПОЛЯ ДЛЯ СИСТЕМЫ АВТОМАТИЧЕСКОГО БИЛЛИНГА
  final String? sourceType; // 'rent', 'service', 'meter', 'manual'
  final bool isAutoAdded; // Автоматически добавленная позиция

  InvoiceItem({
    required this.id,
    required this.name,
    required this.type,
    required this.amount,
    this.quantity = 1,
    this.description,
    this.period,
    this.referenceId,

    // Инициализация новых полей
    this.sourceType,
    this.isAutoAdded = false,
  });

  double get total => amount * quantity;

  factory InvoiceItem.fromMap(Map<String, dynamic> map) {
    return InvoiceItem(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      type: map['type'] ?? '',
      amount: _toDouble(map['amount']),
      quantity: (map['quantity'] ?? 1).toInt(),
      description: map['description'],
      period: map['period'],
      referenceId: map['referenceId'],

      // ЧТЕНИЕ НОВЫХ ПОЛЕЙ ИЗ MAP
      sourceType: map['sourceType'],
      isAutoAdded: map['isAutoAdded'] ?? false,
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'amount': amount,
      'quantity': quantity,
      'description': description,
      'period': period,
      'referenceId': referenceId,

      // НОВЫЕ ПОЛЯ В MAP
      'sourceType': sourceType,
      'isAutoAdded': isAutoAdded,
    };
  }

  InvoiceItem copyWith({
    String? id,
    String? name,
    String? type,
    double? amount,
    int? quantity,
    String? description,
    String? period,
    String? referenceId,

    // НОВЫЕ ПОЛЯ В COPYWITH
    String? sourceType,
    bool? isAutoAdded,
  }) {
    return InvoiceItem(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      quantity: quantity ?? this.quantity,
      description: description ?? this.description,
      period: period ?? this.period,
      referenceId: referenceId ?? this.referenceId,

      // КОПИРОВАНИЕ НОВЫХ ПОЛЕЙ
      sourceType: sourceType ?? this.sourceType,
      isAutoAdded: isAutoAdded ?? this.isAutoAdded,
    );
  }

  String get typeDescription => switch (type) {
        'rent' => 'Арендная плата',
        'counter' => 'Коммунальные услуги',
        'service' => 'Дополнительные услуги',
        'penalty' => 'Пеня',
        'manual' => 'Прочее',
        _ => type,
      };
}
