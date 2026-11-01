import '../data/attendance_models.dart';

abstract class AttendanceState {}

class AttendanceInitial extends AttendanceState {}

class AttendanceLoading extends AttendanceState {}

class AttendanceLoaded extends AttendanceState {
  final List<AttendanceRecordModel> records;
  final List<MonthlySheetModel> monthlySheets;
  final AttendanceRecordModel? todayRecord;
  final bool isCheckedIn;

  AttendanceLoaded({
    required this.records,
    required this.monthlySheets,
    this.todayRecord,
    this.isCheckedIn = false,
  });

  AttendanceLoaded copyWith({
    List<AttendanceRecordModel>? records,
    List<MonthlySheetModel>? monthlySheets,
    AttendanceRecordModel? todayRecord,
    bool? isCheckedIn,
  }) {
    return AttendanceLoaded(
      records: records ?? this.records,
      monthlySheets: monthlySheets ?? this.monthlySheets,
      todayRecord: todayRecord ?? this.todayRecord,
      isCheckedIn: isCheckedIn ?? this.isCheckedIn,
    );
  }
}

class AttendanceOperationSuccess extends AttendanceState {
  final String message;
  AttendanceOperationSuccess(this.message);
}

class AttendanceError extends AttendanceState {
  final String message;
  AttendanceError(this.message);
}

