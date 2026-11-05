import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  final NotificationsRepository _repository = NotificationsRepository();
  StreamSubscription? _notifSub;
  StreamSubscription? _ticketSub;

  NotificationsCubit() : super(NotificationsInitial()) {
    _notifSub = SignalRService().onNotificationCreated.listen((_) {
      loadNotifications(silent: true);
    });
    _ticketSub = SignalRService().onTicketUpdated.listen((_) {
      loadNotifications(silent: true);
    });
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
      final notifs = await _repository.getNotifications();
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
}
