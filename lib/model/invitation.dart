class Invitation {
  final String id;
  final String propertyId;
  final String ownerId;
  final String tenantId;
  final String tenantEmail; // ДОБАВИТЬ
  final String tenantPhone; // ДОБАВИТЬ
  final String status; // 'pending', 'accepted', 'declined'
  final DateTime createdAt;
  final DateTime? respondedAt;

  Invitation({
    required this.id,
    required this.propertyId,
    required this.ownerId,
    required this.tenantId,
    required this.tenantEmail, // ДОБАВИТЬ
    required this.tenantPhone, // ДОБАВИТЬ
    this.status = 'pending',
    required this.createdAt,
    this.respondedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'propertyId': propertyId,
      'ownerId': ownerId,
      'tenantId': tenantId,
      'tenantEmail': tenantEmail, // ДОБАВИТЬ
      'tenantPhone': tenantPhone, // ДОБАВИТЬ
      'status': status,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'respondedAt': respondedAt?.millisecondsSinceEpoch,
    };
  }

  static Invitation fromMap(Map<String, dynamic> map) {
    return Invitation(
      id: map['id'] ?? '',
      propertyId: map['propertyId'] ?? '',
      ownerId: map['ownerId'] ?? '',
      tenantId: map['tenantId'] ?? '',
      tenantEmail: map['tenantEmail'] ?? '', // ДОБАВИТЬ
      tenantPhone: map['tenantPhone'] ?? '', // ДОБАВИТЬ
      status: map['status'] ?? 'pending',
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt']),
      respondedAt: map['respondedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['respondedAt'])
          : null,
    );
  }

  Invitation copyWith({
    String? id,
    String? propertyId,
    String? ownerId,
    String? tenantId,
    String? tenantEmail,
    String? tenantPhone,
    String? status,
    DateTime? createdAt,
    DateTime? respondedAt,
  }) {
    return Invitation(
      id: id ?? this.id,
      propertyId: propertyId ?? this.propertyId,
      ownerId: ownerId ?? this.ownerId,
      tenantId: tenantId ?? this.tenantId,
      tenantEmail: tenantEmail ?? this.tenantEmail,
      tenantPhone: tenantPhone ?? this.tenantPhone,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      respondedAt: respondedAt ?? this.respondedAt,
    );
  }
}
