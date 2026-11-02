class OfflineAttendanceSyncItem {
  final String clientPunchId;
  final String punchTime;
  final String punchType;
  final String? projectId;
  final String? siteId;
  final String? deviceId;
  final String? notes;

  OfflineAttendanceSyncItem({
    required this.clientPunchId,
    required this.punchTime,
    required this.punchType,
    this.projectId,
    this.siteId,
    this.deviceId,
    this.notes,
  });

  Map<String, dynamic> toJson({String? fallbackDeviceId}) => {
        'clientPunchId': clientPunchId,
        'punchTime': punchTime,
        'punchType': punchType,
        if (projectId != null) 'projectId': projectId,
        if (siteId != null) 'siteId': siteId,
        if (deviceId != null || fallbackDeviceId != null)
          'deviceId': deviceId ?? fallbackDeviceId,
        if (notes != null) 'notes': notes,
      };

  factory OfflineAttendanceSyncItem.fromJson(Map<String, dynamic> json) =>
      OfflineAttendanceSyncItem(
        clientPunchId: json['clientPunchId']?.toString() ?? '',
        punchTime: json['punchTime']?.toString() ?? '',
        punchType: json['punchType']?.toString() ?? 'CheckIn',
        projectId: json['projectId']?.toString(),
        siteId: json['siteId']?.toString(),
        deviceId: json['deviceId']?.toString(),
        notes: json['notes']?.toString(),
      );
}

class OfflineDailyReportSyncItem {
  final String clientReportId;
  final String projectId;
  final String siteId;
  final String reportDate;
  final String workType;
  final String workStatus;
  final double workingHours;
  final String? shortNote;
  final String? workCompleted;
  final String? workInProgress;
  final String? problems;
  final String? weather;
  final int workersCount;
  final List<String> mediaFileIds;

  OfflineDailyReportSyncItem({
    required this.clientReportId,
    required this.projectId,
    required this.siteId,
    required this.reportDate,
    required this.workType,
    required this.workStatus,
    required this.workingHours,
    this.shortNote,
    this.workCompleted,
    this.workInProgress,
    this.problems,
    this.weather,
    required this.workersCount,
    this.mediaFileIds = const [],
  });

  Map<String, dynamic> toJson() => {
        'clientReportId': clientReportId,
        'projectId': projectId,
        'siteId': siteId,
        'reportDate': reportDate,
        'workType': workType,
        'workStatus': workStatus,
        'workingHours': workingHours,
        if (shortNote != null) 'shortNote': shortNote,
        if (workCompleted != null) 'workCompleted': workCompleted,
        if (workInProgress != null) 'workInProgress': workInProgress,
        if (problems != null) 'problems': problems,
        if (weather != null) 'weather': weather,
        'workersCount': workersCount,
        'mediaFileIds': mediaFileIds,
      };

  factory OfflineDailyReportSyncItem.fromJson(Map<String, dynamic> json) =>
      OfflineDailyReportSyncItem(
        clientReportId: json['clientReportId']?.toString() ?? '',
        projectId: json['projectId']?.toString() ?? '',
        siteId: json['siteId']?.toString() ?? '',
        reportDate: json['reportDate']?.toString() ?? '',
        workType: json['workType']?.toString() ?? '',
        workStatus: json['workStatus']?.toString() ?? 'Completed',
        workingHours: (json['workingHours'] as num?)?.toDouble() ?? 8.0,
        shortNote: json['shortNote']?.toString(),
        workCompleted: json['workCompleted']?.toString(),
        workInProgress: json['workInProgress']?.toString(),
        problems: json['problems']?.toString(),
        weather: json['weather']?.toString(),
        workersCount: json['workersCount'] is int
            ? json['workersCount'] as int
            : int.tryParse(json['workersCount']?.toString() ?? '1') ?? 1,
        mediaFileIds: (json['mediaFileIds'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
      );
}

class OfflineExpenseSyncItem {
  final String clientExpenseId;
  final String? projectId;
  final String? siteId;
  final String title;
  final String category;
  final double amount;
  final double? tax;
  final String currency;
  final String expenseDate;
  final String? notes;
  final String? receiptMediaFileId;
  final List<String>? mediaFileIds;

  OfflineExpenseSyncItem({
    required this.clientExpenseId,
    this.projectId,
    this.siteId,
    required this.title,
    required this.category,
    required this.amount,
    this.tax,
    this.currency = 'EGP',
    required this.expenseDate,
    this.notes,
    this.receiptMediaFileId,
    this.mediaFileIds,
  });

  Map<String, dynamic> toJson() => {
        'clientExpenseId': clientExpenseId,
        if (projectId != null) 'projectId': projectId,
        if (siteId != null) 'siteId': siteId,
        'title': title,
        'category': category,
        'amount': amount,
        if (tax != null) 'tax': tax,
        'currency': currency,
        'expenseDate': expenseDate,
        if (notes != null) 'notes': notes,
        if (receiptMediaFileId != null) 'receiptMediaFileId': receiptMediaFileId,
        if (mediaFileIds != null) 'mediaFileIds': mediaFileIds,
      };

  factory OfflineExpenseSyncItem.fromJson(Map<String, dynamic> json) =>
      OfflineExpenseSyncItem(
        clientExpenseId: json['clientExpenseId']?.toString() ?? '',
        projectId: json['projectId']?.toString(),
        siteId: json['siteId']?.toString(),
        title: json['title']?.toString() ?? '',
        category: json['category']?.toString() ?? 'نثريات ميدانية',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        tax: (json['tax'] as num?)?.toDouble(),
        currency: json['currency']?.toString() ?? 'EGP',
        expenseDate: json['expenseDate']?.toString() ?? '',
        notes: json['notes']?.toString(),
        receiptMediaFileId: json['receiptMediaFileId']?.toString(),
        mediaFileIds: (json['mediaFileIds'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList(),
      );
}

class OfflineBatchSyncResultDto {
  final bool success;
  final int processedAttendanceCount;
  final int processedReportsCount;
  final int processedExpensesCount;
  final List<String> syncedItemIds;
  final List<String> errors;
  final String? serverSyncTime;

  OfflineBatchSyncResultDto({
    required this.success,
    required this.processedAttendanceCount,
    required this.processedReportsCount,
    required this.processedExpensesCount,
    this.syncedItemIds = const [],
    this.errors = const [],
    this.serverSyncTime,
  });

  factory OfflineBatchSyncResultDto.fromJson(Map<String, dynamic> json) =>
      OfflineBatchSyncResultDto(
        success: json['success'] == true,
        processedAttendanceCount:
            (json['processedAttendanceCount'] as num?)?.toInt() ?? 0,
        processedReportsCount:
            (json['processedReportsCount'] as num?)?.toInt() ?? 0,
        processedExpensesCount:
            (json['processedExpensesCount'] as num?)?.toInt() ?? 0,
        syncedItemIds: (json['syncedItemIds'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        errors: (json['errors'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        serverSyncTime: json['serverSyncTime']?.toString(),
      );
}

class ProjectSyncDto {
  final String id;
  final String? code;
  final String? name;
  final String? status;
  final double? progressPercentage;
  final String? updatedAt;

  ProjectSyncDto({
    required this.id,
    this.code,
    this.name,
    this.status,
    this.progressPercentage,
    this.updatedAt,
  });

  factory ProjectSyncDto.fromJson(Map<String, dynamic> json) => ProjectSyncDto(
        id: json['id']?.toString() ?? '',
        code: json['code']?.toString(),
        name: json['name']?.toString(),
        status: json['status']?.toString(),
        progressPercentage:
            (json['progressPercentage'] as num?)?.toDouble(),
        updatedAt: json['updatedAt']?.toString(),
      );
}

class SyncResponseDto {
  final String? serverTimestamp;
  final int newMessagesCount;
  final int newNotificationsCount;
  final int updatedTasksCount;
  final int updatedDailyReportsCount;
  final List<ProjectSyncDto> projectChanges;

  SyncResponseDto({
    this.serverTimestamp,
    this.newMessagesCount = 0,
    this.newNotificationsCount = 0,
    this.updatedTasksCount = 0,
    this.updatedDailyReportsCount = 0,
    this.projectChanges = const [],
  });

  factory SyncResponseDto.fromJson(Map<String, dynamic> json) {
    int parseCount(dynamic value) {
      if (value is int) return value;
      if (value is List) return value.length;
      if (value is num) return value.toInt();
      return 0;
    }

    return SyncResponseDto(
      serverTimestamp: json['serverTimestamp']?.toString(),
      newMessagesCount: parseCount(json['newMessages']),
      newNotificationsCount: parseCount(json['newNotifications']),
      updatedTasksCount: parseCount(json['updatedTasks']),
      updatedDailyReportsCount: parseCount(json['updatedDailyReports']),
      projectChanges: (json['projectChanges'] as List<dynamic>?)
              ?.map((e) => ProjectSyncDto.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

