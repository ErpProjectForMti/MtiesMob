import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../home/presentation/main_navigation_screen.dart';

class AnalyticsReportsScreen extends StatefulWidget {
  const AnalyticsReportsScreen({super.key});

  @override
  State<AnalyticsReportsScreen> createState() => _AnalyticsReportsScreenState();
}

class _AnalyticsReportsScreenState extends State<AnalyticsReportsScreen>
    with TickerProviderStateMixin {
  TabController? _tabController;
  TabController get _tabs =>
      _tabController ??= TabController(length: 3, vsync: this);
  final DioClient _dio = DioClient();

  bool _isLoading = true;
  String? _errorMessage;

  // Live backend stats
  bool _isAdminStats = false;
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _projectWorkloads = [];
  List<Map<String, dynamic>> _userWorkloads = [];
  List<Map<String, dynamic>> _activities = [];

  // Export filters & state
  String? _selectedProjectId; // null => all authorized projects
  String _exportFormat = 'csv'; // 'csv' | 'xlsx'
  String? _exportingEntity;

  static List<_ExportReportDef> _exportReports = [
    _ExportReportDef(
      entityType: 'Projects',
      title: 'تقرير ملخص المشاريع',
      subtitle: 'الأكواد، العملاء، الحالة، نسب الإنجاز، وتواريخ التنفيذ',
      icon: Icons.business_center_outlined,
      color: AppColors.primary,
    ),
    _ExportReportDef(
      entityType: 'Sites',
      title: 'تقرير المواقع الميدانية',
      subtitle: 'بيانات المواقع، العناوين، المشاريع التابعة، وحالة التشغيل',
      icon: Icons.location_on_outlined,
      color: AppColors.emerald,
    ),
    _ExportReportDef(
      entityType: 'Tasks',
      title: 'تقرير إنجاز المهام',
      subtitle: 'حالة المهام، الأولويات، المسؤولين، ومواعيد التسليم',
      icon: Icons.task_alt_rounded,
      color: AppColors.primary,
    ),
    _ExportReportDef(
      entityType: 'ProjectData',
      title: 'سجل بيانات ومستخلصات المشاريع',
      subtitle: 'السجلات المرفوعة، حالة الاعتماد، الإصدارات، والمُرسِل',
      icon: Icons.fact_check_outlined,
      color: AppColors.amber,
    ),
    _ExportReportDef(
      entityType: 'Documents',
      title: 'جرد المستندات والاعتمادات',
      subtitle: 'أرقام المستندات، الأنواع، المشاريع، وحالة المراجعة',
      icon: Icons.description_outlined,
      color: AppColors.primary,
    ),
    _ExportReportDef(
      entityType: 'Assets',
      title: 'جرد الأصول والمعدات',
      subtitle: 'كود الأصل، التصنيف، الرقم التسلسلي، والموقع المُسند إليه',
      icon: Icons.precision_manufacturing_outlined,
      color: AppColors.emerald,
    ),
    _ExportReportDef(
      entityType: 'Invoices',
      title: 'تقرير الفواتير والمستحقات',
      subtitle: 'أرقام الفواتير، القيمة، الضريبة، الإجمالي، وتواريخ السداد',
      icon: Icons.receipt_long_outlined,
      color: AppColors.accent,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAnalyticsData();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _extractMapList(dynamic data) {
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

  Map<String, dynamic> _extractMap(dynamic data) {
    if (data is Map) {
      if (data['data'] is Map) {
        return Map<String, dynamic>.from(data['data'] as Map);
      }
      return Map<String, dynamic>.from(data);
    }
    return {};
  }

  int _toInt(dynamic value) => int.tryParse((value ?? 0).toString()) ?? 0;

  double _toDouble(dynamic value) =>
      double.tryParse((value ?? 0).toString()) ?? 0.0;

  Future<void> _loadAnalyticsData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    int statsFailure = 0;

    await Future.wait([
      // 1. Load company-wide admin stats, falling back gracefully to engineer stats
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.reportsDashboardStats);
          if (res.statusCode == 200) {
            _stats = _extractMap(res.data);
            _isAdminStats = true;
            return;
          }
        } catch (_) {}
        try {
          final res = await _dio.dio.get(ApiConstants.reportsEngineerStats);
          if (res.statusCode == 200) {
            _stats = _extractMap(res.data);
            _isAdminStats = false;
            return;
          }
        } catch (_) {
          statsFailure++;
        }
      }(),
      // 2. Authorized Projects
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.projects);
          if (res.statusCode == 200) {
            _projects = _extractMapList(res.data);
          }
        } catch (_) {}
      }(),
      // 3. Project Workloads
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.orgWorkloadProjects);
          if (res.statusCode == 200) {
            _projectWorkloads = _extractMapList(res.data);
          }
        } catch (_) {}
      }(),
      // 4. Engineer Productivity
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.orgWorkloadUsers);
          if (res.statusCode == 200) {
            _userWorkloads = _extractMapList(res.data);
          }
        } catch (_) {}
      }(),
      // 5. Recent Activity Timeline
      () async {
        try {
          final res = await _dio.dio.get(
            ApiConstants.activityTimeline,
            queryParameters: {
              'pageSize': 25,
              if (_selectedProjectId != null) 'projectId': _selectedProjectId,
            },
          );
          if (res.statusCode == 200) {
            _activities = _extractMapList(res.data);
          }
        } catch (_) {}
      }(),
    ]);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (statsFailure > 0 && _projects.isEmpty && _projectWorkloads.isEmpty) {
        _errorMessage = 'تعذر تحميل بيانات التقارير والتحليلات من الخادم.';
      }
    });
  }

  Future<void> _exportReport(String entityType, String arabicTitle) async {
    if (_exportingEntity != null) return;
    setState(() => _exportingEntity = entityType);

    try {
      final res = await _dio.dio.get<List<int>>(
        ApiConstants.reportsExport,
        queryParameters: {
          'entityType': entityType,
          'format': _exportFormat,
          if (_selectedProjectId != null) 'projectId': _selectedProjectId,
        },
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 45),
        ),
      );

      final rawBytes = res.data ?? <int>[];
      if (rawBytes.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'لا توجد بيانات متاحة لتصدير "$arabicTitle".',
              style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
            ),
            backgroundColor: AppColors.amber,
          ),
        );
        return;
      }

      // Prepend UTF-8 BOM if missing so Microsoft Excel renders Arabic cleanly
      final hasBom =
          rawBytes.length >= 3 &&
          rawBytes[0] == 0xEF &&
          rawBytes[1] == 0xBB &&
          rawBytes[2] == 0xBF;
      final finalBytes =
          hasBom ? rawBytes : <int>[0xEF, 0xBB, 0xBF, ...rawBytes];

      final dir = await getApplicationDocumentsDirectory();
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final ext = _exportFormat == 'xlsx' ? 'xls' : 'csv';
      final filePath = '${dir.path}/MTI_${entityType}_$stamp.$ext';
      final file = File(filePath);
      await file.writeAsBytes(finalBytes, flush: true);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم تصدير "$arabicTitle" بنجاح — جاري فتح الملف...',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
      await OpenFilex.open(filePath);
    } on DioException catch (e) {
      String msg = 'تعذر تصدير التقرير من الخادم.';
      if (e.response?.statusCode == 403) {
        msg = 'ليس لديك صلاحية تصدير التقارير (Reports.Export).';
      } else if (e.response?.statusCode == 400) {
        msg = 'تعذر تجهيز هذا النوع من التقارير حالياً.';
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg,
            style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.accent,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'حدث خطأ أثناء حفظ أو فتح ملف التقرير.',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.accent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exportingEntity = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
          toolbarHeight: 64,
          leadingWidth: 66,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: IconThemeData(color: AppColors.textPrimary),
          leading: Center(
            child: MtiHeaderIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'العودة للرئيسية',
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  MainNavigationScreen.onSwitchTab?.call(0);
                }
              },
            ),
          ),
          title: Text(
            'التقارير والتحليلات (BI)',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 19,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            Center(
              child: MtiHeaderIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'تحديث المؤشرات',
                onPressed: _loadAnalyticsData,
              ),
            ),
            const SizedBox(width: 8),
            const HelpAppBarAction(topicId: 'analytics_overview'),
            const SizedBox(width: 10),
          ],
          bottom: MtiPillTabBar(
            controller: _tabs,
            items: const [
              MtiPillTabItem(
                icon: Icons.analytics_outlined,
                label: 'لوحة المؤشرات',
              ),
              MtiPillTabItem(
                icon: Icons.file_download_outlined,
                label: 'تصدير التقارير',
              ),
              MtiPillTabItem(
                icon: Icons.history_rounded,
                label: 'سجل النشاط',
              ),
            ],
          ),
        ),
        body: CorporateGlassBackground(
          child:
              _isLoading
                  ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                  : _errorMessage != null
                  ? MtiErrorState(
                    message: _errorMessage!,
                    onRetry: _loadAnalyticsData,
                  )
                  : TabBarView(
                    controller: _tabs,
                    children: [
                      RefreshIndicator(
                        color: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        onRefresh: _loadAnalyticsData,
                        child: _buildKpiDashboardTab(),
                      ),
                      RefreshIndicator(
                        color: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        onRefresh: _loadAnalyticsData,
                        child: _buildExportReportsTab(),
                      ),
                      RefreshIndicator(
                        color: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        onRefresh: _loadAnalyticsData,
                        child: _buildActivityTab(),
                      ),
                    ],
                  ),
        ),
      ),
    );
  }

  Widget _buildKpiDashboardTab() {
    final activeProjects =
        _isAdminStats
            ? _toInt(_stats['activeProjects'])
            : _toInt(_stats['projectsCount']);
    final totalProjects =
        _isAdminStats
            ? _toInt(_stats['totalProjects'])
            : (_projects.isNotEmpty
                ? _projects.length
                : _toInt(_stats['projectsCount']));
    final openTasks =
        _isAdminStats
            ? _toInt(_stats['openTasks'])
            : _toInt(_stats['pendingTasksCount']);
    final completedTasks =
        _isAdminStats
            ? _toInt(_stats['completedTasks'])
            : _toInt(_stats['completedTasksCount']);
    final overdueTasks =
        _isAdminStats
            ? _toInt(_stats['overdueTasks'])
            : _toInt(_stats['overdueTasksCount']);
    final totalTasks = openTasks + completedTasks;
    final completionRate =
        totalTasks > 0 ? ((completedTasks / totalTasks) * 100) : 0.0;

    final pendingApprovals =
        _isAdminStats
            ? _toInt(_stats['pendingApprovals'])
            : _toInt(_stats['pendingDataCount']);
    final pendingDocs =
        _isAdminStats
            ? _toInt(_stats['pendingDocuments'])
            : _toInt(_stats['pendingDocumentsCount']);
    final openIssues =
        _isAdminStats
            ? _toInt(_stats['openIssues'])
            : _toInt(_stats['openIssuesCount']);
    final criticalOrSites =
        _isAdminStats
            ? _toInt(_stats['criticalRisks'])
            : _toInt(_stats['sitesCount']);

    // Top 5 engineers sorted by completed tasks descending
    final topEngineers = List<Map<String, dynamic>>.from(_userWorkloads)
      ..sort(
        (a, b) =>
            _toInt(b['completedTasksCount']).compareTo(
              _toInt(a['completedTasksCount']),
            ),
      );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // Live scope indicator
        Row(
          children: [
            Expanded(
              child: Text(
                _isAdminStats
                    ? 'ملخص الأداء المؤسسي الشامل'
                    : 'ملخص الأداء الميداني لنطاقك',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            MtiStatusBadge(
              label: _isAdminStats ? 'بيانات حية (إدارة عليا)' : 'بيانات حية',
              color: AppColors.emerald,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 2x2 Primary KPI Grid
        Row(
          children: [
            Expanded(
              child: _buildKpiTile(
                title: 'المشاريع النشطة',
                value: '$activeProjects',
                subtitle: 'من إجمالي $totalProjects مشروع',
                icon: Icons.business_center_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildKpiTile(
                title: 'نسبة إنجاز المهام',
                value: '${completionRate.toStringAsFixed(1)}%',
                subtitle: '$completedTasks مكتملة من $totalTasks',
                icon: Icons.speed_rounded,
                color: AppColors.emerald,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildKpiTile(
                title: 'المهام المفتوحة',
                value: '$openTasks',
                subtitle: 'قيد التنفيذ والمتابعة',
                icon: Icons.pending_actions_rounded,
                color: AppColors.amber,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildKpiTile(
                title: 'المهام المتأخرة',
                value: '$overdueTasks',
                subtitle: overdueTasks > 0 ? 'تحتاج تدخل عاجل' : 'لا يوجد تأخير',
                icon: Icons.warning_amber_rounded,
                color: overdueTasks > 0 ? AppColors.accent : AppColors.emerald,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Operational Health Strip
        Container(
          padding: const EdgeInsets.all(14),
          decoration: appleGlassCard(radius: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'مؤشرات الحوكمة والمخاطر التشغيلية',
                style: GoogleFonts.cairo(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildMiniHealthStat(
                      'اعتمادات معلقة',
                      pendingApprovals,
                      AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMiniHealthStat(
                      'مستندات معلقة',
                      pendingDocs,
                      AppColors.amber,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMiniHealthStat(
                      'مشاكل مفتوحة',
                      openIssues,
                      AppColors.accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMiniHealthStat(
                      _isAdminStats ? 'مخاطر حرجة' : 'مواقع نشطة',
                      criticalOrSites,
                      _isAdminStats ? AppColors.accent : AppColors.emerald,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Real Projects Progress Section
        Container(
          padding: const EdgeInsets.all(16),
          decoration: appleGlassCard(radius: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'نسب الإنجاز الفعلية حسب المشروع (${_projectWorkloads.isNotEmpty ? _projectWorkloads.length : _projects.length})',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.show_chart_rounded,
                    color: AppColors.primaryText,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_projectWorkloads.isEmpty && _projects.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'لا توجد مشاريع متاحة للعرض حالياً.',
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else if (_projectWorkloads.isNotEmpty)
                ..._projectWorkloads.take(8).map((p) {
                  final name = (p['projectName'] ?? 'مشروع').toString();
                  final code = (p['projectCode'] ?? '').toString();
                  final total = _toInt(p['totalTasksCount']);
                  final completed = _toInt(p['completedTasksCount']);
                  final overdue = _toInt(p['overdueTasksCount']);
                  final ratio =
                      total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;
                  final pct = (ratio * 100).round();
                  final barColor =
                      overdue > 0
                          ? AppColors.accent
                          : (ratio >= 0.75
                              ? AppColors.emerald
                              : AppColors.primary);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _buildProjectProgressBar(
                      title: code.isNotEmpty ? '$name ($code)' : name,
                      subtitle:
                          'مكتمل $completed من $total مهمة${overdue > 0 ? ' • متأخر: $overdue' : ''}',
                      progress: ratio,
                      percentLabel: '$pct%',
                      color: barColor,
                    ),
                  );
                })
              else
                ..._projects.take(8).map((p) {
                  final name = (p['name'] ?? 'مشروع').toString();
                  final code = (p['code'] ?? '').toString();
                  final pctVal = _toDouble(
                    p['progressPercentage'] ?? p['progress'] ?? 0,
                  );
                  final ratio = (pctVal / 100.0).clamp(0.0, 1.0);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _buildProjectProgressBar(
                      title: code.isNotEmpty ? '$name ($code)' : name,
                      subtitle: (p['clientName'] ?? 'مشروع نشط').toString(),
                      progress: ratio,
                      percentLabel: '${pctVal.round()}%',
                      color:
                          ratio >= 0.75 ? AppColors.emerald : AppColors.primary,
                    ),
                  );
                }),
            ],
          ),
        ),

        if (topEngineers.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: appleGlassCard(radius: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'إنتاجية الفريق (الأعلى إنجازاً للمهام)',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.leaderboard_rounded,
                      color: AppColors.emerald,
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...topEngineers.take(5).map((u) {
                  final name = (u['userName'] ?? 'مهندس').toString();
                  final completed = _toInt(u['completedTasksCount']);
                  final open = _toInt(u['openTasksCount']);
                  final overdue = _toInt(u['overdueTasksCount']);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardEdge),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: AppColors.primarySoft,
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'M',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        MtiStatusBadge(
                          label: '$completed مكتمل',
                          color: AppColors.emerald,
                        ),
                        const SizedBox(width: 4),
                        MtiStatusBadge(
                          label: '$open مفتوح',
                          color:
                              overdue > 0
                                  ? AppColors.accent
                                  : AppColors.primary,
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildExportReportsTab() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // Filter & Format Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: appleGlassCard(radius: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إعدادات التصدير الرسمية (CSV / Excel)',
                style: GoogleFonts.cairo(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _selectedProjectId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'تصفية حسب المشروع (اختياري)',
                  labelStyle: GoogleFonts.cairo(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.cardBorder),
                  ),
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      'جميع المشاريع المتاحة',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  ..._projects.map((p) {
                    final id = p['id']?.toString();
                    final name = (p['name'] ?? 'مشروع').toString();
                    final code = (p['code'] ?? '').toString();
                    return DropdownMenuItem<String?>(
                      value: id,
                      child: Text(
                        code.isNotEmpty ? '$name ($code)' : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    );
                  }),
                ],
                onChanged: (val) {
                  setState(() => _selectedProjectId = val);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildFormatChip(
                      label: 'ملف CSV (قياسي)',
                      selected: _exportFormat == 'csv',
                      onTap: () => setState(() => _exportFormat = 'csv'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildFormatChip(
                      label: 'ملف Excel (.xls)',
                      selected: _exportFormat == 'xlsx',
                      onTap: () => setState(() => _exportFormat = 'xlsx'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Text(
          'التقارير الجاهزة للتصدير (${_exportReports.length}):',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),

        ..._exportReports.map((report) {
          final isBusy = _exportingEntity == report.entityType;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: appleGlassCard(radius: 18),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: report.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(report.icon, color: report.color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          report.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed:
                        _exportingEntity != null
                            ? null
                            : () => _exportReport(
                              report.entityType,
                              report.title,
                            ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child:
                        isBusy
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.download_rounded,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'تصدير',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildActivityTab() {
    if (_activities.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: const [
          SizedBox(height: 40),
          MtiEmptyState(
            icon: Icons.history_rounded,
            title: 'لا توجد أنشطة حديثة',
            subtitle: 'سيظهر هنا سجل العمليات والتحديثات الحية على مشاريعك ومواقعك.',
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      itemCount: _activities.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = _activities[index];
        final action = (item['action'] ?? 'إجراء').toString();
        final entityType = (item['entityType'] ?? '').toString();
        final userName =
            (item['userName'] ?? item['userEmail'] ?? 'مستخدم النظام')
                .toString();
        final projectName = item['projectName']?.toString();
        final siteName = item['siteName']?.toString();
        final createdAtRaw = item['createdAt']?.toString();
        String timeLabel = '';
        if (createdAtRaw != null) {
          final dt = DateTime.tryParse(createdAtRaw)?.toLocal();
          if (dt != null) {
            timeLabel = DateFormat('yyyy/MM/dd - hh:mm a', 'ar').format(dt);
          }
        }

        return Container(
          decoration: appleGlassCard(radius: 16),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.bolt_rounded,
                  color: AppColors.primaryText,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$action${entityType.isNotEmpty ? ' • $entityType' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (projectName != null || siteName != null) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (projectName != null)
                            MtiStatusBadge(
                              label: projectName,
                              color: AppColors.primary,
                            ),
                          if (siteName != null)
                            MtiStatusBadge(
                              label: siteName,
                              color: AppColors.emerald,
                            ),
                        ],
                      ),
                    ],
                    if (timeLabel.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        timeLabel,
                        style: GoogleFonts.cairo(
                          fontSize: 10.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFormatChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.chipActive : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.chipActive : AppColors.cardBorder,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.cairo(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildKpiTile({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: appleGlassCard(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const Spacer(),
              Text(
                value,
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniHealthStat(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardEdge),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: GoogleFonts.outfit(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectProgressBar({
    required String title,
    required String subtitle,
    required double progress,
    required String percentLabel,
    required Color color,
  }) {
    return Column(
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
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              percentLabel,
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.cairo(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: AppColors.cardEdge,
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 7,
          ),
        ),
      ],
    );
  }
}

class _ExportReportDef {
  final String entityType;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _ExportReportDef({
    required this.entityType,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}
