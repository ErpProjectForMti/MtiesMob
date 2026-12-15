import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/network/signalr_service.dart';
import '../../../core/services/notification_service.dart';
import '../data/notification_model.dart';
import '../data/notifications_repository.dart';

abstract class NotificationsState extends Equatable {
  const NotificationsState();
  @override
  List<Object?> get props => [];
}

class NotificationsInitial extends NotificationsState {}

class NotificationsLoading extends NotificationsState {}

class NotificationsLoaded extends NotificationsState {
  final List<AppNotificationModel> notifications;
  const NotificationsLoaded(this.notifications);

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  @override
  List<Object?> get props => [notifications];
}

class NotificationsError extends NotificationsState {
  final String message;
  const NotificationsError(this.message);
  @override
  List<Object?> get props => [message];
}

class NotificationsCubit extends Cubit<NotificationsState> {
  void reset() => emit(NotificationsInitial());
  final NotificationsRepository _repository = NotificationsRepository();
  StreamSubscription? _notifSub;
  StreamSubscription? _ticketSub;
  static const String _dismissedKey = 'mti_dismissed_notification_ids';
  Set<String> _dismissedIds = {};
  bool _dismissedLoaded = false;

  NotificationsCubit() : super(NotificationsInitial()) {
    _notifSub = SignalRService().onNotificationCreated.listen((_) {
      loadNotifications(silent: true);
    });
    _ticketSub = SignalRService().onTicketUpdated.listen((_) {
      loadNotifications(silent: true);
    });
  }

  Future<void> _ensureDismissedLoaded() async {
    if (_dismissedLoaded) return;
    final prefs = await SharedPreferences.getInstance();
    _dismissedIds = (prefs.getStringList(_dismissedKey) ?? []).toSet();
    _dismissedLoaded = true;
  }

  Future<void> _saveDismissedIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = _dismissedIds.toList();
    final trimmed = list.length > 500 ? list.sublist(list.length - 500) : list;
    await prefs.setStringList(_dismissedKey, trimmed);
  }

  @override
  Future<void> close() {
    _notifSub?.cancel();
    _ticketSub?.cancel();
    return super.close();
  }

  Future<void> loadNotifications({bool silent = false}) async {
    if (!silent || state is! NotificationsLoaded) {
      emit(NotificationsLoading());
    }
    try {
      await _ensureDismissedLoaded();
      final rawNotifs = await _repository.getNotifications();
      final notifs =
          rawNotifs.where((n) => !_dismissedIds.contains(n.id)).toList();
      emit(NotificationsLoaded(notifs));
      final unread = notifs.where((n) => !n.isRead).length;
      NotificationService().updateAppBadge(unread);
    } catch (e) {
      if (state is! NotificationsLoaded) {
        emit(NotificationsError(e.toString().replaceAll('Exception: ', '')));
      }
    }
  }

  Future<void> markAsRead(String id) async {
    if (state is NotificationsLoaded) {
      final currentNotifs = (state as NotificationsLoaded).notifications;
      final updated = currentNotifs.map((n) {
        if (n.id == id) {
          return AppNotificationModel(
            id: n.id,
            type: n.type,
            title: n.title,
            body: n.body,
            entityType: n.entityType,
            entityId: n.entityId,
            isRead: true,
            createdAt: n.createdAt,
          );
        }
        return n;
      }).toList();
      emit(NotificationsLoaded(updated));
      final unread = updated.where((n) => !n.isRead).length;
      NotificationService().updateAppBadge(unread);
    }

    try {
      await _repository.markAsRead(id);
      await loadNotifications(silent: true);
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    if (state is NotificationsLoaded) {
      final currentNotifs = (state as NotificationsLoaded).notifications;
      final updated = currentNotifs.map((n) {
        return AppNotificationModel(
          id: n.id,
          type: n.type,
          title: n.title,
          body: n.body,
          entityType: n.entityType,
          entityId: n.entityId,
          isRead: true,
          createdAt: n.createdAt,
        );
      }).toList();
      emit(NotificationsLoaded(updated));
      NotificationService().clearAppBadge();
    }

    try {
      await _repository.markAllAsRead();
      await loadNotifications(silent: true);
    } catch (_) {}
  }

  Future<void> deleteNotification(String id) async {
    await _ensureDismissedLoaded();
    _dismissedIds.add(id);
    await _saveDismissedIds();

    if (state is NotificationsLoaded) {
      final currentNotifs = (state as NotificationsLoaded).notifications;
      final updated = currentNotifs.where((n) => n.id != id).toList();
      emit(NotificationsLoaded(updated));
      final unread = updated.where((n) => !n.isRead).length;
      NotificationService().updateAppBadge(unread);
    }

    try {
      await _repository.markAsRead(id);
    } catch (_) {}
  }

  Future<void> clearAllNotifications() async {
    await _ensureDismissedLoaded();
    if (state is NotificationsLoaded) {
      final currentNotifs = (state as NotificationsLoaded).notifications;
      for (final n in currentNotifs) {
        _dismissedIds.add(n.id);
      }
      await _saveDismissedIds();
      emit(const NotificationsLoaded([]));
      NotificationService().clearAppBadge();
    }

    try {
      await _repository.markAllAsRead();
    } catch (_) {}
  }
}
