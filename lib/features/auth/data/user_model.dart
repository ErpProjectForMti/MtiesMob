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

  bool get isEngineer => roles.any((r) =>
      ['engineer', 'siteengineer', 'fieldengineer'].contains(r.toLowerCase()));
  bool get isProjectManager => roles.any((r) =>
      ['projectmanager', 'pm', 'manager'].contains(r.toLowerCase()));
  bool get isAdmin => roles.any((r) =>
      ['admin', 'superadmin', 'systemadmin'].contains(r.toLowerCase()));
  bool get isTechnicalOffice => roles.any((r) =>
      ['technicaloffice', 'to', 'caddesigner'].contains(r.toLowerCase()));
  bool get isAccounting => roles.any((r) =>
      ['accounting', 'accountant', 'finance'].contains(r.toLowerCase()));
  bool get isHR => roles.any((r) =>
      ['hr', 'generalmanager', 'gm'].contains(r.toLowerCase()));
  bool get isProcurement => roles.any((r) =>
      ['procurement', 'warehouse', 'materials'].contains(r.toLowerCase()));
  bool get isCustomer => roles.any((r) =>
      ['customer', 'client'].contains(r.toLowerCase()));

  bool hasAnyRole(List<String> targetRoles) {
    if (isAdmin) return true;
    if (targetRoles.isEmpty) return true;
    final lowerUserRoles = roles.map((r) => r.toLowerCase()).toSet();
    return targetRoles.any((r) => lowerUserRoles.contains(r.toLowerCase()));
  }

  bool hasPermission(String permission) {
    if (isAdmin) return true;
    return permissions.map((p) => p.toLowerCase()).contains(permission.toLowerCase());
  }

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
          : (json['scopes'] != null && json['scopes']['projects'] is List)
              ? (json['scopes']['projects'] as List).map((e) => e.toString()).toList()
              : (json['assignedProjectIds'] as List<dynamic>?)
                      ?.map((e) => e.toString())
                      .toList() ??
                  [],
      assignedSiteIds: assignedSites != null
          ? assignedSites.map((e) => e.toString()).toList()
          : (json['scopes'] != null && json['scopes']['sites'] is List)
              ? (json['scopes']['sites'] as List).map((e) => e.toString()).toList()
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
