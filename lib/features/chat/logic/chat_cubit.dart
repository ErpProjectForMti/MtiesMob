import 'dart:async';
import 'package:equatable/equatable.dart';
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
  const MessagesLoaded({
    required this.conversationId,
    required this.messages,
    this.isOtherTyping = false,
  });
  @override
  List<Object?> get props => [conversationId, messages, isOtherTyping];
}

class ChatError extends ChatState {
  final String message;
  const ChatError(this.message);
  @override
  List<Object?> get props => [message];
}

class ChatCubit extends Cubit<ChatState> {
  final ChatRepository _repository = ChatRepository();
  final SignalRService _signalR = SignalRService();

  StreamSubscription? _msgSub;
  StreamSubscription? _typingStartSub;
  StreamSubscription? _typingStopSub;
  StreamSubscription? _userStatusSub;
  Timer? _pollingTimer;

  String? _activeConversationId;
  String? _currentUserId;
  List<MessageModel> _currentMessages = [];
  List<ChatContactModel> _contacts = [];

  List<ChatContactModel> get contacts => _contacts;

  ChatCubit() : super(ChatInitial()) {
    _initSignalRListeners();
  }

  void _initSignalRListeners() {
    _msgSub = _signalR.onMessageReceived.listen((data) {
      final convId = data['conversationId']?.toString();
      if (convId != null &&
          _activeConversationId != null &&
          convId.toLowerCase() == _activeConversationId!.toLowerCase()) {
        final newMsg = MessageModel.fromJson(data, _currentUserId);

        final existingIdx = _currentMessages.indexWhere(
          (m) =>
              (m.id.isNotEmpty && m.id == newMsg.id) ||
              (m.clientMessageId != null &&
                  newMsg.clientMessageId != null &&
                  m.clientMessageId == newMsg.clientMessageId),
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

    _userStatusSub = _signalR.onUserStatus.listen((data) {
      final userId = data['userId']?.toString() ?? data['id']?.toString();
      final isOnline = data['isOnline'] == true;
      if (userId != null && _contacts.isNotEmpty) {
        final idx = _contacts.indexWhere((c) => c.id == userId);
        if (idx >= 0) {
          _contacts[idx] = _contacts[idx].copyWith(isOnline: isOnline);
        }
      }
    });

    _typingStartSub = _signalR.onTypingStarted.listen((data) {
      final convId = data['conversationId']?.toString();
      if (convId != null &&
          _activeConversationId != null &&
          convId.toLowerCase() == _activeConversationId!.toLowerCase()) {
        emit(
          MessagesLoaded(
            conversationId: convId,
            messages: List.from(_currentMessages),
            isOtherTyping: true,
          ),
        );
      }
    });

    _typingStopSub = _signalR.onTypingStopped.listen((data) {
      final convId = data['conversationId']?.toString();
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

  Future<void> loadConversations({bool silent = false}) async {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _activeConversationId = null;
    if (!silent || state is! ConversationsLoaded) {
      emit(ChatLoading());
    }
    try {
      final convs = await _repository.getConversations();
      emit(ConversationsLoaded(convs));
    } catch (e) {
      if (state is! ConversationsLoaded) {
        emit(ChatError(e.toString().replaceAll('Exception: ', '')));
      }
    }
  }

  /// Fetches all users from database & contacts directory
  Future<List<ChatContactModel>> loadContacts() async {
    try {
      final list = await _repository.getContacts();
      _contacts = list;
      return list;
    } catch (_) {
      return _contacts;
    }
  }

  /// Starts or opens a direct conversation with a database user and reloads active chats
  Future<ConversationModel> startDirectChat(
    String otherUserId, {
    String? defaultTitle,
  }) async {
    final conv = await _repository.getOrCreateDirectConversation(
      otherUserId,
      defaultTitle: defaultTitle,
    );
    await loadConversations();
    return conv;
  }

  Future<void> openConversation(
    String conversationId,
    String? currentUserId,
  ) async {
    _pollingTimer?.cancel();
    _activeConversationId = conversationId;
    _currentUserId = currentUserId;
    _currentMessages = [];
    emit(ChatLoading());

    await _signalR.joinConversation(conversationId);
    await _repository.markAsRead(conversationId);

    try {
      final msgs = await _repository.getMessages(conversationId, currentUserId);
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
          }
        }

        if (changed) {
          _sortMessages();
          final isTyping =
              state is MessagesLoaded
                  ? (state as MessagesLoaded).isOtherTyping
                  : false;
          emit(
            MessagesLoaded(
              conversationId: _activeConversationId!,
              messages: List.from(_currentMessages),
              isOtherTyping: isTyping,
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
  }) async {
    if (_activeConversationId == null || content.trim().isEmpty) return;

    final clientMsgId = 'flutter-${DateTime.now().millisecondsSinceEpoch}';
    final effectiveUserId = currentUserId ?? _currentUserId ?? '';

    // 1. Optimistic insertion
    final optimisticMsg = MessageModel(
      id: clientMsgId,
      conversationId: _activeConversationId!,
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

  @override
  Future<void> close() {
    _pollingTimer?.cancel();
    _msgSub?.cancel();
    _typingStartSub?.cancel();
    _typingStopSub?.cancel();
    _userStatusSub?.cancel();
    return super.close();
  }
}
