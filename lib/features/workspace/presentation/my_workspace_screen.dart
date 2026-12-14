import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../accounting/presentation/widgets/add_expense_sheet.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../home/presentation/main_navigation_screen.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'dart:async';
import '../../../core/utils/date_helper.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../daily_reports/data/daily_report_model.dart';
import '../../daily_reports/logic/daily_reports_cubit.dart';
import '../../projects/data/project_model.dart';
import '../../projects/logic/projects_cubit.dart';
import '../../tasks/data/task_model.dart';
import '../../tasks/logic/tasks_cubit.dart';
import '../../tasks/presentation/widgets/update_task_dialog.dart';
import '../../projects/presentation/project_details_screen.dart';
import '../../../core/widgets/media_attachment_thumbnail.dart';

class MyWorkspaceScreen extends StatefulWidget {
  const MyWorkspaceScreen({super.key});

  @override
  State<MyWorkspaceScreen> createState() => _MyWorkspaceScreenState();
}

class _MyWorkspaceScreenState extends State<MyWorkspaceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final DioClient _dio = DioClient();
  Map<String, dynamic>? _activeWorkSession;
  List<Map<String, dynamic>> _recentSessions = [];
  List<Map<String, dynamic>> _myOvertimeRequests = [];
  Timer? _sessionTimer;
  int _sessionElapsedSeconds = 0;
  bool _isLoadingSession = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    context.read<TasksCubit>().loadTasks();
    context.read<ProjectsCubit>().loadProjects();
    context.read<DailyReportsCubit>().loadReports();
    _checkActiveSession();
    _loadWorkSessions();
    _loadMyOvertimeRequests();
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _checkActiveSession() async {
    setState(() => _isLoadingSession = true);
    try {
      final res = await _dio.dio.get(ApiConstants.workSessionsActive);
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data is Map ? (res.data['data'] ?? res.data) : null;
        if (d != null && d['id'] != null) {
          _activeWorkSession = d as Map<String, dynamic>;
          final startTime =
              DateTime.tryParse(d['startTime']?.toString() ?? '') ??
              DateTime.now();
          _sessionElapsedSeconds =
              DateTime.now().difference(startTime).inSeconds;
          _startSessionTimer();
        } else {
          _activeWorkSession = null;
          _sessionTimer?.cancel();
        }
      }
    } catch (_) {
      // Mock session for preview if server doesn't respond
    }
    if (mounted) setState(() => _isLoadingSession = false);
  }

  Future<void> _loadWorkSessions() async {
    try {
      final userId = context.read<AuthCubit>().currentUser?.id ?? '';
      final res = await _dio.dio.get(
        ApiConstants.workSessions,
        queryParameters: userId.isNotEmpty ? {'userId': userId} : null,
      );
      if (res.statusCode == 200 && res.data != null) {
        final raw = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
        if (raw is List && mounted) {
          setState(() {
            _recentSessions =
                raw
                    .whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList();
          });
        }
      }
    } catch (_) {
      // Non-fatal: history sheet will retry on open
    }
  }

  String _formatDurationHours(double hrs) {
    if (hrs <= 0) return '0 د';
    if (hrs < 1.0) {
      final mins = (hrs * 60).round();
      return '$mins د (${hrs.toStringAsFixed(2)} س)';
    }
    return '${hrs.toStringAsFixed(2)} س';
  }

  Future<void> _loadMyOvertimeRequests() async {
    try {
      final res = await _dio.dio.get(ApiConstants.overtime);
      if (res.statusCode == 200 && res.data != null) {
        final raw = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
        if (raw is List && mounted) {
          setState(() {
            _myOvertimeRequests =
                raw
                    .whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList();
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _showOvertimeHistorySheet() async {
    await _loadMyOvertimeRequests();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder:
              (_, scrollCtrl) => Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.more_time_rounded,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'طلبات العمل الإضافي (${_myOvertimeRequests.length})',
                            style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    Expanded(
                      child:
                          _myOvertimeRequests.isEmpty
                              ? Center(
                                child: Text(
                                  'لا توجد طلبات عمل إضافي مسجلة حتى الآن',
                                  style: GoogleFonts.cairo(
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              )
                              : ListView.separated(
                                controller: scrollCtrl,
                                itemCount: _myOvertimeRequests.length,
                                separatorBuilder:
                                    (_, __) => const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final r = _myOvertimeRequests[i];
                                  final hrs =
                                      ((r['hours'] ?? r['overtimeHours'] ?? 0)
                                              as num)
                                          .toDouble();
                                  final status =
                                      r['status']?.toString() ?? 'Pending';
                                  final proj =
                                      r['projectName']?.toString() ??
                                      'مشروع ميداني';
                                  final site = r['siteName']?.toString() ?? '—';
                                  final reason =
                                      r['reason']?.toString() ?? '';
                                  return Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                proj,
                                                style: GoogleFonts.cairo(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text(
                                              '${hrs.toStringAsFixed(1)} ساعة',
                                              style: GoogleFonts.outfit(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                                color: AppColors.secondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'الموقع: $site | التاريخ: ${DateHelper.formatArabic(r['date']?.toString())} | الحالة: $status',
                                          style: GoogleFonts.cairo(
                                            fontSize: 11,
                                            color: const Color(0xFF64748B),
                                          ),
                                        ),
                                        if (reason.isNotEmpty)
                                          Text(
                                            'السبب: $reason',
                                            style: GoogleFonts.cairo(
                                              fontSize: 11,
                                              color: const Color(0xFF475569),
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                    ),
                  ],
                ),
              ),
        );
      },
    );
  }

  Future<void> _showSessionHistorySheet() async {
    await _loadWorkSessions();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final totalHrs = _recentSessions.fold<double>(
          0,
          (sum, s) => sum + ((s['totalHours'] as num?)?.toDouble() ?? 0),
        );
        final overtimeHrs = _recentSessions.fold<double>(
          0,
          (sum, s) => sum + ((s['overtimeHours'] as num?)?.toDouble() ?? 0),
        );
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder:
              (_, scrollCtrl) => Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.history_rounded,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'سجل جلسات العمل الميدانية (${_recentSessions.length})',
                            style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.15),
                        ),
                      ),
                      child: Text(
                        'إجمالي الساعات المسجلة: ${_formatDurationHours(totalHrs)} | الإضافي: ${_formatDurationHours(overtimeHrs)}\nتُحسب الجلسة بخصم دقائق الراحة من مدة التواجد، وما يزيد عن الدوام الأساسي يُسجل كساعات إضافية.',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: const Color(0xFF475569),
                        ),
                      ),
                    ),
                    Expanded(
                      child:
                          _recentSessions.isEmpty
                              ? Center(
                                child: Text(
                                  'لا توجد جلسات عمل مسجلة حتى الآن',
                                  style: GoogleFonts.cairo(
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              )
                              : ListView.separated(
                                controller: scrollCtrl,
                                itemCount: _recentSessions.length,
                                separatorBuilder:
                                    (_, __) => const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final s = _recentSessions[i];
                                  final regVal =
                                      (s['regularHours'] as num?)?.toDouble() ??
                                      0;
                                  final otVal =
                                      (s['overtimeHours'] as num?)
                                          ?.toDouble() ??
                                      0;
                                  final totVal =
                                      (s['totalHours'] as num?)?.toDouble() ??
                                      0;
                                  final reg = _formatDurationHours(regVal);
                                  final ot = _formatDurationHours(otVal);
                                  final tot = _formatDurationHours(totVal);
                                  final brk = s['breakMinutes'] ?? 0;
                                  return Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                s['projectName']?.toString() ??
                                                    'مشروع ميداني',
                                                style: GoogleFonts.cairo(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text(
                                              tot,
                                              style: GoogleFonts.outfit(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                                color: AppColors.emerald,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'الموقع: ${s['siteName'] ?? '—'} | التاريخ: ${DateHelper.formatArabic(s['date']?.toString())}',
                                          style: GoogleFonts.cairo(
                                            fontSize: 11,
                                            color: const Color(0xFF64748B),
                                          ),
                                        ),
                                        Text(
                                          'أساسي: $reg | إضافي: $ot | راحة: $brk د | الحالة: ${s['status'] ?? '—'}',
                                          style: GoogleFonts.cairo(
                                            fontSize: 11,
                                            color: const Color(0xFF475569),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                    ),
                  ],
                ),
              ),
        );
      },
    );
  }

  void _startSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _sessionElapsedSeconds++);
    });
  }

  String _formatSessionTime() {
    final h = _sessionElapsedSeconds ~/ 3600;
    final m = (_sessionElapsedSeconds % 3600) ~/ 60;
    final s = _sessionElapsedSeconds % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<List<SiteModel>> _fetchProjectSites(
    String projectId,
    List<SiteModel> cachedSites,
  ) async {
    final cached = cachedSites.where((s) => s.projectId == projectId).toList();
    if (cached.isNotEmpty) return cached;
    try {
      final res = await _dio.dio.get(
        '${ApiConstants.projects}/$projectId/sites',
      );
      if (res.statusCode == 200) {
        final raw = res.data;
        final List list =
            raw is List
                ? raw
                : (raw is Map && raw['data'] is List
                    ? raw['data'] as List
                    : (raw is Map &&
                            raw['data'] is Map &&
                            raw['data']['items'] is List
                        ? raw['data']['items'] as List
                        : const []));
        return list
            .whereType<Map>()
            .map((e) => SiteModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      debugPrint(
        '[MyWorkspace] _fetchProjectSites($projectId) error: $e',
      );
    }
    return const [];
  }

  Future<void> _startSessionDialog() async {
    final projectsState = context.read<ProjectsCubit>().state;
    final projects =
        projectsState is ProjectsLoaded
            ? projectsState.projects
            : <ProjectModel>[];
    final allSites =
        projectsState is ProjectsLoaded ? projectsState.sites : <SiteModel>[];
    String? selectedProject = projects.isNotEmpty ? projects.first.id : null;
    var currentSites =
        selectedProject != null
            ? await _fetchProjectSites(selectedProject, allSites)
            : <SiteModel>[];
    if (!mounted) return;
    String? selectedSite =
        currentSites.isNotEmpty ? currentSites.first.id : null;
    bool loadingSites = false;
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                ),
                title: Row(
                  children: [
                    const Icon(
                      Icons.play_circle_fill_rounded,
                      color: AppColors.emerald,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'بدء جلسة عمل ميدانية (ERP)',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'اختر المشروع والموقع الميداني للبدء في احتساب ساعات العمل الفعلي:',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (projects.isNotEmpty)
                        DropdownButtonFormField<String>(
                          value: selectedProject,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'المشروع',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                          ),
                          items:
                              projects
                                  .map(
                                    (p) => DropdownMenuItem(
                                      value: p.id,
                                      child: Text(
                                        p.name,
                                        style: GoogleFonts.cairo(fontSize: 12),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (val) async {
                            setDialogState(() {
                              selectedProject = val;
                              selectedSite = null;
                              currentSites = const [];
                              loadingSites = val != null;
                            });
                            if (val != null) {
                              final fetched = await _fetchProjectSites(
                                val,
                                allSites,
                              );
                              if (!ctx.mounted) return;
                              setDialogState(() {
                                currentSites = fetched;
                                selectedSite =
                                    fetched.isNotEmpty
                                        ? fetched.first.id
                                        : null;
                                loadingSites = false;
                              });
                            }
                          },
                        ),
                      const SizedBox(height: 12),
                      if (loadingSites)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        )
                      else if (currentSites.isNotEmpty)
                        DropdownButtonFormField<String>(
                          value: selectedSite,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'الموقع الميداني',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                          ),
                          items:
                              currentSites
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s.id,
                                      child: Text(
                                        s.name,
                                        style: GoogleFonts.cairo(fontSize: 12),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                          onChanged:
                              (val) => setDialogState(() => selectedSite = val),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.amber.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            'لا توجد مواقع مضافة لهذا المشروع بعد. أضف موقعاً من تفاصيل المشروع أو اختر مشروعاً آخر.',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: const Color(0xFF92400E),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: notesController,
                        decoration: InputDecoration(
                          labelText: 'ملاحظة البدء (اختياري)',
                          hintText: 'e.g. تركيب كبائن السيرفرات',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text('إلغاء', style: GoogleFonts.cairo()),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                    ),
                    onPressed:
                        loadingSites
                            ? null
                            : () async {
                              final messenger = ScaffoldMessenger.of(
                                this.context,
                              );
                              if (selectedProject == null ||
                                  selectedSite == null) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'يجب اختيار المشروع والموقع الميداني أولاً لبدء الجلسة.',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor: AppColors.rose,
                                  ),
                                );
                                return;
                              }
                              Navigator.pop(ctx);
                              try {
                                final res = await _dio.dio.post(
                                  ApiConstants.workSessionsStart,
                                  data: {
                                    'projectId': selectedProject,
                                    'siteId': selectedSite,
                                    'notes': notesController.text.trim(),
                                  },
                                );
                                if (res.statusCode == 200 ||
                                    res.statusCode == 201) {
                                  final d =
                                      (res.data is Map &&
                                              res.data['data'] is Map)
                                          ? Map<String, dynamic>.from(
                                            res.data['data'] as Map,
                                          )
                                          : (res.data is Map
                                              ? Map<String, dynamic>.from(
                                                res.data as Map,
                                              )
                                              : <String, dynamic>{});
                                  String projectName = 'الموقع العام';
                                  if (projects.isNotEmpty) {
                                    final matched = projects.where(
                                      (p) => p.id == selectedProject,
                                    );
                                    projectName =
                                        matched.isNotEmpty
                                            ? matched.first.name
                                            : projects.first.name;
                                  }
                                  if (mounted) {
                                    setState(() {
                                      _activeWorkSession = {
                                        ...d,
                                        'startTime':
                                            d['startTime'] ??
                                            DateTime.now().toIso8601String(),
                                        'projectName':
                                            d['projectName'] ?? projectName,
                                      };
                                      _sessionElapsedSeconds = 0;
                                    });
                                    _startSessionTimer();
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'بدأت جلسة العمل الميدانية بنجاح ⏱',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                  }
                                } else if (mounted) {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'تعذر بدء الجلسة (${res.statusCode})',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                }
                              } on DioException catch (e) {
                                debugPrint(
                                  '[MyWorkspace] startSession error: status=${e.response?.statusCode} data=${e.response?.data}',
                                );
                                if (mounted) {
                                  final msg =
                                      (e.response?.data is Map)
                                          ? e.response?.data['message']
                                              ?.toString()
                                          : null;
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        msg?.isNotEmpty == true
                                            ? msg!
                                            : 'فشل بدء جلسة العمل (${e.response?.statusCode ?? 'شبكة'})',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                }
                              }
                            },
                    child: Text(
                      'بدء الجلسة الآن',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              );
            },
          ),
    );
  }

  Future<void> _endSessionDialog() async {
    final breakController = TextEditingController(text: '0');
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
            ),
            title: Row(
              children: [
                const Icon(Icons.stop_circle_rounded, color: AppColors.rose),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'إنهاء جلسة العمل الميدانية',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'الوقت المنقضي: ${_formatSessionTime()}',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: breakController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'وقت الراحة بالدقائق (Break Minutes)',
                      labelStyle: GoogleFonts.cairo(fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesController,
                    decoration: InputDecoration(
                      labelText: 'ملاحظات الإنجاز الميداني',
                      labelStyle: GoogleFonts.cairo(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.rose,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(this.context);
                  Navigator.pop(ctx);
                  final id = _activeWorkSession?['id']?.toString();
                  if (id == null || id.isEmpty) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'لا توجد جلسة نشطة مسجلة على الخادم.',
                          style: GoogleFonts.cairo(),
                        ),
                        backgroundColor: AppColors.rose,
                      ),
                    );
                    return;
                  }
                  try {
                    final res = await _dio.dio.post(
                      '${ApiConstants.workSessions}/$id/end',
                      data: {
                        'breakMinutes':
                            int.tryParse(breakController.text) ?? 0,
                        'notes': notesController.text.trim(),
                      },
                    );
                    if (res.statusCode == 200 || res.statusCode == 204) {
                      _sessionTimer?.cancel();
                      final ended =
                          res.data is Map
                              ? (res.data['data'] ?? res.data)
                              : null;
                      final tot =
                          (ended is Map
                              ? (ended['totalHours'] as num?)?.toDouble()
                              : null);
                      final reg =
                          (ended is Map
                              ? (ended['regularHours'] as num?)?.toDouble()
                              : null);
                      final ot =
                          (ended is Map
                              ? (ended['overtimeHours'] as num?)?.toDouble()
                              : null);
                      if (mounted) {
                        setState(() {
                          _activeWorkSession = null;
                          _sessionElapsedSeconds = 0;
                        });
                        _loadWorkSessions();
                        final summaryText =
                            tot != null
                                ? 'تم إنهاء الجلسة: ${_formatDurationHours(tot)} (أساسي: ${_formatDurationHours(reg ?? 0)} | إضافي: ${_formatDurationHours(ot ?? 0)}) ✓'
                                : 'تم إنهاء جلسة العمل وحساب الساعات بنجاح ✓';
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              summaryText,
                              style: GoogleFonts.cairo(),
                            ),
                            backgroundColor: AppColors.emerald,
                          ),
                        );
                      }
                    } else if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            'تعذر إنهاء الجلسة (${res.statusCode})',
                            style: GoogleFonts.cairo(),
                          ),
                          backgroundColor: AppColors.rose,
                        ),
                      );
                    }
                  } on DioException catch (e) {
                    if (mounted) {
                      final msg =
                          (e.response?.data is Map)
                              ? e.response?.data['message']?.toString()
                              : null;
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            msg?.isNotEmpty == true
                                ? msg!
                                : 'فشل إنهاء جلسة العمل (${e.response?.statusCode ?? 'شبكة'})',
                            style: GoogleFonts.cairo(),
                          ),
                          backgroundColor: AppColors.rose,
                        ),
                      );
                    }
                  }
                },
                child: Text(
                  'تأكيد الإنهاء',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );
  }

  Future<void> _showOvertimeModal() async {
    final hoursController = TextEditingController(text: '2.5');
    final reasonController = TextEditingController();
    final projectsState = context.read<ProjectsCubit>().state;
    final projects =
        projectsState is ProjectsLoaded
            ? projectsState.projects
            : <ProjectModel>[];
    final allSites =
        projectsState is ProjectsLoaded ? projectsState.sites : <SiteModel>[];
    String? selectedProject = projects.isNotEmpty ? projects.first.id : null;
    var currentSites =
        selectedProject != null
            ? await _fetchProjectSites(selectedProject, allSites)
            : <SiteModel>[];
    if (!mounted) return;
    String? selectedSite =
        currentSites.isNotEmpty ? currentSites.first.id : null;
    bool loadingSites = false;

    showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (_, setDialogState) => AlertDialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(
                      color: Color(0xFFCBD5E1),
                      width: 1.5,
                    ),
                  ),
                  title: Row(
                    children: [
                      const Icon(
                        Icons.more_time_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'طلب عمل إضافي (Overtime)',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'ساعات العمل الإضافي المنجزة بعد الدوام الرسمي:',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: const Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (projects.isNotEmpty) ...[
                          DropdownButtonFormField<String>(
                            value: selectedProject,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'المشروع',
                              labelStyle: GoogleFonts.cairo(fontSize: 12),
                            ),
                            items:
                                projects
                                    .map(
                                      (p) => DropdownMenuItem(
                                        value: p.id,
                                        child: Text(
                                          p.name,
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                            onChanged: (val) async {
                              setDialogState(() {
                                selectedProject = val;
                                selectedSite = null;
                                currentSites = const [];
                                loadingSites = val != null;
                              });
                              if (val != null) {
                                final fetched = await _fetchProjectSites(
                                  val,
                                  allSites,
                                );
                                if (!ctx.mounted) return;
                                setDialogState(() {
                                  currentSites = fetched;
                                  selectedSite =
                                      fetched.isNotEmpty
                                          ? fetched.first.id
                                          : null;
                                  loadingSites = false;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (loadingSites)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          )
                        else if (currentSites.isNotEmpty) ...[
                          DropdownButtonFormField<String>(
                            value: selectedSite,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'الموقع الميداني',
                              labelStyle: GoogleFonts.cairo(fontSize: 12),
                            ),
                            items:
                                currentSites
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s.id,
                                        child: Text(
                                          s.name,
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (val) =>
                                    setDialogState(() => selectedSite = val),
                          ),
                          const SizedBox(height: 10),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.amber.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              'لا توجد مواقع مضافة لهذا المشروع بعد. أضف موقعاً من تفاصيل المشروع أو اختر مشروعاً آخر.',
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: const Color(0xFF92400E),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        TextField(
                          controller: hoursController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'عدد الساعات',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: reasonController,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'سبب وسياق العمل الإضافي',
                            hintText:
                                'e.g. استكمال برمجة الـ Core Switch لغرفة المراقبة',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('إلغاء', style: GoogleFonts.cairo()),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black87,
                      ),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        if (selectedProject == null || selectedSite == null) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'يجب اختيار المشروع والموقع الميداني أولاً لتقديم طلب الإضافي.',
                                style: GoogleFonts.cairo(),
                              ),
                              backgroundColor: AppColors.rose,
                            ),
                          );
                          return;
                        }
                        Navigator.pop(ctx);
                        final hours =
                            double.tryParse(hoursController.text) ?? 2.0;
                        try {
                          final res = await _dio.dio.post(
                            ApiConstants.overtimeSubmit,
                            data: {
                              'projectId': selectedProject,
                              'siteId': selectedSite,
                              'date': DateTime.now().toIso8601String(),
                              'hours': hours,
                              'regularHours': 0,
                              'overtimeHours': hours,
                              'reason': reasonController.text.trim(),
                            },
                          );
                          if (mounted) {
                            final ok =
                                res.statusCode == 200 || res.statusCode == 201;
                            if (ok) _loadMyOvertimeRequests();
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'تم تقديم طلب العمل الإضافي بنجاح وهو قيد المراجعة 🚀'
                                      : 'تعذر تقديم طلب العمل الإضافي (${res.statusCode})',
                                  style: GoogleFonts.cairo(),
                                ),
                                backgroundColor:
                                    ok ? AppColors.emerald : AppColors.rose,
                              ),
                            );
                          }
                        } on DioException catch (e) {
                          if (mounted) {
                            String? msg;
                            final d = e.response?.data;
                            if (d is Map) {
                              msg = d['message']?.toString();
                              if ((msg == null || msg.isEmpty) &&
                                  d['errors'] is Map) {
                                msg = (d['errors'] as Map).values
                                    .expand((v) => v is List ? v : [v])
                                    .join(' • ');
                              }
                            }
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  msg?.isNotEmpty == true
                                      ? msg!
                                      : 'فشل تقديم طلب العمل الإضافي (${e.response?.statusCode ?? 'شبكة'})',
                                  style: GoogleFonts.cairo(),
                                ),
                                backgroundColor: AppColors.rose,
                              ),
                            );
                          }
                        }
                      },
                      child: Text(
                        'تقديم الطلب للاعتماد',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().currentUser;
    final currentUserId = user?.id ?? '';

    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.white.withValues(alpha: 0.75),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          iconTheme: const IconThemeData(color: AppColors.royalBlue),
          leading: IconButton(
            tooltip: 'العودة للرئيسية',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                MainNavigationScreen.onSwitchTab?.call(0);
              }
            },
          ),
          title: Text(
            'مساحة عملي الميدانية',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: const Color(0xFF0F172A),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: 'تسجيل مصروف ميداني',
              icon: const Icon(
                Icons.receipt_long_rounded,
                color: AppColors.emerald,
              ),
              onPressed: () => AddExpenseSheet.show(context),
            ),
            const HelpAppBarAction(topicId: 'workspace_overview'),
          ],
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,
            labelColor: AppColors.royalBlue,
            unselectedLabelColor: const Color(0xFF64748B),
            indicatorColor: AppColors.royalBlue,
            indicatorWeight: 3,
            labelStyle: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            tabs: const [
              Tab(text: 'نظرة عامة والمهام'),
              Tab(text: 'مشاريعي ومواقعي'),
              Tab(text: 'تقاريري اليومية'),
              Tab(text: 'سجل الإنجاز الشخصي'),
            ],
          ),
        ),
        body: CorporateGlassBackground(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildMyTasksOverview(currentUserId),
              _buildMyProjectsAndSites(user?.assignedProjectIds ?? []),
              _buildMyReports(currentUserId),
              _buildPerformanceArchive(currentUserId),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMyTasksOverview(String currentUserId) {
    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, state) {
        if (state is TasksLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final allTasks = state is TasksLoaded ? state.tasks : <TaskModel>[];
        final currentUserName =
            context
                .read<AuthCubit>()
                .currentUser
                ?.fullName
                .trim()
                .toLowerCase() ??
            '';
        // Filter tasks strictly assigned to the current user
        final myTasks =
            allTasks.where((t) {
              if (currentUserId.isEmpty) return true;
              if (t.assignedToUserId != null &&
                  t.assignedToUserId!.isNotEmpty) {
                return t.assignedToUserId == currentUserId;
              }
              return currentUserName.isNotEmpty &&
                  (t.assignedToName?.trim().toLowerCase() == currentUserName);
            }).toList();

        final pendingTasks = myTasks.where((t) => t.isPending).length;
        final inProgressTasks = myTasks.where((t) => t.isInProgress).length;
        final completedTasks = myTasks.where((t) => t.isCompleted).length;

        return RefreshIndicator(
          onRefresh: () => context.read<TasksCubit>().loadTasks(),
          color: AppColors.primary,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Live Work Session Cockpit (ERP V3.0)
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color:
                        _activeWorkSession != null
                            ? AppColors.lightSuccess
                            : const Color(0xFFE2E8F0),
                    width: 1.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x060F172A),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color:
                                _activeWorkSession != null
                                    ? AppColors.emerald.withValues(alpha: 0.15)
                                    : AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _activeWorkSession != null
                                ? Icons.timer_rounded
                                : Icons.av_timer_rounded,
                            size: 16,
                            color:
                                _activeWorkSession != null
                                    ? AppColors.emerald
                                    : AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _activeWorkSession != null
                                    ? 'جلسة عمل ميدانية جارية'
                                    : 'جلسات العمل الميدانية',
                                style: GoogleFonts.cairo(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      _activeWorkSession != null
                                          ? AppColors.emerald
                                          : AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                _activeWorkSession != null
                                    ? (_activeWorkSession!['projectName'] ??
                                        'موقع العمل الميداني')
                                    : 'بدء احتساب ساعات التواجد بالموقع واحتساب الاستراحات',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  height: 1.25,
                                  color: const Color(0xFF64748B),
                                ),
                                maxLines: 2,
                                softWrap: true,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        if (_isLoadingSession)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          )
                        else if (_activeWorkSession != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.emerald.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.emerald.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              _formatSessionTime(),
                              style: GoogleFonts.outfit(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.emerald,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (_activeWorkSession == null)
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.emerald,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                size: 18,
                              ),
                              label: Text(
                                'بدء جلسة عمل جديدة ▶',
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onPressed: _startSessionDialog,
                            ),
                          )
                        else
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.rose,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.stop_rounded, size: 18),
                              label: Text(
                                'إنهاء الجلسة واحتساب الساعات ⏹',
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onPressed: _endSessionDialog,
                            ),
                          ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.secondary,
                            side: const BorderSide(color: AppColors.secondary),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.more_time_rounded, size: 16),
                          label: Text(
                            'طلب إضافي',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: _showOvertimeModal,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: _showSessionHistorySheet,
                          icon: const Icon(
                            Icons.history_rounded,
                            size: 15,
                            color: AppColors.primary,
                          ),
                          label: Text(
                            _recentSessions.isEmpty
                                ? 'سجل الجلسات السابقة'
                                : 'سجل الجلسات (${_recentSessions.length})',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: _showOvertimeHistorySheet,
                          icon: const Icon(
                            Icons.more_time_rounded,
                            size: 15,
                            color: AppColors.secondary,
                          ),
                          label: Text(
                            _myOvertimeRequests.isEmpty
                                ? 'سجل طلبات الإضافي'
                                : 'طلبات الإضافي (${_myOvertimeRequests.length})',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // User Status Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.95),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.royalBlue.withValues(
                        alpha: 0.12,
                      ),
                      child: const Icon(
                        Icons.engineering_rounded,
                        color: AppColors.royalBlue,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'مرحباً بك في مساحة عملك الشخصية',
                            style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            'تابع مهامك اليومية، تحديث نسب الإنجاز، واعتمادات الميدان لحظياً.',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // KPI Row
              Row(
                children: [
                  Expanded(
                    child: _buildStatBadge(
                      'قيد التنفيذ',
                      '$inProgressTasks',
                      AppColors.statusInProgress,
                      Icons.play_circle_outline,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildStatBadge(
                      'بانتظار البدء',
                      '$pendingTasks',
                      AppColors.statusPending,
                      Icons.hourglass_empty_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildStatBadge(
                      'مكتملة بنجاح',
                      '$completedTasks',
                      AppColors.emerald,
                      Icons.check_circle_outline,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Text(
                'المهام والتكليفات الميدانية المسندة إليك:',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),

              if (myTasks.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      'لا توجد مهام معينة حالياً، جميع أعمالك مكتملة!',
                      style: GoogleFonts.cairo(color: const Color(0xFF64748B)),
                    ),
                  ),
                )
              else
                ...myTasks.map((t) => _buildMyTaskCard(t)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatBadge(
    String title,
    String count,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            count,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            softWrap: true,
            style: GoogleFonts.cairo(
              fontSize: 11,
              height: 1.2,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyTaskCard(TaskModel task) {
    final progress = task.progressPercentage;
    String? resolvedProjectName = task.projectName;
    if ((resolvedProjectName == null || resolvedProjectName.isEmpty) &&
        task.projectId != null) {
      final pState = context.read<ProjectsCubit>().state;
      if (pState is ProjectsLoaded) {
        final match = pState.projects.where((p) => p.id == task.projectId);
        if (match.isNotEmpty) resolvedProjectName = match.first.name;
      }
    }
    final projectLabel =
        resolvedProjectName != null && resolvedProjectName.isNotEmpty
            ? (task.siteName != null && task.siteName!.isNotEmpty
                ? '$resolvedProjectName (${task.siteName})'
                : resolvedProjectName)
            : (task.siteName != null && task.siteName!.isNotEmpty
                ? task.siteName!
                : 'غير محدد');
    final statusColor =
        task.isCompleted
            ? AppColors.emerald
            : (task.isInProgress
                ? AppColors.statusInProgress
                : AppColors.statusPending);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            showDialog(
              context: context,
              builder:
                  (ctx) => UpdateTaskDialog(
                    task: task,
                    onSave: (newStatus, newProgress, notes) {
                      context.read<TasksCubit>().updateStatus(
                        id: task.id,
                        status: newStatus,
                        progress: newProgress,
                        notes: notes,
                      );
                    },
                  ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        task.title,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        '${task.displayStatus} • ${task.progressPercentage.toInt()}%',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                if (task.description != null &&
                    task.description!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    task.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: const Color(0xFF475569),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress / 100.0,
                    backgroundColor: const Color(0xFFE2E8F0),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      progress >= 100 ? AppColors.emerald : AppColors.royalBlue,
                    ),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'المشروع: $projectLabel',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (task.dueAt != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        'التسليم: ${DateHelper.formatArabic(task.dueAt)}',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color:
                              task.isOverdue
                                  ? AppColors.rose
                                  : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (task.assignedToName != null &&
                        task.assignedToName!.isNotEmpty)
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.person_outline_rounded,
                              size: 13,
                              color: AppColors.emerald,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'المكلف: ${task.assignedToName!}',
                                style: GoogleFonts.cairo(
                                  fontSize: 10,
                                  color: AppColors.emerald,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    Text(
                      'انقر للتحديث والتحكم ✎',
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        color: AppColors.royalBlue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMyProjectsAndSites(List<String> assignedProjectIds) {
    return BlocBuilder<ProjectsCubit, ProjectsState>(
      builder: (context, state) {
        if (state is ProjectsLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final allProjects =
            state is ProjectsLoaded ? state.projects : <ProjectModel>[];
        final allSites = state is ProjectsLoaded ? state.sites : <SiteModel>[];
        final myProjects =
            assignedProjectIds.isNotEmpty
                ? allProjects
                    .where((p) => assignedProjectIds.contains(p.id))
                    .toList()
                : allProjects;
        final myProjectIds = myProjects.map((p) => p.id).toSet();
        final mySites =
            myProjectIds.isNotEmpty
                ? allSites
                    .where((s) => myProjectIds.contains(s.projectId))
                    .toList()
                : allSites;

        return RefreshIndicator(
          onRefresh: () => context.read<ProjectsCubit>().loadProjectsAndSites(),
          color: AppColors.primary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'المشاريع الإنشائية الموكلة إليك (${myProjects.length}):',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              if (myProjects.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'لا توجد مشاريع موكلة إليك حالياً.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ),
              ...myProjects.map(
                (p) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.95),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.royalBlue.withValues(
                          alpha: 0.12,
                        ),
                        child: const Icon(
                          Icons.apartment_rounded,
                          color: AppColors.royalBlue,
                        ),
                      ),
                      title: Text(
                        p.name,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      subtitle: Text(
                        'كود: ${p.code} | نسبة الإنجاز: ${p.completionPercentage.toInt()}%',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: Color(0xFF94A3B8),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => ProjectDetailsScreen(project: p),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              if (mySites.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'المواقع الميدانية (${mySites.length}):',
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                ...mySites.map(
                  (s) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.95),
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.emerald.withValues(
                            alpha: 0.12,
                          ),
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: AppColors.emerald,
                          ),
                        ),
                        title: Text(
                          s.name,
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          s.location ?? s.code ?? 'موقع ميداني',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildMyReports(String currentUserId) {
    return BlocBuilder<DailyReportsCubit, DailyReportsState>(
      builder: (context, state) {
        if (state is DailyReportsLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final allReports =
            state is DailyReportsLoaded ? state.reports : <DailyReportModel>[];
        final myReports =
            currentUserId.isEmpty
                ? allReports
                : allReports
                    .where((r) => r.createdBy == currentUserId)
                    .toList();

        return RefreshIndicator(
          onRefresh: () => context.read<DailyReportsCubit>().loadReports(),
          color: AppColors.primary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'سجل التقارير اليومية التي قمت برفعها (${myReports.length}):',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              if (myReports.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.description_outlined,
                        size: 40,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'لم تقم برفع أي تقارير يومية بعد.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ...myReports.map(
                (r) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.95),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      title: Text(
                        r.projectName ?? 'مشروع إنشائي',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      subtitle: Text(
                        'التاريخ: ${DateHelper.formatArabic(r.reportDate)} | الحالة: ${r.statusText}',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      onTap: () => _showReportDetailsDialog(r),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (r.isApproved
                                  ? AppColors.emerald
                                  : AppColors.royalBlue)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: (r.isApproved
                                    ? AppColors.emerald
                                    : AppColors.royalBlue)
                                .withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          r.statusText,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color:
                                r.isApproved
                                    ? AppColors.emerald
                                    : AppColors.royalBlue,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPerformanceArchive(String currentUserId) {
    final tasksState = context.watch<TasksCubit>().state;
    final reportsState = context.watch<DailyReportsCubit>().state;

    final allTasks =
        tasksState is TasksLoaded ? tasksState.tasks : <TaskModel>[];
    final myTasks =
        currentUserId.isEmpty
            ? allTasks
            : allTasks
                .where((t) => t.assignedToUserId == currentUserId)
                .toList();

    final allReports =
        reportsState is DailyReportsLoaded
            ? reportsState.reports
            : <DailyReportModel>[];
    final myReports =
        currentUserId.isEmpty
            ? allReports
            : allReports.where((r) => r.createdBy == currentUserId).toList();

    final completedTasks =
        myTasks.where((t) => t.status.toLowerCase() == 'completed').length;
    final nonOverdueTasks = myTasks.where((t) => !t.isOverdue).length;
    final approvedReports = myReports.where((r) => r.isApproved).length;

    final commitmentPct =
        myTasks.isEmpty
            ? '—'
            : '${((nonOverdueTasks / myTasks.length) * 100).round()}%';
    final approvalPct =
        myReports.isEmpty
            ? '—'
            : '${((approvedReports / myReports.length) * 100).round()}%';
    final completionPct =
        myTasks.isEmpty
            ? '—'
            : '${((completedTasks / myTasks.length) * 100).round()}%';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'مؤشر الأداء والالتزام الهندسي (محسوب من بياناتك)',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.royalBlue,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'إجمالي مهامك: ${myTasks.length} (مكتمل: $completedTasks) • تقاريرك: ${myReports.length} (معتمد: $approvedReports)',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildCircleProgress(
                    'معدل الالتزام',
                    commitmentPct,
                    AppColors.emerald,
                  ),
                  _buildCircleProgress(
                    'اعتماد التقارير',
                    approvalPct,
                    AppColors.secondary,
                  ),
                  _buildCircleProgress(
                    'إنجاز المهام',
                    completionPct,
                    AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCircleProgress(String label, String value, Color color) {
    return Column(
      children: [
        Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.15),
            border: Border.all(color: color, width: 3),
          ),
          child: Center(
            child: Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 12,
            color: const Color(0xFF475569),
          ),
        ),
      ],
    );
  }

  void _showReportDetailsDialog(DailyReportModel r) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.assignment_rounded,
                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.projectName ?? 'تقرير موقع ميداني',
                              style: GoogleFonts.cairo(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              'التاريخ: ${DateHelper.formatArabic(r.reportDate)}',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (r.isApproved
                                  ? AppColors.emerald
                                  : AppColors.primary)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: (r.isApproved
                                    ? AppColors.emerald
                                    : AppColors.primary)
                                .withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          r.statusText,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color:
                                r.isApproved
                                    ? AppColors.emerald
                                    : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24, color: Color(0xFFE2E8F0)),

                  // Metadata Badges
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (r.workingHours > 0)
                        _buildMetaBadge(
                          Icons.timer_outlined,
                          '${r.workingHours} ساعة عمل',
                          AppColors.primary,
                        ),
                      if (r.workersCount > 0)
                        _buildMetaBadge(
                          Icons.group_outlined,
                          '${r.workersCount} عمال وفنيين',
                          AppColors.secondary,
                        ),
                      if (r.manpower != null && r.manpower!.isNotEmpty)
                        _buildMetaBadge(
                          Icons.engineering_outlined,
                          r.manpower!,
                          AppColors.teal,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (r.workCompleted != null &&
                      r.workCompleted!.isNotEmpty) ...[
                    Text(
                      'الأعمال المكتملة والمنجزة:',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.emerald,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        r.workCompleted!,
                        style: GoogleFonts.cairo(fontSize: 12, height: 1.5),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  if (r.workInProgress != null &&
                      r.workInProgress!.isNotEmpty) ...[
                    Text(
                      'الأعمال الجارية:',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        r.workInProgress!,
                        style: GoogleFonts.cairo(fontSize: 12, height: 1.5),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  if (r.mediaFileIds.isNotEmpty) ...[
                    Text(
                      'المرفقات والأدلة الميدانية (${r.mediaFileIds.length}):',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 85,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: r.mediaFileIds.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder:
                            (ctx, idx) => buildMediaAttachmentThumbnail(
                              context,
                              r.mediaFileIds[idx],
                              'دليل_ميداني_${idx + 1}.jpg',
                            ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: Text(
                        'إغلاق',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMetaBadge(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: GoogleFonts.cairo(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
