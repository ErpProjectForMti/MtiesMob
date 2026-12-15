import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/signalr_service.dart';
import '../../../core/services/home_widget_service.dart';
import '../data/task_model.dart';
import '../data/tasks_repository.dart';

abstract class TasksState extends Equatable {
  const TasksState();
  @override
  List<Object?> get props => [];
}

class TasksInitial extends TasksState {}

class TasksLoading extends TasksState {}

class TasksLoaded extends TasksState {
  final List<TaskModel> tasks;
  final String? selectedFilter;
  const TasksLoaded({required this.tasks, this.selectedFilter});
  @override
  List<Object?> get props => [tasks, selectedFilter];
}

class TasksError extends TasksState {
  final String message;
  const TasksError(this.message);
  @override
  List<Object?> get props => [message];
}

class TasksCubit extends Cubit<TasksState> {
  final TasksRepository _repository = TasksRepository();
  StreamSubscription? _taskSubscription;

  TasksCubit() : super(TasksInitial()) {
    _taskSubscription = SignalRService().onTaskUpdated.listen((_) {
      TasksRepository.clearDetailsCache();
      final currentFilter =
          (state is TasksLoaded) ? (state as TasksLoaded).selectedFilter : null;
      loadTasks(status: currentFilter, silent: true);
    });
  }

  void reset() {
    TasksRepository.clearDetailsCache();
    emit(TasksInitial());
  }

  @override
  Future<void> close() {
    _taskSubscription?.cancel();
    return super.close();
  }

  Future<void> loadTasks({
    String? status,
    bool silent = false,
    bool forceRefresh = false,
  }) async {
    final alreadyLoadedSameFilter =
        state is TasksLoaded && (state as TasksLoaded).selectedFilter == status;
    if (!forceRefresh && alreadyLoadedSameFilter) {
      silent = true;
    }
    if (!silent || state is! TasksLoaded) {
      emit(TasksLoading());
    }
    try {
      final tasks = await _repository.getTasks(status: status);
      emit(TasksLoaded(tasks: tasks, selectedFilter: status));
      if (status == null) {
        HomeWidgetService.syncTasks(tasks);
      }
    } catch (e) {
      if (state is! TasksLoaded) {
        emit(TasksError(e.toString().replaceAll('Exception: ', '')));
      }
    }
  }

  Future<bool> updateStatus({
    required String id,
    required String status,
    required int progress,
    String? notes,
  }) async {
    try {
      final ok = await _repository.updateTaskStatus(
        id: id,
        status: status,
        progressPercentage: progress,
        notes: notes,
      );
      if (ok) {
        final currentFilter =
            (state is TasksLoaded)
                ? (state as TasksLoaded).selectedFilter
                : null;
        await loadTasks(status: currentFilter, silent: true);
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<bool> createTask({
    required String title,
    String? description,
    required String projectId,
    String? siteId,
    required String priority,
    DateTime? dueDate,
    String? assignedToUserId,
    String? assignedToTeamId,
  }) async {
    try {
      final ok = await _repository.createTask(
        title: title,
        description: description,
        projectId: projectId,
        siteId: siteId,
        priority: priority,
        dueDate: dueDate,
        assignedToUserId: assignedToUserId,
        assignedToTeamId: assignedToTeamId,
      );
      if (ok) {
        final currentFilter =
            (state is TasksLoaded)
                ? (state as TasksLoaded).selectedFilter
                : null;
        await loadTasks(status: currentFilter, silent: true);
        return true;
      }
    } catch (_) {}
    return false;
  }

  String? get lastError => _repository.lastError;

  Future<bool> deleteTask(String id) async {
    final ok = await _repository.deleteTask(id);
    if (ok) {
      final currentFilter =
          (state is TasksLoaded)
              ? (state as TasksLoaded).selectedFilter
              : null;
      await loadTasks(status: currentFilter, silent: true);
    }
    return ok;
  }
}
