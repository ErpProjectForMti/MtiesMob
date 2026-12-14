class RecentMessageModel {
  final String id;
  final String conversationId;
  final String preview;
  final String senderName;
  final String createdAt;

  RecentMessageModel({
    required this.id,
    required this.conversationId,
    required this.preview,
    required this.senderName,
    required this.createdAt,
  });

  factory RecentMessageModel.fromJson(Map<String, dynamic> json) {
    return RecentMessageModel(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ?? '',
      preview: json['preview']?.toString() ?? '',
      senderName: json['senderName']?.toString() ?? 'إدارة النظام',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class EngineerStatsModel {
  final int myProjectsCount;
  final int mySitesCount;
  final int myTasksCount;
  final int pendingTasksCount;
  final int overdueTasksCount;
  final int completedTasksCount;
  final int pendingDataCount;
  final int approvedDataCount;
  final int unreadNotifications;
  final int unreadMessages;
  final int todayTasksCount;
  final int dailyReportsCount;
  final int activeTasksCount;
  final String? siteName;
  final String? projectName;
  final List<RecentMessageModel> recentMessages;

  EngineerStatsModel({
    required this.myProjectsCount,
    required this.mySitesCount,
    required this.myTasksCount,
    required this.pendingTasksCount,
    required this.overdueTasksCount,
    required this.completedTasksCount,
    required this.pendingDataCount,
    required this.approvedDataCount,
    required this.unreadNotifications,
    required this.unreadMessages,
    required this.todayTasksCount,
    required this.dailyReportsCount,
    required this.activeTasksCount,
    this.siteName,
    this.projectName,
    required this.recentMessages,
  });

  factory EngineerStatsModel.fromJson(Map<String, dynamic> json) {
    final map =
        (json['data'] is Map<String, dynamic>)
            ? json['data'] as Map<String, dynamic>
            : json;

    final recentList =
        (map['recentMessages'] as List<dynamic>?)
            ?.map((e) => RecentMessageModel.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    final pendingTasks =
        (map['assignedOpenTasksCount'] as num?)?.toInt() ??
        (map['pendingTasksCount'] as num?)?.toInt() ??
        0;
    final overdueTasks =
        (map['assignedOverdueTasksCount'] as num?)?.toInt() ??
        (map['overdueTasksCount'] as num?)?.toInt() ??
        0;
    final todayTasks = (map['todayTasksCount'] as num?)?.toInt() ?? 0;
    final activeTasks =
        (map['activeTasksCount'] as num?)?.toInt() ??
        (pendingTasks > 0 ? pendingTasks : todayTasks);

    return EngineerStatsModel(
      myProjectsCount: (map['myProjectsCount'] as num?)?.toInt() ?? 0,
      mySitesCount: (map['mySitesCount'] as num?)?.toInt() ?? 0,
      myTasksCount: (map['myTasksCount'] as num?)?.toInt() ?? 0,
      pendingTasksCount: pendingTasks,
      overdueTasksCount: overdueTasks,
      completedTasksCount: (map['completedTasksCount'] as num?)?.toInt() ?? 0,
      pendingDataCount: (map['pendingDataCount'] as num?)?.toInt() ?? 0,
      approvedDataCount: (map['approvedDataCount'] as num?)?.toInt() ?? 0,
      unreadNotifications: (map['unreadNotifications'] as num?)?.toInt() ?? 0,
      unreadMessages: (map['unreadMessages'] as num?)?.toInt() ?? 0,
      todayTasksCount: todayTasks,
      dailyReportsCount: (map['dailyReportsCount'] as num?)?.toInt() ?? 0,
      activeTasksCount: activeTasks,
      siteName:
          map['siteName']?.toString() ??
          map['SiteName']?.toString() ??
          map['activeSiteName']?.toString(),
      projectName:
          map['projectName']?.toString() ?? map['ProjectName']?.toString(),
      recentMessages: recentList,
    );
  }
}
