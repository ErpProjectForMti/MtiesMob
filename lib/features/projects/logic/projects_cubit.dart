import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  const ProjectsLoaded({required this.projects, required this.sites});
  @override
  List<Object?> get props => [projects, sites];
}

class ProjectsError extends ProjectsState {
  final String message;
  const ProjectsError(this.message);
  @override
  List<Object?> get props => [message];
}

class ProjectsCubit extends Cubit<ProjectsState> {
  final ProjectsRepository _repository = ProjectsRepository();

  ProjectsCubit() : super(ProjectsInitial());

  Future<void> loadProjectsAndSites() async {
    emit(ProjectsLoading());
    try {
      final projects = await _repository.getProjects();
      final sites = await _repository.getSites();
      emit(ProjectsLoaded(projects: projects, sites: sites));
    } catch (e) {
      emit(ProjectsError(e.toString().replaceAll('Exception: ', '')));
    }
  }
}
