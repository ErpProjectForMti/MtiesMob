import 'package:equatable/equatable.dart';
import '../data/ai_models.dart';

class KnowledgeContributionState extends Equatable {
  final bool isLoading;
  final bool isSubmitting;
  final bool isUploadingAttachment;
  final bool submitSuccess;
  final String? errorMessage;
  final List<KnowledgeContributionModel> submissions;
  final List<AiAttachmentModel> pendingAttachments;
  final Map<String, dynamic>? loadedDraft;

  const KnowledgeContributionState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.isUploadingAttachment = false,
    this.submitSuccess = false,
    this.errorMessage,
    this.submissions = const [],
    this.pendingAttachments = const [],
    this.loadedDraft,
  });

  KnowledgeContributionState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    bool? isUploadingAttachment,
    bool? submitSuccess,
    String? errorMessage,
    List<KnowledgeContributionModel>? submissions,
    List<AiAttachmentModel>? pendingAttachments,
    Map<String, dynamic>? loadedDraft,
  }) {
    return KnowledgeContributionState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isUploadingAttachment: isUploadingAttachment ?? this.isUploadingAttachment,
      submitSuccess: submitSuccess ?? this.submitSuccess,
      errorMessage: errorMessage,
      submissions: submissions ?? this.submissions,
      pendingAttachments: pendingAttachments ?? this.pendingAttachments,
      loadedDraft: loadedDraft ?? this.loadedDraft,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        isSubmitting,
        isUploadingAttachment,
        submitSuccess,
        errorMessage,
        submissions,
        pendingAttachments,
        loadedDraft,
      ];
}
