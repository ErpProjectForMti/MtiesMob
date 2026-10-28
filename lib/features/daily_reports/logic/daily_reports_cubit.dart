import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  final DailyReportsRepository _repository = DailyReportsRepository();

  DailyReportsCubit() : super(DailyReportsInitial());

  Future<void> loadReports() async {
    emit(DailyReportsLoading());
    try {
      final reports = await _repository.getReports();
      emit(DailyReportsLoaded(reports));
    } catch (e) {
      emit(DailyReportsError(e.toString().replaceAll('Exception: ', '')));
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
}
