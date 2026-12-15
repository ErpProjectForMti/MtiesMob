import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/signalr_service.dart';
import '../data/chat_contact_model.dart';
import '../data/chat_model.dart';
import '../data/chat_repository.dart';

abstract class ChatState extends Equatable {
  const ChatState();
  @override
  List<Object?> get props => [];
}

class ChatInitial extends ChatState {}

class ChatLoading extends ChatState {}

class ConversationsLoaded extends ChatState {
  final List<ConversationModel> conversations;
  const ConversationsLoaded(this.conversations);
  @override
  List<Object?> get props => [conversations];
}

class MessagesLoaded extends ChatState {
  final String conversationId;
  final List<MessageModel> messages;
  final bool isOtherTyping;
  final String? typingUserName;

  const MessagesLoaded({
    required this.conversationId,
    required this.messages,
    this.isOtherTyping = false,
    this.typingUserName,
  });

  @override
  List<Object?> get props => [
    conversationId,
    messages,
    isOtherTyping,
    typingUserName,
  ];
}

class ChatError extends ChatState {
  final String message;
  const ChatError(this.message);
  @override
  List<Object?> get props => [message];
}

class ChatCubit extends Cubit<ChatState> {
  static ChatCubit? instance;
  final ChatRepository _repository = ChatRepository();
  final SignalRService _signalR = SignalRService();

  StreamSubscription? _msgSub;
  StreamSubscription? _msgUpdatedSub;
  StreamSubscription? _msgDeletedSub;
  StreamSubscription? _msgDeliveredSub;
  StreamSubscription? _msgReadSub;
  StreamSubscription? _typingStartSub;
  StreamSubscription? _typingStopSub;
  StreamSubscription? _userStatusSub;
  StreamSubscription? _convCreatedSub;
  StreamSubscription? _convUpdatedSub;
  Timer? _pollingTimer;
  Timer? _typingAutoResetTimer;

  String? _activeConversationId;
  String? _currentUserId;
  List<MessageModel> _currentMessages = [];
  List<ChatContactModel> _contacts = [];
  List<ConversationModel> _cachedConversations = [];

  List<ChatContactModel> get contacts => _contacts;
  String? get currentUserId => _currentUserId;

  ChatCubit() : super(ChatInitial()) {
    instance = this;
    _initSignalRListeners();
  }

  void setCurrentUserId(String? userId) {
    _currentUserId = userId;
  }

  void _initSignalRListeners() {
    // 1. New message
    _msgSub = _signalR.onMessageReceived.listen((data) {
      final convId = data['conversationId']?.toString();
      if (convId != null &&
          _activeConversationId != null &&
          convId.toLowerCase() == _activeConversationId!.toLowerCase()) {
        final newMsg = MessageModel.fromJson(data, _currentUserId);

        // Guard against ghost/notification-only SignalR events that carry no message payload
        final hasPayload =
            newMsg.displayContent.trim().isNotEmpty ||
            newMsg.attachmentMediaIds.isNotEmpty ||
            newMsg.hasAudio;
        if (newMsg.id.isEmpty || !hasPayload) {
          return;
        }

        final existingIdx = _currentMessages.indexWhere(
          (m) =>
              (m.id.isNotEmpty &&
                  m.id.toLowerCase() == newMsg.id.toLowerCase()) ||
              (m.clientMessageId != null &&
                  newMsg.clientMessageId != null &&
                  m.clientMessageId!.toLowerCase() ==
                      newMsg.clientMessageId!.toLowerCase()),
        );

        if (existingIdx >= 0) {
          _currentMessages[existingIdx] = newMsg;
        } else {
          _currentMessages.add(newMsg);
        }

        _sortMessages();

        emit(
          MessagesLoaded(
            conversationId: convId,
            messages: List.from(_currentMessages),
            isOtherTyping: false,
          ),
        );

        // Auto mark as read and acknowledge delivery for incoming messages
        if (!newMsg.isMine) {
          _repository.markAsRead(convId);
          if (newMsg.id.isNotEmpty) {
            _signalR.acknowledgeDelivery(newMsg.id, convId);
          }
        }
      } else {
        // Live update conversation preview in conversations list
        loadConversations(silent: true);
      }
    });

    // 2. Message updated
    _msgUpdatedSub = _signalR.onMessageUpdated.listen((data) {
      final id = data['id']?.toString() ?? data['messageId']?.toString();
      final content = data['content']?.toString();
      if (id != null && content != null && _activeConversationId != null) {
        final idx = _currentMessages.indexWhere((m) => m.id == id);
        if (idx >= 0) {
          _currentMessages[idx] = _currentMessages[idx].copyWith(
            content: content,
            isEdited: true,
          );
          emit(
            MessagesLoaded(
              conversationId: _activeConversationId!,
              messages: List.from(_currentMessages),
            ),
          );
        }
      }
    });

    // 3. Message deleted
    _msgDeletedSub = _signalR.onMessageDeleted.listen((data) {
      final id = data['id']?.toString() ?? data['messageId']?.toString();
      if (id != null && _activeConversationId != null) {
        _currentMessages.removeWhere((m) => m.id == id);
        emit(
          MessagesLoaded(
            conversationId: _activeConversationId!,
            messages: List.from(_currentMessages),
          ),
        );
      }
    });

    // 4. Message delivered
    _msgDeliveredSub = _signalR.onMessageDelivered.listen((data) {
      final id = data['messageId']?.toString() ?? data['id']?.toString();
      if (id != null && _activeConversationId != null) {
        final idx = _currentMessages.indexWhere((m) => m.id == id);
        if (idx >= 0) {
          _currentMessages[idx] = _currentMessages[idx].copyWith(
            isDelivered: true,
          );
          emit(
            MessagesLoaded(
              conversationId: _activeConversationId!,
              messages: List.from(_currentMessages),
            ),
          );
        }
      }
    });

    // 5. Message read
    _msgReadSub = _signalR.onMessageRead.listen((data) {
      final convId = data['conversationId']?.toString();
      final readerUserId = data['userId']?.toString();

      if (convId != null &&
          _activeConversationId != null &&
          convId.toLowerCase() == _activeConversationId!.toLowerCase()) {
        for (int i = 0; i < _currentMessages.length; i++) {
          if (_currentMessages[i].isMine) {
            _currentMessages[i] = _currentMessages[i].copyWith(
              isRead: true,
              isDelivered: true,
            );
          }
        }
        emit(
          MessagesLoaded(
            conversationId: _activeConversationId!,
            messages: List.from(_currentMessages),
          ),
        );
      }

      // Live update unread count in conversations directory when user reads messages
      if (convId != null && _cachedConversations.isNotEmpty) {
        if (readerUserId != null &&
            _currentUserId != null &&
            readerUserId.toLowerCase() == _currentUserId!.toLowerCase()) {
          final idx = _cachedConversations.indexWhere(
            (c) => c.id.toLowerCase() == convId.toLowerCase(),
          );
          if (idx >= 0 && _cachedConversations[idx].unreadCount > 0) {
            _cachedConversations[idx] =
                _cachedConversations[idx].copyWith(unreadCount: 0);
            if (state is ConversationsLoaded) {
              emit(ConversationsLoaded(List.from(_cachedConversations)));
            }
          }
        }
      }
    });

    // 6. User online / offline status
    _userStatusSub = _signalR.onUserStatus.listen((data) {
      final userId = data['userId']?.toString() ?? data['id']?.toString();
      final isOnline = data['isOnline'] == true;
      final lastSeenAt = data['lastSeenAt']?.toString();

      if (userId != null && userId.isNotEmpty) {
        final lowerId = userId.toLowerCase();

        // Update contacts
        if (_contacts.isNotEmpty) {
          final idx =
              _contacts.indexWhere((c) => c.id.toLowerCase() == lowerId);
          if (idx >= 0) {
            _contacts[idx] = _contacts[idx].copyWith(isOnline: isOnline);
          }
        }

        // Update cached conversations if in list view
        if (_cachedConversations.isNotEmpty) {
          bool updated = false;
          final updatedConvs = <ConversationModel>[];
          for (final c in _cachedConversations) {
            if (c.otherUserId?.toLowerCase() == lowerId) {
              updatedConvs.add(
                c.copyWith(
                  isOnline: isOnline,
                  lastSeenAt: !isOnline && lastSeenAt != null
                      ? lastSeenAt
                      : c.lastSeenAt,
                ),
              );
              updated = true;
            } else {
              updatedConvs.add(c);
            }
          }
          if (updated) {
            _cachedConversations = updatedConvs;
            if (state is ConversationsLoaded) {
              emit(ConversationsLoaded(List.from(_cachedConversations)));
            }
          }
        }
      }
    });

    // Real-time group or direct conversation created on backend
    _convCreatedSub = _signalR.onConversationCreated.listen((_) {
      debugPrint('[ChatCubit] ConversationCreated received via SignalR. Refreshing conversations...');
      loadConversations(silent: true);
    });

    // Real-time conversation updated (title, participants, last message)
    _convUpdatedSub = _signalR.onConversationUpdated.listen((_) {
      debugPrint('[ChatCubit] ConversationUpdated received via SignalR. Refreshing conversations...');
      loadConversations(silent: true);
    });

    // 7. Typing indicators
    _typingStartSub = _signalR.onTypingStarted.listen((data) {
      final convId = data['conversationId']?.toString();
      final userId =
          data['userId']?.toString() ?? data['senderUserId']?.toString();

      // Ignore typing events from the current user
      if (userId != null &&
          _currentUserId != null &&
          userId.toLowerCase() == _currentUserId!.toLowerCase()) {
        return;
      }

      var uName =
          data['userName']?.toString() ?? data['senderName']?.toString();
      if (uName == null && userId != null) {
        final contact = _contacts
            .where((c) => c.id.toLowerCase() == userId.toLowerCase())
            .firstOrNull;
        uName = contact?.fullName;
      }

      if (convId != null &&
          _activeConversationId != null &&
          convId.toLowerCase() == _activeConversationId!.toLowerCase()) {
        _typingAutoResetTimer?.cancel();
        emit(
          MessagesLoaded(
            conversationId: convId,
            messages: List.from(_currentMessages),
            isOtherTyping: true,
            typingUserName: uName,
          ),
        );

        // Safety auto-reset after 4 seconds if no stopTyping arrives
        _typingAutoResetTimer = Timer(const Duration(seconds: 4), () {
          if (_activeConversationId != null &&
              _activeConversationId!.toLowerCase() == convId.toLowerCase() &&
              state is MessagesLoaded &&
              (state as MessagesLoaded).isOtherTyping) {
            emit(
              MessagesLoaded(
                conversationId: _activeConversationId!,
                messages: List.from(_currentMessages),
                isOtherTyping: false,
              ),
            );
          }
        });
      }
    });

    _typingStopSub = _signalR.onTypingStopped.listen((data) {
      final convId = data['conversationId']?.toString();
      final userId =
          data['userId']?.toString() ?? data['senderUserId']?.toString();

      if (userId != null &&
          _currentUserId != null &&
          userId.toLowerCase() == _currentUserId!.toLowerCase()) {
        return;
      }

      _typingAutoResetTimer?.cancel();
      if (convId != null &&
          _activeConversationId != null &&
          convId.toLowerCase() == _activeConversationId!.toLowerCase()) {
        emit(
          MessagesLoaded(
            conversationId: convId,
            messages: List.from(_currentMessages),
            isOtherTyping: false,
          ),
        );
      }
    });
  }

  void _sortMessages() {
    _currentMessages.sort((a, b) {
      final aDate =
          a.createdAt != null ? DateTime.tryParse(a.createdAt!) : null;
      final bDate =
          b.createdAt != null ? DateTime.tryParse(b.createdAt!) : null;
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return -1;
      if (bDate == null) return 1;
      return aDate.compareTo(bDate);
    });
  }

  Future<void> loadConversations({
    bool silent = false,
    String? currentUserId,
  }) async {
    if (currentUserId != null) _currentUserId = currentUserId;

    // CRITICAL: Never clobber an active ChatRoomScreen when a background/resume
    // silent refresh runs (e.g. returning from Camera / Gallery / FilePicker)!
    if (silent && _activeConversationId != null) {
      try {
        final convs = await _repository.getConversations(
          currentUserId: _currentUserId,
        );
        _cachedConversations = convs;
      } catch (_) {}
      return;
    }

    _pollingTimer?.cancel();
    _pollingTimer = null;
    _activeConversationId = null;

    if (!silent || state is! ConversationsLoaded) {
      emit(ChatLoading());
    }
    try {
      final convs = await _repository.getConversations(
        currentUserId: _currentUserId,
      );
      _cachedConversations = convs;
      emit(ConversationsLoaded(convs));
    } catch (e) {
      if (state is! ConversationsLoaded) {
        emit(ChatError(e.toString().replaceAll('Exception: ', '')));
      }
    }
  }

  Future<List<ChatContactModel>> loadContacts() async {
    try {
      final list = await _repository.getContacts();
      _contacts = list;
      return list;
    } catch (_) {
      return _contacts;
    }
  }

  Future<ConversationModel> startDirectChat(
    String otherUserId, {
    String? defaultTitle,
  }) async {
    final conv = await _repository.getOrCreateDirectConversation(
      otherUserId,
      defaultTitle: defaultTitle,
      currentUserId: _currentUserId,
    );
    await loadConversations();
    return conv;
  }

  Future<ConversationModel> createGroupChat({
    required String title,
    required List<String> memberUserIds,
    String? projectId,
    String? siteId,
  }) async {
    final conv = await _repository.createGroupConversation(
      title: title,
      memberUserIds: memberUserIds,
      projectId: projectId,
      siteId: siteId,
      currentUserId: _currentUserId,
    );
    if (!_cachedConversations.any((c) => c.id.toLowerCase() == conv.id.toLowerCase())) {
      _cachedConversations.insert(0, conv);
      if (state is ConversationsLoaded) {
        emit(ConversationsLoaded(List.from(_cachedConversations)));
      }
    }
    await loadConversations(silent: true);
    return conv;
  }

  Future<void> openConversation(
    String conversationId,
    String? currentUserId,
  ) async {
    _pollingTimer?.cancel();
    _activeConversationId = conversationId;
    if (currentUserId != null) _currentUserId = currentUserId;
    _currentMessages = [];
    emit(ChatLoading());

    await _signalR.joinConversation(conversationId);
    await _repository.markAsRead(conversationId);

    try {
      final msgs = await _repository.getMessages(
        conversationId,
        _currentUserId,
      );
      _currentMessages = msgs;
      _sortMessages();

      emit(
        MessagesLoaded(
          conversationId: conversationId,
          messages: List.from(_currentMessages),
        ),
      );

      _startPollingTimer();
    } catch (e) {
      emit(ChatError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  void _startPollingTimer() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (_activeConversationId == null || isClosed) return;
      try {
        final latest = await _repository.getMessages(
          _activeConversationId!,
          _currentUserId,
        );
        if (_activeConversationId == null || isClosed) return;

        bool changed = false;
        for (final msg in latest) {
          final idx = _currentMessages.indexWhere(
            (m) =>
                (m.id.isNotEmpty && m.id == msg.id) ||
                (m.clientMessageId != null &&
                    msg.clientMessageId != null &&
                    m.clientMessageId == msg.clientMessageId),
          );
          if (idx == -1) {
            _currentMessages.add(msg);
            changed = true;
          } else {
            // Check if status updated (e.g. read or delivered or edited)
            if (_currentMessages[idx].isRead != msg.isRead ||
                _currentMessages[idx].isDelivered != msg.isDelivered ||
                _currentMessages[idx].isEdited != msg.isEdited ||
                _currentMessages[idx].content != msg.content) {
              _currentMessages[idx] = msg;
              changed = true;
            }
          }
        }

        if (changed) {
          _sortMessages();
          final isTyping =
              state is MessagesLoaded
                  ? (state as MessagesLoaded).isOtherTyping
                  : false;
          final typingUser =
              state is MessagesLoaded
                  ? (state as MessagesLoaded).typingUserName
                  : null;
          emit(
            MessagesLoaded(
              conversationId: _activeConversationId!,
              messages: List.from(_currentMessages),
              isOtherTyping: isTyping,
              typingUserName: typingUser,
            ),
          );
        }
      } catch (_) {}
    });
  }

  Future<void> closeConversation() async {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    if (_activeConversationId != null) {
      await _signalR.leaveConversation(_activeConversationId!);
      _activeConversationId = null;
    }
    await loadConversations();
  }

  Future<void> sendMessage({
    required String content,
    List<String> attachmentMediaIds = const [],
    String? currentUserId,
    String? senderName,
    String? conversationId,
  }) async {
    final targetConvId = conversationId ?? _activeConversationId;
    if (targetConvId == null) return;
    _activeConversationId ??= targetConvId;
    if (content.trim().isEmpty && attachmentMediaIds.isEmpty) return;

    final clientMsgId = 'flutter-${DateTime.now().millisecondsSinceEpoch}';
    final effectiveUserId = currentUserId ?? _currentUserId ?? '';

    // 1. Optimistic insertion
    final optimisticMsg = MessageModel(
      id: clientMsgId,
      conversationId: targetConvId,
      senderUserId: effectiveUserId,
      senderName: senderName ?? 'أنا',
      content: content.trim(),
      isMine: true,
      clientMessageId: clientMsgId,
      createdAt: DateTime.now().toIso8601String(),
      attachmentMediaIds: attachmentMediaIds,
    );

    _currentMessages.add(optimisticMsg);
    _sortMessages();
    emit(
      MessagesLoaded(
        conversationId: _activeConversationId!,
        messages: List.from(_currentMessages),
      ),
    );

    // 2. Transmit to backend
    final confirmed = await _repository.sendMessage(
      conversationId: _activeConversationId!,
      content: content.trim(),
      clientMessageId: clientMsgId,
      attachmentMediaIds: attachmentMediaIds,
      currentUserId: effectiveUserId,
      senderName: senderName,
    );

    if (confirmed != null) {
      final idx = _currentMessages.indexWhere(
        (m) =>
            m.clientMessageId == clientMsgId ||
            (confirmed.id.isNotEmpty && m.id == confirmed.id),
      );

      if (idx >= 0) {
        _currentMessages[idx] = confirmed;
      } else {
        _currentMessages.add(confirmed);
      }

      _sortMessages();
      emit(
        MessagesLoaded(
          conversationId: _activeConversationId!,
          messages: List.from(_currentMessages),
        ),
      );
    }
  }

  Future<bool> editMessage({
    required String messageId,
    required String newContent,
  }) async {
    final ok = await _repository.editMessage(
      messageId: messageId,
      newContent: newContent,
    );
    if (ok && _activeConversationId != null) {
      final idx = _currentMessages.indexWhere((m) => m.id == messageId);
      if (idx >= 0) {
        _currentMessages[idx] = _currentMessages[idx].copyWith(
          content: newContent,
          isEdited: true,
        );
        emit(
          MessagesLoaded(
            conversationId: _activeConversationId!,
            messages: List.from(_currentMessages),
          ),
        );
      }
    }
    return ok;
  }

  Future<bool> deleteMessage(String messageId) async {
    final ok = await _repository.deleteMessage(messageId);
    if (ok && _activeConversationId != null) {
      _currentMessages.removeWhere((m) => m.id == messageId);
      emit(
        MessagesLoaded(
          conversationId: _activeConversationId!,
          messages: List.from(_currentMessages),
        ),
      );
    }
    return ok;
  }

  void startTyping() {
    if (_activeConversationId != null) {
      _signalR.startTyping(_activeConversationId!);
    }
  }

  void stopTyping() {
    if (_activeConversationId != null) {
      _signalR.stopTyping(_activeConversationId!);
    }
  }

  void resetState() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _typingAutoResetTimer?.cancel();
    _typingAutoResetTimer = null;
    _activeConversationId = null;
    _currentUserId = null;
    _currentMessages = [];
    _contacts = [];
    _cachedConversations = [];
    emit(ChatInitial());
  }

  @override
  Future<void> close() {
    if (instance == this) instance = null;
    _pollingTimer?.cancel();
    _typingAutoResetTimer?.cancel();
    _msgSub?.cancel();
    _msgUpdatedSub?.cancel();
    _msgDeletedSub?.cancel();
    _msgDeliveredSub?.cancel();
    _msgReadSub?.cancel();
    _typingStartSub?.cancel();
    _typingStopSub?.cancel();
    _userStatusSub?.cancel();
    _convCreatedSub?.cancel();
    _convUpdatedSub?.cancel();
    return super.close();
  }
}
