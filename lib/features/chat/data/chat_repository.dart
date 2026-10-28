import 'package:uuid/uuid.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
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
}
