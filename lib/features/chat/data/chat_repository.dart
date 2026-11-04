import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'chat_contact_model.dart';
import 'chat_model.dart';

class ChatRepository {
  final DioClient _dioClient = DioClient();
  final Uuid _uuid = const Uuid();

  List<dynamic> _extractList(dynamic data) {
    if (data == null) return [];
    if (data is List) return data;
    if (data is Map) {
      final nestedData =
          data['data'] ?? data['Data'] ?? data['result'] ?? data['Result'];
      if (nestedData is List) return nestedData;
      if (nestedData is Map) {
        final innerItems =
            nestedData['items'] ??
            nestedData['Items'] ??
            nestedData['data'] ??
            nestedData['Data'] ??
            nestedData['values'] ??
            nestedData['Values'];
        if (innerItems is List) return innerItems;
      }
      final directItems =
          data['items'] ??
          data['Items'] ??
          data['values'] ??
          data['Values'] ??
          data['records'] ??
          data['Records'];
      if (directItems is List) return directItems;
    }
    return [];
  }

  Future<List<ConversationModel>> getConversations({
    String? currentUserId,
  }) async {
    try {
      final response = await _dioClient.dio.get(ApiConstants.chatConversations);
      if (response.statusCode == 200 && response.data != null) {
        final items = _extractList(response.data);
        final List<ConversationModel> convs = [];
        for (final item in items) {
          try {
            if (item is Map) {
              convs.add(
                ConversationModel.fromJson(
                  Map<String, dynamic>.from(item),
                  currentUserId: currentUserId,
                ),
              );
            }
          } catch (e) {
            debugPrint('[ChatRepository] Error parsing conversation item: $e');
          }
        }
        return convs;
      }
    } catch (e, stack) {
      debugPrint('[ChatRepository] getConversations error: $e\n$stack');
    }
    return [];
  }

  Future<List<MessageModel>> getMessages(
    String conversationId,
    String? currentUserId,
  ) async {
    try {
      final response = await _dioClient.dio.get(
        '${ApiConstants.chatConversations}/$conversationId/messages',
        queryParameters: {'pageSize': 100},
      );

      if (response.statusCode == 200 && response.data != null) {
        final items = _extractList(response.data);
        final List<MessageModel> messages = [];
        for (final item in items) {
          try {
            if (item is Map) {
              messages.add(
                MessageModel.fromJson(
                  Map<String, dynamic>.from(item),
                  currentUserId,
                ),
              );
            }
          } catch (e) {
            debugPrint('[ChatRepository] Error parsing message item: $e');
          }
        }
        return messages;
      }
    } catch (e, stack) {
      debugPrint('[ChatRepository] getMessages error: $e\n$stack');
    }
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
    final clientMsgId = clientMessageId ?? 'flutter-${_uuid.v4()}';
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
        final raw = response.data;
        final resData = (raw is Map) ? (raw['data'] ?? raw['Data'] ?? raw) : raw;
        if (resData is Map) {
          return MessageModel.fromJson(
            Map<String, dynamic>.from(resData),
            currentUserId,
          );
        }
      }
    } catch (e) {
      debugPrint('[ChatRepository] sendMessage error: $e');
    }

    // Fallback local echo if offline / network error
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

  Future<bool> editMessage({
    required String messageId,
    required String newContent,
  }) async {
    try {
      final response = await _dioClient.dio.put(
        ApiConstants.chatMessageById(messageId),
        data: {'content': newContent},
      );
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      debugPrint('[ChatRepository] editMessage error: $e');
      return false;
    }
  }

  Future<bool> deleteMessage(String messageId) async {
    try {
      final response = await _dioClient.dio.delete(
        ApiConstants.chatMessageById(messageId),
      );
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      debugPrint('[ChatRepository] deleteMessage error: $e');
      return false;
    }
  }

  Future<void> markAsRead(String conversationId) async {
    try {
      await _dioClient.dio.post(
        ApiConstants.chatConversationRead(conversationId),
      );
    } catch (_) {}
  }

  Future<void> markAsDelivered(String messageId) async {
    try {
      await _dioClient.dio.post(
        ApiConstants.chatMessageDelivered(messageId),
      );
    } catch (_) {}
  }

  Future<List<ChatContactModel>> getContacts() async {
    final Map<String, ChatContactModel> contactsMap = {};

    // 1. Fetch /api/Users to obtain registered users
    try {
      final userRes = await _dioClient.dio.get(ApiConstants.users);
      if (userRes.statusCode == 200 && userRes.data != null) {
        final userList = _extractList(userRes.data);
        for (final item in userList) {
          if (item is Map) {
            final model = ChatContactModel.fromJson(
              Map<String, dynamic>.from(item),
            );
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
        final contactList = _extractList(contactRes.data);
        for (final item in contactList) {
          if (item is Map) {
            final model = ChatContactModel.fromJson(
              Map<String, dynamic>.from(item),
            );
            if (model.id.isNotEmpty) {
              if (contactsMap.containsKey(model.id)) {
                final existing = contactsMap[model.id]!;
                contactsMap[model.id] = existing.copyWith(
                  fullName:
                      model.fullName.isNotEmpty
                          ? model.fullName
                          : existing.fullName,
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
    result.sort((a, b) {
      if (a.isOnline && !b.isOnline) return -1;
      if (!a.isOnline && b.isOnline) return 1;
      return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
    });
    return result;
  }

  Future<ConversationModel> getOrCreateDirectConversation(
    String otherUserId, {
    String? defaultTitle,
    String? currentUserId,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConstants.chatDirectConversation,
        data: {'otherUserId': otherUserId},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final raw = response.data;
        final resData = (raw is Map) ? (raw['data'] ?? raw['Data'] ?? raw) : raw;
        if (resData is Map) {
          var conv = ConversationModel.fromJson(
            Map<String, dynamic>.from(resData),
            currentUserId: currentUserId,
          );
          if (conv.title.isEmpty || conv.title == 'محادثة هندسية') {
            if (defaultTitle != null && defaultTitle.isNotEmpty) {
              conv = conv.copyWith(title: defaultTitle);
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
      throw Exception(backendMsg ?? 'تعذر بدء المحادثة مع هذا المستخدم.');
    } catch (e) {
      throw Exception('تعذر فتح المحادثة: $e');
    }
  }

  Future<ConversationModel> createGroupConversation({
    required String title,
    required List<String> memberUserIds,
    String? projectId,
    String? siteId,
    String? currentUserId,
  }) async {
    try {
      Response response;
      if (projectId != null && projectId.isNotEmpty) {
        response = await _dioClient.dio.post(
          ApiConstants.chatProjectConversation,
          data: {'projectId': projectId},
        );
      } else if (siteId != null && siteId.isNotEmpty) {
        response = await _dioClient.dio.post(
          ApiConstants.chatSiteConversation,
          data: {'siteId': siteId},
        );
      } else {
        // Generic group conversation
        try {
          response = await _dioClient.dio.post(
            ApiConstants.chatGroupConversation,
            data: {
              'title': title,
              'memberUserIds': memberUserIds,
            },
          );
        } on DioException catch (e) {
          // If 404/not implemented on backend yet, create a local / direct conversation or report clear error
          if (e.response?.statusCode == 404 || e.response?.statusCode == 405) {
            throw Exception(
              'خاصية إنشاء المجموعات العامة (Custom Groups) تتطلب تفعيل الـ Endpoint من الباك أند: POST /api/Chat/conversations/group',
            );
          }
          rethrow;
        }
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final raw = response.data;
        final resData = (raw is Map) ? (raw['data'] ?? raw['Data'] ?? raw) : raw;
        if (resData is Map) {
          var conv = ConversationModel.fromJson(
            Map<String, dynamic>.from(resData),
            currentUserId: currentUserId,
          );
          if (conv.title.isEmpty || conv.title == 'محادثة هندسية') {
            conv = conv.copyWith(title: title);
          }
          return conv;
        }
      }
      throw Exception('تعذر إنشاء المجموعة الهندسية.');
    } on DioException catch (e) {
      final data = e.response?.data;
      String? msg;
      if (data is Map) msg = data['message']?.toString();
      throw Exception(msg ?? 'فشل طلب إنشاء المجموعة من السيرفر.');
    }
  }
}
