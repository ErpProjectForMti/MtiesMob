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
  });

  bool get isPending => status.toLowerCase() == 'pending' || status == '0';
  bool get isInProgress =>
      status.toLowerCase() == 'inprogress' || status == '1';
  bool get isCompleted =>
      status.toLowerCase() == 'completed' || status == '2';

  String get displayStatus {
    if (isCompleted) return 'مكتمل';
    if (isInProgress) return 'قيد التنفيذ';
    return 'قيد الانتظار';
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
    );
  }
}
