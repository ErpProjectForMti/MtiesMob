import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/signalr_service.dart';
import '../data/dashboard_repository.dart';
import '../data/engineer_stats_model.dart';

abstract class DashboardState extends Equatable {
  const DashboardState();
  @override
  List<Object?> get props => [];
}

class DashboardInitial extends DashboardState {}

class DashboardLoading extends DashboardState {}

class DashboardLoaded extends DashboardState {
  final EngineerStatsModel stats;
  const DashboardLoaded(this.stats);
  @override
  List<Object?> get props => [stats];
}

class DashboardError extends DashboardState {
  final String message;
  const DashboardError(this.message);
  @override
  List<Object?> get props => [message];
}

class DashboardCubit extends Cubit<DashboardState> {
  void reset() => emit(DashboardInitial());
  final DashboardRepository _repository = DashboardRepository();
  StreamSubscription? _realtimeSub;

  DashboardCubit() : super(DashboardInitial()) {
    _realtimeSub = SignalRService().onRealtimeSync.listen((_) {
      loadStats(silent: true);
    });
  }

  @override
  Future<void> close() {
    _realtimeSub?.cancel();
    return super.close();
  }

  Future<void> loadStats({bool silent = false}) async {
    if (!silent || state is! DashboardLoaded) {
      emit(DashboardLoading());
    }
    try {
      final stats = await _repository.getEngineerStats();
      emit(DashboardLoaded(stats));
    } catch (e) {
      if (state is! DashboardLoaded) {
        emit(DashboardError(e.toString().replaceAll('Exception: ', '')));
      }
    }
  }
}
