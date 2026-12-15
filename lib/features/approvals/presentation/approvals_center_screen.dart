import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/home_widget_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/fullscreen_image_viewer.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../daily_reports/data/daily_report_model.dart';
import '../../daily_reports/logic/daily_reports_cubit.dart';

class ApprovalsCenterScreen extends StatefulWidget {
  const ApprovalsCenterScreen({super.key});

  @override
  State<ApprovalsCenterScreen> createState() => _ApprovalsCenterScreenState();
}

class _ApprovalsCenterScreenState extends State<ApprovalsCenterScreen>
    with TickerProviderStateMixin {
  TabController? _tabController;
  TabController get _tabs =>
      _tabController ??= TabController(length: 4, vsync: this);

  final DioClient _dio = DioClient();

  bool _isLoadingExtras = false;
  List<Map<String, dynamic>> _pendingDocs = [];
  List<Map<String, dynamic>> _overtimeItems = [];
  List<Map<String, dynamic>> _expenseItems = [];
  String? _busyItemId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshAll());
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _extractList(dynamic data) {
    List raw = [];
    if (data is List) {
      raw = data;
    } else if (data is Map) {
      if (data['data'] is List) {
        raw = data['data'] as List;
      } else if (data['items'] is List) {
        raw = data['items'] as List;
      } else if (data['data'] is Map && data['data']['items'] is List) {
        raw = data['data']['items'] as List;
      }
    }
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  String _extractError(DioException e, String fallback) {
    final d = e.response?.data;
    if (d is Map && d['message'] != null && d['message'].toString().isNotEmpty) {
      return d['message'].toString();
    }
    if (e.response?.statusCode == 403) {
      return 'ليس لديك صلاحية تنفيذ هذا الاعتماد.';
    }
    return fallback;
  }

  Future<void> _refreshAll() async {
    if (!mounted) return;
    setState(() => _isLoadingExtras = true);

    await Future.wait([
      context.read<DailyReportsCubit>().loadReports(),
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.documents);
          if (res.statusCode == 200) {
            final all = _extractList(res.data);
            _pendingDocs =
                all.where((d) {
                  final st = (d['status'] ?? '').toString().toLowerCase();
                  return st == 'submitted' || st == 'underreview';
                }).toList();
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.overtime);
          if (res.statusCode == 200) {
            final all = _extractList(res.data);
            _overtimeItems =
                all.where((o) {
                  final st = (o['status'] ?? '').toString().toLowerCase();
                  return st != 'rejected' && st != 'processed';
                }).toList();
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.expenses);
          if (res.statusCode == 200) {
            final all = _extractList(res.data);
            _expenseItems =
                all.where((x) {
                  final st = (x['status'] ?? '').toString().toLowerCase();
                  return st == 'submitted' ||
                      st == 'pending' ||
                      st == 'underreview' ||
                      st == 'approved';
                }).toList();
          }
        } catch (_) {}
      }(),
    ]);

    if (mounted) {
      setState(() => _isLoadingExtras = false);
      final repState = context.read<DailyReportsCubit>().state;
      final pendingReportsCount =
          repState is DailyReportsLoaded
              ? repState.reports
                  .where((r) => r.status.toLowerCase() == 'submitted')
                  .length
              : 0;
      HomeWidgetService.syncApprovals(
        reports: pendingReportsCount,
        documents: _pendingDocs.length,
        overtime: _overtimeItems.length,
        expenses: _expenseItems.length,
      );
    }
  }

  Future<String?> _askReasonDialog({
    required String title,
    required String label,
    required String confirmText,
    required Color confirmColor,
    required bool requiredReason,
  }) async {
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<String>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Text(
              title,
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.w800,
                fontSize: 15.5,
                color: AppColors.textPrimary,
              ),
            ),
            content: Form(
              key: formKey,
              child: TextFormField(
                controller: ctrl,
                maxLines: 3,
                validator:
                    requiredReason
                        ? (v) =>
                            (v == null || v.trim().isEmpty)
                                ? 'يرجى كتابة السبب والملاحظات'
                                : null
                        : null,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  labelText: label,
                  labelStyle: GoogleFonts.cairo(fontSize: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  'إلغاء',
                  style: GoogleFonts.cairo(color: AppColors.textSecondary),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: confirmColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;
                  Navigator.pop(ctx, ctrl.text.trim());
                },
                child: Text(
                  confirmText,
                  style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
    );
    ctrl.dispose();
    return result;
  }

  void _showSnack(String msg, Color bg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.cairo(fontWeight: FontWeight.w600)),
        backgroundColor: bg,
      ),
    );
  }

  // ===========================================================================
  // Actions
  // ===========================================================================
  Future<void> _reviewReport(DailyReportModel report, String status) async {
    final needsReason = status == 'Reviewed' || status == 'Rejected';
    final reason = await _askReasonDialog(
      title:
          status == 'Approved'
              ? 'اعتماد التقرير اليومي'
              : status == 'Reviewed'
              ? 'طلب تعديل من المهندس'
              : 'رفض التقرير اليومي',
      label:
          status == 'Approved'
              ? 'ملاحظات الاعتماد (اختياري)'
              : 'السبب والملاحظات المطلوبة *',
      confirmText:
          status == 'Approved'
              ? 'اعتماد'
              : status == 'Reviewed'
              ? 'إرسال طلب التعديل'
              : 'رفض',
      confirmColor:
          status == 'Approved'
              ? AppColors.emerald
              : status == 'Reviewed'
              ? AppColors.amber
              : AppColors.accent,
      requiredReason: needsReason,
    );
    if (reason == null || !mounted) return;

    setState(() => _busyItemId = report.id);
    final cubit = context.read<DailyReportsCubit>();
    final ok = await cubit.reviewReport(report.id, status, notes: reason);
    if (mounted) setState(() => _busyItemId = null);
    if (ok) {
      _showSnack(
        status == 'Approved'
            ? 'تم اعتماد التقرير بنجاح'
            : status == 'Reviewed'
            ? 'تم إرسال طلب التعديل للمهندس بنجاح'
            : 'تم رفض التقرير بنجاح',
        status == 'Rejected' ? AppColors.accent : AppColors.emerald,
      );
    } else {
      _showSnack(
        cubit.lastError ?? 'تعذر تنفيذ المراجعة على الخادم.',
        AppColors.accent,
      );
    }
  }

  Future<void> _reviewDocument(Map<String, dynamic> doc, String status) async {
    final docId = doc['id']?.toString() ?? '';
    if (docId.isEmpty) return;
    final needsReason = status == 'CorrectionRequested' || status == 'Rejected';
    final reason = await _askReasonDialog(
      title:
          status == 'Approved'
              ? 'اعتماد المستند نهائياً'
              : status == 'CorrectionRequested'
              ? 'طلب تعديل على المستند'
              : 'رفض المستند',
      label:
          status == 'Approved'
              ? 'ملاحظات الاعتماد (اختياري)'
              : 'سبب طلب التعديل / الرفض *',
      confirmText:
          status == 'Approved'
              ? 'اعتماد'
              : status == 'CorrectionRequested'
              ? 'طلب تعديل'
              : 'رفض',
      confirmColor:
          status == 'Approved'
              ? AppColors.emerald
              : status == 'CorrectionRequested'
              ? AppColors.amber
              : AppColors.accent,
      requiredReason: needsReason,
    );
    if (reason == null || !mounted) return;

    setState(() => _busyItemId = docId);
    try {
      await _dio.dio.post(
        '${ApiConstants.documents}/$docId/review',
        data: {'status': status, 'reason': reason.isEmpty ? null : reason},
      );
      _showSnack(
        status == 'Approved'
            ? 'تم اعتماد المستند بنجاح'
            : status == 'CorrectionRequested'
            ? 'تم إرسال طلب تعديل المستند لصاحبه'
            : 'تم رفض المستند',
        status == 'Rejected' ? AppColors.accent : AppColors.emerald,
      );
      await _refreshAll();
    } on DioException catch (e) {
      _showSnack(_extractError(e, 'تعذر مراجعة المستند.'), AppColors.accent);
    } finally {
      if (mounted) setState(() => _busyItemId = null);
    }
  }

  Future<void> _reviewOvertime(
    Map<String, dynamic> item, {
    required bool approve,
  }) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final stage = (item['currentWorkflowStage'] ?? 'SiteManager').toString();
    final comments = await _askReasonDialog(
      title: approve ? 'اعتماد مرحلة الأوفر تايم ($stage)' : 'رفض طلب الأوفر تايم',
      label: approve ? 'ملاحظات (اختياري)' : 'سبب الرفض *',
      confirmText: approve ? 'اعتماد' : 'رفض',
      confirmColor: approve ? AppColors.emerald : AppColors.accent,
      requiredReason: !approve,
    );
    if (comments == null || !mounted) return;

    setState(() => _busyItemId = id);
    try {
      await _dio.dio.post(
        '${ApiConstants.overtime}/$id/stage-review',
        data: {
          'stage': stage,
          'approved': approve,
          'comments': comments.isEmpty ? null : comments,
        },
      );
      _showSnack(
        approve ? 'تم اعتماد المرحلة بنجاح' : 'تم رفض طلب الأوفر تايم',
        approve ? AppColors.emerald : AppColors.accent,
      );
      await _refreshAll();
    } on DioException catch (e) {
      _showSnack(_extractError(e, 'تعذر مراجعة طلب الأوفر تايم.'), AppColors.accent);
    } finally {
      if (mounted) setState(() => _busyItemId = null);
    }
  }

  Future<void> _processOvertime(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;
    setState(() => _busyItemId = id);
    try {
      await _dio.dio.post(
        '${ApiConstants.overtime}/$id/process',
        data: {'notes': 'تمت المعالجة المالية والصرف'},
      );
      _showSnack('تم تسجيل صرف الأوفر تايم بنجاح', AppColors.emerald);
      await _refreshAll();
    } on DioException catch (e) {
      _showSnack(_extractError(e, 'تعذر معالجة طلب الأوفر تايم.'), AppColors.accent);
    } finally {
      if (mounted) setState(() => _busyItemId = null);
    }
  }

  Future<void> _reviewExpense(Map<String, dynamic> exp, String status) async {
    final id = exp['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final notes = await _askReasonDialog(
      title: status == 'Approved' ? 'اعتماد المصروف' : 'رفض المصروف',
      label: status == 'Approved' ? 'ملاحظات (اختياري)' : 'سبب الرفض *',
      confirmText: status == 'Approved' ? 'اعتماد' : 'رفض',
      confirmColor: status == 'Approved' ? AppColors.emerald : AppColors.accent,
      requiredReason: status == 'Rejected',
    );
    if (notes == null || !mounted) return;

    setState(() => _busyItemId = id);
    try {
      await _dio.dio.post(
        '${ApiConstants.expenses}/$id/review',
        data: {'status': status, 'notes': notes.isEmpty ? null : notes},
      );
      _showSnack(
        status == 'Approved' ? 'تم اعتماد المصروف بنجاح' : 'تم رفض المصروف',
        status == 'Approved' ? AppColors.emerald : AppColors.accent,
      );
      await _refreshAll();
    } on DioException catch (e) {
      _showSnack(_extractError(e, 'تعذر مراجعة المصروف.'), AppColors.accent);
    } finally {
      if (mounted) setState(() => _busyItemId = null);
    }
  }

  Future<void> _payExpense(Map<String, dynamic> exp) async {
    final id = exp['id']?.toString() ?? '';
    if (id.isEmpty) return;
    setState(() => _busyItemId = id);
    try {
      await _dio.dio.post('${ApiConstants.expenses}/$id/pay', data: {});
      _showSnack('تم تسجيل صرف المصروف بنجاح', AppColors.emerald);
      await _refreshAll();
    } on DioException catch (e) {
      _showSnack(_extractError(e, 'تعذر تسجيل صرف المصروف.'), AppColors.accent);
    } finally {
      if (mounted) setState(() => _busyItemId = null);
    }
  }

  Future<void> _openReceipt(Map<String, dynamic> exp) async {
    final receiptUrl = exp['receiptUrl']?.toString().trim() ?? '';
    final mediaId = exp['receiptMediaFileId']?.toString().trim() ?? '';
    final url =
        receiptUrl.isNotEmpty
            ? (receiptUrl.startsWith('http')
                ? receiptUrl
                : '${ApiConstants.baseUrl}$receiptUrl')
            : (mediaId.isNotEmpty ? ApiConstants.mediaDownload(mediaId) : '');
    if (url.isEmpty) {
      _showSnack('لا يوجد ملف إيصال مرفق لهذا المصروف.', AppColors.amber);
      return;
    }
    final lower = url.toLowerCase();
    if (lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        mediaId.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (_) => FullScreenImageViewer(
                imageUrl: url,
                title: 'إيصال المصروف',
              ),
        ),
      );
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      _showSnack('تعذر فتح ملف الإيصال.', AppColors.accent);
    }
  }

  // ===========================================================================
  // Build
  // ===========================================================================
  @override
  Widget build(BuildContext context) {
    final reportsState = context.watch<DailyReportsCubit>().state;
    final allReports =
        reportsState is DailyReportsLoaded
            ? reportsState.reports
            : <DailyReportModel>[];
    final pendingReports =
        allReports.where((r) => r.status.toLowerCase() == 'submitted').toList();

    return Theme(
      data: AppTheme.currentTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 60,
          leadingWidth: 54,
          titleSpacing: 4,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: IconThemeData(color: AppColors.textPrimary),
          leading: const MtiBackButton(tooltip: 'العودة للرئيسية'),
          title: const MtiAppBarTitle('مركز الاعتمادات الموحّد'),
          actions: [
            Center(
              child: MtiHeaderIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'تحديث',
                onPressed: _refreshAll,
              ),
            ),
            const SizedBox(width: 6),
            const HelpAppBarAction(topicId: 'approvals_overview'),
            const SizedBox(width: 10),
          ],
          bottom: MtiPillTabBar(
            controller: _tabs,
            items: [
              MtiPillTabItem(
                icon: Icons.description_outlined,
                label: 'التقارير (${pendingReports.length})',
              ),
              MtiPillTabItem(
                icon: Icons.folder_copy_outlined,
                label: 'المستندات (${_pendingDocs.length})',
              ),
              MtiPillTabItem(
                icon: Icons.more_time_rounded,
                label: 'الأوفر تايم (${_overtimeItems.length})',
              ),
              MtiPillTabItem(
                icon: Icons.receipt_long_outlined,
                label: 'المصروفات (${_expenseItems.length})',
              ),
            ],
          ),
        ),
        body: CorporateGlassBackground(
          child: TabBarView(
            controller: _tabs,
            children: [
              _buildReportsTab(pendingReports),
              _buildDocumentsTab(),
              _buildOvertimeTab(),
              _buildExpensesTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportsTab(List<DailyReportModel> pendingReports) {
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: _refreshAll,
      child:
          pendingReports.isEmpty
              ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 40),
                  MtiEmptyState(
                    icon: Icons.verified_rounded,
                    title: 'لا توجد تقارير بانتظار الاعتماد',
                    subtitle: 'جميع التقارير اليومية المرسلة تمت مراجعتها.',
                  ),
                ],
              )
              : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                itemCount: pendingReports.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final r = pendingReports[index];
                  final isBusy = _busyItemId == r.id;
                  return Container(
                    decoration: appleGlassCard(radius: 18),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                r.siteName ?? r.projectName ?? 'تقرير موقع يومي',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            MtiStatusBadge(
                              label: 'بانتظار الاعتماد',
                              color: AppColors.amber,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${r.createdByName ?? 'مهندس الموقع'} • ${r.reportDate.split('T').first}',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if ((r.workCompleted ?? '').isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            r.workCompleted!,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 12.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed:
                                    isBusy
                                        ? null
                                        : () => _reviewReport(r, 'Approved'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.emerald,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                ),
                                icon: const Icon(Icons.check_rounded, size: 16),
                                label: Text(
                                  'اعتماد',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed:
                                    isBusy
                                        ? null
                                        : () => _reviewReport(r, 'Reviewed'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.amber,
                                  side: BorderSide(color: AppColors.amber),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                ),
                                icon: const Icon(Icons.edit_note_rounded, size: 16),
                                label: Text(
                                  'طلب تعديل',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'رفض',
                              onPressed:
                                  isBusy
                                      ? null
                                      : () => _reviewReport(r, 'Rejected'),
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.roseSoft,
                                foregroundColor: AppColors.accent,
                              ),
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
    );
  }

  Widget _buildDocumentsTab() {
    if (_isLoadingExtras && _pendingDocs.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: _refreshAll,
      child:
          _pendingDocs.isEmpty
              ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 40),
                  MtiEmptyState(
                    icon: Icons.folder_copy_outlined,
                    title: 'لا توجد مستندات بانتظار الاعتماد',
                    subtitle: 'جميع المستندات المرفوعة تمت مراجعتها.',
                  ),
                ],
              )
              : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                itemCount: _pendingDocs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final d = _pendingDocs[index];
                  final id = d['id']?.toString() ?? '';
                  final isBusy = _busyItemId == id;
                  final title = (d['title'] ?? 'مستند').toString();
                  final project = (d['projectName'] ?? 'مشروع').toString();
                  final uploader = (d['uploadedByName'] ?? '').toString();
                  final docNum = (d['documentNumber'] ?? '').toString();

                  return Container(
                    decoration: appleGlassCard(radius: 18),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            MtiStatusBadge(
                              label: 'بانتظار الاعتماد',
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$project${docNum.isNotEmpty ? ' • $docNum' : ''}${uploader.isNotEmpty ? ' • بواسطة: $uploader' : ''}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed:
                                    isBusy
                                        ? null
                                        : () => _reviewDocument(d, 'Approved'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.emerald,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                ),
                                icon: const Icon(Icons.check_rounded, size: 16),
                                label: Text(
                                  'اعتماد',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed:
                                    isBusy
                                        ? null
                                        : () => _reviewDocument(
                                          d,
                                          'CorrectionRequested',
                                        ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.amber,
                                  side: BorderSide(color: AppColors.amber),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                ),
                                icon: const Icon(Icons.edit_note_rounded, size: 16),
                                label: Text(
                                  'طلب تعديل',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'رفض',
                              onPressed:
                                  isBusy
                                      ? null
                                      : () => _reviewDocument(d, 'Rejected'),
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.roseSoft,
                                foregroundColor: AppColors.accent,
                              ),
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
    );
  }

  Widget _buildOvertimeTab() {
    if (_isLoadingExtras && _overtimeItems.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    final user = context.watch<AuthCubit>().currentUser;
    final canProcess =
        user != null &&
        (user.isAdmin ||
            user.isGeneralManager ||
            user.isAccounting ||
            user.hasPermission('Overtime.Process'));

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: _refreshAll,
      child:
          _overtimeItems.isEmpty
              ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 40),
                  MtiEmptyState(
                    icon: Icons.more_time_rounded,
                    title: 'لا توجد طلبات أوفر تايم معلقة',
                    subtitle: 'جميع طلبات العمل الإضافي تمت مراجعتها أو صرفها.',
                  ),
                ],
              )
              : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                itemCount: _overtimeItems.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final o = _overtimeItems[index];
                  final id = o['id']?.toString() ?? '';
                  final isBusy = _busyItemId == id;
                  final empName =
                      (o['userName'] ?? o['employeeName'] ?? 'موظف').toString();
                  final project = (o['projectName'] ?? 'مشروع').toString();
                  final hours = (o['hours'] ?? o['requestedHours'] ?? 0).toString();
                  final reason = (o['reason'] ?? o['description'] ?? '').toString();
                  final status = (o['status'] ?? 'Submitted').toString();
                  final stage = (o['currentWorkflowStage'] ?? 'SiteManager').toString();
                  final isApproved = status.toLowerCase() == 'approved';

                  return Container(
                    decoration: appleGlassCard(radius: 18),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '$empName ($hours ساعة)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            MtiStatusBadge(
                              label: isApproved ? 'معتمد (بانتظار الصرف)' : 'مرحلة: $stage',
                              color: isApproved ? AppColors.emerald : AppColors.amber,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          project,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (reason.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            reason,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 12.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        if (isApproved && canProcess)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed:
                                  isBusy ? null : () => _processOvertime(o),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                              ),
                              icon: const Icon(Icons.payments_outlined, size: 17),
                              label: Text(
                                'تسجيل المعالجة والصرف',
                                style: GoogleFonts.cairo(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          )
                        else if (!isApproved)
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed:
                                      isBusy
                                          ? null
                                          : () => _reviewOvertime(
                                            o,
                                            approve: true,
                                          ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.emerald,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                  ),
                                  icon: const Icon(Icons.check_rounded, size: 16),
                                  label: Text(
                                    'اعتماد المرحلة',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed:
                                      isBusy
                                          ? null
                                          : () => _reviewOvertime(
                                            o,
                                            approve: false,
                                          ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.accent,
                                    side: BorderSide(color: AppColors.accent),
                                  ),
                                  icon: const Icon(Icons.close_rounded, size: 16),
                                  label: Text(
                                    'رفض',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                },
              ),
    );
  }

  Widget _buildExpensesTab() {
    if (_isLoadingExtras && _expenseItems.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: _refreshAll,
      child:
          _expenseItems.isEmpty
              ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 40),
                  MtiEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'لا توجد مصروفات معلقة',
                    subtitle: 'جميع سندات المصروفات تمت مراجعتها وصرفها.',
                  ),
                ],
              )
              : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                itemCount: _expenseItems.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final x = _expenseItems[index];
                  final id = x['id']?.toString() ?? '';
                  final isBusy = _busyItemId == id;
                  final title =
                      (x['title'] ?? x['description'] ?? 'مصروف موقع').toString();
                  final project = (x['projectName'] ?? 'مشروع').toString();
                  final total =
                      (x['total'] != null &&
                              (double.tryParse(x['total'].toString()) ?? 0) > 0)
                          ? x['total']
                          : (x['amount'] ?? 0);
                  final status = (x['status'] ?? 'Submitted').toString();
                  final isApproved = status.toLowerCase() == 'approved';
                  final hasReceipt =
                      (x['receiptMediaFileId']?.toString().isNotEmpty ?? false) ||
                      (x['receiptUrl']?.toString().isNotEmpty ?? false);

                  return Container(
                    decoration: appleGlassCard(radius: 18),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            MtiStatusBadge(
                              label: isApproved ? 'معتمد (للصرف)' : 'قيد المراجعة',
                              color: isApproved ? AppColors.emerald : AppColors.amber,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '$project • $total ج.م',
                                style: GoogleFonts.cairo(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryText,
                                ),
                              ),
                            ),
                            if (hasReceipt)
                              TextButton.icon(
                                onPressed: () => _openReceipt(x),
                                icon: Icon(
                                  Icons.receipt_outlined,
                                  size: 16,
                                  color: AppColors.primaryText,
                                ),
                                label: Text(
                                  'عرض الإيصال',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (isApproved)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: isBusy ? null : () => _payExpense(x),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                              ),
                              icon: const Icon(Icons.payments_outlined, size: 17),
                              label: Text(
                                'تسجيل الصرف (Paid)',
                                style: GoogleFonts.cairo(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          )
                        else if (() {
                          final me = context.read<AuthCubit>().currentUser;
                          final subId =
                              (x['submittedByUserId'] ?? x['createdBy'])
                                  ?.toString()
                                  .toLowerCase() ??
                              '';
                          return me != null &&
                              !me.isGeneralManager &&
                              subId.isNotEmpty &&
                              subId == me.id.toLowerCase();
                        }())
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.amberSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'لا يمكنك مراجعة مصروف قدمته بنفسك — بانتظار المدير العام أو محاسب آخر.',
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.amber,
                              ),
                            ),
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed:
                                      isBusy
                                          ? null
                                          : () => _reviewExpense(x, 'Approved'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.emerald,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                  ),
                                  icon: const Icon(Icons.check_rounded, size: 16),
                                  label: Text(
                                    'اعتماد',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed:
                                      isBusy
                                          ? null
                                          : () => _reviewExpense(x, 'Rejected'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.accent,
                                    side: BorderSide(color: AppColors.accent),
                                  ),
                                  icon: const Icon(Icons.close_rounded, size: 16),
                                  label: Text(
                                    'رفض',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                },
              ),
    );
  }
}
