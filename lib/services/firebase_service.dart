import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:electricity_counter_master2/model/service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:electricity_counter_master2/model/invitation.dart';
import 'package:electricity_counter_master2/model/invoice.dart';
import 'package:electricity_counter_master2/model/meter.dart';
import 'package:electricity_counter_master2/model/rental_agreement.dart';
import '../model/property.dart';
import '../model/custom_user.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Метод для проверки текущего пользователя
  User? getCurrentUser() {
    return _auth.currentUser;
  }

  // Метод для входа по email и паролю
  Future<UserCredential> signInWithEmailAndPassword(
      String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw Exception('Пользователь с таким email не найден');
      } else if (e.code == 'wrong-password') {
        throw Exception('Неверный пароль');
      } else {
        throw Exception('Ошибка входа: ${e.message}');
      }
    }
  }

  // Метод для регистрации
  Future<UserCredential> createUserWithEmailAndPassword(
      String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        throw Exception('Пароль слишком слабый');
      } else if (e.code == 'email-already-in-use') {
        throw Exception('Аккаунт с таким email уже существует');
      } else {
        throw Exception('Ошибка регистрации: ${e.message}');
      }
    }
  }

  // Метод для сброса пароля
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      throw Exception('Ошибка отправки email для сброса пароля: $e');
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw Exception('Ошибка выхода из аккаунта: $e');
    }
  }

  // Stream для отслеживания состояния аутентификации
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // PROPERTY METHODS
  Future<void> createProperty(Property property) async {
    try {
      print('🟢 СОЗДАНИЕ НЕДВИЖИМОСТИ: ${property.id}');
      await _firestore
          .collection('properties')
          .doc(property.id)
          .set(property.toMap());
      print('✅ Недвижимость создана успешно');
    } catch (e) {
      print('❌ Ошибка создания недвижимости: $e');
      throw Exception('Ошибка создания недвижимости: $e');
    }
  }

  Stream<List<Property>> getUserPropertiesStream(String userId) {
    print('🔍 ЗАПРОС НЕДВИЖИМОСТИ ПОЛЬЗОВАТЕЛЯ: $userId');
    return _firestore
        .collection('properties')
        .where('ownerId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      print('📄 Найдено недвижимости: ${snapshot.docs.length}');
      return snapshot.docs.map((doc) => Property.fromMap(doc.data())).toList();
    });
  }

  Future<void> updateProperty(Property property) async {
    try {
      await _firestore
          .collection('properties')
          .doc(property.id)
          .update(property.toMap());
    } catch (e) {
      throw Exception('Ошибка обновления недвижимости: $e');
    }
  }

  Future<void> deleteProperty(String propertyId) async {
    try {
      await _firestore.collection('properties').doc(propertyId).delete();
    } catch (e) {
      throw Exception('Ошибка удаления недвижимости: $e');
    }
  }

  // USER METHODS
  Future<CustomUser?> findUserByTelegramId(String telegramId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('telegramData.telegramId', isEqualTo: telegramId)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return CustomUser.fromMap(snapshot.docs.first.data());
      }
      return null;
    } catch (e) {
      throw Exception('Ошибка поиска пользователя: $e');
    }
  }

  Future<void> createUserFromTelegram(CustomUser user) async {
    try {
      await _firestore.collection('users').doc(user.uid).set(user.toMap());
    } catch (e) {
      throw Exception('Ошибка создания пользователя: $e');
    }
  }

  // METER METHODS
  Future<void> createMeter(Meter meter) async {
    try {
      await _firestore.collection('meters').doc(meter.id).set(meter.toMap());
    } catch (e) {
      throw Exception('Ошибка создания счетчика: $e');
    }
  }

  Stream<List<Meter>> getPropertyMetersStream(String propertyId) {
    print('🔍 ЗАПРОС СЧЕТЧИКОВ ДЛЯ НЕДВИЖИМОСТИ: $propertyId');
    return _firestore
        .collection('meters')
        .where('propertyId', isEqualTo: propertyId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      print('📄 Найдено счетчиков: ${snapshot.docs.length}');
      return snapshot.docs.map((doc) => Meter.fromFirestore(doc)).toList();
    });
  }

  Future<void> updateMeter(Meter meter) async {
    try {
      await _firestore.collection('meters').doc(meter.id).update(meter.toMap());
    } catch (e) {
      throw Exception('Ошибка обновления счетчика: $e');
    }
  }

  Future<void> submitMeterReading(String meterId, double newReading) async {
    try {
      final meterDoc = await _firestore.collection('meters').doc(meterId).get();
      if (!meterDoc.exists) {
        throw Exception('Счетчик не найден');
      }

      final meter = Meter.fromMap(meterDoc.data()!);
      final updatedMeter = meter.submitReading(newReading, DateTime.now());

      await _firestore
          .collection('meters')
          .doc(meterId)
          .update(updatedMeter.toMap());

      await _firestore.collection('meter_readings').add({
        'meterId': meterId,
        'previousReading': meter.currentReading,
        'newReading': newReading,
        'consumption': newReading - meter.currentReading,
        'cost': (newReading - meter.currentReading) * meter.tariff,
        'readingDate': Timestamp.fromDate(DateTime.now()),
        'submittedBy': meter.ownerId,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      throw Exception('Ошибка подачи показаний: $e');
    }
  }

  Future<void> deleteMeter(String meterId) async {
    try {
      await _firestore.collection('meters').doc(meterId).delete();
    } catch (e) {
      throw Exception('Ошибка удаления счетчика: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getMeterReadingsHistory(
      String meterId) async {
    try {
      final snapshot = await _firestore
          .collection('meter_readings')
          .where('meterId', isEqualTo: meterId)
          .orderBy('readingDate', descending: true)
          .limit(12)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'previousReading': data['previousReading'],
          'newReading': data['newReading'],
          'consumption': data['consumption'],
          'cost': data['cost'],
          'readingDate': (data['readingDate'] as Timestamp).toDate(),
          'createdAt': (data['createdAt'] as Timestamp).toDate(),
        };
      }).toList();
    } catch (e) {
      throw Exception('Ошибка загрузки истории показаний: $e');
    }
  }

  // RENTAL AGREEMENT METHODS
  Future<void> createRentalAgreement(RentalAgreement agreement) async {
    try {
      print('🟢 СОЗДАНИЕ ДОГОВОРА АРЕНДЫ: ${agreement.id}');
      print('📝 Данные договора:');
      print(' - Property ID: ${agreement.propertyId}');
      print(' - Owner ID: ${agreement.ownerId}');
      print(' - Tenant Email: ${agreement.tenantInfo.email}');
      print(' - Tenant Phone: ${agreement.tenantInfo.phone}');
      print(' - Status: ${agreement.status}');

      await _firestore
          .collection('rental_agreements')
          .doc(agreement.id)
          .set(agreement.toMap());

      print('✅ Договор аренды создан успешно');
    } catch (e) {
      print('❌ Ошибка создания договора: $e');
      throw Exception('Ошибка создания договора: $e');
    }
  }

  Stream<List<RentalAgreement>> getUserRentalAgreementsStream(String userId) {
    print('🔍 ЗАПРОС ВСЕХ ДОГОВОРОВ ПОЛЬЗОВАТЕЛЯ: $userId');

    return _firestore
        .collection('rental_agreements')
        .where(Filter.or(
          Filter('ownerId', isEqualTo: userId),
          Filter('tenantId', isEqualTo: userId),
        ))
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      print('📄 Найдено договоров пользователя: ${snapshot.docs.length}');
      return snapshot.docs
          .map((doc) => RentalAgreement.fromMap(doc.data()))
          .toList();
    });
  }

  Stream<List<RentalAgreement>> getTenantRentalAgreementsStream(
      String tenantId) {
    print('🔍 ЗАПРОС ДОГОВОРОВ АРЕНДАТОРА: $tenantId');
    return _firestore
        .collection('rental_agreements')
        .where('tenantId', isEqualTo: tenantId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      print('📄 Найдено договоров арендатора: ${snapshot.docs.length}');
      for (var doc in snapshot.docs) {
        print(' - Договор: ${doc.id}, статус: ${doc.data()['status']}');
      }
      return snapshot.docs
          .map((doc) => RentalAgreement.fromMap(doc.data()))
          .toList();
    });
  }

  Stream<List<RentalAgreement>> getPendingRentalAgreementsStream() {
    print('🔍 ЗАПРОС PENDING ДОГОВОРОВ');
    return _firestore
        .collection('rental_agreements')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
      print('📄 Найдено pending договоров: ${snapshot.docs.length}');
      for (var doc in snapshot.docs) {
        final data = doc.data();
        print(' - Договор: ${doc.id}');
        print('   Tenant Email: ${data['tenantInfo']['email']}');
        print('   Tenant Phone: ${data['tenantInfo']['phone']}');
      }
      return snapshot.docs
          .map((doc) => RentalAgreement.fromMap(doc.data()))
          .toList();
    });
  }

  Future<void> updateRentalAgreement(RentalAgreement agreement) async {
    try {
      await _firestore
          .collection('rental_agreements')
          .doc(agreement.id)
          .update(agreement.toMap());
    } catch (e) {
      throw Exception('Ошибка обновления договора: $e');
    }
  }

  Future<void> deleteRentalAgreement(String agreementId) async {
    try {
      await _firestore
          .collection('rental_agreements')
          .doc(agreementId)
          .delete();
    } catch (e) {
      throw Exception('Ошибка удаления договора: $e');
    }
  }

  Future<void> confirmRentalAgreement(
      String agreementId, String tenantId) async {
    try {
      await _firestore.collection('rental_agreements').doc(agreementId).update({
        'status': 'active',
        'tenantId': tenantId,
        'confirmedAt': Timestamp.fromDate(DateTime.now()),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      throw Exception('Ошибка подтверждения договора: $e');
    }
  }

  // INVITATION METHODS
  Future<void> createInvitation(Invitation invitation) async {
    try {
      print('🟢 СОЗДАНИЕ ПРИГЛАШЕНИЯ: ${invitation.id}');
      print('📝 Данные приглашения:');
      print(' - Property ID: ${invitation.propertyId}');
      print(' - Tenant Email: ${invitation.tenantEmail}');
      print(' - Tenant Phone: ${invitation.tenantPhone}');
      print(' - Status: ${invitation.status}');

      await _firestore
          .collection('invitations')
          .doc(invitation.id)
          .set(invitation.toMap());

      print('✅ Приглашение создано успешно');
    } catch (e) {
      print('❌ Ошибка создания приглашения: $e');
      throw Exception('Ошибка создания приглашения: $e');
    }
  }

  Future<List<Invitation>> getUserInvitations(
      String email, String phone) async {
    try {
      print('🔍 ПОИСК ПРИГЛАШЕНИЙ ДЛЯ:');
      print(' - Email: $email');
      print(' - Phone: $phone');

      final snapshot = await _firestore
          .collection('invitations')
          .where('tenantEmail', isEqualTo: email)
          .where('status', isEqualTo: 'pending')
          .get();

      print('📄 Найдено приглашений: ${snapshot.docs.length}');

      return snapshot.docs
          .map((doc) => Invitation.fromMap(doc.data()))
          .toList();
    } catch (e) {
      print('❌ Ошибка загрузки приглашений: $e');
      throw Exception('Ошибка загрузки приглашений: $e');
    }
  }

  Stream<List<Invitation>> getUserInvitationsStream(
      String email, String phone) {
    print('🔍 STREAM ПРИГЛАШЕНИЙ ДЛЯ: $email, $phone');
    return _firestore
        .collection('invitations')
        .where('tenantEmail', isEqualTo: email)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
      print('📄 Найдено приглашений в stream: ${snapshot.docs.length}');
      return snapshot.docs
          .map((doc) => Invitation.fromMap(doc.data()))
          .toList();
    });
  }

  // INVOICE METHODS
  Future<void> createInvoice(Invoice invoice) async {
    try {
      await _firestore
          .collection('invoices')
          .doc(invoice.id)
          .set(invoice.toMap());
    } catch (e) {
      throw Exception('Ошибка создания счета: $e');
    }
  }

  Future<void> updateInvoice(Invoice invoice) async {
    try {
      await _firestore
          .collection('invoices')
          .doc(invoice.id)
          .update(invoice.toMap());
    } catch (e) {
      throw Exception('Ошибка обновления счета: $e');
    }
  }

  Future<List<Invoice>> getTenantInvoices(String tenantId) async {
    try {
      final snapshot = await _firestore
          .collection('invoices')
          .where('tenantId', isEqualTo: tenantId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => Invoice.fromMap(doc.data())).toList();
    } catch (e) {
      throw Exception('Ошибка загрузки счетов арендатора: $e');
    }
  }

  Future<List<Invoice>> getOverdueInvoices() async {
    try {
      final now = Timestamp.fromDate(DateTime.now());
      final snapshot = await _firestore
          .collection('invoices')
          .where('status', whereIn: ['pending', 'partially_paid'])
          .where('dueDate', isLessThan: now)
          .get();

      return snapshot.docs.map((doc) => Invoice.fromMap(doc.data())).toList();
    } catch (e) {
      throw Exception('Ошибка загрузки просроченных счетов: $e');
    }
  }

  Stream<List<Invoice>> getUserInvoicesStream(String userId) {
    print('🔍 ЗАПРОС СЧЕТОВ ДЛЯ ПОЛЬЗОВАТЕЛЯ: $userId');

    return _firestore
        .collection('invoices')
        .where('tenantId',
            isEqualTo: userId) // Ищем счета где пользователь - арендатор
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      print(
          '📄 Найдено счетов для пользователя $userId: ${snapshot.docs.length}');

      // ДОБАВЛЯЕМ ДЕТАЛЬНОЕ ЛОГИРОВАНИЕ
      for (var doc in snapshot.docs) {
        final data = doc.data();
        print('   - Счет: ${doc.id}');
        print('     tenantId: ${data['tenantId']}');
        print('     status: ${data['status']}');
        print('     totalAmount: ${data['totalAmount']}');
      }

      return snapshot.docs.map((doc) {
        try {
          return Invoice.fromMap(doc.data());
        } catch (e) {
          print('❌ Ошибка парсинга счета ${doc.id}: $e');
          print('   Данные: ${doc.data()}');
          return Invoice(
            id: doc.id,
            propertyId: '',
            rentalAgreementId: '',
            tenantId: userId,
            periodStart: DateTime.now(),
            periodEnd: DateTime.now(),
            dueDate: DateTime.now(),
            totalAmount: 0,
            status: 'error',
            items: [],
            createdAt: DateTime.now(),
          );
        }
      }).toList();
    });
  }

  Stream<List<Invoice>> getOwnerInvoicesStream(String ownerId) {
    print('🔍 ЗАПРОС СЧЕТОВ ДЛЯ АРЕНДОДАТЕЛЯ: $ownerId');

    // Сначала получаем недвижимости владельца
    return _firestore
        .collection('properties')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .asyncMap((propertiesSnapshot) async {
      final propertyIds = propertiesSnapshot.docs.map((doc) => doc.id).toList();
      print('📊 Найдено недвижимостей владельца: ${propertyIds.length}');

      if (propertyIds.isEmpty) {
        return [];
      }

      // Затем получаем счета для этих недвижимостей
      final invoicesSnapshot = await _firestore
          .collection('invoices')
          .where('propertyId', whereIn: propertyIds)
          .orderBy('createdAt', descending: true)
          .get();

      print(
          '📄 Найдено счетов для арендодателя: ${invoicesSnapshot.docs.length}');

      return invoicesSnapshot.docs.map((doc) {
        try {
          return Invoice.fromMap(doc.data());
        } catch (e) {
          print('❌ Ошибка парсинга счета ${doc.id}: $e');
          return Invoice(
            id: doc.id,
            propertyId: '',
            rentalAgreementId: '',
            tenantId: '',
            periodStart: DateTime.now(),
            periodEnd: DateTime.now(),
            dueDate: DateTime.now(),
            totalAmount: 0,
            status: 'error',
            items: [],
            createdAt: DateTime.now(),
          );
        }
      }).toList();
    });
  }

  Future<void> terminateRentalAgreement(String agreementId) async {
    try {
      print('🟢 РАСТОРЖЕНИЕ ДОГОВОРА: $agreementId');

      // Получаем текущий договор
      final agreementDoc = await _firestore
          .collection('rental_agreements')
          .doc(agreementId)
          .get();

      if (!agreementDoc.exists) {
        throw Exception('Договор не найден');
      }

      // Обновляем статус договора
      await _firestore.collection('rental_agreements').doc(agreementId).update({
        'status': 'terminated',
        'terminatedAt': Timestamp.fromDate(DateTime.now()),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });

      // 🔄 ОБНОВЛЯЕМ СТАТУС НЕДВИЖИМОСТИ
      final agreement = RentalAgreement.fromMap(agreementDoc.data()!);
      await _firestore
          .collection('properties')
          .doc(agreement.propertyId)
          .update({
        'status': 'свободно',
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });

      print('✅ Договор успешно расторгнут, недвижимость освобождена');
    } catch (e) {
      print('❌ Ошибка расторжения договора: $e');
      throw Exception('Ошибка расторжения договора: $e');
    }
  }

// Добавляем метод для полного удаления договора (из истории)
  Future<void> deleteRentalAgreementPermanently(String agreementId) async {
    try {
      await _firestore
          .collection('rental_agreements')
          .doc(agreementId)
          .delete();
      print('✅ Договор полностью удален из истории');
    } catch (e) {
      print('❌ Ошибка удаления договора: $e');
      throw Exception('Ошибка удаления договора: $e');
    }
  }

  // В класс FirebaseService добавляем методы
  Future<CustomUser?> findUserByEmail(String email) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: email.toLowerCase())
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return CustomUser.fromMap(snapshot.docs.first.data());
      }
      return null;
    } catch (e) {
      throw Exception('Ошибка поиска пользователя по email: $e');
    }
  }

  Future<CustomUser?> findUserByPhone(String phone) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('phone', isEqualTo: phone)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return CustomUser.fromMap(snapshot.docs.first.data());
      }
      return null;
    } catch (e) {
      throw Exception('Ошибка поиска пользователя по телефону: $e');
    }
  }

  // SERVICE METHODS
  Future<void> createService(Service service) async {
    try {
      await _firestore
          .collection('services')
          .doc(service.id)
          .set(service.toMap());
    } catch (e) {
      throw Exception('Ошибка создания услуги: $e');
    }
  }

  Stream<List<Service>> getPropertyServicesStream(String propertyId) {
    return _firestore
        .collection('services')
        .where('propertyId', isEqualTo: propertyId)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Service.fromMap(doc.data())).toList());
  }

  Future<void> updateService(Service service) async {
    try {
      await _firestore
          .collection('services')
          .doc(service.id)
          .update(service.toMap());
    } catch (e) {
      throw Exception('Ошибка обновления услуги: $e');
    }
  }

  Future<void> deleteService(String serviceId) async {
    try {
      await _firestore.collection('services').doc(serviceId).update({
        'isActive': false,
      });
    } catch (e) {
      throw Exception('Ошибка удаления услуги: $e');
    }
  }

  Stream<List<Invoice>> getUserInvoicesStreamUniversal(String userId) {
    print('🔍 УНИВЕРСАЛЬНЫЙ ЗАПРОС СЧЕТОВ ДЛЯ: $userId');

    return _firestore
        .collection('invoices')
        .where('tenantId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((tenantInvoicesSnapshot) async {
      print('📄 Счета как арендатора: ${tenantInvoicesSnapshot.docs.length}');

      List<Invoice> allInvoices = [];

      // Добавляем счета как арендатора
      if (tenantInvoicesSnapshot.docs.isNotEmpty) {
        allInvoices.addAll(tenantInvoicesSnapshot.docs
            .map((doc) => Invoice.fromMap(doc.data()))
            .toList());
      }

      // Добавляем счета как арендодателя
      final propertiesSnapshot = await _firestore
          .collection('properties')
          .where('ownerId', isEqualTo: userId)
          .get();

      final propertyIds = propertiesSnapshot.docs.map((doc) => doc.id).toList();
      print('📊 Найдено недвижимостей: ${propertyIds.length}');

      if (propertyIds.isNotEmpty) {
        final ownerInvoicesSnapshot = await _firestore
            .collection('invoices')
            .where('propertyId', whereIn: propertyIds)
            .orderBy('createdAt', descending: true)
            .get();

        print(
            '📄 Счета как арендодателя: ${ownerInvoicesSnapshot.docs.length}');

        allInvoices.addAll(ownerInvoicesSnapshot.docs
            .map((doc) => Invoice.fromMap(doc.data()))
            .toList());
      }

      // Убираем дубликаты (если пользователь одновременно арендатор и арендодатель)
      final uniqueInvoices = allInvoices
          .fold<Map<String, Invoice>>({}, (map, invoice) {
            map[invoice.id] = invoice;
            return map;
          })
          .values
          .toList();

      // Сортируем по дате создания
      uniqueInvoices.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      print('🎯 ИТОГО уникальных счетов: ${uniqueInvoices.length}');
      return uniqueInvoices;
    });
  }
}
