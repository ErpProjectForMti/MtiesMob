class AttendanceRecordModel {
  final String id;
  final String userId;
  final String? userName;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final DateTime? date;
  final String status;
  final double workingHours;
  final double regularHours;
  final double overtimeHours;
  final String? notes;
  final String? projectId;
  final String? projectName;
  final String? siteId;
  final String? siteName;

  AttendanceRecordModel({
    required this.id,
    required this.userId,
    this.userName,
    this.checkInTime,
    this.checkOutTime,
    this.date,
    this.status = 'Present',
    this.workingHours = 0.0,
    double? regularHours,
    this.overtimeHours = 0.0,
    this.notes,
    this.projectId,
    this.projectName,
    this.siteId,
    this.siteName,
  }) : regularHours =
           regularHours ??
           (workingHours >= overtimeHours
               ? workingHours - overtimeHours
               : workingHours);

  factory AttendanceRecordModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      final s = val.toString().trim();
      if (s.isEmpty) return null;
      // If server sends UTC timestamp without timezone offset/Z, append Z and convert toLocal()
      DateTime? dt;
      if (!s.endsWith('Z') && !s.contains('+') && !RegExp(r'-\d{2}:\d{2}').hasMatch(s)) {
        dt = DateTime.tryParse('${s}Z')?.toLocal();
      } else {
        dt = DateTime.tryParse(s)?.toLocal();
      }
      if (dt == null || dt.year <= 1900) return null;
      return dt;
    }

    final ot = (json['overtimeHours'] as num?)?.toDouble() ?? 0.0;
    final rawWork = (json['workingHours'] as num?)?.toDouble();
    final rawReg = (json['regularHours'] as num?)?.toDouble();
    final totalWork = rawWork ?? ((rawReg ?? 0.0) + ot);
    final reg =
        rawReg ?? (totalWork >= ot ? totalWork - ot : totalWork);

    return AttendanceRecordModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      userName:
          json['userName']?.toString() ??
          json['userFullName']?.toString() ??
          json['employeeName']?.toString(),
      checkInTime: parseDate(
        json['checkInTime'] ?? json['checkIn'] ?? json['checkInUtc'],
      ),
      checkOutTime: parseDate(
        json['checkOutTime'] ?? json['checkOut'] ?? json['checkOutUtc'],
      ),
      date: parseDate(json['date'] ?? json['attendanceDate']),
      status: json['status']?.toString() ?? 'Present',
      workingHours: totalWork,
      regularHours: reg,
      overtimeHours: ot,
      notes: json['notes']?.toString(),
      projectId: json['projectId']?.toString(),
      projectName: json['projectName']?.toString(),
      siteId: json['siteId']?.toString(),
      siteName: json['siteName']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'checkInTime': checkInTime?.toIso8601String(),
      'checkOutTime': checkOutTime?.toIso8601String(),
      'date': date?.toIso8601String(),
      'status': status,
      'workingHours': workingHours,
      'regularHours': regularHours,
      'overtimeHours': overtimeHours,
      'notes': notes,
      'projectId': projectId,
      'projectName': projectName,
      'siteId': siteId,
      'siteName': siteName,
    };
  }
}

class MonthlySheetModel {
  final String id;
  final String title;
  final int year;
  final int month;
  final int cutoffDay; // 24 or 25
  final String status; // 'Open', 'Closed', 'Submitted', 'Approved'
  final double totalWorkingHours;
  final double totalOvertimeHours;
  final int entriesCount;
  final DateTime? closedAt;
  final String? submittedToUserId;
  final String? submittedToUserName;
  final String? notes;
  final String? projectId;
  final String? projectName;

  MonthlySheetModel({
    required this.id,
    required this.title,
    required this.year,
    required this.month,
    this.cutoffDay = 25,
    this.status = 'Open',
    this.totalWorkingHours = 0.0,
    this.totalOvertimeHours = 0.0,
    this.entriesCount = 0,
    this.closedAt,
    this.submittedToUserId,
    this.submittedToUserName,
    this.notes,
    this.projectId,
    this.projectName,
  });

  bool get isOpen => status.toLowerCase() == 'open';
  bool get isClosed =>
      status.toLowerCase() == 'closed' || status.toLowerCase() == 'submitted';
  bool get isApproved => status.toLowerCase() == 'approved';

  factory MonthlySheetModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      final str = val.toString().trim();
      if (str.isEmpty) return null;
      final dt = DateTime.tryParse(str);
      if (dt == null || dt.year <= 1900) return null;
      return dt;
    }

    final m = (json['month'] as num?)?.toInt() ?? DateTime.now().month;
    final y = (json['year'] as num?)?.toInt() ?? DateTime.now().year;

    return MonthlySheetModel(
      id: json['id']?.toString() ?? '',
      title:
          json['title']?.toString() ??
          'دورة شيت $m-$y (إغلاق يوم ${json['cutoffDay'] ?? 25})',
      year: y,
      month: m,
      cutoffDay: (json['cutoffDay'] as num?)?.toInt() ?? 25,
      status: json['status']?.toString() ?? 'Open',
      totalWorkingHours: (json['totalWorkingHours'] as num?)?.toDouble() ?? 0.0,
      totalOvertimeHours:
          (json['totalOvertimeHours'] as num?)?.toDouble() ?? 0.0,
      entriesCount: (json['entriesCount'] as num?)?.toInt() ?? 0,
      closedAt: parseDate(json['closedAt']),
      submittedToUserId: json['submittedToUserId']?.toString(),
      submittedToUserName: json['submittedToUserName']?.toString(),
      notes: json['notes']?.toString(),
      projectId: json['projectId']?.toString(),
      projectName: json['projectName']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'year': year,
      'month': month,
      'cutoffDay': cutoffDay,
      'status': status,
      'totalWorkingHours': totalWorkingHours,
      'totalOvertimeHours': totalOvertimeHours,
      'entriesCount': entriesCount,
      'closedAt': closedAt?.toIso8601String(),
      'submittedToUserId': submittedToUserId,
      'submittedToUserName': submittedToUserName,
      'notes': notes,
      'projectId': projectId,
      'projectName': projectName,
    };
  }
}

class DailyLogEntry {
  final String userId;
  final String userName;
  String status; // 'Present', 'Late', 'HalfDay', 'Leave', 'Absent'
  double workingHours;
  double overtimeHours;
  String notes;

  DailyLogEntry({
    required this.userId,
    required this.userName,
    this.status = 'Present',
    this.workingHours = 8.0,
    this.overtimeHours = 0.0,
    this.notes = '',
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'userName': userName,
      'employeeName': userName,
      'status': status,
      'workingHours': workingHours,
      'regularHours': workingHours,
      'overtimeHours': overtimeHours,
      'notes': notes,
    };
  }

  DailyLogEntry copyWith({
    String? status,
    double? workingHours,
    double? overtimeHours,
    String? notes,
  }) {
    return DailyLogEntry(
      userId: userId,
      userName: userName,
      status: status ?? this.status,
      workingHours: workingHours ?? this.workingHours,
      overtimeHours: overtimeHours ?? this.overtimeHours,
      notes: notes ?? this.notes,
    );
  }
}
