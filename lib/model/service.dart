import 'package:cloud_firestore/cloud_firestore.dart';

class Service {
  final String id;
  final String name;
  final String description;
  final double amount;
  final ServiceType type;
  final String propertyId;
  final String createdBy;
  final DateTime createdAt;
  final bool isActive;

  // НОВЫЕ ПОЛЯ ДЛЯ СИСТЕМЫ БИЛЛИНГА
  final bool includeInNextInvoice; // Включить в следующий счет
  final DateTime? lastBilledDate; // Когда последний раз выставлялась
  final String billingPeriod; // 'monthly', 'one_time', 'quarterly'
  final bool isAutoAdded; // Автоматически добавлять в счета

  Service({
    required this.id,
    required this.name,
    required this.description,
    required this.amount,
    required this.type,
    required this.propertyId,
    required this.createdBy,
    required this.createdAt,
    this.isActive = true,

    // Инициализация новых полей
    this.includeInNextInvoice = true,
    this.lastBilledDate,
    this.billingPeriod = 'monthly',
    this.isAutoAdded = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'amount': amount,
      'type': type.name,
      'propertyId': propertyId,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'isActive': isActive,

      // НОВЫЕ ПОЛЯ В MAP
      'includeInNextInvoice': includeInNextInvoice,
      'lastBilledDate':
          lastBilledDate != null ? Timestamp.fromDate(lastBilledDate!) : null,
      'billingPeriod': billingPeriod,
      'isAutoAdded': isAutoAdded,
    };
  }

  factory Service.fromMap(Map<String, dynamic> map) {
    return Service(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      type: ServiceType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => ServiceType.monthly,
      ),
      propertyId: map['propertyId'] ?? '',
      createdBy: map['createdBy'] ?? '',
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      isActive: map['isActive'] ?? true,

      // ЧТЕНИЕ НОВЫХ ПОЛЕЙ ИЗ MAP
      includeInNextInvoice: map['includeInNextInvoice'] ?? true,
      lastBilledDate: map['lastBilledDate'] != null
          ? (map['lastBilledDate'] as Timestamp).toDate()
          : null,
      billingPeriod: map['billingPeriod'] ?? 'monthly',
      isAutoAdded: map['isAutoAdded'] ?? true,
    );
  }

  Service copyWith({
    String? name,
    String? description,
    double? amount,
    ServiceType? type,
    bool? isActive,

    // НОВЫЕ ПОЛЯ В COPYWITH
    bool? includeInNextInvoice,
    DateTime? lastBilledDate,
    String? billingPeriod,
    bool? isAutoAdded,
  }) {
    return Service(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      propertyId: propertyId,
      createdBy: createdBy,
      createdAt: createdAt,
      isActive: isActive ?? this.isActive,

      // КОПИРОВАНИЕ НОВЫХ ПОЛЕЙ
      includeInNextInvoice: includeInNextInvoice ?? this.includeInNextInvoice,
      lastBilledDate: lastBilledDate ?? this.lastBilledDate,
      billingPeriod: billingPeriod ?? this.billingPeriod,
      isAutoAdded: isAutoAdded ?? this.isAutoAdded,
    );
  }

  // МЕТОД ДЛЯ ПРОВЕРКИ, НУЖНО ЛИ ВКЛЮЧАТЬ В СЧЕТ
  bool shouldIncludeInInvoice(DateTime periodStart, DateTime periodEnd) {
    if (!isActive || !includeInNextInvoice) return false;

    if (type == ServiceType.oneTime) {
      // Разовые услуги включаются только если еще не выставлялись
      return lastBilledDate == null;
    } else if (type == ServiceType.monthly) {
      // Ежемесячные услуги включаются если не выставлялись в этом месяце
      return lastBilledDate == null ||
          lastBilledDate!.month != periodStart.month ||
          lastBilledDate!.year != periodStart.year;
    }
    return false;
  }

  // МЕТОД ДЛЯ ОТМЕТКИ О ВЫСТАВЛЕНИИ В СЧЕТЕ
  Service markAsBilled(DateTime billingDate) {
    return copyWith(
      lastBilledDate: billingDate,
      includeInNextInvoice:
          type == ServiceType.monthly, // Для ежемесячных оставляем true
    );
  }

  bool get isMonthly => type == ServiceType.monthly;
  bool get isOneTime => type == ServiceType.oneTime;

  // НОВЫЙ ГЕТТЕР ДЛЯ ОТОБРАЖЕНИЯ ПЕРИОДИЧНОСТИ
  String get billingPeriodLabel => switch (billingPeriod) {
        'monthly' => 'Ежемесячно',
        'one_time' => 'Однократно',
        'quarterly' => 'Ежеквартально',
        _ => 'Неизвестно',
      };
}

enum ServiceType {
  monthly('Ежемесячная'),
  oneTime('Разовая');

  final String label;
  const ServiceType(this.label);
}
