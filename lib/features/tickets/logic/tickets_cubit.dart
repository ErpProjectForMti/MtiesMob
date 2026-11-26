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
  final bool isStale;
  final String? staleMessage;

  const TicketsLoaded({
    required this.tickets,
    required this.unreadCount,
    this.isStale = false,
    this.staleMessage,
  });

  int get openTicketsCount =>
      tickets
          .where((t) => t.status == 0 || t.status == 1 || t.status == 2)
          .length;

  @override
  List<Object?> get props => [tickets, unreadCount, isStale, staleMessage];
}

class TicketsError extends TicketsState {
  final String message;
  const TicketsError(this.message);
  @override
  List<Object?> get props => [message];
}

class TicketsCubit extends Cubit<TicketsState> {
  static TicketsCubit? instance;

  final TicketRepository _repository;
  StreamSubscription? _ticketSub;
  final Set<String> _seenTicketIds = {};
  String? _cachedUserId;

  // Active server-side filters
  String? _searchTerm;
  int? _status;
  int? _priority;
  String? _projectId;
  bool? _unassignedOnly;
  String? _fromDate;
  String? _toDate;

  TicketsCubit({TicketRepository? repository})
      : _repository = repository ?? TicketRepository(),
        super(TicketsInitial()) {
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
    _cachedUserId = null;
    _searchTerm = null;
    _status = null;
    _priority = null;
    _projectId = null;
    _unassignedOnly = null;
    _fromDate = null;
    _toDate = null;
    emit(TicketsInitial());
  }

  void resetAndReload() {
    _seenTicketIds.clear();
    loadTickets();
  }

  Future<void> applyFilters({
    String? searchTerm,
    int? status,
    int? priority,
    String? projectId,
    bool? unassignedOnly,
    String? fromDate,
    String? toDate,
    String? userId,
  }) async {
    _searchTerm = searchTerm;
    _status = status;
    _priority = priority;
    _projectId = projectId;
    _unassignedOnly = unassignedOnly;
    _fromDate = fromDate;
    _toDate = toDate;
    await loadTickets(userId: userId);
  }

  Future<void> loadTickets({
    bool silent = false,
    bool isNewTicketArrival = false,
    String? userId,
  }) async {
    // Isolate cache per user session
    if (userId != null && _cachedUserId != null && _cachedUserId != userId) {
      _seenTicketIds.clear();
      emit(TicketsInitial());
    }
    if (userId != null) {
      _cachedUserId = userId;
    }

    if (!silent || state is! TicketsLoaded) {
      emit(TicketsLoading());
    }
    try {
      final tickets = await _repository.fetchTickets(
        searchTerm: _searchTerm,
        status: _status,
        priority: _priority,
        projectId: _projectId,
        unassignedOnly: _unassignedOnly,
        fromDate: _fromDate,
        toDate: _toDate,
      );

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
      if (state is TicketsLoaded) {
        final current = state as TicketsLoaded;
        emit(
          TicketsLoaded(
            tickets: current.tickets,
            unreadCount: current.unreadCount,
            isStale: true,
            staleMessage: 'بيانات محفوظة — تعذر التحديث من الخادم',
          ),
        );
      } else {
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
