import '../../../core/constants/api_constants.dart';

class CustomerDashboardModel {
  final List<CustomerProjectModel> myProjects;
  final List<CustomerSiteModel> mySites;
  final List<ProjectStatusSummaryModel> projectStatus;
  final List<CustomerDocumentModel> recentDocuments;
  final List<CustomerTicketSummaryModel> openTickets;
  final List<CustomerTicketSummaryModel> closedTickets;

  CustomerDashboardModel({
    this.myProjects = const [],
    this.mySites = const [],
    this.projectStatus = const [],
    this.recentDocuments = const [],
    this.openTickets = const [],
    this.closedTickets = const [],
  });

  factory CustomerDashboardModel.fromJson(Map<String, dynamic> json) {
    return CustomerDashboardModel(
      myProjects:
          (json['myProjects'] as List?)
              ?.map(
                (e) => CustomerProjectModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      mySites:
          (json['mySites'] as List?)
              ?.map(
                (e) => CustomerSiteModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      projectStatus:
          (json['projectStatus'] as List?)
              ?.map(
                (e) => ProjectStatusSummaryModel.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          [],
      recentDocuments:
          (json['recentDocuments'] as List?)
              ?.map(
                (e) =>
                    CustomerDocumentModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      openTickets:
          (json['openTickets'] as List?)
              ?.map(
                (e) => CustomerTicketSummaryModel.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          [],
      closedTickets:
          (json['closedTickets'] as List?)
              ?.map(
                (e) => CustomerTicketSummaryModel.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          [],
    );
  }
}

class CustomerProjectModel {
  final String id;
  final String? code;
  final String name;
  final String? description;
  final String? status;
  final int sitesCount;
  final int openTicketsCount;
  final DateTime? createdAt;

  CustomerProjectModel({
    required this.id,
    this.code,
    required this.name,
    this.description,
    this.status,
    this.sitesCount = 0,
    this.openTicketsCount = 0,
    this.createdAt,
  });

  factory CustomerProjectModel.fromJson(Map<String, dynamic> json) {
    return CustomerProjectModel(
      id: json['id']?.toString() ?? json['projectId']?.toString() ?? '',
      code: json['code']?.toString() ?? json['projectCode']?.toString(),
      name:
          json['name']?.toString() ??
          json['projectName']?.toString() ??
          'مشروع إنشائي',
      description: json['description']?.toString(),
      status: json['status']?.toString() ?? 'Active',
      sitesCount:
          (json['siteCount'] as num?)?.toInt() ??
          (json['sitesCount'] as num?)?.toInt() ??
          0,
      openTicketsCount:
          (json['openTicketCount'] as num?)?.toInt() ??
          (json['openTicketsCount'] as num?)?.toInt() ??
          0,
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
    );
  }
}

class CustomerSiteModel {
  final String id;
  final String projectId;
  final String? projectName;
  final String? code;
  final String name;
  final String? address;
  final String? status;
  final String? primaryEngineerName;
  final String? siteManagerName;

  CustomerSiteModel({
    required this.id,
    required this.projectId,
    this.projectName,
    this.code,
    required this.name,
    this.address,
    this.status,
    this.primaryEngineerName,
    this.siteManagerName,
  });

  factory CustomerSiteModel.fromJson(Map<String, dynamic> json) {
    return CustomerSiteModel(
      id: json['id']?.toString() ?? '',
      projectId: json['projectId']?.toString() ?? '',
      projectName: json['projectName']?.toString(),
      code: json['code']?.toString(),
      name: json['name']?.toString() ?? 'موقع ميداني',
      address: json['address']?.toString(),
      status: json['status']?.toString() ?? 'Active',
      primaryEngineerName: json['primaryEngineerName']?.toString(),
      siteManagerName: json['siteManagerName']?.toString(),
    );
  }
}

class ProjectStatusSummaryModel {
  final String? status;
  final int count;

  ProjectStatusSummaryModel({this.status, this.count = 0});

  factory ProjectStatusSummaryModel.fromJson(Map<String, dynamic> json) {
    return ProjectStatusSummaryModel(
      status: json['status']?.toString(),
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class CustomerDocumentModel {
  final String id;
  final String projectId;
  final String? projectName;
  final String title;
  final String? documentType;
  final String? fileName;
  final String? downloadUrl;
  final DateTime? createdAt;

  CustomerDocumentModel({
    required this.id,
    required this.projectId,
    this.projectName,
    required this.title,
    this.documentType,
    this.fileName,
    this.downloadUrl,
    this.createdAt,
  });

  factory CustomerDocumentModel.fromJson(Map<String, dynamic> json) {
    return CustomerDocumentModel(
      id: json['id']?.toString() ?? '',
      projectId: json['projectId']?.toString() ?? '',
      projectName: json['projectName']?.toString(),
      title: json['title']?.toString() ?? 'مستند معتمد',
      documentType: json['documentType']?.toString(),
      fileName: json['fileName']?.toString(),
      downloadUrl: json['downloadUrl']?.toString(),
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
    );
  }
}

class CustomerTicketSummaryModel {
  final String id;
  final String? ticketNumber;
  final String subject;
  final String? categoryName;
  final dynamic priority;
  final dynamic status;
  final String? projectName;
  final String? siteName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  CustomerTicketSummaryModel({
    required this.id,
    this.ticketNumber,
    required this.subject,
    this.categoryName,
    this.priority,
    this.status,
    this.projectName,
    this.siteName,
    this.createdAt,
    this.updatedAt,
  });

  String get statusText {
    if (status == 0 || status == 'Open' || status == '0') return 'مفتوحة';
    if (status == 1 || status == 'InProgress' || status == '1') {
      return 'قيد المعالجة';
    }
    if (status == 2 || status == 'WaitingForCustomer' || status == '2') {
      return 'بانتظار العميل';
    }
    if (status == 3 || status == 'Resolved' || status == '3') return 'تم الحل';
    if (status == 4 || status == 'Closed' || status == '4') return 'مغلقة';
    return status?.toString() ?? 'مفتوحة';
  }

  String get priorityText {
    final p = priority?.toString().toLowerCase().trim();
    if (p == '0' || p == 'low') return 'منخفض';
    if (p == '1' || p == 'medium') return 'متوسط';
    if (p == '2' || p == 'high') return 'مرتفع';
    if (p == '3' || p == '4' || p == 'urgent' || p == 'critical') {
      return 'عاجل طارئ';
    }
    return priority?.toString() ?? 'متوسط';
  }

  factory CustomerTicketSummaryModel.fromJson(Map<String, dynamic> json) {
    return CustomerTicketSummaryModel(
      id: json['id']?.toString() ?? '',
      ticketNumber: json['ticketNumber']?.toString(),
      subject: json['subject']?.toString() ?? 'تذكرة دعم فني',
      categoryName: json['categoryName']?.toString(),
      priority: json['priority'],
      status: json['status'],
      projectName: json['projectName']?.toString(),
      siteName: json['siteName']?.toString(),
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
      updatedAt:
          json['updatedAt'] != null
              ? DateTime.tryParse(json['updatedAt'].toString())
              : null,
    );
  }
}

class UnifiedCustomerModel {
  final String id;
  final String? primaryUserId;
  final String companyName;
  final String contactPerson;
  final String? jobTitle;
  final String? avatarUrl;
  final String? email;
  final String? phoneNumber;
  final String? username;
  final String? address;
  final String? projectId;

  UnifiedCustomerModel({
    required this.id,
    this.primaryUserId,
    required this.companyName,
    required this.contactPerson,
    this.jobTitle,
    this.avatarUrl,
    this.email,
    this.phoneNumber,
    this.username,
    this.address,
    this.projectId,
  });

  String get effectiveAvatarUrl {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      if (avatarUrl!.startsWith('http')) return avatarUrl!;
      return '${ApiConstants.baseUrl}${avatarUrl!.startsWith('/') ? '' : '/'}$avatarUrl';
    }
    return '';
  }

  factory UnifiedCustomerModel.fromJson(Map<String, dynamic> json) {
    return UnifiedCustomerModel(
      id: json['id']?.toString() ?? '',
      primaryUserId:
          json['primaryUserId']?.toString() ?? json['userId']?.toString(),
      companyName: json['companyName']?.toString() ?? '',
      contactPerson: json['contactPerson']?.toString() ?? '',
      jobTitle: json['jobTitle']?.toString(),
      avatarUrl: json['avatarUrl']?.toString(),
      email: json['email']?.toString(),
      phoneNumber: json['phoneNumber']?.toString(),
      username: json['username']?.toString(),
      address: json['address']?.toString(),
      projectId: json['projectId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'contactPerson': contactPerson,
      'companyName': companyName,
      if (jobTitle != null && jobTitle!.isNotEmpty) 'jobTitle': jobTitle,
      if (projectId != null && projectId!.isNotEmpty) 'projectId': projectId,
      if (email != null && email!.isNotEmpty) 'email': email,
      if (phoneNumber != null && phoneNumber!.isNotEmpty)
        'phoneNumber': phoneNumber,
      if (username != null && username!.isNotEmpty) 'username': username,
      if (address != null && address!.isNotEmpty) 'address': address,
    };
  }
}
