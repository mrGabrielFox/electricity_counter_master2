// model/notification_model.dart - ОБНОВЛЯЕМ
import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  final String id;
  final String type;
  final String title;
  final String message;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime timestamp;
  final String? propertyId;
  final String? rentalAgreementId;
  final String? invoiceId;
  final String userId;
  final String?
      actionType; // 'view_invoice', 'submit_readings', 'view_agreement'
  final String? actionTargetId;

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.data,
    required this.isRead,
    required this.timestamp,
    this.propertyId,
    this.rentalAgreementId,
    this.invoiceId,
    required this.userId,
    this.actionType,
    this.actionTargetId,
  });

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] ?? '',
      type: map['type'] ?? '',
      title: map['title'] ?? '',
      message: map['message'] ?? '',
      data: Map<String, dynamic>.from(map['data'] ?? {}),
      isRead: map['isRead'] ?? false,
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      propertyId: map['propertyId'],
      rentalAgreementId: map['rentalAgreementId'],
      invoiceId: map['invoiceId'],
      userId: map['userId'] ?? '',
      actionType: map['actionType'],
      actionTargetId: map['actionTargetId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'title': title,
      'message': message,
      'data': data,
      'isRead': isRead,
      'timestamp': Timestamp.fromDate(timestamp),
      'propertyId': propertyId,
      'rentalAgreementId': rentalAgreementId,
      'invoiceId': invoiceId,
      'userId': userId,
      'actionType': actionType,
      'actionTargetId': actionTargetId,
    };
  }

  AppNotification markAsRead() {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      message: message,
      data: data,
      isRead: true,
      timestamp: timestamp,
      propertyId: propertyId,
      rentalAgreementId: rentalAgreementId,
      invoiceId: invoiceId,
      userId: userId,
      actionType: actionType,
      actionTargetId: actionTargetId,
    );
  }

  // Типы уведомлений
  static const counterReminder = 'counter_reminder';
  static const paymentReminder = 'payment_reminder';
  static const paymentOverdue = 'payment_overdue';
  static const invoiceCreated = 'invoice_created';
  static const invoicePaid = 'invoice_paid';
  static const invitationReceived = 'invitation_received';
  static const agreementConfirmed = 'agreement_confirmed';
  static const agreementTerminated = 'agreement_terminated';
  static const systemAlert = 'system_alert';

  // Действия
  static const actionViewInvoice = 'view_invoice';
  static const actionSubmitReadings = 'submit_readings';
  static const actionViewAgreement = 'view_agreement';
  static const actionViewProperty = 'view_property';
}

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Создание уведомления
  Future<void> createNotification(AppNotification notification) async {
    try {
      await _firestore
          .collection('notifications')
          .doc(notification.id)
          .set(notification.toMap());
    } catch (e) {
      print('Error creating notification: $e');
    }
  }

  // Получение уведомлений пользователя
  Stream<List<AppNotification>> getUserNotifications(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppNotification.fromMap(doc.data()))
            .toList());
  }

  // Отметка уведомления как прочитанного
  Future<void> markAsRead(String notificationId) async {
    try {
      await _firestore
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e) {
      print('Error marking notification as read: $e');
    }
  }

  // Отметка всех уведомлений как прочитанных
  Future<void> markAllAsRead(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      print('Error marking all notifications as read: $e');
    }
  }

  // Удаление уведомления
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).delete();
    } catch (e) {
      print('Error deleting notification: $e');
    }
  }

  // Получение количества непрочитанных уведомлений
  Stream<int> getUnreadCount(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }
}
