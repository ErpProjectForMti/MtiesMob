class ProjectModel {
  final String id;
  final String name;
  final String? code;
  final String? description;
  final String? clientName;
  final String? status;
  final String? type;
  final double progressPercentage;
  double get completionPercentage => progressPercentage;
  final int sitesCount;
  final String? coverImageUrl;
  final String? startDate;
  final String? endDate;
  final String? createdAt;
  final List<SiteModel> sites;

  ProjectModel({
    required this.id,
    required this.name,
    this.code,
    this.description,
    this.clientName,
    this.status,
    this.type,
    this.progressPercentage = 0.0,
    this.sitesCount = 0,
    this.coverImageUrl,
    this.startDate,
    this.endDate,
    this.createdAt,
    this.sites = const [],
  });

  ProjectModel copyWith({
    String? id,
    String? name,
    String? code,
    String? description,
    String? clientName,
    String? status,
    String? type,
    double? progressPercentage,
    int? sitesCount,
    String? coverImageUrl,
    String? startDate,
    String? endDate,
    String? createdAt,
    List<SiteModel>? sites,
  }) {
    return ProjectModel(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      description: description ?? this.description,
      clientName: clientName ?? this.clientName,
      status: status ?? this.status,
      type: type ?? this.type,
      progressPercentage: progressPercentage ?? this.progressPercentage,
      sitesCount: sitesCount ?? this.sitesCount,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      createdAt: createdAt ?? this.createdAt,
      sites: sites ?? this.sites,
    );
  }

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    List<SiteModel> parsedSites = [];
    if (json['sites'] is List) {
      for (final s in json['sites'] as List) {
        if (s is Map) {
          try {
            parsedSites.add(
              SiteModel.fromJson(Map<String, dynamic>.from(s)),
            );
          } catch (_) {}
        }
      }
    }

    final rawSitesCount = json['totalSitesCount'] ?? json['sitesCount'];

    return ProjectModel(
      id: json['id']?.toString() ?? '',
      name:
          json['name']?.toString() ??
          json['title']?.toString() ??
          'مشروع هندسي',
      code: json['code']?.toString() ?? json['projectCode']?.toString(),
      description: json['description']?.toString(),
      clientName: json['clientName']?.toString(),
      status: json['status']?.toString() ?? 'Active',
      type: json['type']?.toString(),
      progressPercentage:
          (json['progressPercentage'] as num?)?.toDouble() ?? 0.0,
      sitesCount: (rawSitesCount as num?)?.toInt() ?? parsedSites.length,
      coverImageUrl:
          json['coverImageUrl']?.toString() ?? json['imageUrl']?.toString(),
      startDate: json['startDate']?.toString(),
      endDate: json['endDate']?.toString(),
      createdAt: json['createdAt']?.toString(),
      sites: parsedSites,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (code != null) 'code': code,
    if (description != null) 'description': description,
    if (clientName != null) 'clientName': clientName,
    if (status != null) 'status': status,
    if (type != null) 'type': type,
    'progressPercentage': progressPercentage,
    if (startDate != null) 'startDate': startDate,
    if (endDate != null) 'endDate': endDate,
  };
}

class SiteModel {
  final String id;
  final String projectId;
  final String name;
  final String? code;
  final String? location;
  final String? status;
  final String? description;

  SiteModel({
    required this.id,
    required this.projectId,
    required this.name,
    this.code,
    this.location,
    this.status,
    this.description,
  });

  SiteModel copyWith({
    String? id,
    String? projectId,
    String? name,
    String? code,
    String? location,
    String? status,
    String? description,
  }) {
    return SiteModel(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      name: name ?? this.name,
      code: code ?? this.code,
      location: location ?? this.location,
      status: status ?? this.status,
      description: description ?? this.description,
    );
  }

  factory SiteModel.fromJson(Map<String, dynamic> json) {
    return SiteModel(
      id: json['id']?.toString() ?? '',
      projectId: json['projectId']?.toString() ?? '',
      name: json['name']?.toString() ?? 'موقع ميداني',
      code: json['code']?.toString(),
      location: json['location']?.toString() ?? json['address']?.toString(),
      status: json['status']?.toString() ?? 'Active',
      description: json['description']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'projectId': projectId,
    'name': name,
    if (code != null) 'code': code,
    if (location != null) 'location': location,
    if (status != null) 'status': status,
    if (description != null) 'description': description,
  };
}
