import 'package:equatable/equatable.dart';
import '../data/ai_models.dart';

abstract class AiChatState extends Equatable {
  const AiChatState();

  bool get isLoading => this is AiChatLoading;
  bool get isGenerating =>
      (this is AiChatLoaded) ? (this as AiChatLoaded).isGenerating : false;
  bool get isStreaming =>
      (this is AiChatLoaded)
          ? ((this as AiChatLoaded).isGenerating ||
              (this as AiChatLoaded).messages.any((m) => m.isStreaming))
          : false;
  bool get isUploadingAttachment =>
      (this is AiChatLoaded)
          ? (this as AiChatLoaded).isUploadingAttachment
          : false;
  String? get attachmentUploadProgress =>
      (this is AiChatLoaded)
          ? (this as AiChatLoaded).attachmentUploadProgress
          : null;
  List<AiConversationModel> get conversations =>
      (this is AiChatLoaded) ? (this as AiChatLoaded).conversations : const [];
  AiConversationModel? get activeConversation =>
      (this is AiChatLoaded) ? (this as AiChatLoaded).activeConversation : null;
  AiConversationModel? get currentConversation => activeConversation;
  List<AiMessageModel> get messages =>
      (this is AiChatLoaded) ? (this as AiChatLoaded).messages : const [];
  List<AiAttachmentModel> get pendingAttachments =>
      (this is AiChatLoaded)
          ? (this as AiChatLoaded).pendingAttachments
          : const [];
  AiQuotaUsageModel? get quota =>
      (this is AiChatLoaded) ? (this as AiChatLoaded).quota : null;
  String? get errorMessage =>
      (this is AiChatError)
          ? (this as AiChatError).message
          : ((this is AiChatLoaded)
              ? (this as AiChatLoaded).errorMessage
              : null);
  String? get quotaWarning => quota?.warningMessage;
  bool get isDailyQuotaExceeded =>
      quota?.isDailyQuotaExceeded ??
      (quota?.dailyTokensRemaining != null && quota!.dailyTokensRemaining <= 0);
  int get dailyTokensRemaining => quota?.dailyTokensRemaining ?? 0;
  int get dailyTokenLimit => quota?.dailyTokenLimit ?? 50000;
  double get dailyPercentUsed => quota?.dailyPercentUsed ?? 0.0;
  int get dailyResetHoursRemaining =>
      quota?.dailyResetHoursRemaining.toInt() ?? 0;
  String get selectedCategory =>
      (this is AiChatLoaded) ? (this as AiChatLoaded).selectedCategory : 'CCTV';

  @override
  List<Object?> get props => [];
}

class AiChatInitial extends AiChatState {}

class AiChatLoading extends AiChatState {}

class AiChatLoaded extends AiChatState {
  final AiCapabilityModel capabilities;
  @override
  final List<AiConversationModel> conversations;
  @override
  final AiConversationModel? activeConversation;
  @override
  final List<AiMessageModel> messages;
  @override
  final bool isGenerating;
  @override
  final bool isUploadingAttachment;
  @override
  final String? attachmentUploadProgress;
  @override
  final List<AiAttachmentModel> pendingAttachments;
  @override
  final AiQuotaUsageModel? quota;
  @override
  final String? errorMessage;
  @override
  final String selectedCategory;

  const AiChatLoaded({
    required this.capabilities,
    this.conversations = const [],
    this.activeConversation,
    this.messages = const [],
    this.isGenerating = false,
    this.isUploadingAttachment = false,
    this.attachmentUploadProgress,
    this.pendingAttachments = const [],
    this.quota,
    this.errorMessage,
    this.selectedCategory = 'CCTV',
  });

  AiChatLoaded copyWith({
    AiCapabilityModel? capabilities,
    List<AiConversationModel>? conversations,
    AiConversationModel? activeConversation,
    List<AiMessageModel>? messages,
    bool? isGenerating,
    bool? isUploadingAttachment,
    String? attachmentUploadProgress,
    List<AiAttachmentModel>? pendingAttachments,
    AiQuotaUsageModel? quota,
    String? errorMessage,
    String? selectedCategory,
  }) {
    return AiChatLoaded(
      capabilities: capabilities ?? this.capabilities,
      conversations: conversations ?? this.conversations,
      activeConversation: activeConversation ?? this.activeConversation,
      messages: messages ?? this.messages,
      isGenerating: isGenerating ?? this.isGenerating,
      isUploadingAttachment:
          isUploadingAttachment ?? this.isUploadingAttachment,
      attachmentUploadProgress: attachmentUploadProgress,
      pendingAttachments: pendingAttachments ?? this.pendingAttachments,
      quota: quota ?? this.quota,
      errorMessage: errorMessage,
      selectedCategory: selectedCategory ?? this.selectedCategory,
    );
  }

  @override
  List<Object?> get props => [
    capabilities,
    conversations,
    activeConversation,
    messages,
    isGenerating,
    isUploadingAttachment,
    attachmentUploadProgress,
    pendingAttachments,
    quota,
    errorMessage,
    selectedCategory,
  ];
}

class AiChatError extends AiChatState {
  final String message;
  const AiChatError(this.message);

  @override
  List<Object?> get props => [message];
}
