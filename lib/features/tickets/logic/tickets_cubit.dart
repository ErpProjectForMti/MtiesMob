import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/signalr_service.dart';
import '../data/ticket_model.dart';
import '../data/ticket_repository.dart';

abstract class TicketsState extends Equatable {
  const TicketsState();
  @override
  List<Object?> get props => [];
}

class TicketsInitial extends TicketsState {}

class TicketsLoading extends TicketsState {}

class TicketsLoaded extends TicketsState {
  final List<TicketModel> tickets;
  final int unreadCount;

  const TicketsLoaded({required this.tickets, required this.unreadCount});

  int get openTicketsCount =>
      tickets
          .where((t) => t.status == 0 || t.status == 1 || t.status == 2)
          .length;

  @override
  List<Object?> get props => [tickets, unreadCount];
}

class TicketsError extends TicketsState {
  final String message;
  const TicketsError(this.message);
  @override
  List<Object?> get props => [message];
}

class TicketsCubit extends Cubit<TicketsState> {
  static TicketsCubit? instance;

  final TicketRepository _repository = TicketRepository();
  StreamSubscription? _ticketSub;
  final Set<String> _seenTicketIds = {};

  TicketsCubit() : super(TicketsInitial()) {
    instance = this;
    _ticketSub = SignalRService().onTicketUpdated.listen((data) {
      final eventType = data['eventType']?.toString().toLowerCase() ?? '';
      if (eventType == 'ticketcreated' ||
          eventType == 'customerticketcreated' ||
          eventType.contains('create')) {
        loadTickets(silent: true, isNewTicketArrival: true);
      } else {
        loadTickets(silent: true);
      }
    });
  }

  @override
  Future<void> close() {
    if (instance == this) instance = null;
    _ticketSub?.cancel();
    return super.close();
  }

  void reset() {
    _seenTicketIds.clear();
    emit(TicketsInitial());
  }

  void resetAndReload() {
    _seenTicketIds.clear();
    loadTickets();
  }

  Future<void> loadTickets({
    bool silent = false,
    bool isNewTicketArrival = false,
  }) async {
    if (!silent || state is! TicketsLoaded) {
      emit(TicketsLoading());
    }
    try {
      final tickets = await _repository.fetchTickets();

      // Open / New tickets (status 0: Open, 1: Assigned)
      final activeTickets =
          tickets.where((t) => t.status == 0 || t.status == 1).toList();

      int unread;
      if (_seenTicketIds.isEmpty) {
        // Initially, unread count equals active open tickets count
        unread = activeTickets.length;
      } else {
        // Unread is active tickets whose IDs haven't been seen yet
        unread =
            activeTickets.where((t) => !_seenTicketIds.contains(t.id)).length;
      }

      if (isNewTicketArrival && unread == 0) {
        unread = 1;
      }

      emit(TicketsLoaded(tickets: tickets, unreadCount: unread));
    } catch (e) {
      if (state is! TicketsLoaded) {
        emit(TicketsError(e.toString()));
      }
    }
  }

  void markTicketsAsSeen() {
    if (state is TicketsLoaded) {
      final current = state as TicketsLoaded;
      for (final t in current.tickets) {
        _seenTicketIds.add(t.id);
      }
      emit(TicketsLoaded(tickets: current.tickets, unreadCount: 0));
    }
  }
}
