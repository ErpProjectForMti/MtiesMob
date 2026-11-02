// lib/models/daily_site_report_model.dart

class DailySiteReportDto {
  final String id;
  final String projectId;
  final String projectName;
  final String siteId;
  final String siteName;
  final String engineerUserId;
  final String engineerUserName;
  final String reportDate; // YYYY-MM-DD
  final String status; // Draft, Submitted, Reviewed, Approved, Rejected
  final int revisionNumber;
  final bool isImmutable;
  final String? approvedByUserName;
  final String? approvedAt;
  final int attachmentsCount;
  final String? workCompleted;

  DailySiteReportDto({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.siteId,
    required this.siteName,
    required this.engineerUserId,
    required this.engineerUserName,
    required this.reportDate,
    required this.status,
    required this.revisionNumber,
    required this.isImmutable,
    this.approvedByUserName,
    this.approvedAt,
    this.attachmentsCount = 0,
    this.workCompleted,
  });

  factory DailySiteReportDto.fromJson(Map<String, dynamic> json) {
    return DailySiteReportDto(
      id: json['id'] ?? json['Id'] ?? '',
      projectId: json['projectId'] ?? json['ProjectId'] ?? '',
      projectName: json['projectName'] ?? json['ProjectName'] ?? '',
      siteId: json['siteId'] ?? json['SiteId'] ?? '',
      siteName: json['siteName'] ?? json['SiteName'] ?? '',
      engineerUserId: json['engineerUserId'] ?? json['EngineerUserId'] ?? '',
      engineerUserName:
          json['engineerUserName'] ??
          json['EngineerUserName'] ??
          'مهندس الموقع',
      reportDate: json['reportDate'] ?? json['ReportDate'] ?? '',
      status: json['status'] ?? json['Status'] ?? 'Draft',
      revisionNumber: json['revisionNumber'] ?? json['RevisionNumber'] ?? 1,
      isImmutable: json['isImmutable'] ?? json['IsImmutable'] ?? false,
      approvedByUserName:
          json['approvedByUserName'] ?? json['ApprovedByUserName'],
      approvedAt: json['approvedAt'] ?? json['ApprovedAt'],
      attachmentsCount:
          json['attachmentsCount'] ?? json['AttachmentsCount'] ?? 0,
      workCompleted: json['workCompleted'] ?? json['WorkCompleted'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'projectId': projectId,
    'projectName': projectName,
    'siteId': siteId,
    'siteName': siteName,
    'engineerUserId': engineerUserId,
    'engineerUserName': engineerUserName,
    'reportDate': reportDate,
    'status': status,
    'revisionNumber': revisionNumber,
    'isImmutable': isImmutable,
    if (approvedByUserName != null) 'approvedByUserName': approvedByUserName,
    if (approvedAt != null) 'approvedAt': approvedAt,
    'attachmentsCount': attachmentsCount,
    if (workCompleted != null) 'workCompleted': workCompleted,
  };
}

class CreateDailyReportRequest {
  final String projectId;
  final String siteId;
  final String reportDate; // صيغة: "2026-11-01"
  final String manpower;
  final String workCompleted;
  final String problems;
  final String materialsReceived;
  final String materialsUsed;
  final String equipment;
  final String safetyNotes;
  final String tomorrowPlan;

  CreateDailyReportRequest({
    required this.projectId,
    required this.siteId,
    required this.reportDate,
    required this.manpower,
    required this.workCompleted,
    this.problems = '',
    this.materialsReceived = '',
    this.materialsUsed = '',
    this.equipment = '',
    this.safetyNotes = '',
    this.tomorrowPlan = '',
  });

  Map<String, dynamic> toJson() => {
    'projectId': projectId,
    'siteId': siteId,
    'reportDate': reportDate,
    'manpower': manpower,
    'workCompleted': workCompleted,
    'problems': problems,
    'materialsReceived': materialsReceived,
    'materialsUsed': materialsUsed,
    'equipment': equipment,
    'safetyNotes': safetyNotes,
    'tomorrowPlan': tomorrowPlan,
  };
}

class ProjectDocumentDto {
  final String id;
  final String projectId;
  final String projectName;
  final String documentNumber;
  final String title;
  final String description;
  final String? documentTypeNameAr;
  final String? documentTypeNameEn;
  final String status;
  final int currentVersionNumber;
  final String? ownerUserName;
  final String? approvedByUserName;
  final String? approvedAt;
  final String createdAt;

  ProjectDocumentDto({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.documentNumber,
    required this.title,
    required this.description,
    this.documentTypeNameAr,
    this.documentTypeNameEn,
    required this.status,
    required this.currentVersionNumber,
    this.ownerUserName,
    this.approvedByUserName,
    this.approvedAt,
    required this.createdAt,
  });

  factory ProjectDocumentDto.fromJson(Map<String, dynamic> json) {
    return ProjectDocumentDto(
      id: json['id'] ?? json['Id'] ?? '',
      projectId: json['projectId'] ?? json['ProjectId'] ?? '',
      projectName: json['projectName'] ?? json['ProjectName'] ?? '',
      documentNumber: json['documentNumber'] ?? json['DocumentNumber'] ?? '',
      title: json['title'] ?? json['Title'] ?? '',
      description: json['description'] ?? json['Description'] ?? '',
      documentTypeNameAr:
          json['documentTypeNameAr'] ?? json['DocumentTypeNameAr'],
      documentTypeNameEn:
          json['documentTypeNameEn'] ?? json['DocumentTypeNameEn'],
      status: json['status'] ?? json['Status'] ?? 'Draft',
      currentVersionNumber:
          json['currentVersionNumber'] ?? json['CurrentVersionNumber'] ?? 1,
      ownerUserName:
          json['ownerUserName'] ??
          json['uploadedByUserName'] ??
          'المهندس الرافع',
      approvedByUserName:
          json['approvedByUserName'] ?? json['ApprovedByUserName'],
      approvedAt: json['approvedAt'] ?? json['ApprovedAt'],
      createdAt: json['createdAt'] ?? json['CreatedAt'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'projectId': projectId,
    'projectName': projectName,
    'documentNumber': documentNumber,
    'title': title,
    'description': description,
    if (documentTypeNameAr != null) 'documentTypeNameAr': documentTypeNameAr,
    if (documentTypeNameEn != null) 'documentTypeNameEn': documentTypeNameEn,
    'status': status,
    'currentVersionNumber': currentVersionNumber,
    if (ownerUserName != null) 'ownerUserName': ownerUserName,
    if (approvedByUserName != null) 'approvedByUserName': approvedByUserName,
    if (approvedAt != null) 'approvedAt': approvedAt,
    'createdAt': createdAt,
  };
}
