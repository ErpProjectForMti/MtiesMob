import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/signalr_service.dart';
import '../../../core/storage/storage_service.dart';
import '../../auth/data/user_model.dart';
import '../data/ai_models.dart';
import '../data/ai_repository.dart';
import '../services/ai_access_manager.dart';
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
    final conversationId = data['conversationId']?.toString();
    if (conversationId != null &&
        current.activeConversation != null &&
        conversationId != current.activeConversation!.id) {
      return;
    }

    final isFinal = data['isFinalChunk'] == true || type == 'ai_completed';
    final chunk =
        data['chunkContent']?.toString() ?? data['chunk']?.toString() ?? '';

    if (chunk.isNotEmpty) {
      final updatedList = List<AiMessageModel>.from(current.messages);
      if (updatedList.isNotEmpty &&
          (updatedList.last.isStreaming ||
              updatedList.last.role == 'assistant')) {
        final lastMsg = updatedList.last;
        updatedList[updatedList.length - 1] = lastMsg.copyWith(
          content: '${lastMsg.content}$chunk',
          isStreaming: !isFinal,
        );
      } else {
        updatedList.add(
          AiMessageModel(
            id:
                data['messageId']?.toString() ??
                'msg-${DateTime.now().millisecondsSinceEpoch}',
            conversationId: current.activeConversation?.id ?? '',
            role: 'assistant',
            content: chunk,
            createdAt: DateTime.now(),
            isStreaming: !isFinal,
          ),
        );
      }
      emit(current.copyWith(messages: updatedList, isGenerating: !isFinal));
    } else if (isFinal ||
        data.containsKey('message') ||
        data.containsKey('citations')) {
      final updatedList = List<AiMessageModel>.from(current.messages);
      if (updatedList.isNotEmpty &&
          (updatedList.last.isStreaming ||
              updatedList.last.role == 'assistant')) {
        final lastMsg = updatedList.last;
        List<AiCitation>? citations;
        if (data['citations'] is List) {
          citations =
              (data['citations'] as List)
                  .map((c) => AiCitation.fromJson(c as Map<String, dynamic>))
                  .toList();
        }
        updatedList[updatedList.length - 1] = lastMsg.copyWith(
          isStreaming: false,
          isHumanVerified:
              data['isHumanVerified'] as bool? ?? lastMsg.isHumanVerified,
          isKnowledgeGrounded:
              data['isKnowledgeGrounded'] as bool? ??
              lastMsg.isKnowledgeGrounded,
          citations: citations ?? lastMsg.citations,
          totalTokens:
              (data['totalTokens'] as num?)?.toInt() ?? lastMsg.totalTokens,
        );
        emit(current.copyWith(messages: updatedList, isGenerating: false));
      }
    }
  }

  void _handleRealtimeAiQuota(Map<String, dynamic> data) {
    final current = state;
    if (current is! AiChatLoaded) return;

    final isExhausted =
        data['isExhausted'] == true ||
        data['code'] == 'AI_DAILY_QUOTA_EXCEEDED';
    final warning =
        data['warningMessage']?.toString() ?? data['messageAr']?.toString();
    final hoursReset =
        (data['hoursUntilReset'] as num?)?.toDouble() ??
        current.quota?.dailyResetHoursRemaining;

    if (current.quota != null) {
      final updatedQuota = current.quota!.copyWith(
        isQuotaExhausted: isExhausted,
        warningMessage: warning ?? current.quota!.warningMessage,
        dailyTokensRemaining:
            isExhausted ? 0 : current.quota!.dailyTokensRemaining,
        dailyResetHoursRemaining: hoursReset,
      );
      emit(
        current.copyWith(
          quota: updatedQuota,
          errorMessage: isExhausted ? warning : null,
        ),
      );
    }
  }

  Future<void> initialize(UserModel? user) => init(user);

  Future<void> init(UserModel? user) async {
    try {
      emit(AiChatLoading());
      final quota = await _repository.getQuotaUsage();
      if (!quota.hasAiAccess) {
        AiAccessManager.isAiFeatureVisible = false;
        emit(
          const AiChatError(
            'منظومة الذكاء الاصطناعي معطلة حالياً لحسابك أو على مستوى الشركة.',
          ),
        );
        return;
      }
      final caps = await _repository.getCapabilities(user);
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

      emit(
        AiChatLoaded(
          capabilities: caps,
          conversations: convos.isNotEmpty ? convos : [activeConvo],
          activeConversation: activeConvo,
          messages: messages,
          quota: quota,
        ),
      );
    } catch (e) {
      emit(AiChatError('تعذر تهيئة المساعد الذكي: $e'));
    }
  }

  Future<void> switchConversation(AiConversationModel convo) =>
      selectConversation(convo);

  Future<void> selectConversation(AiConversationModel convo) async {
    final current = state;
    if (current is! AiChatLoaded) return;

    emit(
      current.copyWith(
        activeConversation: convo,
        messages: [],
        pendingAttachments: [],
        isGenerating: false,
      ),
    );

    final msgs = await _repository.getConversationMessages(convo.id);
    emit(current.copyWith(activeConversation: convo, messages: msgs));
  }

  Future<void> startNewConversation({String? title, String? category}) async {
    final current = state;
    if (current is! AiChatLoaded) return;

    final newConvo = await _repository.createConversation(
      title: title ?? 'محادثة جديدة (${category ?? "عام"})',
      category: category ?? 'CCTV',
    );

    final updatedConvos = [newConvo, ...current.conversations];
    emit(
      current.copyWith(
        conversations: updatedConvos,
        activeConversation: newConvo,
        messages: [],
        pendingAttachments: [],
        selectedCategory: category ?? current.selectedCategory,
      ),
    );
  }

  Future<void> sendMessage(
    String text, {
    String? category,
    String? projectId,
    String? siteId,
  }) async {
    final current = state;
    if (current is! AiChatLoaded) return;
    if (text.trim().isEmpty && current.pendingAttachments.isEmpty) return;

    // Check quota before sending (Section 7)
    if (current.isDailyQuotaExceeded) {
      emit(
        current.copyWith(
          errorMessage:
              current.quotaWarning ??
              'لقد تجاوزت الحصة اليومية المخصصة (50,000 توكن). يتجدد الرصيد بعد ${current.dailyResetHoursRemaining} ساعة.',
        ),
      );
      return;
    }

    final selectedCat = category ?? current.selectedCategory;
    final convo =
        current.activeConversation ??
        await _repository.createConversation(
          title: text.length > 30 ? '${text.substring(0, 30)}...' : text,
          category: selectedCat,
          projectId: projectId,
          siteId: siteId,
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
    final updatedConvos = current.conversations.any((c) => c.id == convo.id)
        ? current.conversations
        : [convo, ...current.conversations];

    emit(
      current.copyWith(
        activeConversation: convo,
        conversations: updatedConvos,
        messages: updatedMessages,
        isGenerating: true,
        pendingAttachments: [],
        errorMessage: null,
      ),
    );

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

      final latestState = state;
      final currentList = latestState is AiChatLoaded
          ? latestState.messages
          : updatedMessages;
      final withAssistant = [...currentList, assistantMsg];

      if (state is AiChatLoaded) {
        emit(
          (state as AiChatLoaded).copyWith(
            messages: withAssistant,
            isGenerating: false,
            errorMessage: null,
          ),
        );
      }

      // Refresh quota status after message
      final freshQuota = await _repository.getQuotaUsage();
      if (state is AiChatLoaded) {
        emit((state as AiChatLoaded).copyWith(quota: freshQuota));
      }
    } catch (e) {
      debugPrint('[AiChatCubit] sendMessage error: $e');
      if (e is AiDisabledException) {
        AiAccessManager.isAiFeatureVisible = false;
        emit(
          current.copyWith(
            isGenerating: false,
            errorMessage: e.messageAr,
          ),
        );
        return;
      }
      if (e is AiQuotaExceededException) {
        final quotaExceededWarning = e.messageAr;
        emit(
          current.copyWith(
            isGenerating: false,
            errorMessage: quotaExceededWarning,
            quota: current.quota?.copyWith(
              dailyTokensRemaining: 0,
              dailyTokensUsed: current.quota?.dailyTokenLimit ?? 50000,
              isQuotaExhausted: true,
              warningMessage: quotaExceededWarning,
              dailyResetHoursRemaining: e.hoursUntilReset,
            ),
          ),
        );
        return;
      }
      if (e is AiProviderUnconfiguredException) {
        emit(
          current.copyWith(
            isGenerating: false,
            errorMessage: e.messageAr,
          ),
        );
        return;
      }
      emit(
        current.copyWith(
          isGenerating: false,
          errorMessage: 'تعذر الحصول على رد المساعد الذكي: $e',
        ),
      );
    }
  }

  Future<void> uploadAttachment(File file) async {
    final current = state;
    if (current is! AiChatLoaded) return;

    final convoId = current.activeConversation?.id ?? 'temp';
    emit(
      current.copyWith(
        isUploadingAttachment: true,
        attachmentUploadProgress: 'جاري رفع الملف إلى السحابة...',
      ),
    );

    try {
      final attachment = await _repository.uploadAttachment(file, convoId);
      if (attachment != null) {
        final list = [...current.pendingAttachments, attachment];
        emit(
          current.copyWith(
            isUploadingAttachment: false,
            pendingAttachments: list,
            attachmentUploadProgress: null,
          ),
        );
      } else {
        emit(
          current.copyWith(
            isUploadingAttachment: false,
            attachmentUploadProgress: null,
            errorMessage: 'فشل رفع الملف المرفق.',
          ),
        );
      }
    } catch (e) {
      emit(
        current.copyWith(
          isUploadingAttachment: false,
          attachmentUploadProgress: null,
          errorMessage: e.toString().replaceAll('Exception: ', ''),
        ),
      );
    }
  }

  void removeAttachment(String attachmentId) {
    final current = state;
    if (current is! AiChatLoaded) return;

    final updated =
        current.pendingAttachments.where((a) => a.id != attachmentId).toList();
    emit(current.copyWith(pendingAttachments: updated));
  }

  void removePendingAttachment(AiAttachmentModel attachment) {
    final current = state;
    if (current is! AiChatLoaded) return;

    final updated =
        current.pendingAttachments.where((a) => a.id != attachment.id).toList();
    emit(current.copyWith(pendingAttachments: updated));
  }

  Future<void> submitFeedback(String messageId, bool isHelpful) async {
    final current = state;
    if (current is! AiChatLoaded) return;

    await _repository.submitFeedback(messageId, isHelpful);

    final updatedMessages =
        current.messages.map((m) {
          if (m.id == messageId) {
            return m.copyWith(feedback: isHelpful ? 'helpful' : 'not_helpful');
          }
          return m;
        }).toList();

    emit(current.copyWith(messages: updatedMessages));
  }

  Future<void> deleteConversation(String conversationId) async {
    final current = state;
    if (current is! AiChatLoaded) return;

    final success = await _repository.deleteConversation(conversationId);
    if (success) {
      final updatedConvos =
          current.conversations.where((c) => c.id != conversationId).toList();

      if (current.currentConversation?.id == conversationId) {
        if (updatedConvos.isNotEmpty) {
          final nextConvo = updatedConvos.first;
          emit(
            current.copyWith(
              conversations: updatedConvos,
              activeConversation: nextConvo,
              messages: [],
            ),
          );
          await selectConversation(nextConvo);
        } else {
          emit(
            current.copyWith(
              conversations: [],
              activeConversation: null,
              messages: [],
            ),
          );
        }
      } else {
        emit(current.copyWith(conversations: updatedConvos));
      }
    }
  }

  void setCategory(String category) {
    final current = state;
    if (current is! AiChatLoaded) return;
    emit(current.copyWith(selectedCategory: category));
  }
}
