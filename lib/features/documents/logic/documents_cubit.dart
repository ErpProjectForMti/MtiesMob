import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/document_model.dart';
import '../data/documents_repository.dart';

abstract class DocumentsState extends Equatable {
  const DocumentsState();
  @override
  List<Object?> get props => [];
}

class DocumentsInitial extends DocumentsState {}

class DocumentsLoading extends DocumentsState {}

class DocumentsLoaded extends DocumentsState {
  final List<DocumentModel> documents;
  const DocumentsLoaded(this.documents);
  @override
  List<Object?> get props => [documents];
}

class DocumentsError extends DocumentsState {
  final String message;
  const DocumentsError(this.message);
  @override
  List<Object?> get props => [message];
}

class DocumentsCubit extends Cubit<DocumentsState> {
  final DocumentsRepository _repository = DocumentsRepository();

  DocumentsCubit() : super(DocumentsInitial());

  Future<void> loadDocuments({String? projectId}) async {
    emit(DocumentsLoading());
    try {
      final docs = await _repository.getDocuments(projectId: projectId);
      emit(DocumentsLoaded(docs));
    } catch (e) {
      emit(DocumentsError(e.toString().replaceAll('Exception: ', '')));
    }
  }
}
