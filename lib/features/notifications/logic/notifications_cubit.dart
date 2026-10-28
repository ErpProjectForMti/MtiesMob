import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/signalr_service.dart';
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

  NotificationsCubit() : super(NotificationsInitial()) {
    _notifSub = SignalRService().onNotificationCreated.listen((_) {
      loadNotifications(silent: true);
    });
  }

  @override
  Future<void> close() {
    _notifSub?.cancel();
    return super.close();
  }

  Future<void> loadNotifications({bool silent = false}) async {
    if (!silent || state is! NotificationsLoaded) {
      emit(NotificationsLoading());
    }
    try {
      final notifs = await _repository.getNotifications();
      emit(NotificationsLoaded(notifs));
    } catch (e) {
      if (state is! NotificationsLoaded) {
        emit(NotificationsError(e.toString().replaceAll('Exception: ', '')));
      }
    }
  }

  Future<void> markAsRead(String id) async {
    await _repository.markAsRead(id);
    await loadNotifications(silent: true);
  }

  Future<void> markAllAsRead() async {
    await _repository.markAllAsRead();
    await loadNotifications(silent: true);
  }
}
