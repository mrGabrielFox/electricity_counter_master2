class Property {
  final String id;
  final String name;
  final String city;
  final String street;
  final String house;
  final String apartment;
  final double? rentPrice;
  final int paymentDay;
  final double? area;
  final int? rooms;
  final int? floor;
  final String? description;
  final List<String> imageUrls;
  final String ownerId;
  final List<String> invitedTenants;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Property({
    required this.id,
    required this.name,
    required this.city,
    required this.street,
    required this.house,
    required this.apartment,
    this.rentPrice,
    required this.paymentDay,
    this.area,
    this.rooms,
    this.floor,
    this.description,
    required this.imageUrls,
    required this.ownerId,
    required this.invitedTenants,
    this.status = 'свободно',
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'city': city,
      'street': street,
      'house': house,
      'apartment': apartment,
      'rentPrice': rentPrice,
      'paymentDay': paymentDay,
      'area': area,
      'rooms': rooms,
      'floor': floor,
      'description': description,
      'imageUrls': imageUrls,
      'ownerId': ownerId,
      'invitedTenants': invitedTenants,
      'status': status,
      'createdAt': createdAt?.millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    };
  }

  static Property fromMap(Map<String, dynamic> map) {
    return Property(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      city: map['city'] ?? '',
      street: map['street'] ?? '',
      house: map['house'] ?? '',
      apartment: map['apartment'] ?? '',
      rentPrice: (map['rentPrice'] ?? 0).toDouble(),
      paymentDay: (map['paymentDay'] ?? 1).toInt(),
      area: map['area']?.toDouble(),
      rooms: map['rooms']?.toInt(),
      floor: map['floor']?.toInt(),
      description: map['description'],
      imageUrls: List<String>.from(map['imageUrls'] ?? []),
      ownerId: map['ownerId'] ?? '',
      invitedTenants: List<String>.from(map['invitedTenants'] ?? []),
      status: map['status'] ?? 'свободно',
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : null,
      updatedAt: map['updatedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'])
          : null,
    );
  }

  Property copyWith({
    String? name,
    String? city,
    String? street,
    String? house,
    String? apartment,
    double? rentPrice,
    int? paymentDay,
    double? area,
    int? rooms,
    int? floor,
    String? description,
    List<String>? imageUrls,
    String? status,
  }) {
    return Property(
      id: id,
      name: name ?? this.name,
      city: city ?? this.city,
      street: street ?? this.street,
      house: house ?? this.house,
      apartment: apartment ?? this.apartment,
      rentPrice: rentPrice ?? this.rentPrice,
      paymentDay: paymentDay ?? this.paymentDay,
      area: area ?? this.area,
      rooms: rooms ?? this.rooms,
      floor: floor ?? this.floor,
      description: description ?? this.description,
      imageUrls: imageUrls ?? this.imageUrls,
      ownerId: ownerId,
      invitedTenants: invitedTenants,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  String get fullAddress =>
      '$city, $street, $house${apartment.isNotEmpty ? ', кв. $apartment' : ''}';

  bool get isOccupied => status == 'занято';
  bool get isAvailable => status == 'свободно';
}
