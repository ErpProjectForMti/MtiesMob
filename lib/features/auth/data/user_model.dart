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

  static const Map<String, Set<String>> _roleGroups = {
    'generalmanager': {'generalmanager', 'gm', 'admin', 'superadmin', 'systemadmin'},
    'projectmanager': {'projectmanager', 'pm', 'manager'},
    'engineer': {'siteengineer', 'softwareengineer', 'engineer', 'fieldengineer'},
    'technicaloffice': {'technicaloffice', 'to', 'caddesigner'},
    'accounting': {'accounting', 'accountant', 'finance'},
    'maintenance': {'maintenance'},
    'hr': {'hr'},
    'procurement': {'procurement', 'warehouse', 'materials'},
    'customer': {'customer', 'client', 'customeradmin', 'customeruser'},
  };

  static String _canonicalRole(String role) {
    final lower = role.trim().toLowerCase();
    for (final entry in _roleGroups.entries) {
      if (entry.value.contains(lower)) return entry.key;
    }
    return lower;
  }

  /// المدير العام هو صاحب الصلاحيات العليا والحذف الحصري في النظام
  bool get isGeneralManager =>
      roles.any((r) => _canonicalRole(r) == 'generalmanager');
  bool get isAdmin => isGeneralManager;
  bool get canDelete => isGeneralManager;
  bool get isEngineer => roles.any((r) => _canonicalRole(r) == 'engineer');
  bool get isSoftwareEngineer =>
      roles.any((r) => r.trim().toLowerCase() == 'softwareengineer');
  bool get isProjectManager =>
      roles.any((r) => _canonicalRole(r) == 'projectmanager');
  bool get isTechnicalOffice =>
      roles.any((r) => _canonicalRole(r) == 'technicaloffice');
  bool get isAccounting => roles.any((r) => _canonicalRole(r) == 'accounting');
  bool get isMaintenance =>
      roles.any((r) => _canonicalRole(r) == 'maintenance');
  bool get isHR =>
      isGeneralManager || roles.any((r) => _canonicalRole(r) == 'hr');
  bool get isProcurement =>
      roles.any((r) => _canonicalRole(r) == 'procurement');
  bool get isCustomer =>
      isCustomerUser || roles.any((r) => _canonicalRole(r) == 'customer');

  String get avatarUrl {
    if (profilePictureUrl != null && profilePictureUrl!.isNotEmpty) {
      if (profilePictureUrl!.startsWith('http')) return profilePictureUrl!;
      return '${ApiConstants.baseUrl}${profilePictureUrl!.startsWith('/') ? '' : '/'}$profilePictureUrl';
    }
    return '';
  }

  bool hasAnyRole(List<String> targetRoles) {
    if (isAdmin) return true;
    if (targetRoles.isEmpty) return true;
    final canonicalUserRoles = roles.map(_canonicalRole).toSet();
    return targetRoles.any(
      (r) => canonicalUserRoles.contains(_canonicalRole(r)),
    );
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
