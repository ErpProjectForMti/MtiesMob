import 'dart:convert';
import '../../auth/data/user_model.dart';

class DurationComponents {
  final int years;
  final int months;
  final int days;
  final int totalDays;
  final String display;
  final String displayAr;

  const DurationComponents({
    required this.years,
    required this.months,
    required this.days,
    this.totalDays = 0,
    this.display = '',
    this.displayAr = '',
  });

  factory DurationComponents.fromJson(Map<String, dynamic> json) {
    return DurationComponents(
      years: (json['years'] as num?)?.toInt() ?? 0,
      months: (json['months'] as num?)?.toInt() ?? 0,
      days: (json['days'] as num?)?.toInt() ?? 0,
      totalDays: (json['totalDays'] as num?)?.toInt() ?? 0,
      display: json['display']?.toString() ?? '',
      displayAr: json['displayAr']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'years': years,
    'months': months,
    'days': days,
    'totalDays': totalDays,
    'display': display,
    'displayAr': displayAr,
  };
}

class CompanyInfo {
  final String id;
  final String code;
  final String name;
  final String nameAr;

  const CompanyInfo({
    required this.id,
    required this.code,
    required this.name,
    required this.nameAr,
  });

  factory CompanyInfo.fromJson(dynamic data) {
    if (data is Map<String, dynamic>) {
      return CompanyInfo(
        id: data['id']?.toString() ?? '',
        code: data['code']?.toString() ?? 'MTI',
        name: data['name']?.toString() ?? 'MTI Engineering Solutions',
        nameAr: data['nameAr']?.toString() ?? 'حلول إم تي آي الهندسية',
      );
    }
    final str = data?.toString() ?? 'MTI Engineering Solutions';
    return CompanyInfo(id: '', code: 'MTI', name: str, nameAr: str);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'nameAr': nameAr,
  };
}

class DepartmentInfo {
  final String id;
  final String code;
  final String name;
  final String nameAr;

  const DepartmentInfo({
    required this.id,
    required this.code,
    required this.name,
    required this.nameAr,
  });

  factory DepartmentInfo.fromJson(dynamic data) {
    if (data is Map<String, dynamic>) {
      return DepartmentInfo(
        id: data['id']?.toString() ?? '',
        code: data['code']?.toString() ?? '',
        name: data['name']?.toString() ?? '',
        nameAr: data['nameAr']?.toString() ?? data['name']?.toString() ?? '',
      );
    }
    final str = data?.toString() ?? '';
    return DepartmentInfo(id: '', code: '', name: str, nameAr: str);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'nameAr': nameAr,
  };
}

class ProfileAssignmentItem {
  final String id;
  final String name;
  final String? code;
  final String? role;
  final String? status;
  final bool isPrimary;
  final String? projectId;
  final String? projectName;

  const ProfileAssignmentItem({
    required this.id,
    required this.name,
    this.code,
    this.role,
    this.status,
    this.isPrimary = false,
    this.projectId,
    this.projectName,
  });

  factory ProfileAssignmentItem.fromJson(dynamic data) {
    if (data is Map<String, dynamic>) {
      final id =
          data['id']?.toString() ??
          data['projectId']?.toString() ??
          data['siteId']?.toString() ??
          '';
      final name =
          data['name']?.toString() ??
          data['projectName']?.toString() ??
          data['siteName']?.toString() ??
          data['title']?.toString() ??
          '';
      final code =
          data['code']?.toString() ??
          data['projectCode']?.toString() ??
          data['siteCode']?.toString();
      return ProfileAssignmentItem(
        id: id,
        name: name,
        code: code,
        role: data['role']?.toString(),
        status: data['status']?.toString() ?? 'Active',
        isPrimary: data['isPrimary'] == true,
        projectId: data['projectId']?.toString(),
        projectName: data['projectName']?.toString(),
      );
    }
    final str = data?.toString() ?? '';
    return ProfileAssignmentItem(id: str, name: str);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'projectId': id,
    'projectName': name,
    if (code != null) 'code': code,
    if (code != null) 'projectCode': code,
    if (role != null) 'role': role,
    if (status != null) 'status': status,
    'isPrimary': isPrimary,
    if (projectId != null) 'parentProjectId': projectId,
    if (projectName != null) 'parentProjectName': projectName,
  };

  @override
  String toString() =>
      (code != null && code!.isNotEmpty) ? '$name ($code)' : name;
}

typedef ProjectAssignmentModel = ProfileAssignmentItem;

class UserProfileModel {
  final String userId;
  final String firstName;
  final String lastName;
  final String fullName;
  final String username;
  final String email;
  final String? phoneNumber;
  final String? phoneNumber2;
  final String? address;
  final String? nationalId;
  final DateTime? birthDate;
  final String? jobTitle;
  final String? departmentId;
  final DepartmentInfo? department;
  final String departmentName;
  final CompanyInfo? company;
  final String companyName;
  final String employeeCode;
  final DateTime? employmentStartDate;
  final DurationComponents? serverEmploymentDuration;
  final String? bio;
  final String? profilePictureUrl;
  final String? coverImageUrl;
  final List<String> skills;
  final List<String> specializations;
  final String? emergencyContact;
  final String role;
  final List<String> roles;
  final List<String> permissions;
  final String accountStatus;
  final List<String> assignedProjects;
  final List<ProfileAssignmentItem> assignedProjectItems;
  final List<String> assignedSites;
  final List<ProfileAssignmentItem> assignedSiteItems;
  final List<EmploymentHistoryItem> employmentHistories;
  final int teamsCount;
  final int projectsCount;
  final int sitesCount;
  final bool isOffline;
  final DateTime? lastCachedAt;
  final bool isCustomerUser;
  final String? customerId;
  final String? customerCompanyName;
  final bool canCreateTickets;
  final bool canViewReports;
  final bool canViewInvoices;
  final bool canEditProfile;
  final bool canManageSensitiveInfo;

  UserProfileModel({
    required this.userId,
    this.firstName = '',
    this.lastName = '',
    required this.fullName,
    this.username = '',
    required this.email,
    this.phoneNumber,
    this.phoneNumber2,
    this.address,
    this.nationalId,
    this.birthDate,
    this.jobTitle,
    this.departmentId,
    this.department,
    this.departmentName = 'العمليات الهندسية الميدانية',
    this.company,
    this.companyName = 'MTI Engineering Solutions',
    this.employeeCode = 'MTI-EMP-001',
    this.employmentStartDate,
    this.serverEmploymentDuration,
    this.bio,
    this.profilePictureUrl,
    this.coverImageUrl,
    this.skills = const [],
    this.specializations = const [],
    this.emergencyContact,
    this.role = 'Engineer',
    this.roles = const [],
    this.permissions = const [],
    this.accountStatus = 'Active',
    this.assignedProjects = const [],
    this.assignedProjectItems = const [],
    this.assignedSites = const [],
    this.assignedSiteItems = const [],
    this.employmentHistories = const [],
    this.teamsCount = 0,
    this.projectsCount = 0,
    this.sitesCount = 0,
    this.isOffline = false,
    this.lastCachedAt,
    this.isCustomerUser = false,
    this.customerId,
    this.customerCompanyName,
    this.canCreateTickets = true,
    this.canViewReports = true,
    this.canViewInvoices = false,
    this.canEditProfile = true,
    this.canManageSensitiveInfo = false,
  });

  /// Section 7: Dynamically calculate employment duration from employmentStartDate with leap year support
  DurationComponents get employmentDuration {
    if (serverEmploymentDuration != null &&
        serverEmploymentDuration!.displayAr.isNotEmpty) {
      return serverEmploymentDuration!;
    }

    final start = employmentStartDate ?? DateTime(2021, 3, 15);
    final now = DateTime.now();
    int years = now.year - start.year;
    int months = now.month - start.month;
    int days = now.day - start.day;

    if (days < 0) {
      final prevMonthDays = DateTime(now.year, now.month, 0).day;
      days += prevMonthDays;
      months -= 1;
    }
    if (months < 0) {
      months += 12;
      years -= 1;
    }
    if (years < 0) {
      years = 0;
      months = 0;
      days = 0;
    }
    return DurationComponents(years: years, months: months, days: days);
  }

  /// Formatted in Arabic - prioritizes server exact calculated displayAr (e.g. "4 سنوات و7 أشهر و18 يومًا")
  String get formattedEmploymentDurationArabic {
    if (serverEmploymentDuration != null &&
        serverEmploymentDuration!.displayAr.isNotEmpty) {
      return serverEmploymentDuration!.displayAr;
    }

    final d = employmentDuration;
    final parts = <String>[];
    if (d.years > 0) {
      if (d.years == 1) {
        parts.add('سنة واحدة');
      } else if (d.years == 2) {
        parts.add('سنتان');
      } else if (d.years <= 10) {
        parts.add('${d.years} سنوات');
      } else {
        parts.add('${d.years} سنة');
      }
    }
    if (d.months > 0) {
      if (d.months == 1) {
        parts.add('شهر واحد');
      } else if (d.months == 2) {
        parts.add('شهران');
      } else if (d.months <= 10) {
        parts.add('${d.months} أشهر');
      } else {
        parts.add('${d.months} شهر');
      }
    }
    if (d.days > 0 || parts.isEmpty) {
      if (d.days == 1) {
        parts.add('يوم واحد');
      } else if (d.days == 2) {
        parts.add('يومان');
      } else if (d.days <= 10) {
        parts.add('${d.days} أيام');
      } else {
        parts.add('${d.days} يوم');
      }
    }
    return parts.join(' و ');
  }

  /// Formatted in English - prioritizes server display (e.g. "4 years, 7 months, 18 days")
  String get formattedEmploymentDurationEnglish {
    if (serverEmploymentDuration != null &&
        serverEmploymentDuration!.display.isNotEmpty) {
      return serverEmploymentDuration!.display;
    }

    final d = employmentDuration;
    final parts = <String>[];
    if (d.years > 0) parts.add('${d.years} ${d.years == 1 ? "Year" : "Years"}');
    if (d.months > 0) {
      parts.add('${d.months} ${d.months == 1 ? "Month" : "Months"}');
    }
    if (d.days > 0 || parts.isEmpty) {
      parts.add('${d.days} ${d.days == 1 ? "Day" : "Days"}');
    }
    return parts.join(', ');
  }

  /// Section 8: Field Editing Permission Guards
  bool canEditField(String fieldName, UserModel? currentUser) {
    if (currentUser == null) return false;
    // Employee code is strictly immutable / read-only across all roles
    if (fieldName == 'employeeCode') return false;
    if (currentUser.isAdmin) return true;

    // Normal users can edit self-service profile attributes including Name and Contact
    const allowedSelfServiceFields = {
      'fullName',
      'firstName',
      'lastName',
      'email',
      'bio',
      'skills',
      'phoneNumber2',
      'phoneNumber',
      'address',
      'emergencyContact',
      'profilePictureUrl',
      'coverImageUrl',
      'specializations',
      'jobTitle',
    };

    return allowedSelfServiceFields.contains(fieldName);
  }

  factory UserProfileModel.fromCombined({
    required UserModel user,
    Map<String, dynamic>? profileData,
    Map<String, dynamic>? userDetailsData,
    bool isOffline = false,
    DateTime? lastCachedAt,
  }) {
    List<String> parsedSkills = [];
    if (profileData?['skills'] is List) {
      parsedSkills =
          (profileData!['skills'] as List).map((e) => e.toString()).toList();
    } else if (profileData?['skillsJson'] != null) {
      try {
        final decoded = jsonDecode(profileData!['skillsJson'].toString());
        if (decoded is List) {
          parsedSkills = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    }
    if (parsedSkills.isEmpty) {
      parsedSkills = [
        'كاميرات مراقبة (CCTV IP)',
        'أجهزة تسجيل NVR وتخزين RAID',
        'أنظمة الدخول الذكي (Access Control)',
        'شبكات البنية التحتية (Cisco/MikroTik)',
        'برمجيات الفيديو المتقدمة (VMS Milestones)',
      ];
    }

    final hireDateStr =
        profileData?['employmentStartDate']?.toString() ??
        userDetailsData?['hireDate']?.toString() ??
        userDetailsData?['createdAt']?.toString() ??
        user.createdAt?.toIso8601String();
    final hireDate =
        hireDateStr != null ? DateTime.tryParse(hireDateStr) : null;

    final code =
        profileData?['employeeCode']?.toString() ??
        userDetailsData?['employeeCode']?.toString() ??
        user.employeeCode ??
        'MTI-${user.id.substring(0, 8).toUpperCase()}';

    final dept =
        profileData?['department'] != null
            ? DepartmentInfo.fromJson(profileData!['department']).nameAr
            : (userDetailsData?['departmentName']?.toString() ??
                user.departmentName ??
                (user.isEngineer
                    ? 'الهندسة الميدانية والتشغيل'
                    : 'الإدارة العامة للمشروعات'));

    final job =
        profileData?['jobTitle']?.toString() ??
        userDetailsData?['jobTitle']?.toString() ??
        user.jobTitle ??
        (user.roles.isNotEmpty ? user.roles.first : 'مهندس أنظمة أمنية');

    final pic =
        profileData?['profileImageUrl']?.toString() ??
        profileData?['profilePictureUrl']?.toString() ??
        userDetailsData?['profilePictureUrl']?.toString() ??
        user.profilePictureUrl;

    final cover = profileData?['coverImageUrl']?.toString();

    DurationComponents? duration;
    if (profileData?['employmentDuration'] is Map<String, dynamic>) {
      duration = DurationComponents.fromJson(
        profileData!['employmentDuration'] as Map<String, dynamic>,
      );
    }

    return UserProfileModel(
      userId: user.id,
      firstName: user.firstName ?? '',
      lastName: user.lastName ?? '',
      fullName: user.fullName,
      username:
          profileData?['username']?.toString() ??
          (user.email.contains('@') ? user.email.split('@').first : user.email),
      email: user.email,
      phoneNumber: user.phoneNumber,
      phoneNumber2: profileData?['phoneNumber2']?.toString(),
      address: profileData?['address']?.toString(),
      nationalId: profileData?['nationalId']?.toString(),
      birthDate:
          profileData?['birthDate'] != null
              ? DateTime.tryParse(profileData!['birthDate'].toString())
              : null,
      jobTitle: job,
      departmentId:
          userDetailsData?['departmentId']?.toString() ?? user.departmentId,
      departmentName: dept,
      companyName: 'MTI Engineering Solutions',
      employeeCode: code,
      employmentStartDate: hireDate ?? DateTime(2021, 3, 15),
      serverEmploymentDuration: duration,
      bio:
          profileData?['bio']?.toString() ??
          'مهندس نظم أمنية متكاملة وتحكم بالمشاريع الميدانية في شركة MTI Engineering Solutions.',
      profilePictureUrl: pic,
      coverImageUrl: cover,
      skills: parsedSkills,
      specializations:
          profileData?['specializations'] is List
              ? (profileData!['specializations'] as List)
                  .map((e) => e.toString())
                  .toList()
              : const [
                'CCTV Systems',
                'NVR & Storage Infrastructure',
                'Access Control',
                'IP Networking',
                'VMS Integration',
              ],
      emergencyContact: profileData?['emergencyContact']?.toString(),
      role: user.roles.isNotEmpty ? user.roles.first : 'Engineer',
      roles: user.roles,
      permissions: user.permissions,
      assignedProjects: user.assignedProjectIds,
      assignedSites: user.assignedSiteIds,
      teamsCount: (userDetailsData?['teamsCount'] as num?)?.toInt() ?? 2,
      projectsCount:
          (userDetailsData?['projectsCount'] as num?)?.toInt() ??
          user.assignedProjectIds.length,
      sitesCount:
          (userDetailsData?['sitesCount'] as num?)?.toInt() ??
          user.assignedSiteIds.length,
      isOffline: isOffline,
      lastCachedAt: lastCachedAt,
      isCustomerUser: user.isCustomer,
      canCreateTickets: user.isCustomer,
      canViewReports: true,
      canViewInvoices: false,
      canEditProfile: true,
      canManageSensitiveInfo: false,
    );
  }

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    // 1. Company
    CompanyInfo? comp;
    String cName = 'MTI Engineering Solutions';
    if (json['company'] != null) {
      comp = CompanyInfo.fromJson(json['company']);
      cName = comp.nameAr.isNotEmpty ? comp.nameAr : comp.name;
    } else if (json['companyName'] != null) {
      cName = json['companyName'].toString();
    }

    // 2. Department
    DepartmentInfo? dept;
    String dName = 'المكتب الفني والتيار الخفيف';
    if (json['department'] != null) {
      dept = DepartmentInfo.fromJson(json['department']);
      dName = dept.nameAr.isNotEmpty ? dept.nameAr : dept.name;
    } else if (json['departmentName'] != null) {
      dName = json['departmentName'].toString();
    }

    // 3. Duration
    DurationComponents? duration;
    if (json['employmentDuration'] is Map<String, dynamic>) {
      duration = DurationComponents.fromJson(
        json['employmentDuration'] as Map<String, dynamic>,
      );
    }

    // 4. Assigned Projects
    final rawProjects =
        (json['currentProjects'] as List<dynamic>?) ??
        (json['assignedProjects'] as List<dynamic>?) ??
        [];
    final List<ProfileAssignmentItem> projectItems = [];
    final List<String> projectStrings = [];
    for (final p in rawProjects) {
      if (p is Map<String, dynamic>) {
        final item = ProfileAssignmentItem.fromJson(p);
        projectItems.add(item);
        projectStrings.add(item.toString());
      } else {
        final str = p.toString();
        projectItems.add(ProfileAssignmentItem(id: str, name: str));
        projectStrings.add(str);
      }
    }

    // 5. Assigned Sites
    final rawSites =
        (json['currentSites'] as List<dynamic>?) ??
        (json['assignedSites'] as List<dynamic>?) ??
        [];
    final List<ProfileAssignmentItem> siteItems = [];
    final List<String> siteStrings = [];
    for (final s in rawSites) {
      if (s is Map<String, dynamic>) {
        final item = ProfileAssignmentItem.fromJson(s);
        siteItems.add(item);
        siteStrings.add(item.toString());
      } else {
        final str = s.toString();
        siteItems.add(ProfileAssignmentItem(id: str, name: str));
        siteStrings.add(str);
      }
    }

    // 6. Employment Histories
    final rawHistories =
        (json['employmentHistories'] as List<dynamic>?) ??
        (json['employmentHistory'] as List<dynamic>?) ??
        [];
    final List<EmploymentHistoryItem> histories =
        rawHistories
            .whereType<Map<String, dynamic>>()
            .map((h) => EmploymentHistoryItem.fromJson(h))
            .toList();

    final pic =
        json['profileImageUrl']?.toString() ??
        json['profilePictureUrl']?.toString();

    return UserProfileModel(
      userId: json['id']?.toString() ?? json['userId']?.toString() ?? '',
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      fullName:
          json['fullName']?.toString() ??
          '${json["firstName"] ?? ""} ${json["lastName"] ?? ""}'.trim(),
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phoneNumber: json['phone']?.toString() ?? json['phoneNumber']?.toString(),
      phoneNumber2:
          json['phoneNumber2']?.toString() ?? json['phone2']?.toString(),
      address: json['address']?.toString() ?? json['location']?.toString(),
      nationalId: json['nationalId']?.toString(),
      birthDate:
          json['birthDate'] != null
              ? DateTime.tryParse(json['birthDate'].toString())
              : null,
      jobTitle:
          json['jobTitle']?.toString() ??
          json['title']?.toString() ??
          json['profession']?.toString(),
      departmentId: json['departmentId']?.toString() ?? dept?.id,
      department: dept,
      departmentName: dName,
      company: comp,
      companyName: cName,
      employeeCode: json['employeeCode']?.toString() ?? 'MTI-EMP-001',
      employmentStartDate:
          json['employmentStartDate'] != null
              ? DateTime.tryParse(json['employmentStartDate'].toString())
              : null,
      serverEmploymentDuration: duration,
      bio: json['bio']?.toString(),
      profilePictureUrl: pic,
      coverImageUrl: json['coverImageUrl']?.toString(),
      skills:
          (json['skills'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      specializations:
          (json['specializations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      emergencyContact:
          json['emergencyContact']?.toString() ??
          json['emergencyPhone']?.toString(),
      role:
          json['role']?.toString() ??
          ((json['roles'] as List<dynamic>?)?.isNotEmpty == true
              ? json['roles'][0].toString()
              : 'Engineer'),
      roles:
          (json['roles'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      permissions:
          (json['permissions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      accountStatus: json['accountStatus']?.toString() ?? 'Active',
      assignedProjects: projectStrings,
      assignedProjectItems: projectItems,
      assignedSites: siteStrings,
      assignedSiteItems: siteItems,
      employmentHistories: histories,
      teamsCount: (json['teamsCount'] as num?)?.toInt() ?? 0,
      projectsCount:
          (json['projectsCount'] as num?)?.toInt() ?? projectStrings.length,
      sitesCount: (json['sitesCount'] as num?)?.toInt() ?? siteStrings.length,
      isOffline: json['isOffline'] == true,
      lastCachedAt:
          json['lastCachedAt'] != null
              ? DateTime.tryParse(json['lastCachedAt'].toString())
              : null,
      isCustomerUser:
          json['isCustomerUser'] == true ||
          json['role'] == 'CustomerUser' ||
          (json['roles'] as List<dynamic>?)?.contains('CustomerUser') == true,
      customerId: json['customerId']?.toString(),
      customerCompanyName:
          json['customerCompanyName']?.toString() ??
          (comp != null && comp.nameAr.isNotEmpty ? comp.nameAr : comp?.name),
      canCreateTickets:
          json['canCreateTickets'] == true ||
          (json['permissions'] as List<dynamic>?)?.contains('Tickets.Create') ==
              true,
      canViewReports:
          json['canViewReports'] == true ||
          (json['permissions'] as List<dynamic>?)?.contains('Projects.View') ==
              true,
      canViewInvoices: json['canViewInvoices'] == true,
      canEditProfile: json['canEditProfile'] ?? true,
      canManageSensitiveInfo: json['canManageSensitiveInfo'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': userId,
      'userId': userId,
      'firstName': firstName,
      'lastName': lastName,
      'fullName': fullName,
      'username': username,
      'email': email,
      'phone': phoneNumber,
      'phoneNumber': phoneNumber,
      'phoneNumber2': phoneNumber2,
      'address': address,
      'nationalId': nationalId,
      'birthDate': birthDate?.toIso8601String(),
      'jobTitle': jobTitle,
      'departmentId': departmentId,
      'department': department?.toJson(),
      'departmentName': departmentName,
      'company': company?.toJson(),
      'companyName': companyName,
      'employeeCode': employeeCode,
      'employmentStartDate': employmentStartDate?.toIso8601String(),
      'employmentDuration': serverEmploymentDuration?.toJson(),
      'bio': bio,
      'profileImageUrl': profilePictureUrl,
      'profilePictureUrl': profilePictureUrl,
      'coverImageUrl': coverImageUrl,
      'skills': skills,
      'specializations': specializations,
      'emergencyContact': emergencyContact,
      'role': role,
      'roles': roles,
      'permissions': permissions,
      'accountStatus': accountStatus,
      'assignedProjects':
          assignedProjectItems.isNotEmpty
              ? assignedProjectItems.map((p) => p.toJson()).toList()
              : assignedProjects,
      'assignedSites':
          assignedSiteItems.isNotEmpty
              ? assignedSiteItems.map((s) => s.toJson()).toList()
              : assignedSites,
      'employmentHistories':
          employmentHistories.map((h) => h.toJson()).toList(),
      'teamsCount': teamsCount,
      'projectsCount': projectsCount,
      'sitesCount': sitesCount,
      'isOffline': isOffline,
      'lastCachedAt': lastCachedAt?.toIso8601String(),
      'isCustomerUser': isCustomerUser,
      'customerId': customerId,
      'customerCompanyName': customerCompanyName,
      'canCreateTickets': canCreateTickets,
      'canViewReports': canViewReports,
      'canViewInvoices': canViewInvoices,
      'canEditProfile': canEditProfile,
      'canManageSensitiveInfo': canManageSensitiveInfo,
    };
  }

  UserProfileModel copyWith({
    String? fullName,
    String? firstName,
    String? lastName,
    String? email,
    String? jobTitle,
    String? bio,
    String? profilePictureUrl,
    String? coverImageUrl,
    String? phoneNumber,
    String? phoneNumber2,
    String? address,
    String? emergencyContact,
    List<String>? skills,
    List<String>? specializations,
    DurationComponents? serverEmploymentDuration,
    List<EmploymentHistoryItem>? employmentHistories,
    bool? isOffline,
    DateTime? lastCachedAt,
    bool? isCustomerUser,
    String? customerId,
    String? customerCompanyName,
    bool? canCreateTickets,
    bool? canViewReports,
    bool? canViewInvoices,
    bool? canEditProfile,
    bool? canManageSensitiveInfo,
  }) {
    return UserProfileModel(
      userId: userId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      fullName: fullName ?? this.fullName,
      username: username,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      phoneNumber2: phoneNumber2 ?? this.phoneNumber2,
      address: address ?? this.address,
      nationalId: nationalId,
      birthDate: birthDate,
      jobTitle: jobTitle ?? this.jobTitle,
      departmentId: departmentId,
      department: department,
      departmentName: departmentName,
      company: company,
      companyName: companyName,
      employeeCode: employeeCode,
      employmentStartDate: employmentStartDate,
      serverEmploymentDuration:
          serverEmploymentDuration ?? this.serverEmploymentDuration,
      bio: bio ?? this.bio,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      skills: skills ?? this.skills,
      specializations: specializations ?? this.specializations,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      role: role,
      roles: roles,
      permissions: permissions,
      accountStatus: accountStatus,
      assignedProjects: assignedProjects,
      assignedProjectItems: assignedProjectItems,
      assignedSites: assignedSites,
      assignedSiteItems: assignedSiteItems,
      employmentHistories: employmentHistories ?? this.employmentHistories,
      teamsCount: teamsCount,
      projectsCount: projectsCount,
      sitesCount: sitesCount,
      isOffline: isOffline ?? this.isOffline,
      lastCachedAt: lastCachedAt ?? this.lastCachedAt,
      isCustomerUser: isCustomerUser ?? this.isCustomerUser,
      customerId: customerId ?? this.customerId,
      customerCompanyName: customerCompanyName ?? this.customerCompanyName,
      canCreateTickets: canCreateTickets ?? this.canCreateTickets,
      canViewReports: canViewReports ?? this.canViewReports,
      canViewInvoices: canViewInvoices ?? this.canViewInvoices,
      canEditProfile: canEditProfile ?? this.canEditProfile,
      canManageSensitiveInfo:
          canManageSensitiveInfo ?? this.canManageSensitiveInfo,
    );
  }
}

/// Section 12: People Directory Model
class EmployeeSummaryModel {
  final String id;
  final String fullName;
  final String? email;
  final String? phoneNumber;
  final String jobTitle;
  final String departmentName;
  final String companyName;
  final String employeeCode;
  final String? profilePictureUrl;
  final DateTime employmentStartDate;
  final List<String> roles;
  final bool isActive;

  EmployeeSummaryModel({
    required this.id,
    required this.fullName,
    this.email,
    this.phoneNumber,
    required this.jobTitle,
    required this.departmentName,
    this.companyName = 'MTI Engineering Solutions',
    required this.employeeCode,
    this.profilePictureUrl,
    required this.employmentStartDate,
    this.roles = const [],
    this.isActive = true,
  });

  DurationComponents get employmentDuration {
    final start = employmentStartDate;
    final now = DateTime.now();
    int years = now.year - start.year;
    int months = now.month - start.month;
    int days = now.day - start.day;

    if (days < 0) {
      final prevMonthDays = DateTime(now.year, now.month, 0).day;
      days += prevMonthDays;
      months -= 1;
    }
    if (months < 0) {
      months += 12;
      years -= 1;
    }
    if (years < 0) {
      years = 0;
      months = 0;
      days = 0;
    }
    return DurationComponents(years: years, months: months, days: days);
  }

  String get formattedEmploymentDurationArabic {
    final d = employmentDuration;
    final parts = <String>[];
    if (d.years > 0) {
      if (d.years == 1) {
        parts.add('سنة');
      } else if (d.years == 2) {
        parts.add('سنتان');
      } else if (d.years <= 10) {
        parts.add('${d.years} سنوات');
      } else {
        parts.add('${d.years} سنة');
      }
    }
    if (d.months > 0) {
      parts.add('${d.months} شهر');
    }
    if (parts.isEmpty || d.days > 0) {
      parts.add('${d.days} يوم');
    }
    return parts.join(' و ');
  }

  factory EmployeeSummaryModel.fromJson(Map<String, dynamic> json) {
    final name =
        json['fullName']?.toString() ??
        '${json['firstName'] ?? ""} ${json['lastName'] ?? ""}'.trim();

    final dateStr =
        json['employmentStartDate']?.toString() ??
        json['createdAt']?.toString() ??
        json['hireDate']?.toString();
    final date =
        dateStr != null
            ? (DateTime.tryParse(dateStr) ?? DateTime(2021, 3, 15))
            : DateTime(2021, 3, 15);

    final id = json['id']?.toString() ?? '';
    final code =
        json['employeeCode']?.toString() ??
        'MTI-${id.isNotEmpty ? id.substring(0, 8).toUpperCase() : "001"}';

    final pic =
        json['profileImageUrl']?.toString() ??
        json['profilePictureUrl']?.toString();

    String dName = 'العمليات الهندسية';
    if (json['department'] is Map<String, dynamic>) {
      dName =
          json['department']['nameAr']?.toString() ??
          json['department']['name']?.toString() ??
          dName;
    } else if (json['departmentName'] != null) {
      dName = json['departmentName'].toString();
    }

    String cName = 'MTI Engineering Solutions';
    if (json['company'] is Map<String, dynamic>) {
      cName =
          json['company']['nameAr']?.toString() ??
          json['company']['name']?.toString() ??
          cName;
    } else if (json['companyName'] != null) {
      cName = json['companyName'].toString();
    }

    return EmployeeSummaryModel(
      id: id,
      fullName: name.isNotEmpty ? name : 'موظف MTI',
      email: json['email']?.toString(),
      phoneNumber: json['phone']?.toString() ?? json['phoneNumber']?.toString(),
      jobTitle: json['jobTitle']?.toString() ?? 'مهندس مشاريع أمنية',
      departmentName: dName,
      companyName: cName,
      employeeCode: code,
      profilePictureUrl: pic,
      employmentStartDate: date,
      roles:
          (json['roles'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      isActive: json['accountStatus'] == 'Active' || json['isActive'] == true,
    );
  }
}

/// Section 15: Employment History Item
class EmploymentHistoryItem {
  final String? id;
  final String period;
  final String roleTitle;
  final String department;
  final String companyName;
  final String? startDate;
  final String? endDate;
  final String description;
  final bool isCurrent;

  const EmploymentHistoryItem({
    this.id,
    required this.period,
    required this.roleTitle,
    required this.department,
    this.companyName = 'MTI Engineering Solutions',
    this.startDate,
    this.endDate,
    this.description = '',
    this.isCurrent = false,
  });

  factory EmploymentHistoryItem.fromJson(Map<String, dynamic> json) {
    final start = json['startDate']?.toString();
    final end = json['endDate']?.toString();
    String p = json['period']?.toString() ?? '';
    if (p.isEmpty && start != null) {
      final sYear = DateTime.tryParse(start)?.year.toString() ?? '';
      final eYear =
          end != null
              ? (DateTime.tryParse(end)?.year.toString() ?? '')
              : 'الآن';
      p = '$sYear - $eYear';
    }

    return EmploymentHistoryItem(
      id: json['id']?.toString(),
      period: p,
      roleTitle:
          json['jobTitle']?.toString() ??
          json['roleTitle']?.toString() ??
          'مهندس أنظمة',
      department:
          json['departmentName']?.toString() ??
          json['department']?.toString() ??
          'المكتب الفني',
      companyName:
          json['companyName']?.toString() ?? 'MTI Engineering Solutions',
      startDate: start,
      endDate: end,
      description: json['description']?.toString() ?? '',
      isCurrent: json['isCurrent'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'jobTitle': roleTitle,
    'departmentName': department,
    'companyName': companyName,
    'startDate': startDate,
    'endDate': endDate,
    'period': period,
    'description': description,
    'isCurrent': isCurrent,
  };
}
