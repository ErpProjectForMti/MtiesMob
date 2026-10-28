class UserModel {
  final String id;
  final String email;
  final String? firstName;
  final String? lastName;
  final String fullName;
  final String? phoneNumber;
  final String? jobTitle;
  final bool isActive;
  final List<String> roles;
  final List<String> permissions;
  final List<String> assignedProjectIds;
  final List<String> assignedSiteIds;

  UserModel({
    required this.id,
    required this.email,
    this.firstName,
    this.lastName,
    required this.fullName,
    this.phoneNumber,
    this.jobTitle,
    required this.isActive,
    this.roles = const [],
    this.permissions = const [],
    this.assignedProjectIds = const [],
    this.assignedSiteIds = const [],
  });

  bool get isEngineer => roles.contains('Engineer');
  bool get isProjectManager => roles.contains('ProjectManager');
  bool get isAdmin => roles.contains('Admin');

  factory UserModel.fromJson(Map<String, dynamic> json,
      {List<dynamic>? assignedProjects, List<dynamic>? assignedSites}) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      firstName: json['firstName']?.toString(),
      lastName: json['lastName']?.toString(),
      fullName: json['fullName']?.toString() ??
          '${json['firstName'] ?? ''} ${json['lastName'] ?? ''}'.trim(),
      phoneNumber: json['phoneNumber']?.toString(),
      jobTitle: json['jobTitle']?.toString(),
      isActive: json['isActive'] == true,
      roles: (json['roles'] as List<dynamic>?)?.cast<String>() ?? [],
      permissions:
          (json['permissions'] as List<dynamic>?)?.cast<String>() ?? [],
      assignedProjectIds: assignedProjects != null
          ? assignedProjects.map((e) => e.toString()).toList()
          : (json['assignedProjectIds'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
      assignedSiteIds: assignedSites != null
          ? assignedSites.map((e) => e.toString()).toList()
          : (json['assignedSiteIds'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'jobTitle': jobTitle,
      'isActive': isActive,
      'roles': roles,
      'permissions': permissions,
      'assignedProjectIds': assignedProjectIds,
      'assignedSiteIds': assignedSiteIds,
    };
  }
}
