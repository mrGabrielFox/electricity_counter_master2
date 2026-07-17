import 'package:cloud_firestore/cloud_firestore.dart';

class Meter {
  final String id;
  final String name;
  final String type;
  final String meterNumber;
  final double currentReading;
  final double previousReading;
  final String unit;
  final double tariff;
  final DateTime installationDate;
  final DateTime? lastReadingDate;
  final String propertyId;
  final String ownerId;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Meter({
    required this.id,
    required this.name,
    required this.type,
    required this.meterNumber,
    required this.currentReading,
    required this.previousReading,
    required this.unit,
    required this.tariff,
    required this.installationDate,
    this.lastReadingDate,
    required this.propertyId,
    required this.ownerId,
    this.isActive = true,
    required this.createdAt,
    this.updatedAt,
  });

  double get consumption => currentReading - previousReading;
  double get currentCost => consumption * tariff;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'meterNumber': meterNumber,
      'currentReading': currentReading,
      'previousReading': previousReading,
      'unit': unit,
      'tariff': tariff,
      'installationDate': Timestamp.fromDate(installationDate),
      'lastReadingDate':
          lastReadingDate != null ? Timestamp.fromDate(lastReadingDate!) : null,
      'propertyId': propertyId,
      'ownerId': ownerId,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null
          ? Timestamp.fromDate(updatedAt!)
          : Timestamp.fromDate(DateTime.now()),
    };
  }

  factory Meter.fromMap(Map<String, dynamic> map) {
    return Meter(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      type: map['type'] ?? '',
      meterNumber: map['meterNumber'] ?? '',
      currentReading: (map['currentReading'] ?? 0).toDouble(),
      previousReading: (map['previousReading'] ?? 0).toDouble(),
      unit: map['unit'] ?? 'кВт·ч',
      tariff: (map['tariff'] ?? 0).toDouble(),
      installationDate: (map['installationDate'] as Timestamp).toDate(),
      lastReadingDate: map['lastReadingDate'] != null
          ? (map['lastReadingDate'] as Timestamp).toDate()
          : null,
      propertyId: map['propertyId'] ?? '',
      ownerId: map['ownerId'] ?? '',
      isActive: map['isActive'] ?? true,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: map['updatedAt'] != null
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  factory Meter.fromFirestore(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>;
    return Meter.fromMap(map);
  }

  Meter copyWith({
    String? id,
    String? name,
    String? type,
    String? meterNumber,
    double? currentReading,
    double? previousReading,
    String? unit,
    double? tariff,
    DateTime? installationDate,
    DateTime? lastReadingDate,
    String? propertyId,
    String? ownerId,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Meter(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      meterNumber: meterNumber ?? this.meterNumber,
      currentReading: currentReading ?? this.currentReading,
      previousReading: previousReading ?? this.previousReading,
      unit: unit ?? this.unit,
      tariff: tariff ?? this.tariff,
      installationDate: installationDate ?? this.installationDate,
      lastReadingDate: lastReadingDate ?? this.lastReadingDate,
      propertyId: propertyId ?? this.propertyId,
      ownerId: ownerId ?? this.ownerId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Meter submitReading(double newReading, DateTime readingDate) {
    return copyWith(
      previousReading: currentReading,
      currentReading: newReading,
      lastReadingDate: readingDate,
      updatedAt: DateTime.now(),
    );
  }
}

class MeterTypes {
  static const List<String> types = [
    'Электричество',
    'Вода',
    'Газ',
    'Отопление',
  ];

  static const Map<String, String> units = {
    'Электричество': 'кВт·ч',
    'Вода': 'м³',
    'Газ': 'м³',
    'Отопление': 'Гкал',
  };

  static const Map<String, double> defaultTariffs = {
    'Электричество': 5.5,
    'Вода': 45.0,
    'Газ': 8.5,
    'Отопление': 1800.0,
  };
}
