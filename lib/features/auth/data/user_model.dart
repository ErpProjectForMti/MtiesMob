import '../../../core/constants/api_constants.dart';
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
  final bool isCustomerUser;
  final String? customerId;
  final String? departmentId;
  final String? departmentName;
  final String? profilePictureUrl;
  final String? employeeCode;
  final DateTime? createdAt;
  final DateTime? hireDate;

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
    this.isCustomerUser = false,
    this.customerId,
    this.departmentId,
    this.departmentName,
    this.profilePictureUrl,
    this.employeeCode,
    this.createdAt,
    this.hireDate,
  });

  bool get isEngineer => roles.any(
    (r) =>
        ['engineer', 'siteengineer', 'fieldengineer'].contains(r.toLowerCase()),
  );
  bool get isProjectManager => roles.any(
    (r) => ['projectmanager', 'pm', 'manager'].contains(r.toLowerCase()),
  );
  bool get isAdmin => roles.any(
    (r) => ['admin', 'superadmin', 'systemadmin'].contains(r.toLowerCase()),
  );
  bool get isTechnicalOffice => roles.any(
    (r) => ['technicaloffice', 'to', 'caddesigner'].contains(r.toLowerCase()),
  );
  bool get isAccounting => roles.any(
    (r) => ['accounting', 'accountant', 'finance'].contains(r.toLowerCase()),
  );
  bool get isHR => roles.any(
    (r) => ['hr', 'generalmanager', 'gm'].contains(r.toLowerCase()),
  );
  bool get isProcurement => roles.any(
    (r) => ['procurement', 'warehouse', 'materials'].contains(r.toLowerCase()),
  );
  bool get isCustomer =>
      isCustomerUser ||
      roles.any(
        (r) => [
          'customer',
          'client',
          'customeradmin',
          'customeruser',
        ].contains(r.toLowerCase()),
      );

  String get avatarUrl {
    if (profilePictureUrl != null && profilePictureUrl!.isNotEmpty) {
      if (profilePictureUrl!.startsWith('http')) return profilePictureUrl!;
      return '${ApiConstants.baseUrl}${profilePictureUrl!.startsWith('/') ? '' : '/'}$profilePictureUrl';
    }
    if (id.isNotEmpty) {
      return ApiConstants.userAvatar(id);
    }
    return '';
  }

  bool hasAnyRole(List<String> targetRoles) {
    if (isAdmin) return true;
    if (targetRoles.isEmpty) return true;
    final lowerUserRoles = roles.map((r) => r.toLowerCase()).toSet();
    return targetRoles.any((r) => lowerUserRoles.contains(r.toLowerCase()));
  }

  bool hasPermission(String permission) {
    if (isAdmin) return true;
    return permissions
        .map((p) => p.toLowerCase())
        .contains(permission.toLowerCase());
  }

  factory UserModel.fromJson(
    Map<String, dynamic> json, {
    List<dynamic>? assignedProjects,
    List<dynamic>? assignedSites,
  }) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      firstName: json['firstName']?.toString(),
      lastName: json['lastName']?.toString(),
      fullName: json['fullName']?.toString() ?? (' ').trim(),
      phoneNumber: json['phoneNumber']?.toString(),
      jobTitle: json['jobTitle']?.toString(),
      isActive: json['isActive'] == true,
      roles: (json['roles'] as List<dynamic>?)?.cast<String>() ?? [],
      permissions:
          (json['permissions'] as List<dynamic>?)?.cast<String>() ?? [],
      assignedProjectIds:
          assignedProjects != null
              ? assignedProjects.map((e) => e.toString()).toList()
              : (json['scopes'] != null && json['scopes']['projects'] is List)
              ? (json['scopes']['projects'] as List)
                  .map((e) => e.toString())
                  .toList()
              : (json['assignedProjectIds'] as List<dynamic>?)
                      ?.map((e) => e.toString())
                      .toList() ??
                  [],
      assignedSiteIds:
          assignedSites != null
              ? assignedSites.map((e) => e.toString()).toList()
              : (json['scopes'] != null && json['scopes']['sites'] is List)
              ? (json['scopes']['sites'] as List)
                  .map((e) => e.toString())
                  .toList()
              : (json['assignedSiteIds'] as List<dynamic>?)
                      ?.map((e) => e.toString())
                      .toList() ??
                  [],
      isCustomerUser: json['isCustomerUser'] == true,
      customerId: json['customerId']?.toString(),
      departmentId: json['departmentId']?.toString(),
      departmentName: json['departmentName']?.toString(),
      profilePictureUrl: json['profilePictureUrl']?.toString(),
      employeeCode: json['employeeCode']?.toString(),
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
      hireDate:
          json['hireDate'] != null
              ? DateTime.tryParse(json['hireDate'].toString())
              : null,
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
      'isCustomerUser': isCustomerUser,
      'customerId': customerId,
      'departmentId': departmentId,
      'departmentName': departmentName,
      'profilePictureUrl': profilePictureUrl,
      'employeeCode': employeeCode,
      'createdAt': createdAt?.toIso8601String(),
      'hireDate': hireDate?.toIso8601String(),
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? firstName,
    String? lastName,
    String? fullName,
    String? phoneNumber,
    String? jobTitle,
    bool? isActive,
    List<String>? roles,
    List<String>? permissions,
    List<String>? assignedProjectIds,
    List<String>? assignedSiteIds,
    bool? isCustomerUser,
    String? customerId,
    String? departmentId,
    String? departmentName,
    String? profilePictureUrl,
    String? employeeCode,
    DateTime? createdAt,
    DateTime? hireDate,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      jobTitle: jobTitle ?? this.jobTitle,
      isActive: isActive ?? this.isActive,
      roles: roles ?? this.roles,
      permissions: permissions ?? this.permissions,
      assignedProjectIds: assignedProjectIds ?? this.assignedProjectIds,
      assignedSiteIds: assignedSiteIds ?? this.assignedSiteIds,
      isCustomerUser: isCustomerUser ?? this.isCustomerUser,
      customerId: customerId ?? this.customerId,
      departmentId: departmentId ?? this.departmentId,
      departmentName: departmentName ?? this.departmentName,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      employeeCode: employeeCode ?? this.employeeCode,
      createdAt: createdAt ?? this.createdAt,
      hireDate: hireDate ?? this.hireDate,
    );
  }
}
