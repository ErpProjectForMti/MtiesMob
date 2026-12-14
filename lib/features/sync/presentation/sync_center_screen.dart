import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/network/signalr_service.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../data/offline_sync_models.dart';
import '../data/offline_sync_service.dart';

class SyncCenterScreen extends StatefulWidget {
  const SyncCenterScreen({super.key});

  @override
  State<SyncCenterScreen> createState() => _SyncCenterScreenState();
}

class _SyncCenterScreenState extends State<SyncCenterScreen> {
  final OfflineSyncService _syncService = OfflineSyncService();
  bool _isSyncing = false;
  List<OfflineAttendanceSyncItem> _pendingAttendance = [];
  List<OfflineDailyReportSyncItem> _pendingReports = [];
  List<OfflineExpenseSyncItem> _pendingExpenses = [];
  int _lastSyncedCount = 0;
  List<String> _syncErrors = [];

  @override
  void initState() {
    super.initState();
    _loadQueueData();
  }

  Future<void> _loadQueueData() async {
    final att = await _syncService.getPendingAttendance();
    final rep = await _syncService.getPendingDailyReports();
    final exp = await _syncService.getPendingExpenses();

    if (mounted) {
      setState(() {
        _pendingAttendance = att;
        _pendingReports = rep;
        _pendingExpenses = exp;
      });
    }
  }

  Future<void> _triggerBatchSync() async {
    setState(() => _isSyncing = true);
    final res = await _syncService.syncOfflineBatch();
    await _loadQueueData();

    if (mounted) {
      setState(() {
        _isSyncing = false;
        if (res != null) {
          _lastSyncedCount = res.syncedItemIds.length;
          _syncErrors = res.errors;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res != null && res.success
                ? 'تمت مزامنة ${res.syncedItemIds.length} عنصر بنجاح مع السيرفر 📡'
                : (res?.errors.isNotEmpty ?? false)
                ? 'اكتملت المزامنة مع وجود بعض الملاحظات: ${res?.errors.first}'
                : 'فشلت المزامنة. يرجى التحقق من اتصال الإنترنت.',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor:
              res != null && res.success ? AppColors.emerald : AppColors.rose,
        ),
      );
    }
  }

  Future<void> _triggerReconciliation() async {
    setState(() => _isSyncing = true);
    final res = await _syncService.reconnectionSync();
    await _loadQueueData();

    if (mounted) {
      setState(() => _isSyncing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res != null
                ? 'تمت مصالحة التغييرات مع السيرفر بنجاح (${res.projectChanges.length} مشروع محدث) 🔄'
                : 'تعذر الاتصال بالسيرفر للمصالحة.',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: res != null ? AppColors.emerald : AppColors.rose,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSignalROnline = SignalRService().isConnected;
    final totalPending =
        _pendingAttendance.length +
        _pendingReports.length +
        _pendingExpenses.length;

    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 64,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: const IconThemeData(color: AppColors.textPrimary),
          title: Text(
            'مركز المزامنة (Sync)',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 19,
              color: AppColors.textPrimary,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث الطابور',
              icon: const Icon(Icons.refresh_rounded, color: AppColors.textPrimary),
              onPressed: _isSyncing ? null : _loadQueueData,
            ),
            const HelpAppBarAction(topicId: 'sync_center_overview'),
            const SizedBox(width: 10),
          ],
        ),
        bottomNavigationBar: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.88),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.95)),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F172A),
                    side: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.sync_problem_rounded, size: 18),
                  label: Text(
                    'المصالحة الفورية',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: _isSyncing ? null : _triggerReconciliation,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon:
                      _isSyncing
                          ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : const Icon(Icons.cloud_upload_rounded, size: 18),
                  label: Text(
                    _isSyncing
                        ? 'جاري المزامنة...'
                        : 'مزامنة الطابور الآن ($totalPending)',
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed:
                      (_isSyncing || totalPending == 0)
                          ? null
                          : _triggerBatchSync,
                ),
              ),
            ],
          ),
        ),
        body: CorporateGlassBackground(
          child: RefreshIndicator(
            color: AppColors.royalBlue,
            backgroundColor: Colors.white,
            onRefresh: _loadQueueData,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status Header Banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (isSignalROnline
                              ? AppColors.emerald
                              : AppColors.rose)
                          .withValues(alpha: 0.35),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSignalROnline
                            ? Icons.cloud_done_rounded
                            : Icons.cloud_off_rounded,
                        color:
                            isSignalROnline
                                ? AppColors.emerald
                                : AppColors.rose,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isSignalROnline
                                  ? 'متصل بالسيرفر والشبكة اللحظية (SignalR Live)'
                                  : 'وضع عدم الاتصال (Offline Mode Active)',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color:
                                    isSignalROnline
                                        ? AppColors.emerald
                                        : AppColors.rose,
                              ),
                            ),
                            Text(
                              isSignalROnline
                                  ? 'يتم إرسال واستقبال كافة الأحداث فورياً والمزامنة التراكمية جاهزة.'
                                  : 'العمليات الميدانية تحفظ محلياً في الطابور وسيتم رفعها تلقائياً فور عودة الإنترنت.',
                              style: GoogleFonts.cairo(
                                fontSize: 10,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 16),

            // Sync Matrix Cards (Pending, Uploading, Failed, Synced)
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 420) {
                  return Column(
                    children: [
                      Row(
                        children: [
                          _buildMetricCard(
                            'قيد الانتظار (Pending)',
                            '$totalPending',
                            Icons.pending_actions_rounded,
                            AppColors.secondary,
                          ),
                          const SizedBox(width: 8),
                          _buildMetricCard(
                            'جاري المزامنة',
                            _isSyncing ? 'نشط' : '0',
                            Icons.sync_rounded,
                            AppColors.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildMetricCard(
                            'فشلت (Failed)',
                            '${_syncErrors.length}',
                            Icons.error_outline_rounded,
                            _syncErrors.isNotEmpty
                                ? AppColors.rose
                                : Colors.grey,
                          ),
                          const SizedBox(width: 8),
                          _buildMetricCard(
                            'تمت بنجاح (Synced)',
                            '$_lastSyncedCount',
                            Icons.check_circle_outline_rounded,
                            AppColors.emerald,
                          ),
                        ],
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    _buildMetricCard(
                      'قيد الانتظار (Pending)',
                      '$totalPending',
                      Icons.pending_actions_rounded,
                      AppColors.secondary,
                    ),
                    const SizedBox(width: 8),
                    _buildMetricCard(
                      'جاري المزامنة',
                      _isSyncing ? 'نشط' : '0',
                      Icons.sync_rounded,
                      AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    _buildMetricCard(
                      'فشلت (Failed)',
                      '${_syncErrors.length}',
                      Icons.error_outline_rounded,
                      _syncErrors.isNotEmpty ? AppColors.rose : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    _buildMetricCard(
                      'تمت بنجاح (Synced)',
                      '$_lastSyncedCount',
                      Icons.check_circle_outline_rounded,
                      AppColors.emerald,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // Queue Breakdown: Daily Reports
            _buildSectionHeader(
              'التقارير الميدانية المعلقة',
              _pendingReports.length,
              Icons.assignment_rounded,
            ),
            const SizedBox(height: 8),
            if (_pendingReports.isEmpty)
              _buildEmptyQueueMessage('لا توجد تقارير يومية معلقة في الطابور')
            else
              ..._pendingReports.map(
                (r) => _buildQueueItemCard(
                  title: 'تقرير: ${r.workType}',
                  subtitle:
                      'تاريخ: ${r.reportDate.split("T").first} • ${r.workingHours} ساعات • عمال: ${r.workersCount}',
                  icon: Icons.assignment_outlined,
                  badge: r.workStatus,
                  color: AppColors.primary,
                ),
              ),
            const SizedBox(height: 20),

            // Queue Breakdown: Attendance
            _buildSectionHeader(
              'سجلات الحضور المعلقة',
              _pendingAttendance.length,
              Icons.fingerprint_rounded,
            ),
            const SizedBox(height: 8),
            if (_pendingAttendance.isEmpty)
              _buildEmptyQueueMessage('لا توجد بصمات حضور أو انصراف معلقة')
            else
              ..._pendingAttendance.map(
                (a) => _buildQueueItemCard(
                  title:
                      a.punchType == 'CheckIn'
                          ? 'تسجيل حضور ميداني'
                          : 'تسجيل انصراف ميداني',
                  subtitle:
                      'الوقت: ${a.punchTime.split(".").first} • ملاحظة: ${a.notes ?? "لا يوجد"}',
                  icon: Icons.fingerprint_rounded,
                  badge: a.punchType,
                  color:
                      a.punchType == 'CheckIn'
                          ? AppColors.emerald
                          : AppColors.rose,
                ),
              ),
            const SizedBox(height: 20),

            // Queue Breakdown: Expenses
            _buildSectionHeader(
              'سندات المصروفات المعلقة',
              _pendingExpenses.length,
              Icons.receipt_long_rounded,
            ),
            const SizedBox(height: 8),
            if (_pendingExpenses.isEmpty)
              _buildEmptyQueueMessage('لا توجد سندات أو فواتير معلقة')
            else
              ..._pendingExpenses.map(
                (e) => _buildQueueItemCard(
                  title: e.title,
                  subtitle:
                      'القيمة: ${e.amount} ${e.currency} • التصنيف: ${e.category}',
                  icon: Icons.receipt_rounded,
                  badge: '${e.amount} ${e.currency}',
                  color: AppColors.emerald,
                ),
              ),
          ],
        ),
      ),
    ),
    ),
  ),
);
  }

  Widget _buildMetricCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 9,
                color: const Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, int count, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.royalBlue),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color:
                count > 0
                    ? AppColors.royalBlue.withValues(alpha: 0.12)
                    : Colors.white.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color:
                  count > 0
                      ? AppColors.royalBlue.withValues(alpha: 0.25)
                      : Colors.white.withValues(alpha: 0.9),
            ),
          ),
          child: Text(
            '$count',
            style: GoogleFonts.cairo(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: count > 0 ? AppColors.royalBlue : const Color(0xFF64748B),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyQueueMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
      ),
      child: Center(
        child: Text(
          message,
          style: GoogleFonts.cairo(fontSize: 11, color: const Color(0xFF64748B)),
        ),
      ),
    );
  }

  Widget _buildQueueItemCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required String badge,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color, size: 18),
        ),
        title: Text(
          title,
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: const Color(0xFF0F172A),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.cairo(
            fontSize: 10,
            color: const Color(0xFF64748B),
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Text(
            badge,
            style: GoogleFonts.cairo(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}
