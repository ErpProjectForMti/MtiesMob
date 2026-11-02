import 'dart:convert';
import '../../auth/data/user_model.dart';

class DurationComponents {
  final int years;
  final int months;
  final int days;

  const DurationComponents({
    required this.years,
    required this.months,
    required this.days,
  });
}

class UserProfileModel {
  final String userId;
  final String firstName;
  final String lastName;
  final String fullName;
  final String email;
  final String? phoneNumber;
  final String? phoneNumber2;
  final String? address;
  final String? nationalId;
  final DateTime? birthDate;
  final String? jobTitle;
  final String? departmentId;
  final String departmentName;
  final String companyName;
  final String employeeCode;
  final DateTime? employmentStartDate;
  final String? bio;
  final String? profilePictureUrl;
  final String? coverImageUrl;
  final List<String> skills;
  final List<String> specializations;
  final String? emergencyContact;
  final List<String> roles;
  final List<String> permissions;
  final List<String> assignedProjects;
  final List<String> assignedSites;
  final int teamsCount;
  final int projectsCount;
  final int sitesCount;
  final bool isOffline;
  final DateTime? lastCachedAt;

  UserProfileModel({
    required this.userId,
    this.firstName = '',
    this.lastName = '',
    required this.fullName,
    required this.email,
    this.phoneNumber,
    this.phoneNumber2,
    this.address,
    this.nationalId,
    this.birthDate,
    this.jobTitle,
    this.departmentId,
    this.departmentName = 'العمليات الهندسية الميدانية',
    this.companyName = 'MTI Engineering Solutions',
    this.employeeCode = 'MTI-EMP-001',
    this.employmentStartDate,
    this.bio,
    this.profilePictureUrl,
    this.coverImageUrl,
    this.skills = const [],
    this.specializations = const [],
    this.emergencyContact,
    this.roles = const [],
    this.permissions = const [],
    this.assignedProjects = const [],
    this.assignedSites = const [],
    this.teamsCount = 0,
    this.projectsCount = 0,
    this.sitesCount = 0,
    this.isOffline = false,
    this.lastCachedAt,
  });

  /// Section 7: Dynamically calculate employment duration from employmentStartDate
  DurationComponents get employmentDuration {
    final start = employmentStartDate ?? DateTime(2022, 5, 10);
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

  /// Formatted in Arabic (e.g. "4 سنوات و5 أشهر و23 يومًا")
  String get formattedEmploymentDurationArabic {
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

  /// Formatted in English (e.g. "4 Years, 5 Months, 23 Days")
  String get formattedEmploymentDurationEnglish {
    final d = employmentDuration;
    final parts = <String>[];
    if (d.years > 0) parts.add('${d.years} ${d.years == 1 ? "Year" : "Years"}');
    if (d.months > 0) parts.add('${d.months} ${d.months == 1 ? "Month" : "Months"}');
    if (d.days > 0 || parts.isEmpty) parts.add('${d.days} ${d.days == 1 ? "Day" : "Days"}');
    return parts.join(', ');
  }

  /// Section 8: Field Editing Permission Guards
  bool canEditField(String fieldName, UserModel? currentUser) {
    if (currentUser == null) return false;
    if (currentUser.isAdmin) return true;

    // Normal users can only edit self-service profile attributes
    const allowedSelfServiceFields = {
      'bio',
      'skills',
      'phoneNumber2',
      'address',
      'emergencyContact',
      'profilePictureUrl',
      'coverImageUrl',
      'specializations',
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
    if (profileData?['skillsJson'] != null) {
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

    final hireDateStr = userDetailsData?['hireDate']?.toString() ??
        userDetailsData?['createdAt']?.toString() ??
        user.createdAt?.toIso8601String();
    final hireDate = hireDateStr != null ? DateTime.tryParse(hireDateStr) : null;

    final code = userDetailsData?['employeeCode']?.toString() ??
        user.employeeCode ??
        'MTI-${user.id.substring(0, 8).toUpperCase()}';

    final dept = userDetailsData?['departmentName']?.toString() ??
        user.departmentName ??
        (user.isEngineer ? 'الهندسة الميدانية والتشغيل' : 'الإدارة العامة للمشروعات');

    final job = userDetailsData?['jobTitle']?.toString() ??
        user.jobTitle ??
        (user.roles.isNotEmpty ? user.roles.first : 'مهندس أنظمة أمنية');

    final pic = profileData?['profilePictureUrl']?.toString() ??
        userDetailsData?['profilePictureUrl']?.toString() ??
        user.profilePictureUrl;

    return UserProfileModel(
      userId: user.id,
      firstName: user.firstName ?? '',
      lastName: user.lastName ?? '',
      fullName: user.fullName,
      email: user.email,
      phoneNumber: user.phoneNumber,
      phoneNumber2: profileData?['phoneNumber2']?.toString(),
      address: profileData?['address']?.toString(),
      nationalId: profileData?['nationalId']?.toString(),
      birthDate: profileData?['birthDate'] != null
          ? DateTime.tryParse(profileData!['birthDate'].toString())
          : null,
      jobTitle: job,
      departmentId: userDetailsData?['departmentId']?.toString() ?? user.departmentId,
      departmentName: dept,
      companyName: 'MTI Engineering Solutions',
      employeeCode: code,
      employmentStartDate: hireDate ?? DateTime(2022, 5, 10),
      bio: profileData?['bio']?.toString() ??
          'مهندس نظم أمنية متكاملة وتحكم بالمشاريع الميدانية في شركة MTI Engineering Solutions.',
      profilePictureUrl: pic,
      coverImageUrl: profileData?['coverImageUrl']?.toString(),
      skills: parsedSkills,
      specializations: const [
        'CCTV Systems',
        'NVR & Storage Infrastructure',
        'Access Control',
        'IP Networking',
        'VMS Integration',
      ],
      emergencyContact: profileData?['emergencyContact']?.toString(),
      roles: user.roles,
      permissions: user.permissions,
      assignedProjects: user.assignedProjectIds,
      assignedSites: user.assignedSiteIds,
      teamsCount: (userDetailsData?['teamsCount'] as num?)?.toInt() ?? 2,
      projectsCount: (userDetailsData?['projectsCount'] as num?)?.toInt() ?? user.assignedProjectIds.length,
      sitesCount: (userDetailsData?['sitesCount'] as num?)?.toInt() ?? user.assignedSiteIds.length,
      isOffline: isOffline,
      lastCachedAt: lastCachedAt,
    );
  }

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      userId: json['userId']?.toString() ?? '',
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phoneNumber: json['phoneNumber']?.toString(),
      phoneNumber2: json['phoneNumber2']?.toString(),
      address: json['address']?.toString(),
      nationalId: json['nationalId']?.toString(),
      birthDate: json['birthDate'] != null ? DateTime.tryParse(json['birthDate'].toString()) : null,
      jobTitle: json['jobTitle']?.toString(),
      departmentId: json['departmentId']?.toString(),
      departmentName: json['departmentName']?.toString() ?? 'العمليات الهندسية الميدانية',
      companyName: json['companyName']?.toString() ?? 'MTI Engineering Solutions',
      employeeCode: json['employeeCode']?.toString() ?? 'MTI-EMP-001',
      employmentStartDate: json['employmentStartDate'] != null
          ? DateTime.tryParse(json['employmentStartDate'].toString())
          : null,
      bio: json['bio']?.toString(),
      profilePictureUrl: json['profilePictureUrl']?.toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      skills: (json['skills'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      specializations: (json['specializations'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      emergencyContact: json['emergencyContact']?.toString(),
      roles: (json['roles'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      permissions: (json['permissions'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      assignedProjects: (json['assignedProjects'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      assignedSites: (json['assignedSites'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      teamsCount: (json['teamsCount'] as num?)?.toInt() ?? 0,
      projectsCount: (json['projectsCount'] as num?)?.toInt() ?? 0,
      sitesCount: (json['sitesCount'] as num?)?.toInt() ?? 0,
      isOffline: json['isOffline'] == true,
      lastCachedAt: json['lastCachedAt'] != null
          ? DateTime.tryParse(json['lastCachedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'firstName': firstName,
      'lastName': lastName,
      'fullName': fullName,
      'email': email,
      'phoneNumber': phoneNumber,
      'phoneNumber2': phoneNumber2,
      'address': address,
      'nationalId': nationalId,
      'birthDate': birthDate?.toIso8601String(),
      'jobTitle': jobTitle,
      'departmentId': departmentId,
      'departmentName': departmentName,
      'companyName': companyName,
      'employeeCode': employeeCode,
      'employmentStartDate': employmentStartDate?.toIso8601String(),
      'bio': bio,
      'profilePictureUrl': profilePictureUrl,
      'coverImageUrl': coverImageUrl,
      'skills': skills,
      'specializations': specializations,
      'emergencyContact': emergencyContact,
      'roles': roles,
      'permissions': permissions,
      'assignedProjects': assignedProjects,
      'assignedSites': assignedSites,
      'teamsCount': teamsCount,
      'projectsCount': projectsCount,
      'sitesCount': sitesCount,
      'isOffline': isOffline,
      'lastCachedAt': lastCachedAt?.toIso8601String(),
    };
  }

  UserProfileModel copyWith({
    String? bio,
    String? profilePictureUrl,
    String? coverImageUrl,
    String? phoneNumber2,
    String? address,
    String? emergencyContact,
    List<String>? skills,
    bool? isOffline,
    DateTime? lastCachedAt,
  }) {
    return UserProfileModel(
      userId: userId,
      firstName: firstName,
      lastName: lastName,
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      phoneNumber2: phoneNumber2 ?? this.phoneNumber2,
      address: address ?? this.address,
      nationalId: nationalId,
      birthDate: birthDate,
      jobTitle: jobTitle,
      departmentId: departmentId,
      departmentName: departmentName,
      companyName: companyName,
      employeeCode: employeeCode,
      employmentStartDate: employmentStartDate,
      bio: bio ?? this.bio,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      skills: skills ?? this.skills,
      specializations: specializations,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      roles: roles,
      permissions: permissions,
      assignedProjects: assignedProjects,
      assignedSites: assignedSites,
      teamsCount: teamsCount,
      projectsCount: projectsCount,
      sitesCount: sitesCount,
      isOffline: isOffline ?? this.isOffline,
      lastCachedAt: lastCachedAt ?? this.lastCachedAt,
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
    final name = json['fullName']?.toString() ??
        '${json['firstName'] ?? ""} ${json['lastName'] ?? ""}'.trim();

    final dateStr = json['createdAt']?.toString() ?? json['hireDate']?.toString();
    final date = dateStr != null ? (DateTime.tryParse(dateStr) ?? DateTime(2022, 5, 10)) : DateTime(2022, 5, 10);

    final id = json['id']?.toString() ?? '';
    final code = json['employeeCode']?.toString() ?? 'MTI-${id.isNotEmpty ? id.substring(0, 8).toUpperCase() : "001"}';

    return EmployeeSummaryModel(
      id: id,
      fullName: name.isNotEmpty ? name : 'موظف MTI',
      email: json['email']?.toString(),
      phoneNumber: json['phoneNumber']?.toString(),
      jobTitle: json['jobTitle']?.toString() ?? 'مهندس مشاريع أمنية',
      departmentName: json['departmentName']?.toString() ?? 'العمليات الهندسية',
      companyName: 'MTI Engineering Solutions',
      employeeCode: code,
      profilePictureUrl: json['profilePictureUrl']?.toString(),
      employmentStartDate: date,
      roles: (json['roles'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      isActive: json['isActive'] ?? true,
    );
  }
}

/// Section 15: Employment History Item
class EmploymentHistoryItem {
  final String period;
  final String roleTitle;
  final String department;
  final String description;
  final bool isCurrent;

  const EmploymentHistoryItem({
    required this.period,
    required this.roleTitle,
    required this.department,
    required this.description,
    this.isCurrent = false,
  });
}

