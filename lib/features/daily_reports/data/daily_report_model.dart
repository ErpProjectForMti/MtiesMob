class DailyReportModel {
  final String id;
  final String? projectId;
  final String? projectName;
  final String? siteId;
  final String? siteName;
  final String reportDate;
  final String? weather;
  final int workersCount;
  final String? manpower;
  final String? workCompleted;
  final String? workInProgress;
  final String? problems;
  final String? delays;
  final String? materialsReceived;
  final String? materialsUsed;
  final String? equipment;
  final String? safetyNotes;
  final String? tomorrowPlan;
  final String status;
  final List<String> mediaFileIds;
  final String? createdAt;

  DailyReportModel({
    required this.id,
    this.projectId,
    this.projectName,
    this.siteId,
    this.siteName,
    required this.reportDate,
    this.weather,
    this.workersCount = 0,
    this.manpower,
    this.workCompleted,
    this.workInProgress,
    this.problems,
    this.delays,
    this.materialsReceived,
    this.materialsUsed,
    this.equipment,
    this.safetyNotes,
    this.tomorrowPlan,
    this.status = 'Draft',
    this.mediaFileIds = const [],
    this.createdAt,
  });

  factory DailyReportModel.fromJson(Map<String, dynamic> json) {
    return DailyReportModel(
      id: json['id']?.toString() ?? '',
      projectId: json['projectId']?.toString(),
      projectName: json['projectName']?.toString(),
      siteId: json['siteId']?.toString(),
      siteName: json['siteName']?.toString(),
      reportDate: json['reportDate']?.toString() ??
          DateTime.now().toIso8601String(),
      weather: json['weather']?.toString(),
      workersCount: (json['workersCount'] as num?)?.toInt() ?? 0,
      manpower: json['manpower']?.toString(),
      workCompleted: json['workCompleted']?.toString(),
      workInProgress: json['workInProgress']?.toString(),
      problems: json['problems']?.toString(),
      delays: json['delays']?.toString(),
      materialsReceived: json['materialsReceived']?.toString(),
      materialsUsed: json['materialsUsed']?.toString(),
      equipment: json['equipment']?.toString(),
      safetyNotes: json['safetyNotes']?.toString(),
      tomorrowPlan: json['tomorrowPlan']?.toString(),
      status: json['status']?.toString() ?? 'Draft',
      mediaFileIds: (json['mediaFileIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      createdAt: json['createdAt']?.toString(),
    );
  }
}
