import '../../../core/constants/api_constants.dart';
import '../../../core/utils/date_helper.dart';

class ChatAttachmentModel {
  final String id;
  final String mediaFileId;
  final String? fileName;
  final String? contentType;
  final int fileSize;
  final String? downloadUrl;

  ChatAttachmentModel({
    required this.id,
    required this.mediaFileId,
    this.fileName,
    this.contentType,
    this.fileSize = 0,
    this.downloadUrl,
  });

  bool get isImage {
    final ct = (contentType ?? '').toLowerCase();
    final fn = (fileName ?? '').toLowerCase();
    return ct.startsWith('image/') ||
        fn.endsWith('.jpg') ||
        fn.endsWith('.jpeg') ||
        fn.endsWith('.png') ||
        fn.endsWith('.webp') ||
        fn.endsWith('.gif');
  }

  bool get isAudio {
    final ct = (contentType ?? '').toLowerCase();
    final fn = (fileName ?? '').toLowerCase();
    return ct.startsWith('audio/') ||
        fn.endsWith('.m4a') ||
        fn.endsWith('.aac') ||
        fn.endsWith('.mp3') ||
        fn.endsWith('.wav') ||
        fn.endsWith('.ogg');
  }

  bool get isDocument => !isImage && !isAudio;

  String get effectiveUrl {
    if (downloadUrl != null && downloadUrl!.isNotEmpty) {
      return downloadUrl!;
    }
    return ApiConstants.mediaDownload(mediaFileId.isNotEmpty ? mediaFileId : id);
  }

  factory ChatAttachmentModel.fromJson(Map<String, dynamic> json) {
    final mediaId =
        json['mediaFileId']?.toString() ?? json['id']?.toString() ?? '';
    return ChatAttachmentModel(
      id: json['id']?.toString() ?? mediaId,
      mediaFileId: mediaId,
      fileName: json['fileName']?.toString() ?? json['name']?.toString(),
      contentType: json['contentType']?.toString() ?? json['type']?.toString(),
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      downloadUrl: json['downloadUrl']?.toString() ?? json['url']?.toString(),
    );
  }
}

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
  final List<ChatAttachmentModel> attachments;
  final bool isDelivered;
  final bool isRead;
  final String? deliveredAt;
  final String? readAt;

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
    this.attachments = const [],
    this.isDelivered = false,
    this.isRead = false,
    this.deliveredAt,
    this.readAt,
  });

  bool get hasAudio =>
      attachments.any((a) => a.isAudio) ||
      content.contains('[VOICE_NOTE:') ||
      content.toLowerCase().endsWith('.m4a') ||
      content.toLowerCase().endsWith('.aac') ||
      content.toLowerCase().endsWith('.mp3');

  String get audioUrl {
    if (attachmentMediaIds.isNotEmpty) {
      return attachmentMediaIds.first;
    }
    for (final a in attachments) {
      if (a.isAudio) return a.effectiveUrl;
    }
    if (content.contains('[VOICE_NOTE:')) {
      final match = RegExp(r'\[VOICE_NOTE:([^\]]+)\]').firstMatch(content);
      if (match != null) {
        return match.group(1)!;
      }
    }
    return content;
  }

  String get displayContent {
    if (content.startsWith('[VOICE_NOTE:') && content.endsWith(']')) {
      return '';
    }
    return content.replaceAll(RegExp(r'\[VOICE_NOTE:[^\]]+\]'), '').trim();
  }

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

    final mediaIds = <String>[];
    final attachmentObjects = <ChatAttachmentModel>[];

    if (json['attachmentMediaIds'] is List) {
      for (final a in json['attachmentMediaIds']) {
        if (a != null && !mediaIds.contains(a.toString())) {
          mediaIds.add(a.toString());
        }
      }
    }

    if (json['attachments'] is List) {
      for (final a in json['attachments']) {
        if (a is Map) {
          final attModel = ChatAttachmentModel.fromJson(
            Map<String, dynamic>.from(a),
          );
          attachmentObjects.add(attModel);
          if (!mediaIds.contains(attModel.mediaFileId)) {
            mediaIds.add(attModel.mediaFileId);
          }
        } else if (a != null && !mediaIds.contains(a.toString())) {
          mediaIds.add(a.toString());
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

    // Read & Delivery state calculation
    bool isRead = json['isRead'] == true;
    bool isDelivered = json['isDelivered'] == true || isRead;
    String? deliveredAt;
    String? readAt;

    if (json['readStates'] is List) {
      final rs = json['readStates'] as List;
      for (final r in rs) {
        if (r is Map) {
          final uid = r['userId']?.toString().toLowerCase();
          if (uid != null && uid != currentId) {
            isRead = true;
            isDelivered = true;
            readAt ??= r['readAt']?.toString();
          }
        }
      }
    }

    if (json['receipts'] is List) {
      final rc = json['receipts'] as List;
      for (final r in rc) {
        if (r is Map) {
          final uid = r['userId']?.toString().toLowerCase();
          if (uid != null && uid != currentId) {
            if (r['readAt'] != null) {
              isRead = true;
              isDelivered = true;
              readAt ??= r['readAt']?.toString();
            }
            if (r['deliveredAt'] != null) {
              isDelivered = true;
              deliveredAt ??= r['deliveredAt']?.toString();
            }
          }
        }
      }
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
      attachmentMediaIds: mediaIds,
      attachments: attachmentObjects,
      isDelivered: isDelivered,
      isRead: isRead,
      deliveredAt: deliveredAt,
      readAt: readAt,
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
    List<ChatAttachmentModel>? attachments,
    bool? isDelivered,
    bool? isRead,
    String? deliveredAt,
    String? readAt,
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
      attachments: attachments ?? this.attachments,
      isDelivered: isDelivered ?? this.isDelivered,
      isRead: isRead ?? this.isRead,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readAt: readAt ?? this.readAt,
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
  final String? lastMessageSenderName;
  final bool isLastMessageMine;
  final bool isLastMessageRead;
  final bool isLastMessageDelivered;
  final String? otherUserId;
  final String? otherUserName;
  final String? otherUserRole;
  final String? otherUserAvatar;
  final bool isOnline;
  final String? lastSeenAt;
  final List<Map<String, dynamic>> members;

  ConversationModel({
    required this.id,
    required this.title,
    this.isGroup = false,
    this.projectId,
    this.projectName,
    this.unreadCount = 0,
    this.lastMessageText,
    this.lastMessageTime,
    this.lastMessageSenderName,
    this.isLastMessageMine = false,
    this.isLastMessageRead = false,
    this.isLastMessageDelivered = false,
    this.otherUserId,
    this.otherUserName,
    this.otherUserRole,
    this.otherUserAvatar,
    this.isOnline = false,
    this.lastSeenAt,
    this.members = const [],
  });

  factory ConversationModel.fromJson(
    Map<String, dynamic> json, {
    String? currentUserId,
  }) {
    String? lastTxt;
    String? lastTime;
    String? lastSenderName;
    bool isLastMine = false;
    bool isLastRead = false;
    bool isLastDelivered = false;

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
      lastSenderName = lm['senderName']?.toString();

      final sId =
          lm['senderUserId']?.toString() ?? lm['senderId']?.toString() ?? '';
      if (currentUserId != null &&
          sId.toLowerCase() == currentUserId.toLowerCase()) {
        isLastMine = true;
      }

      if (lm['isRead'] == true ||
          (lm['readStates'] is List && (lm['readStates'] as List).isNotEmpty)) {
        isLastRead = true;
        isLastDelivered = true;
      } else if (lm['isDelivered'] == true) {
        isLastDelivered = true;
      }
    }

    lastTxt ??=
        json['lastMessageText']?.toString() ??
        json['lastMessageContent']?.toString() ??
        (json['lastMessage'] is String ? json['lastMessage']?.toString() : null);

    lastTime ??=
        json['lastActivityUtc']?.toString() ??
        json['lastMessageTime']?.toString() ??
        json['lastMessageAt']?.toString() ??
        json['lastActivityAt']?.toString() ??
        json['updatedAt']?.toString() ??
        json['createdAt']?.toString();

    if (lastTime != null && DateHelper.parseSafeDateTime(lastTime) == null) {
      lastTime = null;
    }

    // Members and presence parsing
    final parsedMembers = <Map<String, dynamic>>[];
    String? otherUid;
    String? otherUname;
    String? otherUrole;
    String? otherAvatar;
    bool isUserOnline = false;
    String? userLastSeen;

    final isGrp = json['isGroup'] == true || json['type'] == 'Group';

    if (json['members'] is List) {
      final myId = currentUserId?.trim().toLowerCase();
      for (final m in json['members']) {
        if (m is Map) {
          final mMap = Map<String, dynamic>.from(m);
          parsedMembers.add(mMap);

          final uId =
              (mMap['userId'] ?? mMap['id'])?.toString().toLowerCase();
          if (uId != null && uId != myId) {
            otherUid ??= mMap['userId']?.toString() ?? mMap['id']?.toString();
            otherUname ??=
                mMap['userName']?.toString() ?? mMap['fullName']?.toString();
            otherUrole ??= mMap['role']?.toString();
            otherAvatar ??=
                mMap['avatarUrl']?.toString() ??
                mMap['profileImageUrl']?.toString();

            if (mMap['isOnline'] == true) {
              isUserOnline = true;
            }
            if (mMap['lastSeenAt'] != null) {
              userLastSeen ??= mMap['lastSeenAt']?.toString();
            }
          }
        }
      }
    }

    // Fallbacks from root if direct chat
    if (json['otherUser'] is Map) {
      final ou = Map<String, dynamic>.from(json['otherUser']);
      otherUid ??= ou['id']?.toString() ?? ou['userId']?.toString();
      otherUname ??= ou['fullName']?.toString() ?? ou['userName']?.toString();
      otherUrole ??= ou['role']?.toString() ?? ou['jobTitle']?.toString();
      otherAvatar ??=
          ou['profileImageUrl']?.toString() ?? ou['avatarUrl']?.toString();
      if (ou['isOnline'] == true) isUserOnline = true;
      if (ou['lastSeenAt'] != null) {
        userLastSeen ??= ou['lastSeenAt']?.toString();
      }
    }

    if (json['isOnline'] == true) isUserOnline = true;
    userLastSeen ??= json['lastSeenAt']?.toString();

    var title = json['title']?.toString();
    if ((title == null || title.isEmpty || title == 'محادثة هندسية') &&
        otherUname != null &&
        otherUname.isNotEmpty) {
      title = otherUname;
    }

    return ConversationModel(
      id: json['id']?.toString() ?? '',
      title: title ?? 'محادثة هندسية',
      isGroup: isGrp,
      projectId: json['projectId']?.toString(),
      projectName: json['projectName']?.toString(),
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      lastMessageText: lastTxt,
      lastMessageTime: lastTime,
      lastMessageSenderName: lastSenderName,
      isLastMessageMine: isLastMine,
      isLastMessageRead: isLastRead,
      isLastMessageDelivered: isLastDelivered,
      otherUserId: otherUid,
      otherUserName: otherUname,
      otherUserRole: otherUrole,
      otherUserAvatar: otherAvatar,
      isOnline: isUserOnline,
      lastSeenAt: userLastSeen,
      members: parsedMembers,
    );
  }

  ConversationModel copyWith({
    String? id,
    String? title,
    bool? isGroup,
    String? projectId,
    String? projectName,
    int? unreadCount,
    String? lastMessageText,
    String? lastMessageTime,
    String? lastMessageSenderName,
    bool? isLastMessageMine,
    bool? isLastMessageRead,
    bool? isLastMessageDelivered,
    String? otherUserId,
    String? otherUserName,
    String? otherUserRole,
    String? otherUserAvatar,
    bool? isOnline,
    String? lastSeenAt,
    List<Map<String, dynamic>>? members,
  }) {
    return ConversationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      isGroup: isGroup ?? this.isGroup,
      projectId: projectId ?? this.projectId,
      projectName: projectName ?? this.projectName,
      unreadCount: unreadCount ?? this.unreadCount,
      lastMessageText: lastMessageText ?? this.lastMessageText,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      lastMessageSenderName:
          lastMessageSenderName ?? this.lastMessageSenderName,
      isLastMessageMine: isLastMessageMine ?? this.isLastMessageMine,
      isLastMessageRead: isLastMessageRead ?? this.isLastMessageRead,
      isLastMessageDelivered:
          isLastMessageDelivered ?? this.isLastMessageDelivered,
      otherUserId: otherUserId ?? this.otherUserId,
      otherUserName: otherUserName ?? this.otherUserName,
      otherUserRole: otherUserRole ?? this.otherUserRole,
      otherUserAvatar: otherUserAvatar ?? this.otherUserAvatar,
      isOnline: isOnline ?? this.isOnline,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      members: members ?? this.members,
    );
  }
}
