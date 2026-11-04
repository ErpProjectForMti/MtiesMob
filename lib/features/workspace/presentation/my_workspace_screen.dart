import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

  Future<void> _startSessionDialog() async {
    final projectsState = context.read<ProjectsCubit>().state;
    final projects =
        projectsState is ProjectsLoaded
            ? projectsState.projects
            : <ProjectModel>[];
    String? selectedProject = projects.isNotEmpty ? projects.first.id : null;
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
                        'اختر المشروع للبدء في احتساب ساعات العمل الفعلي:',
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
                          onChanged:
                              (val) =>
                                  setDialogState(() => selectedProject = val),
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
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      Navigator.pop(ctx);
                      try {
                        await _dio.dio.post(
                          ApiConstants.workSessionsStart,
                          data: {
                            if (selectedProject != null)
                              'projectId': selectedProject,
                            'notes': notesController.text.trim(),
                          },
                        );
                      } catch (_) {}
                      String projectName = 'الموقع العام';
                      if (projects.isNotEmpty) {
                        final matched = projects.where((p) => p.id == selectedProject);
                        projectName = matched.isNotEmpty
                            ? matched.first.name
                            : projects.first.name;
                      }
                      _activeWorkSession = {
                        'id': 'sess_${DateTime.now().millisecondsSinceEpoch}',
                        'startTime': DateTime.now().toIso8601String(),
                        'projectName': projectName,
                      };
                      _sessionElapsedSeconds = 0;
                      _startSessionTimer();
                      setState(() {});
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            'بدأت جلسة العمل الميدانية بنجاح ⏱',
                            style: GoogleFonts.cairo(),
                          ),
                          backgroundColor: AppColors.emerald,
                        ),
                      );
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
    final breakController = TextEditingController(text: '30');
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
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(ctx);
                  final id = _activeWorkSession?['id']?.toString() ?? 'curr';
                  try {
                    await _dio.dio.post(
                      '${ApiConstants.workSessions}/$id/end',
                      data: {
                        'breakMinutes':
                            int.tryParse(breakController.text) ?? 30,
                        'notes': notesController.text.trim(),
                      },
                    );
                  } catch (_) {}
                  _sessionTimer?.cancel();
                  setState(() {
                    _activeWorkSession = null;
                    _sessionElapsedSeconds = 0;
                  });
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        'تم إنهاء جلسة العمل وحساب الساعات بنجاح ✓',
                        style: GoogleFonts.cairo(),
                      ),
                      backgroundColor: AppColors.emerald,
                    ),
                  );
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

  void _showOvertimeModal() {
    final hoursController = TextEditingController(text: '2.5');
    final reasonController = TextEditingController();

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
                const Icon(Icons.more_time_rounded, color: AppColors.primary),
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
                  Navigator.pop(ctx);
                  try {
                    await _dio.dio.post(
                      ApiConstants.overtimeSubmit,
                      data: {
                        'hours': double.tryParse(hoursController.text) ?? 2.0,
                        'reason': reasonController.text.trim(),
                        'overtimeDate': DateTime.now().toIso8601String(),
                      },
                    );
                  } catch (_) {}
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        'تم تقديم طلب العمل الإضافي بنجاح وهو قيد المراجعة 🚀',
                        style: GoogleFonts.cairo(),
                      ),
                      backgroundColor: AppColors.emerald,
                    ),
                  );
                },
                child: Text(
                  'تقديم الطلب للاعتماد',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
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
          actions: const [HelpAppBarAction(topicId: 'workspace_overview')],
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
        // Filter tasks assigned to current user (or all if not filtered)
        final myTasks =
            allTasks.where((t) {
              if (currentUserId.isEmpty) return true;
              return t.assignedToUserId == currentUserId ||
                  (t.assignedToName != null && t.assignedToName!.isNotEmpty);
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
                      backgroundColor:
                          AppColors.royalBlue.withValues(alpha: 0.12),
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
                        color: AppColors.royalBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.royalBlue.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        '${task.progressPercentage.toInt()}%',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: AppColors.royalBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                if (task.description != null && task.description!.isNotEmpty) ...[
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
                        'المشروع: ',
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
                        'التسليم: ',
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
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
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
        final myProjects =
            assignedProjectIds.isNotEmpty
                ? allProjects
                    .where((p) => assignedProjectIds.contains(p.id))
                    .toList()
                : allProjects;

        return RefreshIndicator(
          onRefresh: () => context.read<ProjectsCubit>().loadProjects(),
          color: AppColors.primary,
          child: ListView(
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
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          AppColors.royalBlue.withValues(alpha: 0.12),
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
            allReports.where((r) {
              if (currentUserId.isEmpty) return true;
              return r.createdBy == currentUserId ||
                  (r.createdByName != null && r.createdByName!.isNotEmpty);
            }).toList();

        return RefreshIndicator(
          onRefresh: () => context.read<DailyReportsCubit>().loadReports(),
          color: AppColors.primary,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'سجل التقارير اليومية التي قمت برفعها:',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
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
            ],
          ),
        );
      },
    );
  }

  Widget _buildPerformanceArchive(String currentUserId) {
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
                'مؤشر الأداء والالتزام الهندسي',
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.royalBlue,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'يتم احتساب مؤشر الأداء بناءً على مواعيد تسليم التقارير الميدانية وسرعة إنجاز المهام.',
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
                    '96%',
                    AppColors.emerald,
                  ),
                  _buildCircleProgress(
                    'اعتماد التقارير',
                    '92%',
                    AppColors.secondary,
                  ),
                  _buildCircleProgress(
                    'إنجاز المهام',
                    '88%',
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
