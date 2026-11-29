class DailyReportModel {
  final String id;
  final String? projectId;
  final String? projectName;
  final String? siteId;
  final String? siteName;
  final String reportDate;
  final String? workType;
  final String? workStatus;
  final double workingHours;
  final String? shortNote;
  final String? clientReportId;
  final bool isImmutable;
  final int revisionNumber;
  final String? weather;
  final int workersCount;
  final String? manpower;
  final String? workCompleted;
  final String? workInProgress;
  final String? problems;
  final String? delays;
  final String? materialsReceived;
  final String? materialsUsed;
  final String? equipment;
  final String? safetyNotes;
  final String? tomorrowPlan;
  final String status;
  final List<String> mediaFileIds;
  final List<Map<String, String>> attachments;
  final int attachmentsCount;
  final String? reviewNotes;
  final String? createdAt;
  final String? createdBy;
  final String? createdByName;

  DailyReportModel({
    required this.id,
    this.projectId,
    this.projectName,
    this.siteId,
    this.siteName,
    required this.reportDate,
    this.workType,
    this.workStatus,
    this.workingHours = 0.0,
    this.shortNote,
    this.clientReportId,
    this.isImmutable = false,
    this.revisionNumber = 1,
    this.weather,
    this.workersCount = 0,
    this.manpower,
    this.workCompleted,
    this.workInProgress,
    this.problems,
    this.delays,
    this.materialsReceived,
    this.materialsUsed,
    this.equipment,
    this.safetyNotes,
    this.tomorrowPlan,
    this.status = 'Draft',
    this.mediaFileIds = const [],
    this.attachments = const [],
    this.attachmentsCount = 0,
    this.reviewNotes,
    this.createdAt,
    this.createdBy,
    this.createdByName,
  });

  bool get isSubmitted => status.toLowerCase() == 'submitted';
  bool get isReviewed => status.toLowerCase() == 'reviewed';
  bool get isApproved => status.toLowerCase() == 'approved';
  bool get isRejected => status.toLowerCase() == 'rejected';
  bool get isDraft => status.toLowerCase() == 'draft';

  String get statusText {
    if (isApproved) return 'معتمد';
    if (isRejected) return 'مرفوض';
    if (isReviewed) return 'مطلوب تعديل';
    if (isSubmitted) return 'بانتظار الاعتماد';
    return 'مسودة';
  }

  DailyReportModel copyWith({
    String? id,
    String? projectId,
    String? projectName,
    String? siteId,
    String? siteName,
    String? reportDate,
    String? workType,
    String? workStatus,
    double? workingHours,
    String? shortNote,
    String? clientReportId,
    bool? isImmutable,
    int? revisionNumber,
    String? weather,
    int? workersCount,
    String? manpower,
    String? workCompleted,
    String? workInProgress,
    String? problems,
    String? delays,
    String? materialsReceived,
    String? materialsUsed,
    String? equipment,
    String? safetyNotes,
    String? tomorrowPlan,
    String? status,
    List<String>? mediaFileIds,
    List<Map<String, String>>? attachments,
    int? attachmentsCount,
    String? reviewNotes,
    String? createdAt,
    String? createdBy,
    String? createdByName,
  }) {
    return DailyReportModel(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      projectName: projectName ?? this.projectName,
      siteId: siteId ?? this.siteId,
      siteName: siteName ?? this.siteName,
      reportDate: reportDate ?? this.reportDate,
      workType: workType ?? this.workType,
      workStatus: workStatus ?? this.workStatus,
      workingHours: workingHours ?? this.workingHours,
      shortNote: shortNote ?? this.shortNote,
      clientReportId: clientReportId ?? this.clientReportId,
      isImmutable: isImmutable ?? this.isImmutable,
      revisionNumber: revisionNumber ?? this.revisionNumber,
      weather: weather ?? this.weather,
      workersCount: workersCount ?? this.workersCount,
      manpower: manpower ?? this.manpower,
      workCompleted: workCompleted ?? this.workCompleted,
      workInProgress: workInProgress ?? this.workInProgress,
      problems: problems ?? this.problems,
      delays: delays ?? this.delays,
      materialsReceived: materialsReceived ?? this.materialsReceived,
      materialsUsed: materialsUsed ?? this.materialsUsed,
      equipment: equipment ?? this.equipment,
      safetyNotes: safetyNotes ?? this.safetyNotes,
      tomorrowPlan: tomorrowPlan ?? this.tomorrowPlan,
      status: status ?? this.status,
      mediaFileIds: mediaFileIds ?? this.mediaFileIds,
      attachments: attachments ?? this.attachments,
      attachmentsCount: attachmentsCount ?? this.attachmentsCount,
      reviewNotes: reviewNotes ?? this.reviewNotes,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      createdByName: createdByName ?? this.createdByName,
    );
  }

  factory DailyReportModel.fromJson(Map<String, dynamic> json) {
    final parsedAttachments = <Map<String, String>>[];
    final parsedMediaIds = <String>[];

    if (json['attachments'] is List) {
      for (final item in (json['attachments'] as List)) {
        if (item is Map) {
          final mId =
              (item['mediaFileId'] ?? item['id'] ?? '').toString().trim();
          final fName = (item['fileName'] ?? 'مرفق.jpg').toString();
          if (mId.isNotEmpty) {
            parsedMediaIds.add(mId);
            parsedAttachments.add({'id': mId, 'fileName': fName});
          }
        }
      }
    }
    if (json['mediaFileIds'] is List) {
      for (final id in (json['mediaFileIds'] as List)) {
        final s = id.toString().trim();
        if (s.isNotEmpty && !parsedMediaIds.contains(s)) {
          parsedMediaIds.add(s);
          parsedAttachments.add({'id': s, 'fileName': 'مرفق.jpg'});
        }
      }
    }

    return DailyReportModel(
      id: json['id']?.toString() ?? '',
      projectId: json['projectId']?.toString(),
      projectName: json['projectName']?.toString(),
      siteId: json['siteId']?.toString(),
      siteName: json['siteName']?.toString(),
      reportDate:
          json['reportDate']?.toString() ?? DateTime.now().toIso8601String(),
      workType: json['workType']?.toString(),
      workStatus: json['workStatus']?.toString(),
      workingHours: (json['workingHours'] as num?)?.toDouble() ?? 0.0,
      shortNote: json['shortNote']?.toString(),
      clientReportId: json['clientReportId']?.toString(),
      isImmutable:
          json['isImmutable'] == true ||
          json['status']?.toString().toLowerCase() == 'approved',
      revisionNumber: (json['revisionNumber'] as num?)?.toInt() ?? 1,
      weather: json['weather']?.toString(),
      workersCount: (json['workersCount'] as num?)?.toInt() ?? 0,
      manpower: json['manpower']?.toString(),
      workCompleted: json['workCompleted']?.toString(),
      workInProgress: json['workInProgress']?.toString(),
      problems: json['problems']?.toString(),
      delays: json['delays']?.toString(),
      materialsReceived: json['materialsReceived']?.toString(),
      materialsUsed: json['materialsUsed']?.toString(),
      equipment: json['equipment']?.toString(),
      safetyNotes: json['safetyNotes']?.toString(),
      tomorrowPlan: json['tomorrowPlan']?.toString(),
      status: json['status']?.toString() ?? 'Draft',
      mediaFileIds: parsedMediaIds,
      attachments: parsedAttachments,
      attachmentsCount:
          (json['attachmentsCount'] as num?)?.toInt() ?? parsedMediaIds.length,
      reviewNotes: json['reviewNotes']?.toString(),
      createdAt: json['createdAt']?.toString(),
      createdBy:
          json['createdBy']?.toString() ??
          json['createdByUserId']?.toString() ??
          json['engineerUserId']?.toString(),
      createdByName:
          json['createdByName']?.toString() ??
          json['authorName']?.toString() ??
          json['engineerUserName']?.toString(),
    );
  }
}
