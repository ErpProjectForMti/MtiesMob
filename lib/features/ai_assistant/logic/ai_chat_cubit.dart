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
  static AiChatCubit? instance;
  final AiRepository _repository = AiRepository();
  final StorageService _storage = StorageService();

  StreamSubscription? _msgSub;
  StreamSubscription? _quotaSub;
  StreamSubscription? _imgGenSub;
  String? _currentUserId;

  AiChatCubit() : super(AiChatInitial()) {
    instance = this;
    // Section 10: Realtime SignalR event integration
    _msgSub = SignalRService().onAiMessage.listen((data) {
      _handleRealtimeAiMessage(data);
    });

    _quotaSub = SignalRService().onAiQuota.listen((data) {
      _handleRealtimeAiQuota(data);
    });

    _imgGenSub = SignalRService().onAiImageGenerating.listen((data) {
      _handleRealtimeAiImageGenerating(data);
    });
  }

  @override
  Future<void> close() {
    if (instance == this) instance = null;
    _msgSub?.cancel();
    _quotaSub?.cancel();
    _imgGenSub?.cancel();
    return super.close();
  }

  /// Reset in-memory state on Logout (Point 1 from Backend)
  void resetState() {
    _currentUserId = null;
    emit(AiChatInitial());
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
      emit(
        current.copyWith(
          messages: updatedList,
          isGenerating: !isFinal,
          isGeneratingImage: !isFinal ? current.isGeneratingImage : false,
        ),
      );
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
        emit(
          current.copyWith(
            messages: updatedList,
            isGenerating: false,
            isGeneratingImage: false,
          ),
        );
      }
    }
  }

  void _handleRealtimeAiImageGenerating(Map<String, dynamic> data) {
    final current = state;
    if (current is! AiChatLoaded) return;

    final conversationId = data['conversationId']?.toString();
    if (conversationId != null &&
        current.activeConversation != null &&
        conversationId != current.activeConversation!.id) {
      return;
    }

    final status = data['status']?.toString().toLowerCase();
    if (status == 'generating' ||
        status == 'inprogress' ||
        status == 'started') {
      emit(current.copyWith(isGenerating: true, isGeneratingImage: true));
    } else if (status == 'completed' || status == 'failed') {
      emit(current.copyWith(isGeneratingImage: false));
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
      final newUserId = user?.id;
      // If user switched accounts or logged in afresh, clear previous state
      if (_currentUserId != null &&
          newUserId != null &&
          _currentUserId != newUserId) {
        emit(AiChatInitial());
      }
      _currentUserId = newUserId;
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
      final convos = await _repository.getConversations(
        userId: newUserId,
        all: true,
        pageSize: 100,
      );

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

    final updatedConvos = [
      newConvo,
      ...current.conversations.where((c) => c.id != newConvo.id),
    ];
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

  /// Robust detection of image generation / editing prompts in Arabic & English
  static bool isImagePrompt(
    String text, {
    bool hasImageAttachment = false,
    bool conversationHasImages = false,
  }) {
    if (hasImageAttachment) return true;
    if (text.trim().isEmpty) return false;

    // Normalize Arabic text
    String norm = text.trim().toLowerCase();
    // 1. Strip diacritics
    norm = norm.replaceAll(RegExp(r'[ً-ٰٟ]'), '');
    // 2. Normalize alef variations
    norm = norm.replaceAll(RegExp(r'[أإآ]'), 'ا');
    // 3. Normalize teh marbuta & alef maksura
    norm = norm.replaceAll('ة', 'ه');
    norm = norm.replaceAll('ى', 'ي');

    final keywords = [
      'صوره',
      'تعديل',
      'عدل',
      'توليد',
      'ولد',
      'ارسم',
      'رسم',
      'تصميم',
      'صمم',
      'انشئ',
      'اعمل صوره',
      'صوره لي',
      'تخيل',
      'مخطط',
      'كروكي',
      'لوجو',
      'شعار',
      'دياجرام',
      'كاميرا',
      'image',
      'photo',
      'picture',
      'draw',
      'generate',
      'sketch',
      'visualize',
      'render',
      'blueprint',
      'diagram',
      'illustration',
    ];

    for (final kw in keywords) {
      if (norm.contains(kw)) return true;
    }

    // Follow-up image edits in conversational memory without re-attaching
    if (conversationHasImages) {
      final followUpKeywords = [
        'غير',
        'بدل',
        'لون',
        'اضاءه',
        'خلفيه',
        'شيل',
        'حط',
        'امسح',
        'ضيف',
        'عايزها',
        'خليها',
        'خلى',
        'مكتب',
        'ازرق',
        'اصفر',
        'احمر',
        'اخضر',
        'ابيض',
        'اسود',
        'png',
        'jpg',
        'jpeg',
        'webp',
      ];
      for (final kw in followUpKeywords) {
        if (norm.contains(kw)) return true;
      }
    }

    return false;
  }

  Future<void> sendMessage(
    String text, {
    String? category,
    String? projectId,
    String? siteId,
    String? localImagePath,
  }) async {
    final current = state;
    if (current is! AiChatLoaded) return;
    if (text.trim().isEmpty &&
        current.pendingAttachments.isEmpty &&
        localImagePath == null) {
      return;
    }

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
    AiConversationModel convo;

    // Point 4: If activeConversation is null or invalid placeholder, create on server first!
    if (current.activeConversation == null ||
        current.activeConversation!.id.isEmpty ||
        current.activeConversation!.id.startsWith('convo-')) {
      convo = await _repository.createConversation(
        title:
            text.length > 30
                ? '${text.substring(0, 30)}...'
                : (text.isNotEmpty ? text : 'طلب معالجة صورة'),
        category: selectedCat,
        projectId: projectId,
        siteId: siteId,
      );
    } else {
      convo = current.activeConversation!;
    }

    final bool hasAttachedImage =
        current.pendingAttachments.any((a) => a.isImage) ||
        (localImagePath != null && localImagePath.isNotEmpty);
    final bool convoHasImages = current.messages.any(
      (m) => m.hasImage || m.imageAttachments.isNotEmpty,
    );
    final bool isImageGenPrompt = isImagePrompt(
      text,
      hasImageAttachment: hasAttachedImage,
      conversationHasImages: convoHasImages,
    );

    String? effectiveLocalImagePath = localImagePath;
    if (effectiveLocalImagePath == null) {
      final imgAtt = current.pendingAttachments
          .cast<AiAttachmentModel?>()
          .firstWhere(
            (a) =>
                a != null &&
                a.isImage &&
                a.localPath != null &&
                a.localPath!.isNotEmpty,
            orElse: () => null,
          );
      effectiveLocalImagePath = imgAtt?.localPath;
    }

    List<AiAttachmentModel> userAttachments = List.from(
      current.pendingAttachments,
    );
    if (localImagePath != null && localImagePath.isNotEmpty) {
      final alreadyUploaded = userAttachments.any(
        (a) => a.localPath == localImagePath,
      );
      if (!alreadyUploaded && File(localImagePath).existsSync()) {
        try {
          final up = await _repository.uploadAttachment(
            File(localImagePath),
            convo.id,
          );
          if (up != null) {
            userAttachments.add(up.copyWith(localPath: localImagePath));
          }
        } catch (_) {}
      }
    }

    final replying = current.replyingToMessage;
    final userMsg = AiMessageModel(
      id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
      conversationId: convo.id,
      role: 'user',
      content: text.trim(),
      createdAt: DateTime.now(),
      localImagePath: effectiveLocalImagePath,
      attachments: userAttachments,
      replyToMessageId: replying?.id,
      replyToContent: replying?.content,
    );

    final updatedMessages = [...current.messages, userMsg];
    final updatedConvos =
        current.conversations.any((c) => c.id == convo.id)
            ? current.conversations
            : [convo, ...current.conversations];

    emit(
      current.copyWith(
        activeConversation: convo,
        conversations: updatedConvos,
        messages: updatedMessages,
        isGenerating: true,
        isGeneratingImage: isImageGenPrompt,
        pendingAttachments: [],
        errorMessage: null,
        clearReplyingTo: true,
      ),
    );

    // Clear local draft for this conversation
    await _storage.clearAiDraft(convo.id);

    try {
      final assistantMsg = await _repository.sendMessage(
        conversationId: convo.id,
        content: text.trim(),
        replyToMessageId: replying?.id,
        category: convo.category,
        attachmentIds: userMsg.attachments.map((a) => a.id).toList(),
        projectId: projectId,
        siteId: siteId,
      );

      final latestState = state;
      final currentList =
          latestState is AiChatLoaded ? latestState.messages : updatedMessages;
      final withAssistant = [...currentList, assistantMsg];

      if (state is AiChatLoaded) {
        emit(
          (state as AiChatLoaded).copyWith(
            messages: withAssistant,
            isGenerating: false,
            isGeneratingImage: false,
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
            isGeneratingImage: false,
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
            isGeneratingImage: false,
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
        emit(current.copyWith(isGenerating: false, errorMessage: e.messageAr));
        return;
      }
      String cleanMsg = e.toString().replaceAll('Exception: ', '').trim();
      if (cleanMsg.contains('Invalid column name')) {
        cleanMsg = 'خطأ بقاعدة بيانات الخادم (Backend): $cleanMsg';
      }
      emit(
        current.copyWith(
          isGenerating: false,
          isGeneratingImage: false,
          errorMessage:
              cleanMsg.startsWith('تعذر')
                  ? cleanMsg
                  : 'تعذر الحصول على رد المساعد الذكي: $cleanMsg',
        ),
      );
    }
  }

  void setReplyingTo(AiMessageModel? message) {
    final current = state;
    if (current is! AiChatLoaded) return;
    emit(
      current.copyWith(
        replyingToMessage: message,
        clearReplyingTo: message == null,
      ),
    );
  }

  void setEditingMessage(AiMessageModel? message) {
    final current = state;
    if (current is! AiChatLoaded) return;
    emit(
      current.copyWith(
        editingMessage: message,
        clearEditingMessage: message == null,
      ),
    );
  }

  /// Section 2: Edit previous message and resend (ChatGPT branching)
  Future<void> editAndResendMessage({
    required String messageId,
    required String newContent,
  }) async {
    final current = state;
    if (current is! AiChatLoaded) return;
    if (newContent.trim().isEmpty) return;

    final msgIndex = current.messages.indexWhere((m) => m.id == messageId);
    if (msgIndex == -1) return;

    // Truncate messages after this message (ChatGPT branching pattern)
    final truncatedList = current.messages.sublist(0, msgIndex + 1);
    final targetMsg = truncatedList[msgIndex];
    truncatedList[msgIndex] = targetMsg.copyWith(content: newContent.trim());

    final bool isImageGenPrompt = isImagePrompt(newContent);
    emit(
      current.copyWith(
        messages: truncatedList,
        isGenerating: true,
        isGeneratingImage: isImageGenPrompt,
        errorMessage: null,
        clearEditingMessage: true,
      ),
    );

    try {
      final assistantMsg = await _repository.editMessage(
        conversationId:
            current.activeConversation?.id ?? targetMsg.conversationId,
        messageId: messageId,
        newContent: newContent.trim(),
      );

      final latestState = state;
      final currentList =
          latestState is AiChatLoaded ? latestState.messages : truncatedList;
      final withAssistant = [...currentList, assistantMsg];

      if (state is AiChatLoaded) {
        emit(
          (state as AiChatLoaded).copyWith(
            messages: withAssistant,
            isGenerating: false,
            isGeneratingImage: false,
            errorMessage: null,
          ),
        );
      }

      final freshQuota = await _repository.getQuotaUsage();
      if (state is AiChatLoaded) {
        emit((state as AiChatLoaded).copyWith(quota: freshQuota));
      }
    } catch (e) {
      debugPrint('[AiChatCubit] editAndResendMessage error: $e');
      if (state is AiChatLoaded) {
        emit(
          (state as AiChatLoaded).copyWith(
            isGenerating: false,
            errorMessage:
                'تعذر تعديل الرسالة: ${e.toString().replaceAll('Exception: ', '').trim()}',
          ),
        );
      }
    }
  }

  Future<void> uploadAttachment(File file) async {
    final current = state;
    if (current is! AiChatLoaded) return;

    final convoId = current.activeConversation?.id ?? 'temp';
    emit(
      current.copyWith(
        isUploadingAttachment: true,
        attachmentUploadProgress: 'جاري رفع الملف إلى السحابة (0%)...',
        uploadPercentage: 0.0,
      ),
    );

    try {
      final attachment = await _repository.uploadAttachment(
        file,
        convoId,
        onProgress: (sent, total) {
          if (total > 0 && state is AiChatLoaded) {
            final pct = ((sent / total) * 100).toInt();
            emit(
              (state as AiChatLoaded).copyWith(
                attachmentUploadProgress:
                    'جاري رفع الملف إلى السحابة ($pct%)...',
                uploadPercentage: sent / total,
              ),
            );
          }
        },
      );
      if (attachment != null) {
        final withLocal = attachment.copyWith(localPath: file.path);
        final list = [...current.pendingAttachments, withLocal];
        emit(
          current.copyWith(
            isUploadingAttachment: false,
            pendingAttachments: list,
            attachmentUploadProgress: null,
            clearUploadPercentage: true,
          ),
        );
      } else {
        emit(
          current.copyWith(
            isUploadingAttachment: false,
            attachmentUploadProgress: null,
            clearUploadPercentage: true,
            errorMessage: 'فشل رفع الملف المرفق.',
          ),
        );
      }
    } catch (e) {
      emit(
        current.copyWith(
          isUploadingAttachment: false,
          attachmentUploadProgress: null,
          clearUploadPercentage: true,
          errorMessage: e.toString().replaceAll('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> uploadAttachments(List<File> files) async {
    final current = state;
    if (current is! AiChatLoaded || files.isEmpty) return;

    final convoId = current.activeConversation?.id ?? 'temp';
    final uploadedList = List<AiAttachmentModel>.from(
      current.pendingAttachments,
    );

    for (int i = 0; i < files.length; i++) {
      emit(
        current.copyWith(
          isUploadingAttachment: true,
          attachmentUploadProgress:
              'جاري رفع المرفقات (${i + 1} من ${files.length}) - 0%...',
          pendingAttachments: uploadedList,
          uploadPercentage: i / files.length,
        ),
      );

      try {
        final attachment = await _repository.uploadAttachment(
          files[i],
          convoId,
          onProgress: (sent, total) {
            if (total > 0 && state is AiChatLoaded) {
              final pct = ((sent / total) * 100).toInt();
              emit(
                (state as AiChatLoaded).copyWith(
                  attachmentUploadProgress:
                      'جاري رفع المرفقات (${i + 1} من ${files.length}) - $pct%...',
                  uploadPercentage: (i + (sent / total)) / files.length,
                ),
              );
            }
          },
        );
        if (attachment != null) {
          final withLocal = attachment.copyWith(localPath: files[i].path);
          uploadedList.add(withLocal);
          emit(current.copyWith(pendingAttachments: List.from(uploadedList)));
        }
      } catch (e) {
        debugPrint('[AiChatCubit] uploadAttachments error: $e');
        emit(current.copyWith(errorMessage: 'تنبيه أثناء الرفع: $e'));
      }
    }

    emit(
      current.copyWith(
        isUploadingAttachment: false,
        attachmentUploadProgress: null,
        clearUploadPercentage: true,
        pendingAttachments: uploadedList,
      ),
    );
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
