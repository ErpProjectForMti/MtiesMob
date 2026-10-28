class DocumentModel {
  final String id;
  final String title;
  final String? documentType;
  final String? version;
  final String? fileUrl;
  final String? createdAt;
  final bool isLocked;

  DocumentModel({
    required this.id,
    required this.title,
    this.documentType,
    this.version,
    this.fileUrl,
    this.createdAt,
    this.isLocked = false,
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
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ??
          json['name']?.toString() ??
          'مستند هندسي',
      documentType:
          json['documentType']?.toString() ?? json['category']?.toString(),
      version: json['version']?.toString() ?? json['revision']?.toString() ?? 'v1.0',
      fileUrl: json['fileUrl']?.toString() ?? json['downloadUrl']?.toString(),
      createdAt: json['createdAt']?.toString() ??
          json['uploadedAt']?.toString(),
      isLocked: json['isLocked'] == true,
    );
  }
}
