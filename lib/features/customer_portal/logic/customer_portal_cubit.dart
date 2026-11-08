import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/signalr_service.dart';
import '../data/customer_portal_models.dart';
import '../data/customer_portal_repository.dart';

abstract class CustomerPortalState extends Equatable {
  const CustomerPortalState();
  @override
  List<Object?> get props => [];
}

class CustomerPortalInitial extends CustomerPortalState {}

class CustomerPortalLoading extends CustomerPortalState {}

class CustomerPortalLoaded extends CustomerPortalState {
  final CustomerDashboardModel? dashboard;
  final List<CustomerProjectModel> projects;
  final List<CustomerSiteModel> sites;
  final List<CustomerDocumentModel> documents;
  final List<CustomerTicketSummaryModel> tickets;

  const CustomerPortalLoaded({
    this.dashboard,
    this.projects = const [],
    this.sites = const [],
    this.documents = const [],
    this.tickets = const [],
  });

  CustomerPortalLoaded copyWith({
    CustomerDashboardModel? dashboard,
    List<CustomerProjectModel>? projects,
    List<CustomerSiteModel>? sites,
    List<CustomerDocumentModel>? documents,
    List<CustomerTicketSummaryModel>? tickets,
  }) {
    return CustomerPortalLoaded(
      dashboard: dashboard ?? this.dashboard,
      projects: projects ?? this.projects,
      sites: sites ?? this.sites,
      documents: documents ?? this.documents,
      tickets: tickets ?? this.tickets,
    );
  }

  @override
  List<Object?> get props => [dashboard, projects, sites, documents, tickets];
}

class CustomerPortalError extends CustomerPortalState {
  final String message;
  const CustomerPortalError(this.message);
  @override
  List<Object?> get props => [message];
}

class CustomerPortalCubit extends Cubit<CustomerPortalState> {
  final CustomerPortalRepository _repository = CustomerPortalRepository();
  StreamSubscription? _ticketSub;

  StreamSubscription? _projectSub;
  StreamSubscription? _realtimeSub;

  CustomerPortalCubit() : super(CustomerPortalInitial()) {
    _ticketSub = SignalRService().onTicketUpdated.listen((_) {
      loadPortalData(silent: true);
    });
    _projectSub = SignalRService().onProjectUpdated.listen((_) {
      loadPortalData(silent: true);
    });
    _realtimeSub = SignalRService().onRealtimeSync.listen((data) {
      final type = data['type']?.toString().toLowerCase() ?? '';
      if (type == 'ticket' ||
          type == 'document_published' ||
          type == 'project' ||
          type == 'reconnected') {
        loadPortalData(silent: true);
      }
    });
  }

  @override
  Future<void> close() {
    _ticketSub?.cancel();
    _projectSub?.cancel();
    _realtimeSub?.cancel();
    return super.close();
  }

  Future<void> loadPortalData({bool silent = false}) async {
    if (!silent || state is! CustomerPortalLoaded) {
      emit(CustomerPortalLoading());
    }

    try {
      final dashboard = await _repository.getDashboard();
      final projects = await _repository.getProjects();
      final sites = await _repository.getSites();
      final documents = await _repository.getPublishedDocuments();
      final tickets = await _repository.getTickets();

      emit(
        CustomerPortalLoaded(
          dashboard: dashboard,
          projects:
              projects.isNotEmpty ? projects : (dashboard?.myProjects ?? []),
          sites: sites.isNotEmpty ? sites : (dashboard?.mySites ?? []),
          documents:
              documents.isNotEmpty
                  ? documents
                  : (dashboard?.recentDocuments ?? []),
          tickets:
              tickets.isNotEmpty ? tickets : (dashboard?.openTickets ?? []),
        ),
      );
    } catch (e) {
      if (state is! CustomerPortalLoaded) {
        emit(CustomerPortalError(e.toString()));
      }
    }
  }

  Future<bool> createTicket({
    required String projectId,
    String? siteId,
    String? categoryId,
    required String priority,
    required String subject,
    String? description,
    List<String> mediaFileIds = const [],
  }) async {
    final ok = await _repository.createTicket(
      projectId: projectId,
      siteId: siteId,
      categoryId: categoryId,
      priority: priority,
      subject: subject,
      description: description,
      mediaFileIds: mediaFileIds,
    );
    if (ok) {
      await loadPortalData(silent: true);
      return true;
    }
    return false;
  }
}
