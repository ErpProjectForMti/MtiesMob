import '../../../models/daily_site_report_model.dart';

class DocumentModel {
  final String id;
  final String title;
  final String? documentType;
  final String? version;
  final String? fileUrl;
  final String? createdAt;
  final bool isLocked;
  final String? projectId;
  final String? projectName;
  final String? documentNumber;
  final String? description;
  final String? status;
  final String? ownerUserName;
  final String? approvedByUserName;

  DocumentModel({
    required this.id,
    required this.title,
    this.documentType,
    this.version,
    this.fileUrl,
    this.createdAt,
    this.isLocked = false,
    this.projectId,
    this.projectName,
    this.documentNumber,
    this.description,
    this.status,
    this.ownerUserName,
    this.approvedByUserName,
  });

  bool get isWithin24Hours {
    if (createdAt == null) return false;
    try {
      final uploadTime = DateTime.parse(createdAt!);
      final diff = DateTime.now().difference(uploadTime);
      return diff.inHours < 24;
    } catch (_) {
      return false;
    }
  }

  factory DocumentModel.fromJson(Map<String, dynamic> json) {
    return DocumentModel(
      id: json['id']?.toString() ?? json['Id']?.toString() ?? '',
      title:
          json['title']?.toString() ??
          json['name']?.toString() ??
          'مستند هندسي',
      documentType:
          json['documentTypeNameAr']?.toString() ??
          json['documentTypeNameEn']?.toString() ??
          json['documentType']?.toString() ??
          json['category']?.toString(),
      version:
          json['currentVersionNumber'] != null
              ? 'v${json['currentVersionNumber']}'
              : (json['version']?.toString() ??
                  json['revision']?.toString() ??
                  'v1.0'),
      fileUrl: json['fileUrl']?.toString() ?? json['downloadUrl']?.toString(),
      createdAt:
          json['createdAt']?.toString() ?? json['uploadedAt']?.toString(),
      isLocked:
          json['isLocked'] == true ||
          json['status']?.toString().toLowerCase() == 'approved',
      projectId: json['projectId']?.toString(),
      projectName: json['projectName']?.toString(),
      documentNumber: json['documentNumber']?.toString(),
      description: json['description']?.toString(),
      status: json['status']?.toString(),
      ownerUserName:
          json['ownerUserName']?.toString() ??
          json['uploadedByUserName']?.toString(),
      approvedByUserName: json['approvedByUserName']?.toString(),
    );
  }

  factory DocumentModel.fromDto(ProjectDocumentDto dto) {
    return DocumentModel(
      id: dto.id,
      title: dto.title,
      documentType:
          dto.documentTypeNameAr ??
          dto.documentTypeNameEn ??
          'مستند نهائي للمشروع',
      version: 'v${dto.currentVersionNumber}',
      createdAt: dto.createdAt,
      isLocked: dto.status.toLowerCase() == 'approved',
      projectId: dto.projectId,
      projectName: dto.projectName,
      documentNumber: dto.documentNumber,
      description: dto.description,
      status: dto.status,
      ownerUserName: dto.ownerUserName,
      approvedByUserName: dto.approvedByUserName,
    );
  }
}
