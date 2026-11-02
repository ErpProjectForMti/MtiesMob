import 'dart:convert';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/storage/storage_service.dart';
import '../data/ai_models.dart';
import '../data/ai_repository.dart';
import 'knowledge_contribution_state.dart';

class KnowledgeContributionCubit extends Cubit<KnowledgeContributionState> {
  final AiRepository _repository;
  final StorageService _storage = StorageService();

  static const String _draftKey = 'knowledge_submission_draft';

  KnowledgeContributionCubit({AiRepository? repository})
    : _repository = repository ?? AiRepository(),
      super(const KnowledgeContributionState());

  /// Load user's previous knowledge submissions
  Future<void> loadSubmissions() async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final list = await _repository.getMySubmissions();
      emit(state.copyWith(isLoading: false, submissions: list));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'فشل تحميل المساهمات السابقة: ${e.toString()}',
        ),
      );
    }
  }

  /// Load auto-saved draft if exists
  Future<void> loadDraft() async {
    try {
      final raw = await _storage.getAiDraft(_draftKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          emit(state.copyWith(loadedDraft: decoded));
        }
      }
    } catch (_) {}
  }

  /// Save current form data as draft locally
  Future<void> saveDraft(Map<String, dynamic> data) async {
    try {
      await _storage.saveAiDraft(_draftKey, jsonEncode(data));
      emit(state.copyWith(loadedDraft: data));
    } catch (_) {}
  }

  /// Clear the saved draft
  Future<void> clearDraft() async {
    await _storage.clearAiDraft(_draftKey);
    emit(state.copyWith(loadedDraft: null, pendingAttachments: []));
  }

  /// Upload file attachment using Media B2 pipeline
  Future<void> uploadAttachment(File file) async {
    emit(state.copyWith(isUploadingAttachment: true, errorMessage: null));
    try {
      final attachment = await _repository.uploadAttachment(
        file,
        'knowledge_draft',
      );
      if (attachment != null) {
        final updated = List<AiAttachmentModel>.from(state.pendingAttachments)
          ..add(attachment);
        emit(
          state.copyWith(
            isUploadingAttachment: false,
            pendingAttachments: updated,
          ),
        );
      } else {
        emit(
          state.copyWith(
            isUploadingAttachment: false,
            errorMessage: 'لم نتمكن من رفع المرفق.',
          ),
        );
      }
    } catch (e) {
      emit(
        state.copyWith(
          isUploadingAttachment: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  /// Remove attachment
  void removeAttachment(String attachmentId) {
    final updated =
        state.pendingAttachments.where((a) => a.id != attachmentId).toList();
    emit(state.copyWith(pendingAttachments: updated));
  }

  /// Submit the problem & solution knowledge entry
  Future<bool> submitContribution(KnowledgeContributionModel model) async {
    emit(
      state.copyWith(
        isSubmitting: true,
        errorMessage: null,
        submitSuccess: false,
      ),
    );
    try {
      final success = await _repository.contributeKnowledge(model);
      if (success) {
        await clearDraft();
        final updatedSubmissions = List<KnowledgeContributionModel>.from(
          state.submissions,
        )..insert(0, model);
        emit(
          state.copyWith(
            isSubmitting: false,
            submitSuccess: true,
            submissions: updatedSubmissions,
            pendingAttachments: [],
          ),
        );
        return true;
      } else {
        emit(
          state.copyWith(
            isSubmitting: false,
            errorMessage: 'تعذر إرسال المساهمة للمراجعة.',
          ),
        );
        return false;
      }
    } catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage: 'حدث خطأ أثناء الإرسال: ${e.toString()}',
        ),
      );
      return false;
    }
  }
}
