// model/rental_agreement.dart - ОБНОВЛЯЕМ
import 'package:cloud_firestore/cloud_firestore.dart';

class RentalAgreement {
  final String id;
  final String propertyId;
  final String ownerId;
  final String tenantId;
  final DateTime startDate;
  final DateTime endDate;
  final double rentAmount;
  final int paymentDay;
  final int meterReadingDay;
  final double latePaymentPenalty;
  final double lateMeterPenalty;
  final List<RentalService> services;
  final String status; // 'pending', 'active', 'terminated'
  final Map<String, bool> permissions;
  final TenantInfo tenantInfo;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? confirmedAt;
  final DateTime? terminatedAt;

  RentalAgreement({
    required this.id,
    required this.propertyId,
    required this.ownerId,
    required this.tenantId,
    required this.startDate,
    required this.endDate,
    required this.rentAmount,
    required this.paymentDay,
    required this.meterReadingDay,
    required this.latePaymentPenalty,
    required this.lateMeterPenalty,
    required this.services,
    required this.status,
    required this.permissions,
    required this.tenantInfo,
    required this.createdAt,
    this.updatedAt,
    this.confirmedAt,
    this.terminatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'propertyId': propertyId,
      'ownerId': ownerId,
      'tenantId': tenantId,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'rentAmount': rentAmount,
      'paymentDay': paymentDay,
      'meterReadingDay': meterReadingDay,
      'latePaymentPenalty': latePaymentPenalty,
      'lateMeterPenalty': lateMeterPenalty,
      'services': services.map((service) => service.toMap()).toList(),
      'status': status,
      'permissions': permissions,
      'tenantInfo': tenantInfo.toMap(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'confirmedAt':
          confirmedAt != null ? Timestamp.fromDate(confirmedAt!) : null,
      'terminatedAt':
          terminatedAt != null ? Timestamp.fromDate(terminatedAt!) : null,
    };
  }

  factory RentalAgreement.fromMap(Map<String, dynamic> map) {
    return RentalAgreement(
      id: map['id'] ?? '',
      propertyId: map['propertyId'] ?? '',
      ownerId: map['ownerId'] ?? '',
      tenantId: map['tenantId'] ?? '',
      startDate: (map['startDate'] as Timestamp).toDate(),
      endDate: (map['endDate'] as Timestamp).toDate(),
      rentAmount: (map['rentAmount'] ?? 0).toDouble(),
      paymentDay: (map['paymentDay'] ?? 1).toInt(),
      meterReadingDay: (map['meterReadingDay'] ?? 1).toInt(),
      latePaymentPenalty: (map['latePaymentPenalty'] ?? 0).toDouble(),
      lateMeterPenalty: (map['lateMeterPenalty'] ?? 0).toDouble(),
      services: List<RentalService>.from(
          (map['services'] ?? []).map((x) => RentalService.fromMap(x))),
      status: map['status'] ?? 'pending',
      permissions: Map<String, bool>.from(map['permissions'] ?? {}),
      tenantInfo: TenantInfo.fromMap(map['tenantInfo'] ?? {}),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: map['updatedAt'] != null
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
      confirmedAt: map['confirmedAt'] != null
          ? (map['confirmedAt'] as Timestamp).toDate()
          : null,
      terminatedAt: map['terminatedAt'] != null
          ? (map['terminatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  RentalAgreement copyWith({
    String? id,
    String? propertyId,
    String? ownerId,
    String? tenantId,
    DateTime? startDate,
    DateTime? endDate,
    double? rentAmount,
    int? paymentDay,
    int? meterReadingDay,
    double? latePaymentPenalty,
    double? lateMeterPenalty,
    List<RentalService>? services,
    String? status,
    Map<String, bool>? permissions,
    TenantInfo? tenantInfo,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? confirmedAt,
    DateTime? terminatedAt,
  }) {
    return RentalAgreement(
      id: id ?? this.id,
      propertyId: propertyId ?? this.propertyId,
      ownerId: ownerId ?? this.ownerId,
      tenantId: tenantId ?? this.tenantId,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      rentAmount: rentAmount ?? this.rentAmount,
      paymentDay: paymentDay ?? this.paymentDay,
      meterReadingDay: meterReadingDay ?? this.meterReadingDay,
      latePaymentPenalty: latePaymentPenalty ?? this.latePaymentPenalty,
      lateMeterPenalty: lateMeterPenalty ?? this.lateMeterPenalty,
      services: services ?? this.services,
      status: status ?? this.status,
      permissions: permissions ?? this.permissions,
      tenantInfo: tenantInfo ?? this.tenantInfo,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      terminatedAt: terminatedAt ?? this.terminatedAt,
    );
  }

  bool get isPending => status == 'pending';
  bool get isActive => status == 'active';
  bool get isTerminated => status == 'terminated';
  bool get isExpired => endDate.isBefore(DateTime.now());

  // Метод для подтверждения договора арендатором
  RentalAgreement confirm() {
    return copyWith(
      status: 'active',
      confirmedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  // Метод для расторжения договора
  RentalAgreement terminate() {
    return copyWith(
      status: 'terminated',
      terminatedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }
}

class TenantInfo {
  final String firstName;
  final String lastName;
  final String middleName;
  final DateTime birthDate;
  final String passportNumber;
  final String passportIssuedBy;
  final DateTime passportIssueDate;
  final String registrationAddress;
  final String phone;
  final String email;

  TenantInfo({
    required this.firstName,
    required this.lastName,
    required this.middleName,
    required this.birthDate,
    required this.passportNumber,
    required this.passportIssuedBy,
    required this.passportIssueDate,
    required this.registrationAddress,
    required this.phone,
    required this.email,
  });

  Map<String, dynamic> toMap() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'middleName': middleName,
      'birthDate': Timestamp.fromDate(birthDate),
      'passportNumber': passportNumber,
      'passportIssuedBy': passportIssuedBy,
      'passportIssueDate': Timestamp.fromDate(passportIssueDate),
      'registrationAddress': registrationAddress,
      'phone': phone,
      'email': email,
    };
  }

  factory TenantInfo.fromMap(Map<String, dynamic> map) {
    return TenantInfo(
      firstName: map['firstName'] ?? '',
      lastName: map['lastName'] ?? '',
      middleName: map['middleName'] ?? '',
      birthDate: (map['birthDate'] as Timestamp).toDate(),
      passportNumber: map['passportNumber'] ?? '',
      passportIssuedBy: map['passportIssuedBy'] ?? '',
      passportIssueDate: (map['passportIssueDate'] as Timestamp).toDate(),
      registrationAddress: map['registrationAddress'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'] ?? '',
    );
  }

  String get fullName => '$lastName $firstName $middleName';
}

class RentalService {
  final String id;
  final String name;
  final double amount;
  final String type; // 'one_time', 'monthly'
  final String description;
  final DateTime? createdAt;

  RentalService({
    required this.id,
    required this.name,
    required this.amount,
    required this.type,
    required this.description,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'amount': amount,
      'type': type,
      'description': description,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
    };
  }

  factory RentalService.fromMap(Map<String, dynamic> map) {
    return RentalService(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      type: map['type'] ?? 'one_time',
      description: map['description'] ?? '',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  RentalService copyWith({
    String? id,
    String? name,
    double? amount,
    String? type,
    String? description,
    DateTime? createdAt,
  }) {
    return RentalService(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  bool get isMonthly => type == 'monthly';
  bool get isOneTime => type == 'one_time';
}
