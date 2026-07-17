import 'package:flutter/material.dart';
import '../model/custom_user.dart';
import '../model/property.dart';
import '../model/notification_model.dart';
import '../model/invitation.dart';

class AppStateManager extends ChangeNotifier {
  CustomUser? _user;
  List<Property> _userProperties = [];
  List<Property> _invitedProperties = [];
  List<Property> _rentalProperties = [];
  List<AppNotification> _notifications = [];
  List<Invitation> _invitations = [];
  bool _isLoading = false;
  String? _error;

  // Getters
  CustomUser? get user => _user;
  List<Property> get userProperties => _userProperties;
  List<Property> get invitedProperties => _invitedProperties;
  List<Property> get rentalProperties => _rentalProperties;
  List<AppNotification> get notifications => _notifications;
  List<Invitation> get invitations => _invitations;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Новые геттеры для счетчиков
  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead).length;

  int get pendingInvitationsCount =>
      _invitations.where((i) => i.status == 'pending').length;

  // User methods
  void setUser(CustomUser user) {
    _user = user;
    notifyListeners();
  }

  void updateUserData(CustomUser updatedUser) {
    _user = updatedUser;
    notifyListeners();
  }

  // Property methods
  void setUserProperties(List<Property> properties) {
    _userProperties = properties;
    notifyListeners();
  }

  void setInvitedProperties(List<Property> properties) {
    _invitedProperties = properties;
    notifyListeners();
  }

  void setRentalProperties(List<Property> properties) {
    _rentalProperties = properties;
    notifyListeners();
  }

  // Notification methods
  void setNotifications(List<AppNotification> notifications) {
    _notifications = notifications;
    notifyListeners();
  }

  void markNotificationAsRead(String notificationId) {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      _notifications[index] = _notifications[index].markAsRead();
      notifyListeners();
    }
  }

  void removeNotification(String notificationId) {
    _notifications.removeWhere((n) => n.id == notificationId);
    notifyListeners();
  }

  // Invitation methods
  void setInvitations(List<Invitation> invitations) {
    _invitations = invitations;
    notifyListeners();
  }

  void addInvitation(Invitation invitation) {
    _invitations.add(invitation);
    notifyListeners();
  }

  void removeInvitation(String invitationId) {
    _invitations.removeWhere((i) => i.id == invitationId);
    notifyListeners();
  }

  void updateInvitationStatus(String invitationId, String status) {
    final index = _invitations.indexWhere((i) => i.id == invitationId);
    if (index != -1) {
      _invitations[index] = _invitations[index].copyWith(
        status: status,
        respondedAt: DateTime.now(),
      );
      notifyListeners();
    }
  }

  // Loading and error states
  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void setError(String? error) {
    _error = error;
    notifyListeners();
  }

  // Clear all data
  void clear() {
    _user = null;
    _userProperties = [];
    _invitedProperties = [];
    _rentalProperties = [];
    _notifications = [];
    _invitations = [];
    _isLoading = false;
    _error = null;
    notifyListeners();
  }
}
