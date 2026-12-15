import 'dart:io';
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
  void reset() => emit(DocumentsInitial());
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

  String? lastUploadError;

  Future<bool> uploadDocument({
    required String projectId,
    required String title,
    required String description,
    required String documentTypeId,
    required File documentFile,
    String category = 'SiteDocuments',
  }) async {
    lastUploadError = null;
    try {
      await _repository.uploadFinalProjectDocument(
        projectId: projectId,
        title: title,
        description: description,
        documentTypeId: documentTypeId,
        documentFile: documentFile,
        category: category,
      );
      await loadDocuments(projectId: projectId);
      return true;
    } catch (e) {
      lastUploadError = e.toString().replaceFirst('Exception: ', '');
      return false;
    }
  }
}
