import 'dart:async';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/signalr_service.dart';
import '../../../core/storage/storage_service.dart';
import '../../auth/data/user_model.dart';
import '../data/ai_models.dart';
import '../data/ai_repository.dart';
import 'ai_chat_state.dart';

class AiChatCubit extends Cubit<AiChatState> {
  final AiRepository _repository = AiRepository();
  final StorageService _storage = StorageService();

  StreamSubscription? _msgSub;
  StreamSubscription? _quotaSub;

  AiChatCubit() : super(AiChatInitial()) {
    // Section 10: Realtime SignalR event integration
    _msgSub = SignalRService().onAiMessage.listen((data) {
      _handleRealtimeAiMessage(data);
    });

    _quotaSub = SignalRService().onAiQuota.listen((data) {
      _handleRealtimeAiQuota(data);
    });
  }

  @override
  Future<void> close() {
    _msgSub?.cancel();
    _quotaSub?.cancel();
    return super.close();
  }

  void _handleRealtimeAiMessage(Map<String, dynamic> data) {
    final current = state;
    if (current is! AiChatLoaded) return;

    final type = data['type']?.toString();
    if (type == 'ai_chunk' || data.containsKey('chunk')) {
      final chunk = data['chunk']?.toString() ?? '';
      if (current.messages.isNotEmpty && current.messages.last.isStreaming) {
        final lastMsg = current.messages.last;
        final updatedList = List<AiMessageModel>.from(current.messages);
        updatedList[updatedList.length - 1] = lastMsg.copyWith(
          content: '${lastMsg.content}$chunk',
        );
        emit(current.copyWith(messages: updatedList));
      }
    } else if (type == 'ai_completed' || data.containsKey('message')) {
      final completedMsg = data['message'] != null
          ? AiMessageModel.fromJson(data['message'] as Map<String, dynamic>)
          : null;
      if (completedMsg != null) {
        final updatedList = List<AiMessageModel>.from(current.messages);
        if (updatedList.isNotEmpty && updatedList.last.isStreaming) {
          updatedList[updatedList.length - 1] = completedMsg;
        } else {
          updatedList.add(completedMsg);
        }
        emit(current.copyWith(messages: updatedList, isGenerating: false));
      }
    }
  }

  void _handleRealtimeAiQuota(Map<String, dynamic> data) {
    final current = state;
    if (current is! AiChatLoaded) return;

    final isExhausted = data['isExhausted'] == true;
    final warning = data['warningMessage']?.toString();
    if (current.quota != null) {
      final updatedQuota = AiQuotaUsageModel(
        dailyTotalTokens: current.quota!.dailyTotalTokens,
        dailyTokenLimit: current.quota!.dailyTokenLimit,
        dailyTokensRemaining: isExhausted ? 0 : current.quota!.dailyTokensRemaining,
        monthlyTotalTokens: current.quota!.monthlyTotalTokens,
        monthlyTokenLimit: current.quota!.monthlyTokenLimit,
        monthlyTokensRemaining: isExhausted ? 0 : current.quota!.monthlyTokensRemaining,
        isQuotaExhausted: isExhausted,
        warningMessage: warning,
      );
      emit(current.copyWith(quota: updatedQuota));
    }
  }

  Future<void> initialize(UserModel? user) => init(user);

  Future<void> init(UserModel? user) async {
    try {
      emit(AiChatLoading());
      final caps = await _repository.getCapabilities(user);
      final quota = await _repository.getQuotaUsage();
      final convos = await _repository.getConversations();

      AiConversationModel? activeConvo;
      List<AiMessageModel> messages = [];

      if (convos.isNotEmpty) {
        activeConvo = convos.first;
        messages = await _repository.getConversationMessages(activeConvo.id);
      } else {
        activeConvo = await _repository.createConversation(
          title: 'محادثة دعم فني جديدة',
          category: 'CCTV',
        );
      }

      emit(AiChatLoaded(
        capabilities: caps,
        conversations: convos.isNotEmpty ? convos : [activeConvo],
        activeConversation: activeConvo,
        messages: messages,
        quota: quota,
      ));
    } catch (e) {
      emit(AiChatError('تعذر تهيئة المساعد الذكي: $e'));
    }
  }

  Future<void> switchConversation(AiConversationModel convo) => selectConversation(convo);

  Future<void> selectConversation(AiConversationModel convo) async {
    final current = state;
    if (current is! AiChatLoaded) return;

    emit(current.copyWith(
      activeConversation: convo,
      messages: [],
      pendingAttachments: [],
      isGenerating: false,
    ));

    final msgs = await _repository.getConversationMessages(convo.id);
    emit(current.copyWith(
      activeConversation: convo,
      messages: msgs,
    ));
  }

  Future<void> startNewConversation({String? title, String? category}) async {
    final current = state;
    if (current is! AiChatLoaded) return;

    final newConvo = await _repository.createConversation(
      title: title ?? 'محادثة جديدة (${category ?? "عام"})',
      category: category ?? 'CCTV',
    );

    final updatedConvos = [newConvo, ...current.conversations];
    emit(current.copyWith(
      conversations: updatedConvos,
      activeConversation: newConvo,
      messages: [],
      pendingAttachments: [],
      selectedCategory: category ?? current.selectedCategory,
    ));
  }

  Future<void> sendMessage(String text, {String? category, String? projectId, String? siteId}) async {
    final current = state;
    if (current is! AiChatLoaded) return;
    if (text.trim().isEmpty && current.pendingAttachments.isEmpty) return;

    // Check quota before sending (Section 7)
    if (current.quota != null && current.quota!.isQuotaExhausted) {
      emit(current.copyWith(
        errorMessage: 'لقد استهلكت كامل الحصة المحددة لك (Quota Exhausted). يرجى الانتظار حتى موعد التجديد.',
      ));
      return;
    }

    final selectedCat = category ?? current.selectedCategory;
    final convo = current.activeConversation ??
        await _repository.createConversation(
          title: text.length > 30 ? '${text.substring(0, 30)}...' : text,
          category: selectedCat,
        );

    final userMsg = AiMessageModel(
      id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
      conversationId: convo.id,
      role: 'user',
      content: text.trim(),
      createdAt: DateTime.now(),
      attachments: List.from(current.pendingAttachments),
    );

    final updatedMessages = [...current.messages, userMsg];
    emit(current.copyWith(
      messages: updatedMessages,
      isGenerating: true,
      pendingAttachments: [],
      errorMessage: null,
    ));

    // Clear local draft for this conversation
    await _storage.clearAiDraft(convo.id);

    try {
      final assistantMsg = await _repository.sendMessage(
        conversationId: convo.id,
        content: text.trim(),
        category: convo.category,
        attachmentIds: userMsg.attachments.map((a) => a.id).toList(),
        projectId: projectId,
        siteId: siteId,
      );

      final withAssistant = [...updatedMessages, assistantMsg];
      emit(current.copyWith(
        messages: withAssistant,
        isGenerating: false,
      ));

      // Refresh quota status after message
      final freshQuota = await _repository.getQuotaUsage();
      emit(current.copyWith(quota: freshQuota));
    } catch (e) {
      emit(current.copyWith(
        isGenerating: false,
        errorMessage: 'تعذر الحصول على رد المساعد الذكي: $e',
      ));
    }
  }

  Future<void> uploadAttachment(File file) async {
    final current = state;
    if (current is! AiChatLoaded) return;

    final convoId = current.activeConversation?.id ?? 'temp';
    emit(current.copyWith(
      isUploadingAttachment: true,
      attachmentUploadProgress: 'جاري رفع الملف إلى السحابة...',
    ));

    try {
      final attachment = await _repository.uploadAttachment(file, convoId);
      if (attachment != null) {
        final list = [...current.pendingAttachments, attachment];
        emit(current.copyWith(
          isUploadingAttachment: false,
          pendingAttachments: list,
          attachmentUploadProgress: null,
        ));
      } else {
        emit(current.copyWith(
          isUploadingAttachment: false,
          attachmentUploadProgress: null,
          errorMessage: 'فشل رفع الملف المرفق.',
        ));
      }
    } catch (e) {
      emit(current.copyWith(
        isUploadingAttachment: false,
        attachmentUploadProgress: null,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }

  void removeAttachment(String attachmentId) {
    final current = state;
    if (current is! AiChatLoaded) return;

    final updated = current.pendingAttachments.where((a) => a.id != attachmentId).toList();
    emit(current.copyWith(pendingAttachments: updated));
  }

  void removePendingAttachment(AiAttachmentModel attachment) {
    final current = state;
    if (current is! AiChatLoaded) return;

    final updated = current.pendingAttachments.where((a) => a.id != attachment.id).toList();
    emit(current.copyWith(pendingAttachments: updated));
  }

  Future<void> submitFeedback(String messageId, bool isHelpful) async {
    final current = state;
    if (current is! AiChatLoaded) return;

    await _repository.submitFeedback(messageId, isHelpful);

    final updatedMessages = current.messages.map((m) {
      if (m.id == messageId) {
        return m.copyWith(feedback: isHelpful ? 'helpful' : 'not_helpful');
      }
      return m;
    }).toList();

    emit(current.copyWith(messages: updatedMessages));
  }

  void setCategory(String category) {
    final current = state;
    if (current is! AiChatLoaded) return;
    emit(current.copyWith(selectedCategory: category));
  }
}
