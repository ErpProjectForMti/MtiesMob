import '../../../core/utils/date_helper.dart';

class MessageModel {
  final String id;
  final String conversationId;
  final String senderUserId;
  final String senderName;
  final String content;
  final String? createdAt;
  final bool isMine;
  final bool isEdited;
  final String? clientMessageId;
  final List<String> attachmentMediaIds;

  MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderUserId,
    required this.senderName,
    required this.content,
    this.createdAt,
    this.isMine = false,
    this.isEdited = false,
    this.clientMessageId,
    this.attachmentMediaIds = const [],
  });

  factory MessageModel.fromJson(
    Map<String, dynamic> json,
    String? currentUserId,
  ) {
    final senderId =
        json['senderUserId']?.toString() ?? json['senderId']?.toString() ?? '';

    final currentId = currentUserId?.trim().toLowerCase();
    final sId = senderId.trim().toLowerCase();
    final isMine =
        currentId != null && currentId.isNotEmpty && sId == currentId;

    final attachments = <String>[];
    if (json['attachmentMediaIds'] is List) {
      for (final a in json['attachmentMediaIds']) {
        if (a != null) attachments.add(a.toString());
      }
    }
    if (json['attachments'] is List) {
      for (final a in json['attachments']) {
        if (a is Map) {
          final id = a['mediaFileId'] ?? a['id'];
          if (id != null && !attachments.contains(id.toString())) {
            attachments.add(id.toString());
          }
        } else if (a != null && !attachments.contains(a.toString())) {
          attachments.add(a.toString());
        }
      }
    }

    var rawCreatedAt =
        json['createdAt']?.toString() ??
        json['sentAt']?.toString() ??
        json['createdOn']?.toString() ??
        json['timestamp']?.toString();

    if (rawCreatedAt != null &&
        DateHelper.parseSafeDateTime(rawCreatedAt) == null) {
      rawCreatedAt = null;
    }

    return MessageModel(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ?? '',
      senderUserId: senderId,
      senderName:
          json['senderName']?.toString() ?? (isMine ? 'أنا' : 'مهندس MTI'),
      content: json['content']?.toString() ?? json['text']?.toString() ?? '',
      createdAt: rawCreatedAt ?? DateTime.now().toIso8601String(),
      isMine: isMine,
      isEdited: json['isEdited'] == true,
      clientMessageId: json['clientMessageId']?.toString(),
      attachmentMediaIds: attachments,
    );
  }

  MessageModel copyWith({
    String? id,
    String? conversationId,
    String? senderUserId,
    String? senderName,
    String? content,
    String? createdAt,
    bool? isMine,
    bool? isEdited,
    String? clientMessageId,
    List<String>? attachmentMediaIds,
  }) {
    return MessageModel(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderUserId: senderUserId ?? this.senderUserId,
      senderName: senderName ?? this.senderName,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      isMine: isMine ?? this.isMine,
      isEdited: isEdited ?? this.isEdited,
      clientMessageId: clientMessageId ?? this.clientMessageId,
      attachmentMediaIds: attachmentMediaIds ?? this.attachmentMediaIds,
    );
  }
}

class ConversationModel {
  final String id;
  final String title;
  final bool isGroup;
  final String? projectId;
  final String? projectName;
  final int unreadCount;
  final String? lastMessageText;
  final String? lastMessageTime;

  ConversationModel({
    required this.id,
    required this.title,
    this.isGroup = false,
    this.projectId,
    this.projectName,
    this.unreadCount = 0,
    this.lastMessageText,
    this.lastMessageTime,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    String? lastTxt;
    String? lastTime;
    if (json['lastMessage'] != null && json['lastMessage'] is Map) {
      final lm = json['lastMessage'] as Map;
      lastTxt =
          lm['content']?.toString() ??
          lm['text']?.toString() ??
          lm['body']?.toString();
      lastTime =
          lm['createdAt']?.toString() ??
          lm['sentAt']?.toString() ??
          lm['createdOn']?.toString() ??
          lm['timestamp']?.toString();
    }

    lastTxt ??=
        json['lastMessageText']?.toString() ??
        json['lastMessageContent']?.toString() ??
        json['lastMessage']?.toString();

    lastTime ??=
        json['lastMessageTime']?.toString() ??
        json['lastMessageAt']?.toString() ??
        json['lastActivityAt']?.toString() ??
        json['updatedAt']?.toString() ??
        json['createdAt']?.toString();

    if (lastTime != null && DateHelper.parseSafeDateTime(lastTime) == null) {
      lastTime = null;
    }

    return ConversationModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'محادثة هندسية',
      isGroup: json['isGroup'] == true || json['type'] == 'Group',
      projectId: json['projectId']?.toString(),
      projectName: json['projectName']?.toString(),
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      lastMessageText: lastTxt,
      lastMessageTime: lastTime,
    );
  }
}
