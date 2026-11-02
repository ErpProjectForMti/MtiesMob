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
        return 'حل هندسي موثق ومعتمد من MTI';
      case AiResponseType.historicalCase:
        return 'حالة سابقة مشابهة من الأرشيف الهندسي';
      case AiResponseType.aiSuggestion:
        return 'اقتراح ذكاء اصطناعي تحليلي';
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

    // Backend permission evaluation (Section 3)
    final hasAiPermission = user.hasPermission('Ai.Chat') ||
        user.hasPermission('Ai.View') ||
        user.hasPermission('Intelligence.View') ||
        user.isEngineer ||
        user.isProjectManager ||
        user.isTechnicalOffice;

    return AiCapabilityModel(
      canUseAi: hasAiPermission,
      canSendMessages: hasAiPermission,
      canUploadFiles: hasAiPermission && (user.hasPermission('Documents.Upload') || user.isEngineer || user.isProjectManager),
      canSearchKnowledge: hasAiPermission,
      canViewOwnConversations: hasAiPermission,
      canCreateProblems: hasAiPermission,
      canSubmitSolutions: hasAiPermission,
      canCreateKnowledgeArticles: user.hasPermission('Ai.Manage') || user.isAdmin || user.isProjectManager,
      canViewOwnUsage: hasAiPermission,
    );
  }

  factory AiCapabilityModel.fromJson(Map<String, dynamic> json) {
    return AiCapabilityModel(
      canUseAi: json['canUseAi'] ?? true,
      canSendMessages: json['canSendMessages'] ?? true,
      canUploadFiles: json['canUploadFiles'] ?? true,
      canSearchKnowledge: json['canSearchKnowledge'] ?? true,
      canViewOwnConversations: json['canViewOwnConversations'] ?? true,
      canCreateProblems: json['canCreateProblems'] ?? true,
      canSubmitSolutions: json['canSubmitSolutions'] ?? true,
      canCreateKnowledgeArticles: json['canCreateKnowledgeArticles'] ?? false,
      canViewOwnUsage: json['canViewOwnUsage'] ?? true,
    );
  }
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
      pageOrSection: json['pageOrSection']?.toString() ?? json['section']?.toString(),
      documentId: json['documentId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'sourceType': sourceType,
      'version': version,
      'pageOrSection': pageOrSection,
      'documentId': documentId,
    };
  }
}

/// Section 8: File attachment for AI message
class AiAttachmentModel {
  final String id;
  final String fileName;
  final int fileSize;
  final String contentType;
  final String? url;
  final String uploadStatus; // uploading, uploaded, failed
  final String indexingStatus; // indexed, processing, unindexed

  const AiAttachmentModel({
    required this.id,
    required this.fileName,
    required this.fileSize,
    required this.contentType,
    this.url,
    this.uploadStatus = 'uploaded',
    this.indexingStatus = 'indexed',
  });

  factory AiAttachmentModel.fromJson(Map<String, dynamic> json) {
    return AiAttachmentModel(
      id: json['id']?.toString() ?? '',
      fileName: json['fileName']?.toString() ?? 'file',
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      contentType: json['contentType']?.toString() ?? 'application/octet-stream',
      url: json['url']?.toString(),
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
      'uploadStatus': uploadStatus,
      'indexingStatus': indexingStatus,
    };
  }
}

/// Section 4: Individual message in conversation
class AiMessageModel {
  final String id;
  final String conversationId;
  final String role; // 'user' | 'assistant' | 'system'
  final String content;
  final DateTime createdAt;
  final bool isStreaming;
  final AiResponseType responseType;
  final List<AiSourceReferenceModel> references;
  final List<AiAttachmentModel> attachments;
  final String? feedback; // 'helpful' | 'not_helpful' | null

  const AiMessageModel({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    required this.createdAt,
    this.isStreaming = false,
    this.responseType = AiResponseType.aiSuggestion,
    this.references = const [],
    this.attachments = const [],
    this.feedback,
  });

  bool get isUser => role == 'user';
  bool get isAssistant => role == 'assistant';

  factory AiMessageModel.fromJson(Map<String, dynamic> json) {
    AiResponseType rType = AiResponseType.aiSuggestion;
    final typeStr = json['responseType']?.toString().toLowerCase();
    if (typeStr == 'approved_solution' || typeStr == 'approved') {
      rType = AiResponseType.approvedSolution;
    } else if (typeStr == 'historical_case' || typeStr == 'historical') {
      rType = AiResponseType.historicalCase;
    } else if (typeStr == 'unverified_troubleshooting' || typeStr == 'unverified') {
      rType = AiResponseType.unverifiedRecommendation;
    }

    final refsList = (json['references'] as List<dynamic>?)
            ?.map((e) => AiSourceReferenceModel.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    final attachList = (json['attachments'] as List<dynamic>?)
            ?.map((e) => AiAttachmentModel.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    return AiMessageModel(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ?? '',
      role: json['role']?.toString() ?? 'user',
      content: json['content']?.toString() ?? '',
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      isStreaming: json['isStreaming'] == true,
      responseType: rType,
      references: refsList,
      attachments: attachList,
      feedback: json['feedback']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'conversationId': conversationId,
      'role': role,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'isStreaming': isStreaming,
      'responseType': responseType.name,
      'references': references.map((r) => r.toJson()).toList(),
      'attachments': attachments.map((a) => a.toJson()).toList(),
      'feedback': feedback,
    };
  }

  AiMessageModel copyWith({
    String? content,
    bool? isStreaming,
    String? feedback,
    List<AiSourceReferenceModel>? references,
  }) {
    return AiMessageModel(
      id: id,
      conversationId: conversationId,
      role: role,
      content: content ?? this.content,
      createdAt: createdAt,
      isStreaming: isStreaming ?? this.isStreaming,
      responseType: responseType,
      references: references ?? this.references,
      attachments: attachments,
      feedback: feedback ?? this.feedback,
    );
  }
}

/// Section 4 & 9: Conversation Session
class AiConversationModel {
  final String id;
  final String title;
  final String category;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int messageCount;

  const AiConversationModel({
    required this.id,
    required this.title,
    this.category = 'General',
    required this.createdAt,
    required this.updatedAt,
    this.messageCount = 0,
  });

  factory AiConversationModel.fromJson(Map<String, dynamic> json) {
    return AiConversationModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'محادثة تقنية جديدة',
      category: json['category']?.toString() ?? 'General',
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? (DateTime.tryParse(json['updatedAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      messageCount: (json['messageCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'messageCount': messageCount,
    };
  }
}

/// Section 7: Personal Token Usage & Quota
class AiQuotaUsageModel {
  final int dailyInputTokens;
  final int dailyOutputTokens;
  final int dailyTotalTokens;
  final int dailyTokenLimit;
  final int dailyTokensRemaining;

  final int monthlyInputTokens;
  final int monthlyOutputTokens;
  final int monthlyTotalTokens;
  final int monthlyTokenLimit;
  final int monthlyTokensRemaining;

  final DateTime? dailyResetTime;
  final DateTime? monthlyResetTime;
  final double? financialCostEstimate;
  final bool isWarningThreshold;
  final bool isQuotaExhausted;
  final String? warningMessage;

  const AiQuotaUsageModel({
    this.dailyInputTokens = 0,
    this.dailyOutputTokens = 0,
    this.dailyTotalTokens = 0,
    this.dailyTokenLimit = 50000,
    this.dailyTokensRemaining = 50000,
    this.monthlyInputTokens = 0,
    this.monthlyOutputTokens = 0,
    this.monthlyTotalTokens = 0,
    this.monthlyTokenLimit = 1000000,
    this.monthlyTokensRemaining = 1000000,
    this.dailyResetTime,
    this.monthlyResetTime,
    this.financialCostEstimate,
    this.isWarningThreshold = false,
    this.isQuotaExhausted = false,
    this.warningMessage,
  });

  double get dailyUsageRatio =>
      dailyTokenLimit > 0 ? (dailyTotalTokens / dailyTokenLimit).clamp(0.0, 1.0) : 0.0;

  double get monthlyUsageRatio =>
      monthlyTokenLimit > 0 ? (monthlyTotalTokens / monthlyTokenLimit).clamp(0.0, 1.0) : 0.0;

  factory AiQuotaUsageModel.fromJson(Map<String, dynamic> json) {
    return AiQuotaUsageModel(
      dailyInputTokens: (json['dailyInputTokens'] as num?)?.toInt() ?? 0,
      dailyOutputTokens: (json['dailyOutputTokens'] as num?)?.toInt() ?? 0,
      dailyTotalTokens: (json['dailyTotalTokens'] as num?)?.toInt() ?? 0,
      dailyTokenLimit: (json['dailyTokenLimit'] as num?)?.toInt() ?? 50000,
      dailyTokensRemaining: (json['dailyTokensRemaining'] as num?)?.toInt() ?? 50000,
      monthlyInputTokens: (json['monthlyInputTokens'] as num?)?.toInt() ?? 0,
      monthlyOutputTokens: (json['monthlyOutputTokens'] as num?)?.toInt() ?? 0,
      monthlyTotalTokens: (json['monthlyTotalTokens'] as num?)?.toInt() ?? 0,
      monthlyTokenLimit: (json['monthlyTokenLimit'] as num?)?.toInt() ?? 1000000,
      monthlyTokensRemaining: (json['monthlyTokensRemaining'] as num?)?.toInt() ?? 1000000,
      dailyResetTime: json['dailyResetTime'] != null ? DateTime.tryParse(json['dailyResetTime'].toString()) : null,
      monthlyResetTime: json['monthlyResetTime'] != null ? DateTime.tryParse(json['monthlyResetTime'].toString()) : null,
      financialCostEstimate: (json['financialCostEstimate'] as num?)?.toDouble(),
      isWarningThreshold: json['isWarningThreshold'] ?? false,
      isQuotaExhausted: json['isQuotaExhausted'] ?? false,
      warningMessage: json['warningMessage']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dailyInputTokens': dailyInputTokens,
      'dailyOutputTokens': dailyOutputTokens,
      'dailyTotalTokens': dailyTotalTokens,
      'dailyTokenLimit': dailyTokenLimit,
      'dailyTokensRemaining': dailyTokensRemaining,
      'monthlyInputTokens': monthlyInputTokens,
      'monthlyOutputTokens': monthlyOutputTokens,
      'monthlyTotalTokens': monthlyTotalTokens,
      'monthlyTokenLimit': monthlyTokenLimit,
      'monthlyTokensRemaining': monthlyTokensRemaining,
      'dailyResetTime': dailyResetTime?.toIso8601String(),
      'monthlyResetTime': monthlyResetTime?.toIso8601String(),
      'financialCostEstimate': financialCostEstimate,
      'isWarningThreshold': isWarningThreshold,
      'isQuotaExhausted': isQuotaExhausted,
      'warningMessage': warningMessage,
    };
  }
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
  final String status; // 'draft' | 'submitted' | 'under_review' | 'approved' | 'rejected' | 'published'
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
      attachments: (json['attachments'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      status: json['status']?.toString() ?? 'draft',
      reviewerFeedback: json['reviewerFeedback']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'].toString()) : null,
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
