import 'package:flutter/material.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/theme/app_colors.dart';

class TicketAttachment {
  final String id;
  final String fileName;
  final String? fileUrl;
  final String? fileType;
  final int? fileSize;
  final DateTime? uploadedAt;

  TicketAttachment({
    required this.id,
    required this.fileName,
    this.fileUrl,
    this.fileType,
    this.fileSize,
    this.uploadedAt,
  });

  factory TicketAttachment.fromJson(Map<String, dynamic> json) {
    final rawUrl =
        json['fileUrl']?.toString() ??
        json['url']?.toString() ??
        json['downloadUrl']?.toString();
    final id = json['id']?.toString() ?? '';
    String? resolvedUrl = rawUrl;
    if (resolvedUrl != null &&
        resolvedUrl.isNotEmpty &&
        !resolvedUrl.startsWith('http')) {
      resolvedUrl = '${ApiConstants.baseUrl}$resolvedUrl';
    } else if ((resolvedUrl == null || resolvedUrl.isEmpty) && id.isNotEmpty) {
      resolvedUrl = '${ApiConstants.baseUrl}/api/media/$id/download';
    }

    return TicketAttachment(
      id: id,
      fileName:
          json['originalFileName']?.toString() ??
          json['fileName']?.toString() ??
          json['name']?.toString() ??
          'ملف مرفق',
      fileUrl: resolvedUrl,
      fileType: json['fileType']?.toString() ?? json['contentType']?.toString(),
      fileSize: (json['fileSize'] as num?)?.toInt(),
      uploadedAt:
          json['uploadedAt'] != null
              ? DateTime.tryParse(json['uploadedAt'].toString())
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'fileSize': fileSize,
      'uploadedAt': uploadedAt?.toIso8601String(),
    };
  }
}

class TicketMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String? senderRole;
  final String message;
  final DateTime? createdAt;
  final bool isFromCustomer;
  final List<TicketAttachment> attachments;

  TicketMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    this.senderRole,
    required this.message,
    this.createdAt,
    this.isFromCustomer = false,
    this.attachments = const [],
  });

  factory TicketMessage.fromJson(Map<String, dynamic> json) {
    List<TicketAttachment> atts = [];
    final rawAtts = json['attachments'] ?? json['mediaFiles'];
    if (rawAtts is List) {
      atts =
          rawAtts
              .map(
                (a) => TicketAttachment.fromJson(
                  Map<String, dynamic>.from(a as Map),
                ),
              )
              .toList();
    }
    return TicketMessage(
      id: json['id']?.toString() ?? '',
      senderId:
          json['senderUserId']?.toString() ??
          json['senderId']?.toString() ??
          json['userId']?.toString() ??
          '',
      senderName:
          json['senderUserName']?.toString() ??
          json['senderName']?.toString() ??
          json['userName']?.toString() ??
          'مستخدم',
      senderRole: json['senderRole']?.toString() ?? json['role']?.toString(),
      message: json['message']?.toString() ?? json['content']?.toString() ?? '',
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
      isFromCustomer:
          json['isCustomerMessage'] == true ||
          json['isFromCustomer'] == true ||
          (json['senderRole']?.toString().toLowerCase().contains('customer') ??
              false),
      attachments: atts,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'senderId': senderId,
      'senderName': senderName,
      'senderRole': senderRole,
      'message': message,
      'createdAt': createdAt?.toIso8601String(),
      'isFromCustomer': isFromCustomer,
      'attachments': attachments.map((a) => a.toJson()).toList(),
    };
  }
}

class TicketAuditLog {
  final String id;
  final String action;
  final String performedByName;
  final DateTime? timestamp;
  final String? oldValue;
  final String? newValue;

  TicketAuditLog({
    required this.id,
    required this.action,
    required this.performedByName,
    this.timestamp,
    this.oldValue,
    this.newValue,
  });

  factory TicketAuditLog.fromJson(Map<String, dynamic> json) {
    return TicketAuditLog(
      id: json['id']?.toString() ?? '',
      action: json['action']?.toString() ?? 'تعديل',
      performedByName:
          json['performedByName']?.toString() ??
          json['userName']?.toString() ??
          'النظام',
      timestamp:
          json['timestamp'] != null
              ? DateTime.tryParse(json['timestamp'].toString())
              : (json['createdAt'] != null
                  ? DateTime.tryParse(json['createdAt'].toString())
                  : null),
      oldValue: json['oldValue']?.toString(),
      newValue: json['newValue']?.toString(),
    );
  }
}

class TicketModel {
  final String id;
  final String ticketNumber;
  final String subject;
  String get title => subject;
  final String? description;
  final String? category;
  final int
  status; // 0: Open, 1: Assigned, 2: InProgress, 3: PendingCustomer, 4: Resolved, 5: Closed
  final int priority; // 0: Low, 1: Medium, 2: High, 3: Urgent
  final String? projectId;
  final String? projectName;
  final String? siteId;
  final String? siteName;
  final String? customerId;
  final String? customerName;
  final String? assignedToUserId;
  final String? assignedToUserName;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? resolutionNotes;
  final List<TicketAttachment> attachments;
  final List<TicketMessage> messages;
  final List<TicketAuditLog> auditLogs;
  final List<String> aiSuggestions;
  final bool isAiResolved;

  TicketModel({
    required this.id,
    required this.ticketNumber,
    required this.subject,
    this.description,
    this.category,
    this.status = 0,
    this.priority = 1,
    this.projectId,
    this.projectName,
    this.siteId,
    this.siteName,
    this.customerId,
    this.customerName,
    this.assignedToUserId,
    this.assignedToUserName,
    this.createdAt,
    this.updatedAt,
    this.resolutionNotes,
    this.attachments = const [],
    this.messages = const [],
    this.auditLogs = const [],
    this.aiSuggestions = const [],
    this.isAiResolved = false,
  });

  static int parseStatus(dynamic val) {
    if (val is int) return val.clamp(0, 5);
    if (val is num) return val.toInt().clamp(0, 5);
    if (val is String) {
      final s = val.toLowerCase().trim();
      if (s == 'open') return 0;
      if (s == 'assigned') return 1;
      if (s == 'inprogress' || s == 'in_progress' || s == 'in progress') {
        return 2;
      }
      if (s == 'pendingcustomer' || s == 'pending_customer' || s == 'pending') {
        return 3;
      }
      if (s == 'resolved') return 4;
      if (s == 'closed') return 5;
    }
    return 0;
  }

  static int parsePriority(dynamic val) {
    if (val is int) return val.clamp(0, 3);
    if (val is num) return val.toInt().clamp(0, 3);
    if (val is String) {
      final s = val.toLowerCase().trim();
      final parsed = int.tryParse(s);
      if (parsed != null) return parsed.clamp(0, 3);
      if (s == 'low') return 0;
      if (s == 'medium' || s == 'normal') return 1;
      if (s == 'high') return 2;
      if (s == 'urgent' || s == 'critical') return 3;
    }
    return 1;
  }

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    List<TicketAttachment> atts = [];
    final rawAtts = json['attachments'] ?? json['mediaFiles'];
    if (rawAtts is List) {
      atts =
          rawAtts
              .map(
                (a) => TicketAttachment.fromJson(
                  Map<String, dynamic>.from(a as Map),
                ),
              )
              .toList();
    }

    List<TicketMessage> msgs = [];
    final rawMsgs = json['recentMessages'] ?? json['messages'];
    if (rawMsgs is List) {
      msgs =
          rawMsgs
              .map(
                (m) =>
                    TicketMessage.fromJson(Map<String, dynamic>.from(m as Map)),
              )
              .toList();
    }

    List<TicketAuditLog> logs = [];
    if (json['auditLogs'] is List) {
      logs =
          (json['auditLogs'] as List)
              .map(
                (l) => TicketAuditLog.fromJson(
                  Map<String, dynamic>.from(l as Map),
                ),
              )
              .toList();
    }

    return TicketModel(
      id: json['id']?.toString() ?? '',
      ticketNumber:
          json['ticketNumber']?.toString() ??
          json['code']?.toString() ??
          'TCK-${json['id'] ?? ''}',
      subject:
          json['subject']?.toString() ??
          json['title']?.toString() ??
          'تذكرة دعم فني',
      description:
          json['description']?.toString() ?? json['details']?.toString(),
      category:
          json['categoryName']?.toString() ??
          json['category']?.toString() ??
          'CCTV Cameras',
      status: parseStatus(json['status']),
      priority: parsePriority(
        json['priority'] ?? json['ticketPriority'] ?? json['priorityLevel'],
      ),
      projectId: json['projectId']?.toString(),
      projectName:
          json['projectName']?.toString() ?? json['project']?.toString(),
      siteId: json['siteId']?.toString(),
      siteName: json['siteName']?.toString() ?? json['site']?.toString(),
      customerId:
          json['customerId']?.toString() ?? json['clientId']?.toString(),
      customerName:
          json['customerName']?.toString() ??
          json['clientName']?.toString() ??
          json['client']?.toString(),
      assignedToUserId:
          json['assignedToUserId']?.toString() ??
          json['assignedToId']?.toString(),
      assignedToUserName:
          json['assignedToUserName']?.toString() ??
          json['primaryEngineer']?.toString() ??
          json['assignedTo']?.toString(),
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
      updatedAt:
          json['updatedAt'] != null
              ? DateTime.tryParse(json['updatedAt'].toString())
              : null,
      resolutionNotes:
          json['resolutionNotes']?.toString() ??
          json['resolution']?.toString() ??
          json['reason']?.toString() ??
          json['notes']?.toString(),
      attachments: atts,
      messages: msgs,
      auditLogs: logs,
      aiSuggestions:
          (json['aiSuggestions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          (json['suggestions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      isAiResolved:
          json['isAiResolved'] == true || json['resolvedByAi'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ticketNumber': ticketNumber,
      'subject': subject,
      'description': description,
      'category': category,
      'status': status,
      'priority': priority,
      'projectId': projectId,
      'projectName': projectName,
      'siteId': siteId,
      'siteName': siteName,
      'customerId': customerId,
      'customerName': customerName,
      'assignedToUserId': assignedToUserId,
      'assignedToUserName': assignedToUserName,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'resolutionNotes': resolutionNotes,
      'attachments': attachments.map((a) => a.toJson()).toList(),
      'messages': messages.map((m) => m.toJson()).toList(),
    };
  }

  String get statusName {
    switch (status) {
      case 0:
        return 'مفتوحة';
      case 1:
        return 'تم الإسناد';
      case 2:
        return 'قيد المعالجة';
      case 3:
        return 'بانتظار العميل';
      case 4:
        return 'تم الحل';
      case 5:
        return 'مغلقة ومؤكدة';
      default:
        return 'مفتوحة';
    }
  }

  Color get statusColor {
    switch (status) {
      case 0:
        return AppColors.secondary;
      case 1:
        return AppColors.primary;
      case 2:
        return const Color(0xFFF59E0B); // Amber / In Progress
      case 3:
        return const Color(0xFFEC4899); // Pink / Pending Customer
      case 4:
        return AppColors.emerald;
      case 5:
        return AppColors.textMuted;
      default:
        return AppColors.primary;
    }
  }

  String get priorityName {
    switch (priority) {
      case 0:
        return 'منخفضة';
      case 1:
        return 'متوسطة';
      case 2:
        return 'مرتفعة';
      case 3:
        return 'عاجل وطارئ';
      default:
        return 'متوسطة';
    }
  }

  Color get priorityColor {
    switch (priority) {
      case 0:
        return AppColors.textMuted;
      case 1:
        return AppColors.secondary;
      case 2:
        return const Color(0xFFF97316); // Orange / High
      case 3:
        return AppColors.rose; // Red / Urgent
      default:
        return AppColors.secondary;
    }
  }

  bool get isOpen => status == 0 || status == 1;
  bool get isInProgress => status == 2;
  bool get isResolved => status == 4 || status == 5;
  bool get isUrgent => priority == 3;

  TicketModel copyWith({
    int? status,
    String? resolutionNotes,
    String? assignedToUserId,
    String? assignedToUserName,
    List<TicketMessage>? messages,
    List<TicketAttachment>? attachments,
    List<String>? aiSuggestions,
    bool? isAiResolved,
  }) {
    return TicketModel(
      id: id,
      ticketNumber: ticketNumber,
      subject: subject,
      description: description,
      category: category,
      status: status ?? this.status,
      priority: priority,
      projectId: projectId,
      projectName: projectName,
      siteId: siteId,
      siteName: siteName,
      customerId: customerId,
      customerName: customerName,
      assignedToUserId: assignedToUserId ?? this.assignedToUserId,
      assignedToUserName: assignedToUserName ?? this.assignedToUserName,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      resolutionNotes: resolutionNotes ?? this.resolutionNotes,
      attachments: attachments ?? this.attachments,
      messages: messages ?? this.messages,
      auditLogs: auditLogs,
      aiSuggestions: aiSuggestions ?? this.aiSuggestions,
      isAiResolved: isAiResolved ?? this.isAiResolved,
    );
  }
}
