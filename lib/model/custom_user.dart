import 'package:firebase_auth/firebase_auth.dart';

class CustomUser {
  final String uid;
  final String name;
  final String surname;
  final String email;
  final String phone;
  final String status;
  final String? profileImageUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final TelegramData? telegramData;

  CustomUser({
    required this.uid,
    required this.name,
    required this.surname,
    required this.email,
    required this.phone,
    required this.status,
    this.profileImageUrl,
    this.createdAt,
    this.updatedAt,
    this.telegramData,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'surname': surname,
      'email': email,
      'phone': phone,
      'status': status,
      'profileImageUrl': profileImageUrl,
      'createdAt': createdAt?.millisecondsSinceEpoch ??
          DateTime.now().millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'telegramData': telegramData?.toMap(),
    };
  }

  static CustomUser fromMap(Map<String, dynamic> map) {
    return CustomUser(
      uid: map['uid'] ?? '',
      name: map['name'] ?? 'Имя',
      surname: map['surname'] ?? 'Фамилия',
      email: map['email'] ?? '',
      phone: map['phone'] ?? 'Не указан',
      status: map['status'] ?? 'Арендодатель',
      profileImageUrl: map['profileImageUrl'],
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'])
          : DateTime.now(),
      telegramData: TelegramData.fromMap(map['telegramData']),
    );
  }

  // Для Telegram используем Firebase Auth, поэтому этот метод не должен создавать пользователя самостоятельно
  static CustomUser fromTelegram({
    required String telegramId,
    required String firstName,
    required String? lastName,
    required String? username,
    required String? phone,
  }) {
    return CustomUser(
      uid: '', // Будет установлен позже из Firebase Auth
      name: firstName,
      surname: lastName ?? '',
      email: username != null ? '$username@telegram' : 'user@telegram',
      phone: phone ?? 'Не указан',
      status: 'Арендодатель',
      createdAt: DateTime.now(),
    );
  }

  static CustomUser fromFirebaseUser(
    User user, {
    String name = 'Имя',
    String surname = 'Фамилия',
    String phone = 'Не указан',
    String status = 'Арендодатель',
  }) {
    return CustomUser(
      uid: user.uid,
      name: name,
      surname: surname,
      email: user.email ?? '',
      phone: phone,
      status: status,
      createdAt: DateTime.now(),
    );
  }

  CustomUser copyWith({
    String? uid,
    String? name,
    String? surname,
    String? email,
    String? phone,
    String? status,
    String? profileImageUrl,
    TelegramData? telegramData,
  }) {
    return CustomUser(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      surname: surname ?? this.surname,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      status: status ?? this.status,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      telegramData: telegramData ?? this.telegramData,
    );
  }

  String get fullName => '$name $surname';

  bool get isLandlord => status == 'Арендодатель';
  bool get isTenant => status == 'Арендатор';
}

class TelegramData {
  final String telegramId;
  final String? username;
  final String firstName;
  final String? lastName;

  TelegramData({
    required this.telegramId,
    required this.username,
    required this.firstName,
    this.lastName,
  });

  Map<String, dynamic> toMap() {
    return {
      'telegramId': telegramId,
      'username': username,
      'firstName': firstName,
      'lastName': lastName,
    };
  }

  static TelegramData? fromMap(Map<String, dynamic>? map) {
    if (map == null) return null;
    return TelegramData(
      telegramId: map['telegramId'] ?? '',
      username: map['username'],
      firstName: map['firstName'] ?? '',
      lastName: map['lastName'],
    );
  }
}
