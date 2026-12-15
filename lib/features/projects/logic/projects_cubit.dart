import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/signalr_service.dart';
import '../data/project_model.dart';
import '../data/projects_repository.dart';

abstract class ProjectsState extends Equatable {
  const ProjectsState();
  @override
  List<Object?> get props => [];
}

class ProjectsInitial extends ProjectsState {}

class ProjectsLoading extends ProjectsState {}

class ProjectsLoaded extends ProjectsState {
  final List<ProjectModel> projects;
  final List<SiteModel> sites;
  final ManagedProjectsInfo managedInfo;
  const ProjectsLoaded({
    required this.projects,
    required this.sites,
    this.managedInfo = const ManagedProjectsInfo.empty(),
  });
  @override
  List<Object?> get props => [
    projects,
    sites,
    managedInfo.isAdmin,
    managedInfo.canCreateProjects,
    managedInfo.projectIds.length,
  ];
}

class ProjectsError extends ProjectsState {
  final String message;
  const ProjectsError(this.message);
  @override
  List<Object?> get props => [message];
}

class ProjectsCubit extends Cubit<ProjectsState> {
  final ProjectsRepository _repository = ProjectsRepository();
  StreamSubscription? _projectSub;
  ManagedProjectsInfo _managedInfo = const ManagedProjectsInfo.empty();

  ManagedProjectsInfo get managedInfo => _managedInfo;
  bool canManageProject(String? projectId) => _managedInfo.canManage(projectId);
  bool get canCreateProjects => _managedInfo.canCreateProjects;

  ProjectsCubit() : super(ProjectsInitial()) {
    _projectSub = SignalRService().onProjectUpdated.listen((_) {
      loadProjectsAndSites(silent: true);
    });
  }

  @override
  Future<void> close() {
    _projectSub?.cancel();
    return super.close();
  }

  void reset() {
    _managedInfo = const ManagedProjectsInfo.empty();
    emit(ProjectsInitial());
  }

  Future<void> loadManagedIds() async {
    _managedInfo = await _repository.getManagedProjectIds();
    if (state is ProjectsLoaded) {
      final current = state as ProjectsLoaded;
      emit(
        ProjectsLoaded(
          projects: current.projects,
          sites: current.sites,
          managedInfo: _managedInfo,
        ),
      );
    }
  }

  Future<void> loadProjects({bool silent = false}) =>
      loadProjectsAndSites(silent: silent);

  Future<void> loadProjectsAndSites({bool silent = false}) async {
    if (!silent || state is! ProjectsLoaded) {
      emit(ProjectsLoading());
    }
    try {
      final results = await Future.wait([
        _repository.getProjects(),
        _repository.getSites(),
        _repository.getManagedProjectIds(),
      ]);
      final projects = results[0] as List<ProjectModel>;
      final sites = results[1] as List<SiteModel>;
      _managedInfo = results[2] as ManagedProjectsInfo;
      emit(
        ProjectsLoaded(
          projects: projects,
          sites: sites,
          managedInfo: _managedInfo,
        ),
      );
    } catch (e) {
      if (state is! ProjectsLoaded) {
        emit(ProjectsError(e.toString().replaceAll('Exception: ', '')));
      }
    }
  }
}
