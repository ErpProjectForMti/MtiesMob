import 'dart:typed_data';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import '../data/attendance_models.dart';

class AttendanceExcelExportData {
  final Uint8List xlsxBytes;
  final String periodLabel;
  final String exportedAt;
  final int daysCount;
  final double totalRegularHours;
  final double totalAttendanceOvertime;
  final double totalWorkedHours;
  final int overtimeRequestsCount;
  final double approvedOvertimeHours;
  final double pendingOvertimeHours;
  final double approvedOvertimeAmount;
  final double grandTotalOvertime;

  const AttendanceExcelExportData({
    required this.xlsxBytes,
    required this.periodLabel,
    required this.exportedAt,
    required this.daysCount,
    required this.totalRegularHours,
    required this.totalAttendanceOvertime,
    required this.totalWorkedHours,
    required this.overtimeRequestsCount,
    required this.approvedOvertimeHours,
    required this.pendingOvertimeHours,
    required this.approvedOvertimeAmount,
    required this.grandTotalOvertime,
  });
}

class AttendanceExcelExporter {
  static String _arabicDayName(DateTime dt) {
    const days = [
      'الإثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    return days[(dt.weekday - 1).clamp(0, 6)];
  }

  static String _arabicAttendanceStatus(String status) {
    switch (status.trim().toLowerCase()) {
      case 'present':
        return 'حاضر';
      case 'absent':
        return 'غائب';
      case 'late':
        return 'متأخر';
      case 'leave':
      case 'onleave':
        return 'إجازة';
      default:
        return status.isEmpty ? 'حاضر' : status;
    }
  }

  static String _arabicOvertimeStatus(String status) {
    switch (status.trim().toLowerCase()) {
      case 'approved':
        return 'معتمد';
      case 'processed':
        return 'معتمد ومُرحّل للمرتبات';
      case 'rejected':
        return 'مرفوض';
      case 'submitted':
        return 'مُرسل للمراجعة';
      case 'underreview':
      case 'sitemanagerreview':
      case 'departmentreview':
      case 'hrreview':
      case 'accountingreview':
        return 'قيد المراجعة';
      default:
        return status.isEmpty ? 'قيد المراجعة' : status;
    }
  }

  static void _applyBorder(xlsio.Style style, {String color = '#CBD5E1'}) {
    style.borders.all.lineStyle = xlsio.LineStyle.thin;
    style.borders.all.color = color;
  }

  static void _applyBanner(
    xlsio.Worksheet sheet,
    int colCount,
    String title,
    String subtitle,
  ) {
    sheet.isRightToLeft = true;
    sheet.showGridlines = true;

    final titleRange = sheet.getRangeByIndex(1, 1, 1, colCount);
    titleRange.merge();
    titleRange.setText(title);
    titleRange.rowHeight = 34;
    titleRange.cellStyle
      ..backColor = '#0F172A'
      ..fontColor = '#FFFFFF'
      ..fontName = 'Calibri'
      ..fontSize = 14
      ..bold = true
      ..hAlign = xlsio.HAlignType.center
      ..vAlign = xlsio.VAlignType.center;

    final subRange = sheet.getRangeByIndex(2, 1, 2, colCount);
    subRange.merge();
    subRange.setText(subtitle);
    subRange.rowHeight = 22;
    subRange.cellStyle
      ..backColor = '#E2E8F0'
      ..fontColor = '#1E293B'
      ..fontName = 'Calibri'
      ..fontSize = 10.5
      ..bold = true
      ..hAlign = xlsio.HAlignType.center
      ..vAlign = xlsio.VAlignType.center;
  }

  static AttendanceExcelExportData buildWorkbook({
    required List<AttendanceRecordModel> records,
    required List<Map<String, dynamic>> overtimeRequests,
    String? title,
    int? month,
    int? year,
  }) {
    final now = DateTime.now();
    final exportedAt =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final periodLabel =
        title ??
        ((month != null && year != null)
            ? 'شهر $month / $year'
            : 'الكشف الشامل');

    // Compute accurate totals first (no double-counting!)
    double totalRegularHours = 0.0;
    double totalAttendanceOvertime = 0.0;
    double totalWorkedHours = 0.0;
    for (final r in records) {
      totalRegularHours += r.regularHours;
      totalAttendanceOvertime += r.overtimeHours;
      totalWorkedHours += r.workingHours;
    }

    double approvedOvertimeHours = 0.0;
    double pendingOvertimeHours = 0.0;
    double approvedOvertimeAmount = 0.0;
    for (final ot in overtimeRequests) {
      final hours =
          ((ot['overtimeHours'] ?? ot['hours']) as num?)?.toDouble() ?? 0.0;
      final statusLower = (ot['status']?.toString() ?? '').trim().toLowerCase();
      final totalAmt = (ot['totalAmount'] as num?)?.toDouble();
      if (statusLower == 'approved' || statusLower == 'processed') {
        approvedOvertimeHours += hours;
        if (totalAmt != null) approvedOvertimeAmount += totalAmt;
      } else if (statusLower != 'rejected') {
        pendingOvertimeHours += hours;
      }
    }
    final grandTotalOvertime = totalAttendanceOvertime + approvedOvertimeHours;

    final workbook = xlsio.Workbook();

    // =========================================================================
    // WORKSHEET 1: ملخص المرتبات (Payroll Summary)
    // =========================================================================
    final summarySheet = workbook.worksheets[0];
    summarySheet.name = 'ملخص المرتبات';
    _applyBanner(
      summarySheet,
      3,
      'MTI Engineering Solution — الملخص التنفيذي للحضور والأوفرتايم',
      'الفترة: $periodLabel   |   تاريخ التصدير: $exportedAt',
    );

    summarySheet.setColumnWidthInPixels(1, 320);
    summarySheet.setColumnWidthInPixels(2, 130);
    summarySheet.setColumnWidthInPixels(3, 120);

    // Table headers (Row 4)
    final sumHeaders = ['البند المحاسبي', 'القيمة', 'الوحدة'];
    for (var c = 0; c < sumHeaders.length; c++) {
      final cell = summarySheet.getRangeByIndex(4, c + 1);
      cell.setText(sumHeaders[c]);
      cell.rowHeight = 26;
      cell.cellStyle
        ..backColor = '#1E3A8A'
        ..fontColor = '#FFFFFF'
        ..fontName = 'Calibri'
        ..fontSize = 11
        ..bold = true
        ..hAlign = xlsio.HAlignType.center
        ..vAlign = xlsio.VAlignType.center;
      _applyBorder(cell.cellStyle, color: '#1E3A8A');
    }

    final summaryRows = <({String label, double value, String unit, bool highlight, bool isInt})>[
      (
        label: 'إجمالي أيام الحضور المسجلة',
        value: records.length.toDouble(),
        unit: 'يوم',
        highlight: false,
        isInt: true,
      ),
      (
        label: 'إجمالي ساعات العمل الأساسية (Regular)',
        value: totalRegularHours,
        unit: 'ساعة',
        highlight: false,
        isInt: false,
      ),
      (
        label: 'ساعات الإضافي من الحضور اليومي',
        value: totalAttendanceOvertime,
        unit: 'ساعة',
        highlight: false,
        isInt: false,
      ),
      (
        label: 'إجمالي ساعات الدوام الفعلي (أساسي + إضافي دوام)',
        value: totalWorkedHours,
        unit: 'ساعة',
        highlight: false,
        isInt: false,
      ),
      (
        label: 'عدد طلبات العمل الإضافي (Overtime Requests)',
        value: overtimeRequests.length.toDouble(),
        unit: 'طلب',
        highlight: false,
        isInt: true,
      ),
      (
        label: 'ساعات طلبات الأوفرتايم المعتمدة',
        value: approvedOvertimeHours,
        unit: 'ساعة',
        highlight: false,
        isInt: false,
      ),
      (
        label: 'ساعات طلبات الأوفرتايم قيد المراجعة',
        value: pendingOvertimeHours,
        unit: 'ساعة',
        highlight: false,
        isInt: false,
      ),
      (
        label: 'الإجمالي الكلي لساعات الإضافي المستحقة للصرف',
        value: grandTotalOvertime,
        unit: 'ساعة',
        highlight: true,
        isInt: false,
      ),
      if (approvedOvertimeAmount > 0)
        (
          label: 'إجمالي القيمة المالية للأوفرتايم المعتمد',
          value: approvedOvertimeAmount,
          unit: 'ج.م',
          highlight: true,
          isInt: false,
        ),
    ];

    for (var i = 0; i < summaryRows.length; i++) {
      final rowIdx = 5 + i;
      final item = summaryRows[i];
      final bg =
          item.highlight
              ? '#DCFCE7'
              : (i.isEven ? '#FFFFFF' : '#F8FAFC');
      final fg = item.highlight ? '#065F46' : '#0F172A';

      final c1 = summarySheet.getRangeByIndex(rowIdx, 1);
      final c2 = summarySheet.getRangeByIndex(rowIdx, 2);
      final c3 = summarySheet.getRangeByIndex(rowIdx, 3);
      c1.rowHeight = item.highlight ? 26 : 22;

      c1.setText(item.label);
      c1.cellStyle
        ..backColor = bg
        ..fontColor = fg
        ..fontName = 'Calibri'
        ..fontSize = item.highlight ? 11.5 : 11
        ..bold = item.highlight
        ..hAlign = xlsio.HAlignType.right
        ..vAlign = xlsio.VAlignType.center;
      _applyBorder(c1.cellStyle);

      c2.setNumber(item.value);
      c2.numberFormat = item.isInt ? '0' : '0.00';
      c2.cellStyle
        ..backColor = bg
        ..fontColor = fg
        ..fontName = 'Calibri'
        ..fontSize = item.highlight ? 12 : 11
        ..bold = true
        ..hAlign = xlsio.HAlignType.center
        ..vAlign = xlsio.VAlignType.center;
      _applyBorder(c2.cellStyle);

      c3.setText(item.unit);
      c3.cellStyle
        ..backColor = bg
        ..fontColor = fg
        ..fontName = 'Calibri'
        ..fontSize = 10.5
        ..bold = item.highlight
        ..hAlign = xlsio.HAlignType.center
        ..vAlign = xlsio.VAlignType.center;
      _applyBorder(c3.cellStyle);
    }

    // =========================================================================
    // WORKSHEET 2: سجل الحضور اليومي (Daily Attendance)
    // =========================================================================
    final attSheet = workbook.worksheets.addWithName('سجل الحضور اليومي');
    const attColCount = 13;
    _applyBanner(
      attSheet,
      attColCount,
      'سجل الحضور والانصراف اليومي — MTI Engineering Solution',
      'الفترة: $periodLabel   |   تاريخ التصدير: $exportedAt',
    );

    final attHeaders = [
      '#',
      'التاريخ',
      'اليوم',
      'اسم الموظف',
      'المشروع',
      'الموقع',
      'الحضور',
      'الانصراف',
      'ساعات أساسية',
      'إضافي دوام',
      'إجمالي الساعات',
      'الحالة',
      'ملاحظات',
    ];
    final attWidths = [42, 95, 78, 155, 155, 140, 72, 72, 92, 90, 96, 80, 210];
    for (var c = 0; c < attColCount; c++) {
      attSheet.setColumnWidthInPixels(c + 1, attWidths[c]);
      final hCell = attSheet.getRangeByIndex(4, c + 1);
      hCell.setText(attHeaders[c]);
      hCell.rowHeight = 28;
      hCell.cellStyle
        ..backColor = '#1E3A8A'
        ..fontColor = '#FFFFFF'
        ..fontName = 'Calibri'
        ..fontSize = 10.5
        ..bold = true
        ..wrapText = true
        ..hAlign = xlsio.HAlignType.center
        ..vAlign = xlsio.VAlignType.center;
      _applyBorder(hCell.cellStyle, color: '#1E3A8A');
    }

    const attStartRow = 5;
    for (var i = 0; i < records.length; i++) {
      final r = records[i];
      final rowIdx = attStartRow + i;
      final bg = i.isEven ? '#FFFFFF' : '#F8FAFC';

      final dt = r.date ?? r.checkInTime;
      final dateStr =
          dt != null
              ? '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}'
              : '—';
      final dayName = dt != null ? _arabicDayName(dt) : '—';
      final checkIn =
          r.checkInTime != null
              ? '${r.checkInTime!.hour.toString().padLeft(2, '0')}:${r.checkInTime!.minute.toString().padLeft(2, '0')}'
              : '—';
      final checkOut =
          r.checkOutTime != null
              ? '${r.checkOutTime!.hour.toString().padLeft(2, '0')}:${r.checkOutTime!.minute.toString().padLeft(2, '0')}'
              : '—';
      final statusAr = _arabicAttendanceStatus(r.status);

      void styleText(
        int col,
        String val, {
        xlsio.HAlignType align = xlsio.HAlignType.center,
        String? cellBg,
        String? cellFg,
        bool bold = false,
      }) {
        final cell = attSheet.getRangeByIndex(rowIdx, col);
        cell.setText(val);
        cell.rowHeight = 22;
        cell.cellStyle
          ..backColor = cellBg ?? bg
          ..fontColor = cellFg ?? '#0F172A'
          ..fontName = 'Calibri'
          ..fontSize = 10.5
          ..bold = bold
          ..hAlign = align
          ..vAlign = xlsio.VAlignType.center;
        _applyBorder(cell.cellStyle);
      }

      void styleNum(int col, double val, {String fmt = '0.00', bool bold = false}) {
        final cell = attSheet.getRangeByIndex(rowIdx, col);
        cell.setNumber(val);
        cell.numberFormat = fmt;
        cell.rowHeight = 22;
        cell.cellStyle
          ..backColor = bg
          ..fontColor = '#0F172A'
          ..fontName = 'Calibri'
          ..fontSize = 10.5
          ..bold = bold
          ..hAlign = xlsio.HAlignType.center
          ..vAlign = xlsio.VAlignType.center;
        _applyBorder(cell.cellStyle);
      }

      styleNum(1, (i + 1).toDouble(), fmt: '0');
      styleText(2, dateStr);
      styleText(3, dayName);
      styleText(4, r.userName ?? 'موظف', align: xlsio.HAlignType.right);
      styleText(5, r.projectName ?? '—', align: xlsio.HAlignType.right);
      styleText(6, r.siteName ?? '—', align: xlsio.HAlignType.right);
      styleText(7, checkIn);
      styleText(8, checkOut);
      styleNum(9, r.regularHours);
      styleNum(10, r.overtimeHours);
      styleNum(11, r.workingHours, bold: true);

      // Status pill color
      final stLower = r.status.trim().toLowerCase();
      final stBg =
          stLower == 'present'
              ? '#DCFCE7'
              : (stLower == 'late'
                  ? '#FEF3C7'
                  : (stLower == 'absent' ? '#FEE2E2' : '#E0F2FE'));
      final stFg =
          stLower == 'present'
              ? '#166534'
              : (stLower == 'late'
                  ? '#92400E'
                  : (stLower == 'absent' ? '#991B1B' : '#075985'));
      styleText(12, statusAr, cellBg: stBg, cellFg: stFg, bold: true);
      styleText(13, r.notes ?? '', align: xlsio.HAlignType.right);
    }

    // Totals Footer Row for Attendance
    final attTotalRow = attStartRow + records.length;
    final attTotalRange = attSheet.getRangeByIndex(attTotalRow, 1, attTotalRow, attColCount);
    attTotalRange.rowHeight = 26;
    for (var c = 1; c <= attColCount; c++) {
      final cell = attSheet.getRangeByIndex(attTotalRow, c);
      cell.cellStyle
        ..backColor = '#E0F2FE'
        ..fontColor = '#0C4A6E'
        ..fontName = 'Calibri'
        ..fontSize = 11
        ..bold = true
        ..hAlign = xlsio.HAlignType.center
        ..vAlign = xlsio.VAlignType.center;
      _applyBorder(cell.cellStyle, color: '#0284C7');
    }
    attSheet.getRangeByIndex(attTotalRow, 1, attTotalRow, 2).merge();
    attSheet.getRangeByIndex(attTotalRow, 1).setText('الإجمالي (${records.length} يوم)');
    if (records.isNotEmpty) {
      final lastDataRow = attTotalRow - 1;
      attSheet.getRangeByIndex(attTotalRow, 9)
        ..setFormula('=SUM(I$attStartRow:I$lastDataRow)')
        ..numberFormat = '0.00';
      attSheet.getRangeByIndex(attTotalRow, 10)
        ..setFormula('=SUM(J$attStartRow:J$lastDataRow)')
        ..numberFormat = '0.00';
      attSheet.getRangeByIndex(attTotalRow, 11)
        ..setFormula('=SUM(K$attStartRow:K$lastDataRow)')
        ..numberFormat = '0.00';
    } else {
      attSheet.getRangeByIndex(attTotalRow, 9)..setNumber(0)..numberFormat = '0.00';
      attSheet.getRangeByIndex(attTotalRow, 10)..setNumber(0)..numberFormat = '0.00';
      attSheet.getRangeByIndex(attTotalRow, 11)..setNumber(0)..numberFormat = '0.00';
    }

    // =========================================================================
    // WORKSHEET 3: طلبات الأوفرتايم (Overtime Requests)
    // =========================================================================
    final otSheet = workbook.worksheets.addWithName('طلبات الأوفرتايم');
    const otColCount = 10;
    _applyBanner(
      otSheet,
      otColCount,
      'سجل طلبات العمل الإضافي (Overtime Requests) — MTI Engineering Solution',
      'الفترة: $periodLabel   |   تاريخ التصدير: $exportedAt',
    );

    final otHeaders = [
      '#',
      'التاريخ',
      'اسم الموظف',
      'المشروع',
      'الموقع',
      'ساعات الإضافي',
      'حالة الاعتماد',
      'سعر الساعة',
      'الإجمالي المالي',
      'السبب / الملاحظات',
    ];
    final otWidths = [42, 95, 155, 155, 140, 96, 130, 90, 105, 220];
    for (var c = 0; c < otColCount; c++) {
      otSheet.setColumnWidthInPixels(c + 1, otWidths[c]);
      final hCell = otSheet.getRangeByIndex(4, c + 1);
      hCell.setText(otHeaders[c]);
      hCell.rowHeight = 28;
      hCell.cellStyle
        ..backColor = '#312E81'
        ..fontColor = '#FFFFFF'
        ..fontName = 'Calibri'
        ..fontSize = 10.5
        ..bold = true
        ..wrapText = true
        ..hAlign = xlsio.HAlignType.center
        ..vAlign = xlsio.VAlignType.center;
      _applyBorder(hCell.cellStyle, color: '#312E81');
    }

    const otStartRow = 5;
    for (var i = 0; i < overtimeRequests.length; i++) {
      final ot = overtimeRequests[i];
      final rowIdx = otStartRow + i;
      final bg = i.isEven ? '#FFFFFF' : '#F8FAFC';

      final dt = DateTime.tryParse(ot['date']?.toString() ?? '');
      final dateStr =
          dt != null
              ? '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}'
              : (ot['date']?.toString().split('T').first ?? '—');
      final empName =
          ot['employeeName']?.toString() ??
          ot['userName']?.toString() ??
          'موظف';
      final hours =
          ((ot['overtimeHours'] ?? ot['hours']) as num?)?.toDouble() ?? 0.0;
      final statusRaw = ot['status']?.toString() ?? '';
      final statusLower = statusRaw.trim().toLowerCase();
      final rate = (ot['hourlyRate'] as num?)?.toDouble();
      final totalAmt = (ot['totalAmount'] as num?)?.toDouble();

      void styleOtText(
        int col,
        String val, {
        xlsio.HAlignType align = xlsio.HAlignType.center,
        String? cellBg,
        String? cellFg,
        bool bold = false,
      }) {
        final cell = otSheet.getRangeByIndex(rowIdx, col);
        cell.setText(val);
        cell.rowHeight = 22;
        cell.cellStyle
          ..backColor = cellBg ?? bg
          ..fontColor = cellFg ?? '#0F172A'
          ..fontName = 'Calibri'
          ..fontSize = 10.5
          ..bold = bold
          ..hAlign = align
          ..vAlign = xlsio.VAlignType.center;
        _applyBorder(cell.cellStyle);
      }

      void styleOtNum(int col, double val, {String fmt = '0.00', bool bold = false}) {
        final cell = otSheet.getRangeByIndex(rowIdx, col);
        cell.setNumber(val);
        cell.numberFormat = fmt;
        cell.rowHeight = 22;
        cell.cellStyle
          ..backColor = bg
          ..fontColor = '#0F172A'
          ..fontName = 'Calibri'
          ..fontSize = 10.5
          ..bold = bold
          ..hAlign = xlsio.HAlignType.center
          ..vAlign = xlsio.VAlignType.center;
        _applyBorder(cell.cellStyle);
      }

      styleOtNum(1, (i + 1).toDouble(), fmt: '0');
      styleOtText(2, dateStr);
      styleOtText(3, empName, align: xlsio.HAlignType.right);
      styleOtText(4, ot['projectName']?.toString() ?? '—', align: xlsio.HAlignType.right);
      styleOtText(5, ot['siteName']?.toString() ?? '—', align: xlsio.HAlignType.right);
      styleOtNum(6, hours, bold: true);

      final isApproved = statusLower == 'approved' || statusLower == 'processed';
      final isRejected = statusLower == 'rejected';
      final stBg = isApproved ? '#DCFCE7' : (isRejected ? '#FEE2E2' : '#FEF3C7');
      final stFg = isApproved ? '#166534' : (isRejected ? '#991B1B' : '#92400E');
      styleOtText(
        7,
        _arabicOvertimeStatus(statusRaw),
        cellBg: stBg,
        cellFg: stFg,
        bold: true,
      );

      if (rate != null) {
        styleOtNum(8, rate);
      } else {
        styleOtText(8, '—');
      }
      if (totalAmt != null) {
        styleOtNum(9, totalAmt, bold: true);
      } else {
        styleOtText(9, '—');
      }
      styleOtText(10, ot['reason']?.toString() ?? '', align: xlsio.HAlignType.right);
    }

    // Totals Footer Row for Overtime
    final otTotalRow = otStartRow + overtimeRequests.length;
    final otTotalRange = otSheet.getRangeByIndex(otTotalRow, 1, otTotalRow, otColCount);
    otTotalRange.rowHeight = 26;
    for (var c = 1; c <= otColCount; c++) {
      final cell = otSheet.getRangeByIndex(otTotalRow, c);
      cell.cellStyle
        ..backColor = '#EEF2FF'
        ..fontColor = '#312E81'
        ..fontName = 'Calibri'
        ..fontSize = 11
        ..bold = true
        ..hAlign = xlsio.HAlignType.center
        ..vAlign = xlsio.VAlignType.center;
      _applyBorder(cell.cellStyle, color: '#6366F1');
    }
    otSheet.getRangeByIndex(otTotalRow, 1, otTotalRow, 2).merge();
    otSheet.getRangeByIndex(otTotalRow, 1).setText('الإجمالي (${overtimeRequests.length} طلب)');
    if (overtimeRequests.isNotEmpty) {
      final lastOtRow = otTotalRow - 1;
      otSheet.getRangeByIndex(otTotalRow, 6)
        ..setFormula('=SUM(F$otStartRow:F$lastOtRow)')
        ..numberFormat = '0.00';
      otSheet.getRangeByIndex(otTotalRow, 9)
        ..setFormula('=SUM(I$otStartRow:I$lastOtRow)')
        ..numberFormat = '0.00';
    } else {
      otSheet.getRangeByIndex(otTotalRow, 6)..setNumber(0)..numberFormat = '0.00';
      otSheet.getRangeByIndex(otTotalRow, 9)..setNumber(0)..numberFormat = '0.00';
    }

    final bytes = Uint8List.fromList(workbook.saveAsStream());
    workbook.dispose();

    return AttendanceExcelExportData(
      xlsxBytes: bytes,
      periodLabel: periodLabel,
      exportedAt: exportedAt,
      daysCount: records.length,
      totalRegularHours: totalRegularHours,
      totalAttendanceOvertime: totalAttendanceOvertime,
      totalWorkedHours: totalWorkedHours,
      overtimeRequestsCount: overtimeRequests.length,
      approvedOvertimeHours: approvedOvertimeHours,
      pendingOvertimeHours: pendingOvertimeHours,
      approvedOvertimeAmount: approvedOvertimeAmount,
      grandTotalOvertime: grandTotalOvertime,
    );
  }
}
