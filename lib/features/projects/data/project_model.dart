class ProjectModel {
  final String id;
  final String name;
  final String? code;
  final String? description;
  final String? status;
  final double progressPercentage;
  double get completionPercentage => progressPercentage;
  final int sitesCount;
  final String? coverImageUrl;
  final String? startDate;
  final String? endDate;

  ProjectModel({
    required this.id,
    required this.name,
    this.code,
    this.description,
    this.status,
    this.progressPercentage = 0.0,
    this.sitesCount = 0,
    this.coverImageUrl,
    this.startDate,
    this.endDate,
  });

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    return ProjectModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['title']?.toString() ?? 'مشروع هندسي',
      code: json['code']?.toString() ?? json['projectCode']?.toString(),
      description: json['description']?.toString(),
      status: json['status']?.toString() ?? 'Active',
      progressPercentage:
          (json['progressPercentage'] as num?)?.toDouble() ?? 0.0,
      sitesCount: (json['sitesCount'] as num?)?.toInt() ?? 0,
      coverImageUrl:
          json['coverImageUrl']?.toString() ?? json['imageUrl']?.toString(),
      startDate: json['startDate']?.toString(),
      endDate: json['endDate']?.toString(),
    );
  }
}

class SiteModel {
  final String id;
  final String projectId;
  final String name;
  final String? code;
  final String? location;
  final String? status;

  SiteModel({
    required this.id,
    required this.projectId,
    required this.name,
    this.code,
    this.location,
    this.status,
  });

  factory SiteModel.fromJson(Map<String, dynamic> json) {
    return SiteModel(
      id: json['id']?.toString() ?? '',
      projectId: json['projectId']?.toString() ?? '',
      name: json['name']?.toString() ?? 'موقع ميداني',
      code: json['code']?.toString(),
      location: json['location']?.toString() ?? json['address']?.toString(),
      status: json['status']?.toString() ?? 'Active',
    );
  }
}
