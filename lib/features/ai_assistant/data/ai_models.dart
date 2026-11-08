import 'dart:convert';
import '../../../core/constants/api_constants.dart';
import '../../auth/data/user_model.dart';

enum AiResponseType {
  approvedSolution,
  historicalCase,
  aiSuggestion,
  unverifiedRecommendation,
}

extension AiResponseTypeExtension on AiResponseType {
  String get arabicLabel {
    switch (this) {
      case AiResponseType.approvedSolution:
        return '✓ حل فني معتمد من MTI';
      case AiResponseType.historicalCase:
        return 'حالة سابقة مشابهة من الأرشيف الهندسي';
      case AiResponseType.aiSuggestion:
        return '⚠ اقتراح صادر عن الذكاء الاصطناعي';
      case AiResponseType.unverifiedRecommendation:
        return 'توصية تشخيصية أولية (تحت الفحص)';
    }
  }

  String get englishLabel {
    switch (this) {
      case AiResponseType.approvedSolution:
        return 'Approved MTI Solution';
      case AiResponseType.historicalCase:
        return 'Relevant Historical Case';
      case AiResponseType.aiSuggestion:
        return 'General AI Suggestion';
      case AiResponseType.unverifiedRecommendation:
        return 'Unverified Recommendation';
    }
  }
}

/// Section 3: Fine-grained capabilities evaluated from Backend contract
class AiCapabilityModel {
  final bool canUseAi;
  final bool canSendMessages;
  final bool canUploadFiles;
  final bool canSearchKnowledge;
  final bool canViewOwnConversations;
  final bool canCreateProblems;
  final bool canSubmitSolutions;
  final bool canCreateKnowledgeArticles;
  final bool canViewOwnUsage;

  const AiCapabilityModel({
    required this.canUseAi,
    required this.canSendMessages,
    required this.canUploadFiles,
    required this.canSearchKnowledge,
    required this.canViewOwnConversations,
    required this.canCreateProblems,
    required this.canSubmitSolutions,
    required this.canCreateKnowledgeArticles,
    required this.canViewOwnUsage,
  });

  factory AiCapabilityModel.fromUser(UserModel? user) {
    if (user == null) {
      return const AiCapabilityModel(
        canUseAi: false,
        canSendMessages: false,
        canUploadFiles: false,
        canSearchKnowledge: false,
        canViewOwnConversations: false,
        canCreateProblems: false,
        canSubmitSolutions: false,
        canCreateKnowledgeArticles: false,
        canViewOwnUsage: false,
      );
    }

    if (user.isAdmin) {
      return const AiCapabilityModel(
        canUseAi: true,
        canSendMessages: true,
        canUploadFiles: true,
        canSearchKnowledge: true,
        canViewOwnConversations: true,
        canCreateProblems: true,
        canSubmitSolutions: true,
        canCreateKnowledgeArticles: true,
        canViewOwnUsage: true,
      );
    }

    final hasAiPermission =
        user.hasPermission('Ai.Chat') ||
        user.hasPermission('Ai.View') ||
        user.hasPermission('Intelligence.View') ||
        user.isEngineer ||
        user.isProjectManager ||
        user.isTechnicalOffice;

    return AiCapabilityModel(
      canUseAi: hasAiPermission,
      canSendMessages: hasAiPermission,
      canUploadFiles:
          hasAiPermission &&
          (user.hasPermission('Documents.Upload') ||
              user.isEngineer ||
              user.isProjectManager),
      canSearchKnowledge: hasAiPermission,
      canViewOwnConversations: hasAiPermission,
      canCreateProblems: hasAiPermission,
      canSubmitSolutions: hasAiPermission,
      canCreateKnowledgeArticles:
          user.hasPermission('Ai.Manage') ||
          user.isAdmin ||
          user.isProjectManager,
      canViewOwnUsage: hasAiPermission,
    );
  }

  factory AiCapabilityModel.fromJson(Map<String, dynamic> json) {
    return AiCapabilityModel(
      canUseAi: json['isAiEnabled'] ?? json['canUseAi'] ?? true,
      canSendMessages: json['canChat'] ?? json['canSendMessages'] ?? true,
      canUploadFiles: json['canUploadFiles'] ?? true,
      canSearchKnowledge: json['canSearchKnowledge'] ?? true,
      canViewOwnConversations:
          json['canViewOwnHistory'] ?? json['canViewOwnConversations'] ?? true,
      canCreateProblems:
          json['canCreateKnowledge'] ?? json['canCreateProblems'] ?? true,
      canSubmitSolutions: json['canSubmitSolutions'] ?? true,
      canCreateKnowledgeArticles:
          json['canApproveKnowledge'] ??
          json['canCreateKnowledgeArticles'] ??
          false,
      canViewOwnUsage:
          json['canViewOwnHistory'] ?? json['canViewOwnUsage'] ?? true,
    );
  }
}

/// MTI Intelligence 2.0 Citation Model
class AiCitation {
  final String articleId;
  final String title;
  final String categoryName;
  final String? articleType;
  final String? versionNumber;
  final bool isVerifiedSolution;
  final double? relevanceScore;
  final String snippet;
  final String? url;

  const AiCitation({
    required this.articleId,
    required this.title,
    required this.categoryName,
    this.articleType,
    this.versionNumber,
    this.isVerifiedSolution = false,
    this.relevanceScore,
    this.snippet = '',
    this.url,
  });

  bool get isWebSource {
    final t = articleType?.toLowerCase() ?? '';
    if (t == 'websource' ||
        t == 'web_source' ||
        t == 'web' ||
        t == 'google_search') {
      return true;
    }
    if (url != null &&
        (url!.startsWith('http://') || url!.startsWith('https://'))) {
      return true;
    }
    if (snippet.startsWith('http://') || snippet.startsWith('https://')) {
      return true;
    }
    return false;
  }

  String get targetUrl {
    if (url != null && url!.isNotEmpty) return url!;
    if (snippet.startsWith('http://') || snippet.startsWith('https://')) {
      return snippet;
    }
    return '';
  }

  factory AiCitation.fromJson(Map<String, dynamic> json) {
    final rawSnippet = json['snippet']?.toString() ?? '';
    final rawUrl =
        json['url']?.toString() ??
        (rawSnippet.startsWith('http://') || rawSnippet.startsWith('https://')
            ? rawSnippet
            : null);

    return AiCitation(
      articleId: json['articleId']?.toString() ?? json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      categoryName:
          json['categoryName']?.toString() ??
          (json['articleType']?.toString() == 'WebSource' ? 'مصدر ويب حي' : ''),
      articleType: json['articleType']?.toString(),
      versionNumber: json['versionNumber']?.toString(),
      isVerifiedSolution: json['isVerifiedSolution'] == true,
      relevanceScore: (json['relevanceScore'] as num?)?.toDouble(),
      snippet: rawSnippet,
      url: rawUrl,
    );
  }

  Map<String, dynamic> toJson() => {
    'articleId': articleId,
    'title': title,
    'categoryName': categoryName,
    'articleType': articleType,
    'versionNumber': versionNumber,
    'isVerifiedSolution': isVerifiedSolution,
    'relevanceScore': relevanceScore,
    'snippet': snippet,
    if (url != null) 'url': url,
  };
}

/// Section 4: Source reference behind an answer
class AiSourceReferenceModel {
  final String title;
  final String sourceType;
  final String? version;
  final String? pageOrSection;
  final String? documentId;

  const AiSourceReferenceModel({
    required this.title,
    required this.sourceType,
    this.version,
    this.pageOrSection,
    this.documentId,
  });

  factory AiSourceReferenceModel.fromJson(Map<String, dynamic> json) {
    return AiSourceReferenceModel(
      title: json['title']?.toString() ?? 'مرجع هندسي معتمد',
      sourceType: json['sourceType']?.toString() ?? 'دليل مواصفات MTI',
      version: json['version']?.toString(),
      pageOrSection:
          json['pageOrSection']?.toString() ?? json['section']?.toString(),
      documentId: json['documentId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'sourceType': sourceType,
      if (version != null) 'version': version,
      if (pageOrSection != null) 'pageOrSection': pageOrSection,
      if (documentId != null) 'documentId': documentId,
    };
  }
}

/// Section 8: File Attachment Model
class AiAttachmentModel {
  final String id;
  final String fileName;
  final int fileSize;
  final String contentType;
  final String? url;
  final String? downloadUrl;
  final String? localPath;
  final String uploadStatus; // uploading, uploaded, failed
  final String indexingStatus; // indexed, processing, unindexed

  String get extension =>
      fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
  bool get isImage {
    final ext = extension.toLowerCase();
    if ([
      'jpg',
      'jpeg',
      'png',
      'webp',
      'gif',
      'heic',
      'bmp',
      'svg',
    ].contains(ext)) {
      return true;
    }
    if (contentType.toLowerCase().startsWith('image/')) return true;
    final u = (downloadUrl ?? url ?? '').toLowerCase();
    if (u.contains('/media/') &&
        (u.contains('/view') || u.contains('/download'))) {
      return true;
    }
    if (u.contains('.png') ||
        u.contains('.jpg') ||
        u.contains('.jpeg') ||
        u.contains('.webp')) {
      return true;
    }
    return false;
  }

  String get effectiveUrl {
    final raw = downloadUrl ?? url ?? '';
    if (raw.isNotEmpty) {
      if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
      return '${ApiConstants.baseUrl}${raw.startsWith('/') ? '' : '/'}$raw';
    }
    if (id.isNotEmpty) return ApiConstants.mediaView(id);
    return '';
  }

  const AiAttachmentModel({
    required this.id,
    required this.fileName,
    required this.fileSize,
    required this.contentType,
    this.url,
    this.downloadUrl,
    this.localPath,
    this.uploadStatus = 'uploaded',
    this.indexingStatus = 'indexed',
  });

  AiAttachmentModel copyWith({
    String? id,
    String? fileName,
    int? fileSize,
    String? contentType,
    String? url,
    String? downloadUrl,
    String? localPath,
    String? uploadStatus,
    String? indexingStatus,
  }) {
    return AiAttachmentModel(
      id: id ?? this.id,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      contentType: contentType ?? this.contentType,
      url: url ?? this.url,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      localPath: localPath ?? this.localPath,
      uploadStatus: uploadStatus ?? this.uploadStatus,
      indexingStatus: indexingStatus ?? this.indexingStatus,
    );
  }

  factory AiAttachmentModel.fromJson(Map<String, dynamic> json) {
    final id =
        json['id']?.toString() ??
        json['mediaFileId']?.toString() ??
        json['mediaId']?.toString() ??
        '';
    final rawUrl =
        json['fileUrl']?.toString() ??
        json['downloadUrl']?.toString() ??
        json['url']?.toString();
    final dlUrl =
        (rawUrl != null && rawUrl.isNotEmpty)
            ? (rawUrl.startsWith('http')
                ? rawUrl
                : '${ApiConstants.baseUrl}${rawUrl.startsWith('/') ? '' : '/'}$rawUrl')
            : (id.isNotEmpty ? ApiConstants.mediaView(id) : null);

    return AiAttachmentModel(
      id: id,
      fileName:
          json['fileName']?.toString() ??
          json['name']?.toString() ??
          'ملف مرفق',
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      contentType:
          json['contentType']?.toString() ?? 'application/octet-stream',
      url: rawUrl,
      downloadUrl: dlUrl,
      localPath: json['localPath']?.toString(),
      uploadStatus: json['uploadStatus']?.toString() ?? 'uploaded',
      indexingStatus: json['indexingStatus']?.toString() ?? 'indexed',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fileName': fileName,
      'fileSize': fileSize,
      'contentType': contentType,
      'url': url,
      if (downloadUrl != null) 'downloadUrl': downloadUrl,
      if (localPath != null) 'localPath': localPath,
      'uploadStatus': uploadStatus,
      'indexingStatus': indexingStatus,
    };
  }
}

/// Section 4 & 3.3: Individual message in conversation
class AiMessageModel {
  final String id;
  final String conversationId;
  final String role; // 'user' | 'assistant' | 'system'
  final String senderType; // 'User' | 'Assistant'
  final String content;
  final DateTime createdAt;
  final bool isStreaming;
  final AiResponseType responseType;
  final bool isHumanVerified;
  final bool isKnowledgeGrounded;
  final String? modelUsed;
  final String? providerUsed;
  final int inputTokens;
  final int outputTokens;
  final int totalTokens;
  final int latencyMs;
  final List<AiCitation> citations;
  final List<AiSourceReferenceModel> references;
  final List<AiAttachmentModel> attachments;
  final String? feedback; // 'helpful' | 'not_helpful' | null
  final String? replyToMessageId;
  final String? replyToContent;
  final Map<String, dynamic>? actionPayload;
  final String? localImagePath;

  const AiMessageModel({
    required this.id,
    required this.conversationId,
    required this.role,
    this.senderType = 'User',
    required this.content,
    required this.createdAt,
    this.isStreaming = false,
    this.responseType = AiResponseType.aiSuggestion,
    this.isHumanVerified = false,
    this.isKnowledgeGrounded = false,
    this.modelUsed,
    this.providerUsed,
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.totalTokens = 0,
    this.latencyMs = 0,
    this.citations = const [],
    this.references = const [],
    this.attachments = const [],
    this.feedback,
    this.replyToMessageId,
    this.replyToContent,
    this.actionPayload,
    this.localImagePath,
  });

  bool get isUser => role == 'user' || senderType == 'User';
  bool get hasImage =>
      (localImagePath != null && localImagePath!.isNotEmpty) ||
      attachments.any((a) => a.isImage && a.effectiveUrl.isNotEmpty);
  List<AiAttachmentModel> get imageAttachments =>
      attachments.where((a) => a.isImage).toList();

  /// Extract any direct image URLs contained in the content (in case Markdown syntax ![] was omitted)
  List<String> get extractedImageUrls {
    final urls = <String>{};
    for (final att in imageAttachments) {
      if (att.effectiveUrl.isNotEmpty) urls.add(att.effectiveUrl);
    }
    final regex = RegExp(
      r'https?://[^\s\)"<>]+\.(?:png|jpg|jpeg|webp|gif)(?:\?[^\s\)"<>]*)?|https?://[^\s\)"<>]+/api/media/[a-f0-9\-]+/view',
      caseSensitive: false,
    );
    for (final match in regex.allMatches(content)) {
      final u = match.group(0);
      if (u != null && u.isNotEmpty) urls.add(u);
    }
    return urls.toList();
  }

  /// Clean display content that strips raw SVG codes and redundant Markdown image tags
  String get displayContent {
    var c = content;
    // 1. Strip raw SVG code blocks and XML tags (No SVG / Code shown)
    c = c.replaceAll(
      RegExp(
        r'```(?:xml|svg|html)?\s*<svg[\s\S]*?<\/svg>\s*```',
        caseSensitive: false,
      ),
      '',
    );
    c = c.replaceAll(RegExp(r'<svg[\s\S]*?<\/svg>', caseSensitive: false), '');

    // 2. If message has image attachments rendered as cards, strip duplicate Markdown image tags
    if (imageAttachments.isNotEmpty) {
      for (final att in imageAttachments) {
        if (att.id.isNotEmpty) {
          c = c.replaceAll(
            RegExp(r'!\[.*?\]\([^\)]*' + RegExp.escape(att.id) + r'[^\)]*\)'),
            '',
          );
        }
        if (att.fileName.isNotEmpty) {
          c = c.replaceAll(
            RegExp(
              r'!\[.*?\]\([^\)]*' + RegExp.escape(att.fileName) + r'[^\)]*\)',
            ),
            '',
          );
        }
      }
      c = c.replaceAll(
        RegExp(
          r'!\[.*?\]\(\/api\/media\/[a-f0-9\-]+\/view\)',
          caseSensitive: false,
        ),
        '',
      );
      c = c.replaceAll(
        RegExp(
          r'!\[.*?\]\(https?:\/\/[^\s\)]*\/api\/media\/[a-f0-9\-]+\/view\)',
          caseSensitive: false,
        ),
        '',
      );
    }
    return c.trim();
  }

  bool get isAssistant => role == 'assistant' || senderType == 'Assistant';
  bool get isHelpful => feedback?.toLowerCase() == 'helpful';
  bool get isUnhelpful =>
      feedback?.toLowerCase() == 'not_helpful' ||
      feedback?.toLowerCase() == 'unhelpful';

  String? get action => actionPayload?['action']?.toString();
  Map<String, dynamic>? get actionData =>
      actionPayload?['data'] as Map<String, dynamic>?;
  bool get hasAction => action != null && action!.isNotEmpty;
  bool get isSecurityRestricted {
    final c = content.toLowerCase();
    return c.contains('لا يمتلك صلاحية') ||
        c.contains('لا تمتلك صلاحية') ||
        c.contains('ليس لديك صلاحية') ||
        c.contains('حسابك لا يمتلك') ||
        c.contains('غير مصرح لك');
  }

  factory AiMessageModel.fromJson(Map<String, dynamic> json) {
    final sender =
        json['senderType']?.toString() ??
        (json['role'] == 'assistant' ? 'Assistant' : 'User');
    final roleStr =
        json['role']?.toString() ??
        (sender == 'Assistant' ? 'assistant' : 'user');

    final bool isHuman = json['isHumanVerified'] == true;
    final bool isGrounded = json['isKnowledgeGrounded'] == true;

    AiResponseType rType = AiResponseType.aiSuggestion;
    if (isHuman) {
      rType = AiResponseType.approvedSolution;
    } else if (isGrounded) {
      rType = AiResponseType.historicalCase;
    } else {
      final typeStr = json['responseType']?.toString().toLowerCase();
      if (typeStr == 'approved_solution' || typeStr == 'approved') {
        rType = AiResponseType.approvedSolution;
      } else if (typeStr == 'historical_case' || typeStr == 'historical') {
        rType = AiResponseType.historicalCase;
      } else if (typeStr == 'unverified_troubleshooting' ||
          typeStr == 'unverified') {
        rType = AiResponseType.unverifiedRecommendation;
      }
    }

    // Parse citations
    final rawCitations = (json['citations'] as List<dynamic>?) ?? [];
    final List<AiCitation> parsedCitations =
        rawCitations
            .whereType<Map<String, dynamic>>()
            .map((c) => AiCitation.fromJson(c))
            .toList();

    // Parse references or convert from citations
    List<AiSourceReferenceModel> refsList = [];
    if (json['references'] is List) {
      refsList =
          (json['references'] as List)
              .whereType<Map<String, dynamic>>()
              .map((e) => AiSourceReferenceModel.fromJson(e))
              .toList();
    }
    if (refsList.isEmpty && parsedCitations.isNotEmpty) {
      refsList =
          parsedCitations
              .map(
                (c) => AiSourceReferenceModel(
                  title: c.title,
                  sourceType: c.categoryName,
                  pageOrSection: c.snippet,
                  documentId: c.articleId,
                ),
              )
              .toList();
    }

    final rawAttach =
        json['attachments'] ??
        json['mediaAttachments'] ??
        json['images'] ??
        json['outputMedia'];
    final attachList =
        (rawAttach as List<dynamic>?)
            ?.map((e) => AiAttachmentModel.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    final singleImageUrl =
        json['imageUrl']?.toString() ??
        json['generatedImageUrl']?.toString() ??
        json['mediaUrl']?.toString();
    if (singleImageUrl != null && singleImageUrl.isNotEmpty) {
      final exists = attachList.any((a) => a.effectiveUrl == singleImageUrl);
      if (!exists) {
        attachList.add(
          AiAttachmentModel(
            id: 'generated-img-${DateTime.now().millisecondsSinceEpoch}',
            fileName: 'generated_image.png',
            fileSize: 0,
            contentType: 'image/png',
            downloadUrl: singleImageUrl,
          ),
        );
      }
    }

    final mediaIds = json['mediaAttachmentIds'] as List<dynamic>?;
    if (mediaIds != null && mediaIds.isNotEmpty) {
      for (final mid in mediaIds) {
        final idStr = mid.toString();
        if (idStr.isNotEmpty && !attachList.any((a) => a.id == idStr)) {
          attachList.add(
            AiAttachmentModel(
              id: idStr,
              fileName: 'image_$idStr.png',
              fileSize: 0,
              contentType: 'image/png',
              downloadUrl: ApiConstants.mediaView(idStr),
            ),
          );
        }
      }
    }

    return AiMessageModel(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ?? '',
      role: roleStr,
      senderType: sender,
      content: json['content']?.toString() ?? '',
      createdAt:
          json['createdAt'] != null
              ? (DateTime.tryParse(json['createdAt'].toString()) ??
                  DateTime.now())
              : DateTime.now(),
      isStreaming: json['isStreaming'] == true,
      responseType: rType,
      isHumanVerified: isHuman || rType == AiResponseType.approvedSolution,
      isKnowledgeGrounded: isGrounded || rType == AiResponseType.historicalCase,
      modelUsed: json['modelUsed']?.toString(),
      providerUsed: json['providerUsed']?.toString(),
      inputTokens: (json['inputTokens'] as num?)?.toInt() ?? 0,
      outputTokens: (json['outputTokens'] as num?)?.toInt() ?? 0,
      totalTokens: (json['totalTokens'] as num?)?.toInt() ?? 0,
      latencyMs: (json['latencyMs'] as num?)?.toInt() ?? 0,
      citations: parsedCitations,
      references: refsList,
      attachments: attachList,
      feedback: json['feedback']?.toString(),
      replyToMessageId: json['replyToMessageId']?.toString(),
      replyToContent:
          json['replyToContent']?.toString() ??
          (json['replyToMessage'] is Map
              ? json['replyToMessage']['content']?.toString()
              : null),
      localImagePath: json['localImagePath']?.toString(),
      actionPayload: () {
        final rawAction = json['actionPayload'] ?? json['action_payload'];
        if (rawAction is Map) {
          return Map<String, dynamic>.from(rawAction);
        } else if (rawAction is String && rawAction.trim().startsWith('{')) {
          try {
            final decoded = jsonDecode(rawAction);
            if (decoded is Map) return Map<String, dynamic>.from(decoded);
          } catch (_) {}
        }
        if (json['action'] != null) {
          return {
            'action': json['action'].toString(),
            'data':
                json['data'] is Map
                    ? Map<String, dynamic>.from(json['data'] as Map)
                    : <String, dynamic>{},
          };
        }
        if (json['data'] is Map && json['data']['action'] != null) {
          return {
            'action': json['data']['action'].toString(),
            'data':
                json['data']['data'] is Map
                    ? Map<String, dynamic>.from(json['data']['data'] as Map)
                    : <String, dynamic>{},
          };
        }
        return null;
      }(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'conversationId': conversationId,
      'role': role,
      'senderType': senderType,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'isStreaming': isStreaming,
      'responseType': responseType.name,
      'isHumanVerified': isHumanVerified,
      'isKnowledgeGrounded': isKnowledgeGrounded,
      'modelUsed': modelUsed,
      'providerUsed': providerUsed,
      'inputTokens': inputTokens,
      'outputTokens': outputTokens,
      'totalTokens': totalTokens,
      'latencyMs': latencyMs,
      'citations': citations.map((c) => c.toJson()).toList(),
      'references': references.map((r) => r.toJson()).toList(),
      'attachments': attachments.map((a) => a.toJson()).toList(),
      'feedback': feedback,
      if (replyToMessageId != null) 'replyToMessageId': replyToMessageId,
      if (replyToContent != null) 'replyToContent': replyToContent,
      if (actionPayload != null) 'actionPayload': actionPayload,
      if (localImagePath != null) 'localImagePath': localImagePath,
    };
  }

  AiMessageModel copyWith({
    String? content,
    bool? isStreaming,
    String? feedback,
    bool? isHumanVerified,
    bool? isKnowledgeGrounded,
    int? totalTokens,
    List<AiCitation>? citations,
    List<AiSourceReferenceModel>? references,
    String? replyToMessageId,
    String? replyToContent,
    Map<String, dynamic>? actionPayload,
    String? localImagePath,
  }) {
    return AiMessageModel(
      id: id,
      conversationId: conversationId,
      role: role,
      senderType: senderType,
      content: content ?? this.content,
      createdAt: createdAt,
      isStreaming: isStreaming ?? this.isStreaming,
      responseType: responseType,
      isHumanVerified: isHumanVerified ?? this.isHumanVerified,
      isKnowledgeGrounded: isKnowledgeGrounded ?? this.isKnowledgeGrounded,
      modelUsed: modelUsed,
      providerUsed: providerUsed,
      inputTokens: inputTokens,
      outputTokens: outputTokens,
      totalTokens: totalTokens ?? this.totalTokens,
      latencyMs: latencyMs,
      citations: citations ?? this.citations,
      references: references ?? this.references,
      attachments: attachments,
      feedback: feedback ?? this.feedback,
      replyToMessageId: replyToMessageId ?? this.replyToMessageId,
      replyToContent: replyToContent ?? this.replyToContent,
      actionPayload: actionPayload ?? this.actionPayload,
      localImagePath: localImagePath ?? this.localImagePath,
    );
  }
}

/// Section 4 & 9: Conversation Session
class AiConversationModel {
  final String id;
  final String? userId;
  final String title;
  final String? projectId;
  final String? projectName;
  final String? siteId;
  final String? siteName;
  final String category;
  final bool isPinned;
  final int totalTokensUsed;
  final int messageCount;
  final DateTime? lastMessageAtUtc;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AiConversationModel({
    required this.id,
    this.userId,
    required this.title,
    this.projectId,
    this.projectName,
    this.siteId,
    this.siteName,
    this.category = 'CCTV',
    this.isPinned = false,
    this.totalTokensUsed = 0,
    this.messageCount = 0,
    this.lastMessageAtUtc,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AiConversationModel.fromJson(Map<String, dynamic> json) {
    return AiConversationModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString(),
      title: json['title']?.toString() ?? 'محادثة استشارية جديدة',
      projectId: json['projectId']?.toString(),
      projectName: json['projectName']?.toString(),
      siteId: json['siteId']?.toString(),
      siteName: json['siteName']?.toString(),
      category: json['category']?.toString() ?? 'CCTV',
      isPinned: json['isPinned'] == true,
      totalTokensUsed: (json['totalTokensUsed'] as num?)?.toInt() ?? 0,
      messageCount: (json['messageCount'] as num?)?.toInt() ?? 0,
      lastMessageAtUtc:
          json['lastMessageAtUtc'] != null
              ? DateTime.tryParse(json['lastMessageAtUtc'].toString())
              : null,
      createdAt:
          json['createdAt'] != null
              ? (DateTime.tryParse(json['createdAt'].toString()) ??
                  DateTime.now())
              : DateTime.now(),
      updatedAt:
          json['updatedAt'] != null
              ? (DateTime.tryParse(json['updatedAt'].toString()) ??
                  DateTime.now())
              : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'projectId': projectId,
      'projectName': projectName,
      'siteId': siteId,
      'siteName': siteName,
      'category': category,
      'isPinned': isPinned,
      'totalTokensUsed': totalTokensUsed,
      'messageCount': messageCount,
      'lastMessageAtUtc': lastMessageAtUtc?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

/// Section 2 & 3.1: Token Quota & Usage Status (GET /api/ai/me/quota)
class AiQuotaUsageModel {
  final String? userId;
  final bool isAiEnabled;
  final bool canChat;
  final bool canUploadFiles;
  final bool canSearchKnowledge;
  final bool canCreateKnowledge;
  final bool canSubmitSolutions;
  final bool canApproveKnowledge;
  final bool canViewOwnHistory;

  final int dailyTokenLimit;
  final int dailyTokensUsed;
  final int dailyTokensRemaining;
  final double dailyPercentUsed;
  final DateTime? dailyResetAtUtc;
  final double dailyResetHoursRemaining;

  final int monthlyTokenLimit;
  final int monthlyTokensUsed;
  final int monthlyTokensRemaining;
  final double monthlyPercentUsed;
  final DateTime? monthlyResetAtUtc;
  final int monthlyResetDaysRemaining;

  final int maxInputTokensPerRequest;
  final int maxOutputTokensPerRequest;
  final List<String> allowedModels;
  final String? effectiveScope;
  final bool hasActiveOverride;
  final String? activeOverrideReason;

  // Additional helper properties for compatibility
  final int dailyInputTokens;
  final int dailyOutputTokens;
  final int monthlyInputTokens;
  final int monthlyOutputTokens;
  final double? financialCostEstimate;
  final bool isWarningThreshold;
  final bool isQuotaExhausted;
  final bool isUnlimited;
  final bool isOverQuota;
  final String? warningMessage;
  final String? errorCode;
  final String? messageAr;

  const AiQuotaUsageModel({
    this.userId,
    this.isAiEnabled = true,
    this.canChat = true,
    this.canUploadFiles = true,
    this.canSearchKnowledge = true,
    this.canCreateKnowledge = false,
    this.canSubmitSolutions = true,
    this.canApproveKnowledge = false,
    this.canViewOwnHistory = true,
    this.dailyTokenLimit = 50000,
    this.dailyTokensUsed = 0,
    this.dailyTokensRemaining = 50000,
    this.dailyPercentUsed = 0.0,
    this.dailyResetAtUtc,
    this.dailyResetHoursRemaining = 24.0,
    this.monthlyTokenLimit = 1000000,
    this.monthlyTokensUsed = 0,
    this.monthlyTokensRemaining = 1000000,
    this.monthlyPercentUsed = 0.0,
    this.monthlyResetAtUtc,
    this.monthlyResetDaysRemaining = 30,
    this.maxInputTokensPerRequest = 8000,
    this.maxOutputTokensPerRequest = 2048,
    this.allowedModels = const ['gpt-4o-mini', 'gemini-1.5-flash'],
    this.effectiveScope = 'Company',
    this.hasActiveOverride = false,
    this.activeOverrideReason,
    this.dailyInputTokens = 0,
    this.dailyOutputTokens = 0,
    this.monthlyInputTokens = 0,
    this.monthlyOutputTokens = 0,
    this.financialCostEstimate,
    this.isWarningThreshold = false,
    this.isQuotaExhausted = false,
    this.isUnlimited = false,
    this.isOverQuota = false,
    this.warningMessage,
    this.errorCode,
    this.messageAr,
  });

  int get dailyTotalTokens =>
      dailyTokensUsed > 0
          ? dailyTokensUsed
          : (dailyInputTokens + dailyOutputTokens);
  int get monthlyTotalTokens =>
      monthlyTokensUsed > 0
          ? monthlyTokensUsed
          : (monthlyInputTokens + monthlyOutputTokens);
  DateTime? get dailyResetTime => dailyResetAtUtc;
  DateTime? get monthlyResetTime => monthlyResetAtUtc;

  double get dailyUsageRatio =>
      dailyTokenLimit > 0
          ? (dailyTotalTokens / dailyTokenLimit).clamp(0.0, 1.0)
          : 0.0;

  double get monthlyUsageRatio =>
      monthlyTokenLimit > 0
          ? (monthlyTotalTokens / monthlyTokenLimit).clamp(0.0, 1.0)
          : 0.0;

  bool get isDailyQuotaExceeded =>
      !isUnlimited &&
      (isQuotaExhausted || isOverQuota || dailyTokensRemaining <= 0);

  /// فحص صلاحية استخدام الذكاء الاصطناعي بناءً على إعدادات لوحة التحكم
  bool get hasAiAccess => isAiEnabled && canChat;

  AiQuotaUsageModel copyWith({
    String? userId,
    bool? isAiEnabled,
    bool? canChat,
    bool? canUploadFiles,
    bool? canSearchKnowledge,
    bool? canCreateKnowledge,
    bool? canSubmitSolutions,
    bool? canApproveKnowledge,
    bool? canViewOwnHistory,
    int? dailyTokenLimit,
    int? dailyTokensUsed,
    int? dailyTokensRemaining,
    double? dailyPercentUsed,
    DateTime? dailyResetAtUtc,
    double? dailyResetHoursRemaining,
    int? monthlyTokenLimit,
    int? monthlyTokensUsed,
    int? monthlyTokensRemaining,
    double? monthlyPercentUsed,
    DateTime? monthlyResetAtUtc,
    int? monthlyResetDaysRemaining,
    int? maxInputTokensPerRequest,
    int? maxOutputTokensPerRequest,
    List<String>? allowedModels,
    String? effectiveScope,
    bool? hasActiveOverride,
    String? activeOverrideReason,
    int? dailyInputTokens,
    int? dailyOutputTokens,
    int? monthlyInputTokens,
    int? monthlyOutputTokens,
    double? financialCostEstimate,
    bool? isWarningThreshold,
    bool? isQuotaExhausted,
    bool? isUnlimited,
    bool? isOverQuota,
    String? warningMessage,
    String? errorCode,
    String? messageAr,
  }) {
    return AiQuotaUsageModel(
      userId: userId ?? this.userId,
      isAiEnabled: isAiEnabled ?? this.isAiEnabled,
      canChat: canChat ?? this.canChat,
      canUploadFiles: canUploadFiles ?? this.canUploadFiles,
      canSearchKnowledge: canSearchKnowledge ?? this.canSearchKnowledge,
      canCreateKnowledge: canCreateKnowledge ?? this.canCreateKnowledge,
      canSubmitSolutions: canSubmitSolutions ?? this.canSubmitSolutions,
      canApproveKnowledge: canApproveKnowledge ?? this.canApproveKnowledge,
      canViewOwnHistory: canViewOwnHistory ?? this.canViewOwnHistory,
      dailyTokenLimit: dailyTokenLimit ?? this.dailyTokenLimit,
      dailyTokensUsed: dailyTokensUsed ?? this.dailyTokensUsed,
      dailyTokensRemaining: dailyTokensRemaining ?? this.dailyTokensRemaining,
      dailyPercentUsed: dailyPercentUsed ?? this.dailyPercentUsed,
      dailyResetAtUtc: dailyResetAtUtc ?? this.dailyResetAtUtc,
      dailyResetHoursRemaining:
          dailyResetHoursRemaining ?? this.dailyResetHoursRemaining,
      monthlyTokenLimit: monthlyTokenLimit ?? this.monthlyTokenLimit,
      monthlyTokensUsed: monthlyTokensUsed ?? this.monthlyTokensUsed,
      monthlyTokensRemaining:
          monthlyTokensRemaining ?? this.monthlyTokensRemaining,
      monthlyPercentUsed: monthlyPercentUsed ?? this.monthlyPercentUsed,
      monthlyResetAtUtc: monthlyResetAtUtc ?? this.monthlyResetAtUtc,
      monthlyResetDaysRemaining:
          monthlyResetDaysRemaining ?? this.monthlyResetDaysRemaining,
      maxInputTokensPerRequest:
          maxInputTokensPerRequest ?? this.maxInputTokensPerRequest,
      maxOutputTokensPerRequest:
          maxOutputTokensPerRequest ?? this.maxOutputTokensPerRequest,
      allowedModels: allowedModels ?? this.allowedModels,
      effectiveScope: effectiveScope ?? this.effectiveScope,
      hasActiveOverride: hasActiveOverride ?? this.hasActiveOverride,
      activeOverrideReason: activeOverrideReason ?? this.activeOverrideReason,
      dailyInputTokens: dailyInputTokens ?? this.dailyInputTokens,
      dailyOutputTokens: dailyOutputTokens ?? this.dailyOutputTokens,
      monthlyInputTokens: monthlyInputTokens ?? this.monthlyInputTokens,
      monthlyOutputTokens: monthlyOutputTokens ?? this.monthlyOutputTokens,
      financialCostEstimate:
          financialCostEstimate ?? this.financialCostEstimate,
      isWarningThreshold: isWarningThreshold ?? this.isWarningThreshold,
      isQuotaExhausted: isQuotaExhausted ?? this.isQuotaExhausted,
      isUnlimited: isUnlimited ?? this.isUnlimited,
      isOverQuota: isOverQuota ?? this.isOverQuota,
      warningMessage: warningMessage ?? this.warningMessage,
      errorCode: errorCode ?? this.errorCode,
      messageAr: messageAr ?? this.messageAr,
    );
  }

  factory AiQuotaUsageModel.fromJson(Map<String, dynamic> json) {
    final dLimit = (json['dailyTokenLimit'] as num?)?.toInt() ?? 50000;
    final dUsed =
        (json['dailyTokensUsed'] as num?)?.toInt() ??
        (json['dailyTotalTokens'] as num?)?.toInt() ??
        0;
    final dRem =
        (json['dailyTokensRemaining'] as num?)?.toInt() ??
        (dLimit - dUsed).clamp(0, dLimit);
    final dPercent =
        (json['dailyPercentUsed'] as num?)?.toDouble() ??
        (dLimit > 0 ? (dUsed / dLimit) * 100 : 0.0);

    final mLimit = (json['monthlyTokenLimit'] as num?)?.toInt() ?? 1000000;
    final mUsed =
        (json['monthlyTokensUsed'] as num?)?.toInt() ??
        (json['monthlyTotalTokens'] as num?)?.toInt() ??
        0;
    final mRem =
        (json['monthlyTokensRemaining'] as num?)?.toInt() ??
        (mLimit - mUsed).clamp(0, mLimit);
    final mPercent =
        (json['monthlyPercentUsed'] as num?)?.toDouble() ??
        (mLimit > 0 ? (mUsed / mLimit) * 100 : 0.0);

    final dHours =
        (json['dailyResetHoursRemaining'] as num?)?.toDouble() ??
        (json['hoursUntilReset'] as num?)?.toDouble() ??
        24.0;

    final dReset =
        json['dailyResetAtUtc'] != null
            ? DateTime.tryParse(json['dailyResetAtUtc'].toString())
            : (json['dailyResetTime'] != null
                ? DateTime.tryParse(json['dailyResetTime'].toString())
                : (json['resetAtUtc'] != null
                    ? DateTime.tryParse(json['resetAtUtc'].toString())
                    : null));

    final mReset =
        json['monthlyResetAtUtc'] != null
            ? DateTime.tryParse(json['monthlyResetAtUtc'].toString())
            : (json['monthlyResetTime'] != null
                ? DateTime.tryParse(json['monthlyResetTime'].toString())
                : null);

    final bool isUnlimited = json['isUnlimited'] == true;
    final bool isOverQuota = json['isOverQuota'] == true;

    final isExhausted =
        !isUnlimited &&
        (isOverQuota ||
            json['isQuotaExhausted'] == true ||
            dRem <= 0 ||
            json['code'] == 'AI_DAILY_QUOTA_EXCEEDED' ||
            json['code'] == 'AI_MONTHLY_QUOTA_EXCEEDED');

    return AiQuotaUsageModel(
      userId: json['userId']?.toString(),
      isAiEnabled: json['isAiEnabled'] ?? true,
      canChat: json['canChat'] ?? true,
      canUploadFiles: json['canUploadFiles'] ?? true,
      canSearchKnowledge: json['canSearchKnowledge'] ?? true,
      canCreateKnowledge: json['canCreateKnowledge'] ?? false,
      canSubmitSolutions: json['canSubmitSolutions'] ?? true,
      canApproveKnowledge: json['canApproveKnowledge'] ?? false,
      canViewOwnHistory: json['canViewOwnHistory'] ?? true,
      dailyTokenLimit: dLimit,
      dailyTokensUsed: dUsed,
      dailyTokensRemaining: dRem,
      dailyPercentUsed: dPercent,
      dailyResetAtUtc: dReset,
      dailyResetHoursRemaining: dHours,
      monthlyTokenLimit: mLimit,
      monthlyTokensUsed: mUsed,
      monthlyTokensRemaining: mRem,
      monthlyPercentUsed: mPercent,
      monthlyResetAtUtc: mReset,
      monthlyResetDaysRemaining:
          (json['monthlyResetDaysRemaining'] as num?)?.toInt() ?? 30,
      maxInputTokensPerRequest:
          (json['maxInputTokensPerRequest'] as num?)?.toInt() ?? 8000,
      maxOutputTokensPerRequest:
          (json['maxOutputTokensPerRequest'] as num?)?.toInt() ?? 2048,
      allowedModels:
          (json['allowedModels'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['gpt-4o-mini', 'gemini-1.5-flash'],
      effectiveScope: json['effectiveScope']?.toString() ?? 'Company',
      hasActiveOverride: json['hasActiveOverride'] == true,
      activeOverrideReason: json['activeOverrideReason']?.toString(),
      dailyInputTokens:
          (json['dailyInputTokens'] as num?)?.toInt() ?? (dUsed ~/ 3),
      dailyOutputTokens:
          (json['dailyOutputTokens'] as num?)?.toInt() ?? (dUsed * 2 ~/ 3),
      monthlyInputTokens:
          (json['monthlyInputTokens'] as num?)?.toInt() ?? (mUsed ~/ 3),
      monthlyOutputTokens:
          (json['monthlyOutputTokens'] as num?)?.toInt() ?? (mUsed * 2 ~/ 3),
      financialCostEstimate:
          (json['financialCostEstimate'] as num?)?.toDouble(),
      isWarningThreshold:
          !isUnlimited &&
          (json['isWarningThreshold'] == true || dPercent >= 80.0),
      isQuotaExhausted: isExhausted,
      isUnlimited: isUnlimited,
      isOverQuota: isOverQuota,
      warningMessage:
          json['messageAr']?.toString() ?? json['warningMessage']?.toString(),
      errorCode: json['code']?.toString(),
      messageAr: json['messageAr']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'isAiEnabled': isAiEnabled,
      'canChat': canChat,
      'canUploadFiles': canUploadFiles,
      'canSearchKnowledge': canSearchKnowledge,
      'canCreateKnowledge': canCreateKnowledge,
      'canSubmitSolutions': canSubmitSolutions,
      'canApproveKnowledge': canApproveKnowledge,
      'canViewOwnHistory': canViewOwnHistory,
      'dailyTokenLimit': dailyTokenLimit,
      'dailyTokensUsed': dailyTokensUsed,
      'dailyTokensRemaining': dailyTokensRemaining,
      'dailyPercentUsed': dailyPercentUsed,
      'dailyResetAtUtc': dailyResetAtUtc?.toIso8601String(),
      'dailyResetHoursRemaining': dailyResetHoursRemaining,
      'monthlyTokenLimit': monthlyTokenLimit,
      'monthlyTokensUsed': monthlyTokensUsed,
      'monthlyTokensRemaining': monthlyTokensRemaining,
      'monthlyPercentUsed': monthlyPercentUsed,
      'monthlyResetAtUtc': monthlyResetAtUtc?.toIso8601String(),
      'monthlyResetDaysRemaining': monthlyResetDaysRemaining,
      'maxInputTokensPerRequest': maxInputTokensPerRequest,
      'maxOutputTokensPerRequest': maxOutputTokensPerRequest,
      'allowedModels': allowedModels,
      'effectiveScope': effectiveScope,
      'hasActiveOverride': hasActiveOverride,
      'activeOverrideReason': activeOverrideReason,
      'isQuotaExhausted': isQuotaExhausted,
      'isUnlimited': isUnlimited,
      'isOverQuota': isOverQuota,
      'warningMessage': warningMessage,
      'code': errorCode,
      'messageAr': messageAr,
    };
  }
}

/// HTTP 429 Quota Exceeded Exception
class AiQuotaExceededException implements Exception {
  final String code;
  final String message;
  final String messageAr;
  final double hoursUntilReset;
  final DateTime? resetAtUtc;

  const AiQuotaExceededException({
    this.code = 'AI_QUOTA_EXCEEDED',
    this.message = 'AI Quota Exceeded',
    required this.messageAr,
    this.hoursUntilReset = 0.0,
    this.resetAtUtc,
  });

  factory AiQuotaExceededException.fromJson(Map<String, dynamic> json) {
    final data =
        json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;
    return AiQuotaExceededException(
      code: json['code']?.toString() ?? 'AI_QUOTA_EXCEEDED',
      message: json['message']?.toString() ?? 'AI Quota Exceeded',
      messageAr:
          json['messageAr']?.toString() ??
          data['messageAr']?.toString() ??
          'عفواً، لقد تجاوزت الحصة المخصصة لك من الذكاء الاصطناعي.',
      hoursUntilReset:
          (data['hoursUntilReset'] as num?)?.toDouble() ??
          (json['hoursUntilReset'] as num?)?.toDouble() ??
          0.0,
      resetAtUtc:
          data['resetAtUtc'] != null
              ? DateTime.tryParse(data['resetAtUtc'].toString())
              : null,
    );
  }

  @override
  String toString() => messageAr.isNotEmpty ? messageAr : message;
}

/// استثناء عدم تهيئة أو عدم تفعيل مزود خدمة الذكاء الاصطناعي (HTTP 503)
class AiProviderUnconfiguredException implements Exception {
  final String code;
  final String message;
  final String messageAr;

  const AiProviderUnconfiguredException({
    this.code = 'AI_PROVIDER_UNCONFIGURED',
    this.message = 'AI Provider Unconfigured',
    this.messageAr =
        'خدمة الذكاء الاصطناعي غير مفعلة حالياً أو تحتاج إلى تهيئة مفتاح API من لوحة التحكم',
  });

  factory AiProviderUnconfiguredException.fromJson(Map<String, dynamic> json) {
    final data =
        json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;
    return AiProviderUnconfiguredException(
      code: json['code']?.toString() ?? 'AI_PROVIDER_UNCONFIGURED',
      message: json['message']?.toString() ?? 'AI Provider Unconfigured',
      messageAr:
          json['messageAr']?.toString() ??
          data['messageAr']?.toString() ??
          json['message']?.toString() ??
          data['message']?.toString() ??
          'خدمة الذكاء الاصطناعي غير مفعلة حالياً أو تحتاج إلى تهيئة مفتاح API من لوحة التحكم',
    );
  }

  @override
  String toString() => messageAr.isNotEmpty ? messageAr : message;
}

/// استثناء تعطيل منظومة الذكاء الاصطناعي للمستخدم أو الشركة (HTTP 429 أو كود AI_DISABLED)
class AiDisabledException implements Exception {
  final String code;
  final String message;
  final String messageAr;

  const AiDisabledException({
    this.code = 'AI_DISABLED',
    this.message = 'AI is disabled for this user or company',
    this.messageAr =
        'منظومة الذكاء الاصطناعي معطلة حالياً لحسابك أو على مستوى الشركة.',
  });

  factory AiDisabledException.fromJson(Map<String, dynamic> json) {
    final data =
        json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;
    return AiDisabledException(
      code: json['code']?.toString() ?? 'AI_DISABLED',
      message: json['message']?.toString() ?? 'AI is disabled',
      messageAr:
          json['messageAr']?.toString() ??
          data['messageAr']?.toString() ??
          'منظومة الذكاء الاصطناعي معطلة حالياً لحسابك أو على مستوى الشركة.',
    );
  }

  @override
  String toString() => messageAr;
}

/// Section 6: Knowledge Contribution Model (Submit Problem & Solution)
class KnowledgeContributionModel {
  final String id;
  final String title;
  final String description;
  final String category;
  final String? deviceManufacturer;
  final String? deviceModel;
  final String? softwareName;
  final String? softwareVersion;
  final String? firmwareVersion;
  final String? errorCode;
  final String? symptoms;
  final String? stepsAttempted;
  final String? rootCause;
  final String? proposedSolution;
  final String? verifiedSolution;
  final String? verificationMethod;
  final String? projectId;
  final String? siteId;
  final List<String> attachments;
  final String
  status; // 'draft' | 'submitted' | 'under_review' | 'approved' | 'rejected' | 'published'
  final String? reviewerFeedback;
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const KnowledgeContributionModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    this.deviceManufacturer,
    this.deviceModel,
    this.softwareName,
    this.softwareVersion,
    this.firmwareVersion,
    this.errorCode,
    this.symptoms,
    this.stepsAttempted,
    this.rootCause,
    this.proposedSolution,
    this.verifiedSolution,
    this.verificationMethod,
    this.projectId,
    this.siteId,
    this.attachments = const [],
    this.status = 'draft',
    this.reviewerFeedback,
    this.rejectionReason,
    required this.createdAt,
    this.updatedAt,
  });

  bool get isApproved => status == 'approved' || status == 'published';
  bool get isDraft => status == 'draft';
  bool get isUnderReview => status == 'under_review' || status == 'submitted';
  bool get isRejected => status == 'rejected';

  String get statusArabic {
    switch (status) {
      case 'draft':
        return 'مسودة قيد الإعداد';
      case 'submitted':
      case 'under_review':
        return 'قيد المراجعة الفنية';
      case 'approved':
      case 'published':
        return 'معتمد ومنشور رسمياً ✅';
      case 'rejected':
        return 'مرفوض ومطلوب تصحيح ❌';
      default:
        return status;
    }
  }

  factory KnowledgeContributionModel.fromJson(Map<String, dynamic> json) {
    return KnowledgeContributionModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? 'CCTV',
      deviceManufacturer: json['deviceManufacturer']?.toString(),
      deviceModel: json['deviceModel']?.toString(),
      softwareName: json['softwareName']?.toString(),
      softwareVersion: json['softwareVersion']?.toString(),
      firmwareVersion: json['firmwareVersion']?.toString(),
      errorCode: json['errorCode']?.toString(),
      symptoms: json['symptoms']?.toString(),
      stepsAttempted: json['stepsAttempted']?.toString(),
      rootCause: json['rootCause']?.toString(),
      proposedSolution: json['proposedSolution']?.toString(),
      verifiedSolution: json['verifiedSolution']?.toString(),
      verificationMethod: json['verificationMethod']?.toString(),
      projectId: json['projectId']?.toString(),
      siteId: json['siteId']?.toString(),
      attachments:
          (json['attachments'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      status: json['status']?.toString() ?? 'draft',
      reviewerFeedback: json['reviewerFeedback']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      createdAt:
          json['createdAt'] != null
              ? (DateTime.tryParse(json['createdAt'].toString()) ??
                  DateTime.now())
              : DateTime.now(),
      updatedAt:
          json['updatedAt'] != null
              ? DateTime.tryParse(json['updatedAt'].toString())
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'deviceManufacturer': deviceManufacturer,
      'deviceModel': deviceModel,
      'softwareName': softwareName,
      'softwareVersion': softwareVersion,
      'firmwareVersion': firmwareVersion,
      'errorCode': errorCode,
      'symptoms': symptoms,
      'stepsAttempted': stepsAttempted,
      'rootCause': rootCause,
      'proposedSolution': proposedSolution,
      'verifiedSolution': verifiedSolution,
      'verificationMethod': verificationMethod,
      'projectId': projectId,
      'siteId': siteId,
      'attachments': attachments,
      'status': status,
      'reviewerFeedback': reviewerFeedback,
      'rejectionReason': rejectionReason,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
}
