import 'dart:async';
import 'dart:typed_data';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/signalr_service.dart';
import '../data/daily_report_model.dart';
import '../data/daily_reports_repository.dart';

abstract class DailyReportsState extends Equatable {
  const DailyReportsState();
  @override
  List<Object?> get props => [];
}

class DailyReportsInitial extends DailyReportsState {}

class DailyReportsLoading extends DailyReportsState {}

class DailyReportsLoaded extends DailyReportsState {
  final List<DailyReportModel> reports;
  const DailyReportsLoaded(this.reports);
  @override
  List<Object?> get props => [reports];
}

class DailyReportsError extends DailyReportsState {
  final String message;
  const DailyReportsError(this.message);
  @override
  List<Object?> get props => [message];
}

class DailyReportsCubit extends Cubit<DailyReportsState> {
  void reset() => emit(DailyReportsInitial());
  final DailyReportsRepository _repository = DailyReportsRepository();
  StreamSubscription? _reportSub;
  String? get lastError => _repository.lastError;

  DailyReportsCubit() : super(DailyReportsInitial()) {
    _reportSub = SignalRService().onReportUpdated.listen((event) {
      if (state is DailyReportsLoaded) {
        final currentReports = (state as DailyReportsLoaded).reports;
        final reportId =
            event['entityId']?.toString() ??
            event['reportId']?.toString() ??
            event['id']?.toString();
        final rawType =
            event['eventType']?.toString() ?? event['type']?.toString() ?? '';
        final status =
            event['payload']?['status']?.toString() ??
            event['status']?.toString() ??
            (rawType.toLowerCase().contains('approved')
                ? 'Approved'
                : (rawType.toLowerCase().contains('rejected')
                    ? 'Rejected'
                    : null));

        if (reportId != null && status != null) {
          final updated =
              currentReports.map((r) {
                if (r.id == reportId) {
                  return r.copyWith(
                    status: status,
                    isImmutable: status.toLowerCase() == 'approved',
                  );
                }
                return r;
              }).toList();
          emit(DailyReportsLoaded(updated));
        }
      }
      loadReports(silent: true);
    });
  }

  @override
  Future<void> close() {
    _reportSub?.cancel();
    return super.close();
  }

  Future<void> loadReports({bool silent = false}) async {
    if (!silent || state is! DailyReportsLoaded) {
      emit(DailyReportsLoading());
    }
    try {
      final reports = await _repository.getReports();
      emit(DailyReportsLoaded(reports));
    } catch (e) {
      if (state is! DailyReportsLoaded) {
        emit(DailyReportsError(e.toString().replaceAll('Exception: ', '')));
      }
    }
  }

  Future<DailyReportModel?> createReport(Map<String, dynamic> data) async {
    try {
      final report = await _repository.createReport(data);
      loadReports(silent: true);
      return report;
    } catch (_) {
      return null;
    }
  }

  Future<bool> submitReport(String reportId) async {
    try {
      final success = await _repository.submitReport(reportId);
      if (success) {
        loadReports(silent: true);
      }
      return success;
    } catch (_) {
      return false;
    }
  }

  Future<bool> createAndSubmitReport(Map<String, dynamic> data) async {
    try {
      final report = await _repository.createReport(data);
      if (report.id.isNotEmpty) {
        await _repository.submitReport(report.id);
      }
      await loadReports();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> reviewReport(
    String reportId,
    String status, {
    String? notes,
  }) async {
    try {
      final success = await _repository.reviewReport(
        reportId,
        status,
        notes: notes,
      );
      if (success) {
        await loadReports();
      }
      return success;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateReport(String reportId, Map<String, dynamic> data) async {
    try {
      final success = await _repository.updateReport(reportId, data);
      if (success) {
        await loadReports();
      }
      return success;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteReport(String reportId) async {
    try {
      final success = await _repository.deleteReport(reportId);
      if (success) {
        await loadReports();
      }
      return success;
    } catch (_) {
      return false;
    }
  }

  Future<bool> createCorrection(
    String reportId,
    Map<String, dynamic> data,
  ) async {
    try {
      final success = await _repository.createCorrection(reportId, data);
      if (success) {
        await loadReports();
      }
      return success;
    } catch (_) {
      return false;
    }
  }

  Future<DailyReportModel?> getReportDetails(String reportId) {
    return _repository.getReportDetails(reportId);
  }

  Future<Uint8List?> downloadReportPdf(String reportId) {
    return _repository.downloadReportPdf(reportId);
  }
}
