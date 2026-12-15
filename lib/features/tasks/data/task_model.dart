class TaskModel {
  final String id;
  final String title;
  final String? description;
  final String status;
  final String priority;
  final double progressPercentage;
  final String? dueAt;
  final bool isOverdue;
  final String? projectId;
  final String? projectName;
  final String? siteId;
  final String? siteName;
  final String? assignedToUserId;
  final String? assignedToName;
  final String? assignedToTeamId;
  final String? assignedToTeamName;

  TaskModel({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    required this.priority,
    this.progressPercentage = 0.0,
    this.dueAt,
    this.isOverdue = false,
    this.projectId,
    this.projectName,
    this.siteId,
    this.siteName,
    this.assignedToUserId,
    this.assignedToName,
    this.assignedToTeamId,
    this.assignedToTeamName,
  });

  bool get isPending {
    final s = status.toLowerCase();
    return s == 'backlog' ||
        s == 'todo' ||
        s == 'blocked' ||
        s == 'pending' ||
        s == '0' ||
        s == '1' ||
        s == '3';
  }

  bool get isInProgress {
    final s = status.toLowerCase();
    return s == 'inprogress' || s == 'review' || s == '2' || s == '4';
  }

  bool get isCompleted {
    final s = status.toLowerCase();
    return s == 'completed' || s == '5';
  }

  String get displayStatus {
    final s = status.toLowerCase();
    if (s == 'completed' || s == '5') return 'مكتملة';
    if (s == 'inprogress' || s == '2') return 'قيد التنفيذ';
    if (s == 'review' || s == '4') return 'قيد المراجعة';
    if (s == 'blocked' || s == '3') return 'متوقفة';
    if (s == 'cancelled' || s == '6') return 'ملغاة';
    if (s == 'backlog' || s == '0') return 'قائمة الانتظار';
    return 'بانتظار البدء';
  }

  String get displayPriority {
    final p = priority.toLowerCase();
    if (p == 'critical' || p == 'urgent' || p == '4' || p == 'عاجل' || p == 'حرج') {
      return 'عاجل طارئ';
    }
    if (p == 'high' || p == '3' || p == 'مرتفع') return 'مرتفع';
    if (p == 'low' || p == '1' || p == 'منخفض') return 'منخفض';
    return 'متوسط';
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'مهمة ميدانية',
      description: json['description']?.toString(),
      status: json['status']?.toString() ?? 'Pending',
      priority: json['priority']?.toString() ?? 'Medium',
      progressPercentage:
          (json['progressPercentage'] as num?)?.toDouble() ?? 0.0,
      dueAt: json['dueAt']?.toString() ?? json['dueDate']?.toString(),
      isOverdue: json['isOverdue'] == true,
      projectId: json['projectId']?.toString(),
      projectName:
          json['projectName']?.toString() ??
          (json['project'] is Map
              ? (json['project'] as Map)['name']?.toString()
              : null),
      siteId: json['siteId']?.toString(),
      siteName:
          json['siteName']?.toString() ??
          (json['site'] is Map
              ? (json['site'] as Map)['name']?.toString()
              : null),
      assignedToUserId:
          json['assignedToUserId']?.toString() ??
          json['assignedTo']?.toString(),
      assignedToName:
          json['assignedToName']?.toString() ??
          json['assigneeName']?.toString(),
      assignedToTeamId: json['assignedToTeamId']?.toString(),
      assignedToTeamName:
          json['assignedToTeamName']?.toString() ??
          json['teamName']?.toString(),
    );
  }
}
