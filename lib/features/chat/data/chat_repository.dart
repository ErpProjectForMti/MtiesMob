import 'package:uuid/uuid.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'chat_contact_model.dart';
import 'chat_model.dart';

class ChatRepository {
  final DioClient _dioClient = DioClient();
  final Uuid _uuid = const Uuid();

  Future<List<ConversationModel>> getConversations() async {
    try {
      final response = await _dioClient.dio.get(ApiConstants.chatConversations);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<dynamic> items = [];
        if (data is List) {
          items = data;
        } else if (data is Map<String, dynamic>) {
          if (data['data'] is List) {
            items = data['data'] as List<dynamic>;
          } else if (data['data'] is Map<String, dynamic> &&
              data['data']['items'] is List) {
            items = data['data']['items'] as List<dynamic>;
          } else if (data['items'] is List) {
            items = data['items'] as List<dynamic>;
          }
        }

        return items
            .whereType<Map<String, dynamic>>()
            .map((e) => ConversationModel.fromJson(e))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<MessageModel>> getMessages(
      String conversationId, String? currentUserId) async {
    try {
      final response = await _dioClient.dio.get(
        '${ApiConstants.chatConversations}/$conversationId/messages',
        queryParameters: {'pageSize': 50},
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<dynamic> items = [];
        if (data is List) {
          items = data;
        } else if (data is Map<String, dynamic>) {
          if (data['data'] is List) {
            items = data['data'] as List<dynamic>;
          } else if (data['data'] is Map<String, dynamic> &&
              data['data']['items'] is List) {
            items = data['data']['items'] as List<dynamic>;
          } else if (data['items'] is List) {
            items = data['items'] as List<dynamic>;
          }
        }

        return items
            .whereType<Map<String, dynamic>>()
            .map((e) => MessageModel.fromJson(e, currentUserId))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<MessageModel?> sendMessage({
    required String conversationId,
    required String content,
    String? clientMessageId,
    List<String> attachmentMediaIds = const [],
    String? currentUserId,
    String? senderName,
  }) async {
    final clientMsgId =
        clientMessageId ?? 'flutter-${_uuid.v4()}';
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.chatConversations}/$conversationId/messages',
        data: {
          'content': content,
          'clientMessageId': clientMsgId,
          'messageType': 'Text',
          'replyToMessageId': null,
          'attachmentMediaIds': attachmentMediaIds,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final resData = response.data is Map<String, dynamic>
            ? (response.data['data'] ?? response.data)
            : response.data;
        if (resData is Map<String, dynamic>) {
          return MessageModel.fromJson(resData, currentUserId);
        }
      }
    } catch (_) {}

    // Fallback local echo if network error
    return MessageModel(
      id: clientMsgId,
      conversationId: conversationId,
      senderUserId: currentUserId ?? '',
      senderName: senderName ?? 'أنا',
      content: content,
      isMine: true,
      clientMessageId: clientMsgId,
      attachmentMediaIds: attachmentMediaIds,
      createdAt: DateTime.now().toIso8601String(),
    );
  }

  Future<void> markAsRead(String conversationId) async {
    try {
      await _dioClient.dio.post(
        '${ApiConstants.chatConversations}/$conversationId/read',
      );
    } catch (_) {}
  }

  Future<void> markAsDelivered(String messageId) async {
    try {
      await _dioClient.dio.post(
        '${ApiConstants.baseUrl}/api/chat/messages/$messageId/delivered',
      );
    } catch (_) {}
  }

  /// Fetches all users from database and chat contacts, merging phone numbers and online status
  Future<List<ChatContactModel>> getContacts() async {
    final Map<String, ChatContactModel> contactsMap = {};

    // 1. Fetch /api/Users to obtain all registered database users with phone numbers
    try {
      final userRes = await _dioClient.dio.get(ApiConstants.users);
      if (userRes.statusCode == 200 && userRes.data != null) {
        final d = userRes.data;
        List<dynamic> userList = [];
        if (d is List) {
          userList = d;
        } else if (d is Map && d['data'] is List) {
          userList = d['data'];
        }
        for (final item in userList) {
          if (item is Map<String, dynamic>) {
            final model = ChatContactModel.fromJson(item);
            if (model.id.isNotEmpty) {
              contactsMap[model.id] = model;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching users for chat directory: $e');
    }

    // 2. Fetch /api/Chat/contacts to get online indicators and last seen data
    try {
      final contactRes = await _dioClient.dio.get(ApiConstants.chatContacts);
      if (contactRes.statusCode == 200 && contactRes.data != null) {
        final d = contactRes.data;
        List<dynamic> contactList = [];
        if (d is List) {
          contactList = d;
        } else if (d is Map && d['data'] is List) {
          contactList = d['data'];
        }
        for (final item in contactList) {
          if (item is Map<String, dynamic>) {
            final model = ChatContactModel.fromJson(item);
            if (model.id.isNotEmpty) {
              if (contactsMap.containsKey(model.id)) {
                final existing = contactsMap[model.id]!;
                contactsMap[model.id] = existing.copyWith(
                  fullName: model.fullName.isNotEmpty ? model.fullName : existing.fullName,
                  isOnline: model.isOnline,
                  lastSeenAt: model.lastSeenAt ?? existing.lastSeenAt,
                  role: model.role ?? existing.role,
                  jobTitle: model.jobTitle ?? existing.jobTitle,
                );
              } else {
                contactsMap[model.id] = model;
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching chat contacts: $e');
    }

    final result = contactsMap.values.toList();
    // Sort online users first, then alphabetically by name
    result.sort((a, b) {
      if (a.isOnline && !b.isOnline) return -1;
      if (!a.isOnline && b.isOnline) return 1;
      return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
    });
    return result;
  }

  /// Starts or gets an existing direct conversation with another user
  Future<ConversationModel> getOrCreateDirectConversation(
    String otherUserId, {
    String? defaultTitle,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConstants.chatDirectConversation,
        data: {'otherUserId': otherUserId},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final resData = response.data is Map<String, dynamic>
            ? (response.data['data'] ?? response.data)
            : response.data;
        if (resData is Map<String, dynamic>) {
          var conv = ConversationModel.fromJson(resData);
          if (conv.title.isEmpty || conv.title == 'محادثة هندسية') {
            if (defaultTitle != null && defaultTitle.isNotEmpty) {
              conv = ConversationModel(
                id: conv.id,
                title: defaultTitle,
                isGroup: conv.isGroup,
                projectId: conv.projectId,
                projectName: conv.projectName,
                unreadCount: conv.unreadCount,
                lastMessageText: conv.lastMessageText,
                lastMessageTime: conv.lastMessageTime,
              );
            }
          }
          return conv;
        }
      }
      throw Exception('فشل إنشاء المحادثة المباشرة.');
    } on DioException catch (e) {
      final data = e.response?.data;
      String? backendMsg;
      if (data is Map) {
        backendMsg = data['message']?.toString();
      }
      if (backendMsg != null && backendMsg.contains('not allowed')) {
        throw Exception(
            'غير مصرح ببدء محادثة مباشرة مع هذا المستخدم وفقاً لتوزيع المشاريع والمواقع الحالية.');
      }
      throw Exception(backendMsg ?? 'تعذر بدء المحادثة مع هذا المستخدم.');
    } catch (e) {
      throw Exception('تعذر فتح المحادثة: $e');
    }
  }
}
