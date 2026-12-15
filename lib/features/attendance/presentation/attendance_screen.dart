import '../../auth/logic/auth_cubit.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../../core/theme/app_theme.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../projects/data/project_model.dart';
import '../../projects/logic/projects_cubit.dart';
import '../data/attendance_models.dart';
import '../logic/attendance_cubit.dart';
import '../logic/attendance_excel_exporter.dart';
import '../logic/attendance_state.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen>
    with TickerProviderStateMixin {
  TabController? _tabController;
  bool _canManageSiteSheet = false;

  bool _computeCanManageSiteSheet(BuildContext context, {bool listen = false}) {
    final user =
        listen
            ? context.watch<AuthCubit>().currentUser
            : context.read<AuthCubit>().currentUser;
    if (user == null) return false;
    if (user.isAdmin ||
        user.isGeneralManager ||
        user.hasPermission('Attendance.Approve')) {
      return true;
    }
    final managed =
        listen
            ? context.watch<ProjectsCubit>().managedInfo
            : context.read<ProjectsCubit>().managedInfo;
    return user.hasPermission('Attendance.Review') &&
        (managed.isAdmin || managed.projectIds.isNotEmpty);
  }

  TabController _ensureTabController(bool canManage) {
    final expectedLen = canManage ? 3 : 2;
    if (_tabController == null || _tabController!.length != expectedLen) {
      _tabController?.dispose();
      _tabController = TabController(length: expectedLen, vsync: this);
    }
    return _tabController!;
  }

  // Digital Clock Timer (isolated via ValueNotifier — zero full-screen rebuilds per second!)
  Timer? _clockTimer;
  final ValueNotifier<DateTime> _currentTimeNotifier = ValueNotifier(
    DateTime.now(),
  );

  // Tab 2: Daily Dispatch State
  DateTime _dailyLogDate = DateTime.now();
  String? _selectedProjectId;
  String? _selectedSiteId;
  String? _selectedRecipientUserId;
  final TextEditingController _dailyLogNotesController =
      TextEditingController();
  final List<DailyLogEntry> _dailyEntries = [];

  // Real users fetched from /api/Users (GUIDs) for sheet approvers
  List<Map<String, String>> _recipients = [];
  // Project-scoped team members fetched from GET /api/attendance/team?projectId=...
  List<Map<String, String>> _projectTeamMembers = [];
  String? _loadedTeamProjectId;
  bool _isLoadingProjectTeam = false;

  @override
  void initState() {
    super.initState();
    _canManageSiteSheet = _computeCanManageSiteSheet(context);
    _ensureTabController(_canManageSiteSheet);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _currentTimeNotifier.value = DateTime.now();
    });

    context.read<AttendanceCubit>().loadAllData();
    context.read<ProjectsCubit>().loadProjects();
    if (_canManageSiteSheet) {
      _fetchUsersForRecipients();
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _currentTimeNotifier.dispose();
    _tabController?.dispose();
    _dailyLogNotesController.dispose();
    super.dispose();
  }

  Future<void> _fetchUsersForRecipients() async {
    try {
      final res = await DioClient().dio.get(ApiConstants.users);
      final raw = res.data;
      final List rawList =
          raw is List
              ? raw
              : (raw is Map && raw['data'] is List
                  ? raw['data'] as List
                  : (raw is Map && raw['items'] is List
                      ? raw['items'] as List
                      : const []));
      if (res.statusCode == 200 && rawList.isNotEmpty) {
        final list =
            rawList
                .whereType<Map>()
                .where((u) => u['isActive'] != false)
                .map((u) {
                  final id = u['id']?.toString() ?? '';
                  final name =
                      u['fullName']?.toString() ??
                      u['email']?.toString() ??
                      'مستخدم';
                  final role =
                      (u['roles'] is List && (u['roles'] as List).isNotEmpty)
                          ? (u['roles'] as List).first
                          : 'فريق العمل';
                  return {'id': id, 'name': '$name ($role)'};
                })
                .where((u) => (u['id'] ?? '').isNotEmpty)
                .toList();

        if (mounted && list.isNotEmpty) {
          setState(() {
            _recipients = list;
            _selectedRecipientUserId ??= _recipients.first['id'];
          });
        }
      }
    } catch (_) {}
    if (_selectedRecipientUserId == null && _recipients.isNotEmpty) {
      _selectedRecipientUserId = _recipients.first['id'];
    }
  }

  Future<void> _fetchProjectTeam(String projectId) async {
    if (projectId.isEmpty || _loadedTeamProjectId == projectId) return;
    _loadedTeamProjectId = projectId;
    if (mounted) setState(() => _isLoadingProjectTeam = true);
    try {
      final res = await DioClient().dio.get(
        ApiConstants.attendanceTeam,
        queryParameters: {'projectId': projectId},
      );
      final raw = res.data;
      final List rawList =
          raw is List
              ? raw
              : (raw is Map && raw['data'] is List
                  ? raw['data'] as List
                  : const []);
      final list =
          rawList
              .whereType<Map>()
              .map((u) {
                final id =
                    u['userId']?.toString() ?? u['id']?.toString() ?? '';
                final name = u['fullName']?.toString() ?? 'عضو فريق';
                final title = u['jobTitle']?.toString() ?? '';
                final code = u['employeeCode']?.toString() ?? '';
                final suffix =
                    title.isNotEmpty
                        ? ' ($title)'
                        : (code.isNotEmpty ? ' ($code)' : '');
                return {'id': id, 'name': '$name$suffix'};
              })
              .where((u) => (u['id'] ?? '').isNotEmpty)
              .toList();

      if (mounted) {
        setState(() {
          _projectTeamMembers = list;
          _isLoadingProjectTeam = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingProjectTeam = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nextCanManage = _computeCanManageSiteSheet(context, listen: true);
    if (nextCanManage != _canManageSiteSheet) {
      _canManageSiteSheet = nextCanManage;
      if (_canManageSiteSheet && _recipients.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _fetchUsersForRecipients();
        });
      }
    }
    return Theme(
      data: AppTheme.currentTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: IconThemeData(color: AppColors.textPrimary),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          toolbarHeight: 60,
          leadingWidth: 54,
          titleSpacing: 4,
          leading: const MtiBackButton(tooltip: 'العودة للرئيسية'),
          title: const MtiAppBarTitle('الحضور وسجلات الدوام'),
          actions: [
            Center(
              child: MtiHeaderIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'تحديث السجلات',
                onPressed: () => context.read<AttendanceCubit>().loadAllData(),
              ),
            ),
            const SizedBox(width: 6),
            Center(
              child: MtiHeaderIconButton(
                icon: Icons.file_download_outlined,
                iconColor: AppColors.emerald,
                tooltip: 'تصدير كشف الحضور لبرنامج Excel',
                onPressed: _showExportDialog,
              ),
            ),
            const SizedBox(width: 10),
          ],
          bottom: MtiPillTabBar(
            controller: _ensureTabController(_canManageSiteSheet),
            items:
                _canManageSiteSheet
                    ? const [
                      MtiPillTabItem(label: 'الحضور اللحظي'),
                      MtiPillTabItem(label: 'كشف الموقع'),
                      MtiPillTabItem(label: 'كشف المرتبات'),
                    ]
                    : const [
                      MtiPillTabItem(label: 'الحضور اللحظي'),
                      MtiPillTabItem(label: 'كشف المرتبات'),
                    ],
          ),
      ),
      body: CorporateGlassBackground(
        child: BlocConsumer<AttendanceCubit, AttendanceState>(
        listener: (context, state) {
          if (state is AttendanceOperationSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message, style: GoogleFonts.cairo()),
                backgroundColor: AppColors.emerald,
              ),
            );
          } else if (state is AttendanceError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message, style: GoogleFonts.cairo()),
                backgroundColor: AppColors.rose,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is AttendanceLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final records =
              state is AttendanceLoaded
                  ? state.records
                  : <AttendanceRecordModel>[];
          final sheets =
              state is AttendanceLoaded
                  ? state.monthlySheets
                  : <MonthlySheetModel>[];
          final isCheckedIn =
              state is AttendanceLoaded ? state.isCheckedIn : false;
          final todayRecord =
              state is AttendanceLoaded ? state.todayRecord : null;

          return TabBarView(
            controller: _ensureTabController(_canManageSiteSheet),
            children: [
              RefreshIndicator(
                color: AppColors.royalBlue,
                backgroundColor: AppColors.surface,
                onRefresh: () async {
                  final attCubit = context.read<AttendanceCubit>();
                  final projCubit = context.read<ProjectsCubit>();
                  await attCubit.loadAllData();
                  await projCubit.loadProjects();
                },
                child: _buildOneClickPunchTab(
                  isCheckedIn,
                  records,
                  todayRecord: todayRecord,
                ),
              ),
              if (_canManageSiteSheet)
                RefreshIndicator(
                  color: AppColors.royalBlue,
                  backgroundColor: AppColors.surface,
                  onRefresh: () async {
                    final attCubit = context.read<AttendanceCubit>();
                    final projCubit = context.read<ProjectsCubit>();
                    await attCubit.loadAllData();
                    await projCubit.loadProjects();
                  },
                  child: _buildDailyDispatchTab(),
                ),
              RefreshIndicator(
                color: AppColors.royalBlue,
                backgroundColor: AppColors.surface,
                onRefresh: () async {
                  final attCubit = context.read<AttendanceCubit>();
                  final projCubit = context.read<ProjectsCubit>();
                  await attCubit.loadAllData();
                  await projCubit.loadProjects();
                },
                child: _buildMonthlyCycleTab(sheets, records),
              ),
            ],
          );
        },
      ),
    ),
  ),
);
  }

  // ===========================================================================
  // TAB 1: التحضير اللحظي السريع للمهندس (One-Click Punch - No GPS)
  // ===========================================================================
  Widget _buildOneClickPunchTab(
    bool isCheckedIn,
    List<AttendanceRecordModel> records, {
    AttendanceRecordModel? todayRecord,
  }) {
    final bool isCompletedToday =
        !isCheckedIn &&
        todayRecord != null &&
        todayRecord.checkOutTime != null;

    final currentUser = context.watch<AuthCubit>().currentUser;
    final isCustomer = currentUser?.isCustomer ?? false;

    final projectsState = context.watch<ProjectsCubit>().state;
    final projects =
        projectsState is ProjectsLoaded
            ? projectsState.projects
            : <ProjectModel>[];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (isCustomer)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.rose.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.rose.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.rose,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'تنبيه: حسابك الحالي مسجل كـ "عميل" (Customer). تسجيل الحضور وسجلات الدوام مخصصة لمهندسي وفنيي شركة MTI الميدانيين.',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: AppColors.rose,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        // Hero Clock Card (with subtle MTI company building backdrop)
        MtiCard(
          padding: EdgeInsets.zero,
          radius: 16,
          borderColor:
              isCheckedIn
                  ? AppColors.emerald.withValues(alpha: 0.35)
                  : AppColors.cardBorder,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: AppColors.isDark ? 0.14 : 0.16,
                      child: Image.asset(
                        AppAssets.buildingExterior,
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        cacheWidth: 900,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 16,
                  ),
                  child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  MtiStatusBadge(
                    label:
                        isCompletedToday
                            ? 'تم إنهاء دوام اليوم'
                            : isCheckedIn
                            ? 'أنت مسجل حضورك الآن (دوام نشط)'
                            : 'لم يتم تسجيل الحضور اليوم بعد',
                    color:
                        isCompletedToday
                            ? AppColors.textSecondary
                            : isCheckedIn
                            ? AppColors.emerald
                            : AppColors.primary,
                    icon:
                        isCompletedToday
                            ? Icons.task_alt_rounded
                            : isCheckedIn
                            ? Icons.check_circle_rounded
                            : Icons.schedule_rounded,
                  ),
                  const SizedBox(width: 6),
                  const HelpIconButton(topicId: 'attendance_punch', size: 16),
                ],
              ),
              const SizedBox(height: 14),

              // Live Digital Clock in Outfit 52pt (ValueListenableBuilder — only repaints clock!)
              ValueListenableBuilder<DateTime>(
                valueListenable: _currentTimeNotifier,
                builder: (context, now, _) {
                  final hours = now.hour.toString().padLeft(2, '0');
                  final minutes = now.minute.toString().padLeft(2, '0');
                  final seconds = now.second.toString().padLeft(2, '0');
                  return Column(
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '$hours:$minutes:$seconds',
                          style: GoogleFonts.outfit(
                            fontSize: 52,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                            color:
                                isCheckedIn
                                    ? AppColors.emerald
                                    : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateHelper.formatArabic(now),
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),

              // Full-width 56px Check-In (#0B6B4A green) / Check-Out (#D6283A red) Button
              Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow:
                      isCompletedToday
                          ? null
                          : [
                            BoxShadow(
                              color:
                                  isCheckedIn
                                      ? const Color(0x66D6283A)
                                      : const Color(0x590B6B4A),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                ),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isCompletedToday
                            ? AppColors.textMuted
                            : isCheckedIn
                            ? AppColors.accent
                            : AppColors.emerald,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  icon: Icon(
                    isCompletedToday
                        ? Icons.task_alt_rounded
                        : isCheckedIn
                        ? Icons.logout_rounded
                        : Icons.login_rounded,
                    size: 20,
                  ),
                  label: Text(
                    isCompletedToday
                        ? 'تم إنهاء دوام اليوم (${todayRecord.workingHours.toStringAsFixed(1)} س)'
                        : isCheckedIn
                        ? 'تسجيل الانصراف وإنهاء الدوام'
                        : 'تسجيل الحضور وبدء الدوام',
                    style: GoogleFonts.cairo(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onPressed:
                      isCompletedToday
                          ? null
                          : () => _handleQuickPunch(
                            isCheckedIn,
                            projects,
                            isCustomer,
                          ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    size: 14,
                    color: AppColors.teal,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'تسجيل حضور وانصراف فوري معتمد بدون قيود GPS',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // History Section Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'سجل الحضور والانصراف الأخير (${records.length}):',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Text(
                'شامل الساعات الفعلية',
                style: GoogleFonts.cairo(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (records.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(
                    Icons.event_busy_rounded,
                    size: 44,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'لا توجد سجلات حضور مسجلة حالياً',
                    style: GoogleFonts.cairo(color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          )
        else
          ...records.map((r) => _buildAttendanceRecordCard(r)),
      ],
    );
  }

  void _handleQuickPunch(
    bool isCheckedIn,
    List<ProjectModel> projects,
    bool isCustomer,
  ) {
    if (isCustomer) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'عفواً، تسجيل الحضور والانصراف مخصص لمهندسي وفنيي الشركة فقط ولا ينطبق على حسابات العملاء.',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.rose,
        ),
      );
      return;
    }
    if (isCheckedIn) {
      // Check-out dialog with optional notes
      final notesCtrl = TextEditingController();
      showDialog(
        context: context,
        builder:
            (ctx) => AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(Icons.logout_rounded, color: AppColors.rose),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'تسجيل انصراف الموقع الميداني',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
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
                      'تسجيل انصراف فوري وحساب ساعات العمل المنقضية تلقائياً بدون اشتراط أي موقع جغرافي.',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'ملاحظات ختام الدوام (اختياري)...',
                        hintStyle: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                        filled: true,
                        fillColor: AppColors.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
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
                    final cubit = context.read<AttendanceCubit>();
                    Navigator.pop(ctx);
                    await cubit.checkOut(
                      notes: notesCtrl.text.trim(),
                    );
                  },
                  child: Text(
                    'تأكيد الانصراف',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
      );
    } else {
      // Check-in dialog with project and optional notes
      String? selectedProject = projects.isNotEmpty ? projects.first.id : null;
      final notesCtrl = TextEditingController();

      showDialog(
        context: context,
        builder:
            (ctx) => StatefulBuilder(
              builder: (context, setDialogState) {
                return AlertDialog(
                  backgroundColor: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Row(
                    children: [
                      Icon(Icons.login_rounded, color: AppColors.emerald),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'تسجيل حضور الموقع الميداني',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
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
                          'سجل حضورك الآن بنقرة واحدة مباشرة بدون الحاجة لإرسال الموقع أو صلاحيات GPS.',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (projects.isNotEmpty) ...[
                          DropdownButtonFormField<String>(
                            value: selectedProject,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'المشروع المرتبط (اختياري)',
                              labelStyle: GoogleFonts.cairo(fontSize: 11),
                              filled: true,
                              fillColor: AppColors.card,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            dropdownColor: AppColors.card,
                            items:
                                projects
                                    .map(
                                      (p) => DropdownMenuItem(
                                        value: p.id,
                                        child: Text(
                                          p.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (val) =>
                                    setDialogState(() => selectedProject = val),
                          ),
                          const SizedBox(height: 10),
                        ],
                        TextField(
                          controller: notesCtrl,
                          maxLines: 2,
                          decoration: InputDecoration(
                            hintText: 'ملاحظات الحضور أو خطة اليوم...',
                            hintStyle: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                            filled: true,
                            fillColor: AppColors.card,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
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
                        final cubit = context.read<AttendanceCubit>();
                        Navigator.pop(ctx);
                        await cubit.checkIn(
                          projectId: selectedProject,
                          notes: notesCtrl.text.trim(),
                        );
                      },
                      child: Text(
                        'تسجيل الحضور الآن',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                );
              },
            ),
      );
    }
  }

  Widget _buildAttendanceRecordCard(AttendanceRecordModel r) {
    final checkIn =
        r.checkInTime != null
            ? '${r.checkInTime!.hour.toString().padLeft(2, '0')}:${r.checkInTime!.minute.toString().padLeft(2, '0')}'
            : '--:--';
    final checkOut =
        r.checkOutTime != null
            ? '${r.checkOutTime!.hour.toString().padLeft(2, '0')}:${r.checkOutTime!.minute.toString().padLeft(2, '0')}'
            : 'قيد الدوام';

    return MtiCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.fingerprint_rounded,
              color: AppColors.emerald,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.projectName ?? 'الموقع الهندسي الميداني',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      DateHelper.formatArabic(r.date ?? r.checkInTime),
                      style: GoogleFonts.cairo(
                        fontSize: 10.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Icon(
                      Icons.login_rounded,
                      size: 12,
                      color: AppColors.emerald,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      checkIn,
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.emerald,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      Icons.logout_rounded,
                      size: 12,
                      color: AppColors.rose,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      checkOut,
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.rose,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${r.workingHours.toStringAsFixed(1)} س',
                        style: GoogleFonts.outfit(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 2: كشف الحضور اليومي بيومه والإرسال الفوري (Daily Dispatch)
  // ===========================================================================
  Widget _buildDailyDispatchTab() {
    final projectsState = context.watch<ProjectsCubit>().state;
    final projects =
        projectsState is ProjectsLoaded
            ? projectsState.projects
            : <ProjectModel>[];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Header explanation card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.send_and_archive_rounded,
                    color: AppColors.primaryText,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'تسجيل كشف الحضور اليومي وإرساله فوراً للمسؤول',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const HelpIconButton(
                    topicId: 'attendance_daily_dispatch',
                    size: 16,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'يقوم المشرف/المهندس بتسجيل حضور فريق العمل بالموقع اليوم بيومه، ثم الضغط على "إرسال" ليصل الكشف فوراً للمستلم المحدد.',
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),

              // Date Picker Button & Project Selector
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: AppColors.cardBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 8,
                        ),
                      ),
                      icon: Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                        color: AppColors.primaryText,
                      ),
                      label: Text(
                        DateHelper.formatArabic(_dailyLogDate),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _dailyLogDate,
                          firstDate: DateTime(2025),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setState(() => _dailyLogDate = picked);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (projects.isNotEmpty)
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedProjectId ?? projects.first.id,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'المشروع',
                          labelStyle: GoogleFonts.cairo(fontSize: 11),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          filled: true,
                          fillColor: AppColors.inputBackground,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        dropdownColor: AppColors.card,
                        items:
                            projects
                                .map(
                                  (p) => DropdownMenuItem(
                                    value: p.id,
                                    child: Text(
                                      p.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.cairo(fontSize: 11),
                                    ),
                                  ),
                                )
                                .toList(),
                        onChanged: (val) {
                          setState(() => _selectedProjectId = val);
                          if (val != null && val.isNotEmpty) {
                            _fetchProjectTeam(val);
                          }
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              // Recipient Selector Dropdown
              DropdownButtonFormField<String>(
                value: _selectedRecipientUserId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'الشخص المستلم لكشف الحضور (إشعار رسمي فوري)',
                  labelStyle: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryText,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  filled: true,
                  fillColor: AppColors.inputBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                dropdownColor: AppColors.card,
                items:
                    _recipients
                        .map(
                          (r) => DropdownMenuItem(
                            value: r['id'],
                            child: Text(
                              r['name']!,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(fontSize: 12),
                            ),
                          ),
                        )
                        .toList(),
                onChanged:
                    (val) => setState(() => _selectedRecipientUserId = val),
              ),
              const SizedBox(height: 10),

              // General notes
              TextField(
                controller: _dailyLogNotesController,
                decoration: InputDecoration(
                  hintText:
                      'ملاحظات الكشف الميداني (e.g. كشف حضور موقع مول العرب)...',
                  hintStyle: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                  filled: true,
                  fillColor: AppColors.inputBackground,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Team members header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'فريق العمل والمهندسين المسجلين (${_dailyEntries.length}):',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.person_add_rounded, size: 16),
              label: Text(
                'إضافة موظف',
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: _showAddWorkerDialog,
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Team Entries list
        ..._dailyEntries.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return _buildDailyWorkerCard(index, item);
        }),
        const SizedBox(height: 16),

        // Big Prominent Dispatch Button
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 3,
            ),
            icon: const Icon(Icons.send_rounded, size: 20),
            label: Text(
              'إرسال كشف الحضور اليومي رسمياً للمستلم 🚀',
              style: GoogleFonts.cairo(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            onPressed: _submitDailyDispatch,
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildDailyWorkerCard(int index, DailyLogEntry item) {
    Color statusColor;
    if (item.status == 'Present') {
      statusColor = AppColors.emerald;
    } else if (item.status == 'Late') {
      statusColor = AppColors.primary;
    } else if (item.status == 'HalfDay') {
      statusColor = AppColors.secondary;
    } else if (item.status == 'Leave') {
      statusColor = AppColors.purple;
    } else {
      statusColor = AppColors.rose;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: statusColor.withValues(alpha: 0.15),
                  child: Text(
                    '${index + 1}',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.remove_circle_outline_rounded,
                    color: AppColors.rose,
                    size: 18,
                  ),
                  onPressed: () {
                    setState(() => _dailyEntries.removeAt(index));
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Status Choice Chips (Present, Late, HalfDay, Leave, Absent)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildStatusChip(index, 'حاضر', 'Present', AppColors.emerald),
                  const SizedBox(width: 6),
                  _buildStatusChip(index, 'تأخير', 'Late', AppColors.primary),
                  const SizedBox(width: 6),
                  _buildStatusChip(
                    index,
                    'نصف يوم',
                    'HalfDay',
                    AppColors.secondary,
                  ),
                  const SizedBox(width: 6),
                  _buildStatusChip(index, 'إجازة', 'Leave', AppColors.purple),
                  const SizedBox(width: 6),
                  _buildStatusChip(index, 'غائب', 'Absent', AppColors.rose),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Working hours and overtime row
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'ساعات العمل:',
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              color: AppColors.textMuted,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Row(
                          children: [
                            InkWell(
                              onTap: () {
                                if (item.workingHours > 0) {
                                  setState(() => item.workingHours -= 0.5);
                                }
                              },
                              child: Icon(
                                Icons.remove,
                                size: 16,
                                color: AppColors.primaryText,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${item.workingHours}',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: () {
                                setState(() => item.workingHours += 0.5);
                              },
                              child: Icon(
                                Icons.add,
                                size: 16,
                                color: AppColors.primaryText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'ساعات إضافي:',
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              color: AppColors.textMuted,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Row(
                          children: [
                            InkWell(
                              onTap: () {
                                if (item.overtimeHours > 0) {
                                  setState(() => item.overtimeHours -= 0.5);
                                }
                              },
                              child: Icon(
                                Icons.remove,
                                size: 16,
                                color: AppColors.primaryText,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${item.overtimeHours}',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryText,
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: () {
                                setState(() => item.overtimeHours += 0.5);
                              },
                              child: Icon(
                                Icons.add,
                                size: 16,
                                color: AppColors.primaryText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Notes field for worker
            TextFormField(
              initialValue: item.notes,
              onChanged: (val) => item.notes = val,
              decoration: InputDecoration(
                hintText: 'ملاحظات المهمة أو سبب الإجازة/التأخير...',
                hintStyle: GoogleFonts.cairo(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                filled: true,
                fillColor: AppColors.inputBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.cardBorder),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(
    int index,
    String label,
    String statusKey,
    Color color,
  ) {
    final isSelected = _dailyEntries[index].status == statusKey;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: color,
      backgroundColor: AppColors.card,
      labelStyle: GoogleFonts.cairo(
        fontSize: 10,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? Colors.white : AppColors.textSecondary,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: isSelected ? color : AppColors.cardBorder),
      ),
      onSelected: (_) {
        setState(() {
          _dailyEntries[index].status = statusKey;
          if (statusKey == 'Absent' || statusKey == 'Leave') {
            _dailyEntries[index].workingHours = 0.0;
            _dailyEntries[index].overtimeHours = 0.0;
          } else if (statusKey == 'HalfDay') {
            _dailyEntries[index].workingHours = 4.0;
          } else if (_dailyEntries[index].workingHours == 0.0) {
            _dailyEntries[index].workingHours = 8.0;
          }
        });
      },
    );
  }

  void _showAddWorkerDialog() {
    final activeProjectId = _selectedProjectId;
    if (activeProjectId != null &&
        activeProjectId.isNotEmpty &&
        _loadedTeamProjectId != activeProjectId) {
      _fetchProjectTeam(activeProjectId);
    }
    final sourcePool =
        _projectTeamMembers.isNotEmpty ? _projectTeamMembers : _recipients;
    final available =
        sourcePool
            .where((r) => !_dailyEntries.any((e) => e.userId == r['id']))
            .toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isLoadingProjectTeam || sourcePool.isEmpty
                ? 'جاري تحميل أعضاء المشروع من الخادم، حاول بعد لحظات.'
                : 'تم إضافة جميع أعضاء المشروع المتاحين في الكشف بالفعل.',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.amber,
        ),
      );
      return;
    }

    String selectedId = available.first['id']!;
    final notesCtrl = TextEditingController();

    showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'إضافة موظف / فني للكشف',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: selectedId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'اختر الموظف *',
                        labelStyle: GoogleFonts.cairo(fontSize: 12),
                        filled: true,
                        fillColor: AppColors.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      items:
                          available
                              .map(
                                (u) => DropdownMenuItem<String>(
                                  value: u['id']!,
                                  child: Text(
                                    u['name']!,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(fontSize: 12.5),
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => selectedId = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      decoration: InputDecoration(
                        labelText: 'ملاحظات (اختياري)',
                        hintText: 'مثال: أعمال تركيبات، وردية إضافية...',
                        hintStyle: GoogleFonts.cairo(fontSize: 12),
                        filled: true,
                        fillColor: AppColors.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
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
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final picked = available.firstWhere(
                      (u) => u['id'] == selectedId,
                      orElse: () => available.first,
                    );
                    setState(() {
                      _dailyEntries.add(
                        DailyLogEntry(
                          userId: picked['id']!,
                          userName: picked['name']!,
                          status: 'Present',
                          workingHours: 8.0,
                          overtimeHours: 0.0,
                          notes: notesCtrl.text.trim(),
                        ),
                      );
                    });
                    Navigator.pop(ctx);
                  },
                  child: Text(
                    'إضافة',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Future<void> _submitDailyDispatch() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_dailyEntries.isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'أضف موظفاً واحداً على الأقل قبل إرسال كشف الحضور اليومي.',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.amber,
        ),
      );
      return;
    }

    if (_selectedRecipientUserId == null && _recipients.isNotEmpty) {
      _selectedRecipientUserId = _recipients.first['id'];
    }

    final dateStr =
        '${_dailyLogDate.year}-${_dailyLogDate.month.toString().padLeft(2, '0')}-${_dailyLogDate.day.toString().padLeft(2, '0')}';
    final recipientName =
        _recipients.firstWhere(
          (r) => r['id'] == _selectedRecipientUserId,
          orElse: () => {'name': 'الإدارة'},
        )['name'];

    final cubit = context.read<AttendanceCubit>();

    final ok = await cubit.submitDailyLog(
      date: dateStr,
      projectId: _selectedProjectId,
      siteId: _selectedSiteId,
      recipientUserId: _selectedRecipientUserId,
      entries: _dailyEntries,
      notes: _dailyLogNotesController.text.trim(),
    );

    if (mounted && ok) {
      setState(() {
        _dailyEntries.clear();
        _dailyLogNotesController.clear();
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'تم إرسال كشف الحضور اليومي بنجاح إلى $recipientName 🚀',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
    }
  }

  // ===========================================================================
  // TAB 3: دورة الشيت الشهري (إغلاق كل يوم 24 أو 25)
  // ===========================================================================
  Widget _buildMonthlyCycleTab(
    List<MonthlySheetModel> sheets,
    List<AttendanceRecordModel> records,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Top Info & Creation Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.date_range_rounded,
                          color: AppColors.primaryText,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'دورة كشف الحضور الشهرية (إغلاق يوم 24 أو 25)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      'إغلاق 24 أو 25',
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'يتم تجميع الحضور في كشف شهري من يوم 25 للشهر السابق إلى يوم 24 أو 25 للشهر الحالي. في يوم الإغلاق يتم قفل الدورة وإرسالها للـ HR للاعتماد المالي.',
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add_chart_rounded, size: 18),
                label: Text(
                  'فتح / إعداد كشف دورة شهرية جديدة',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
                onPressed: _showCreateMonthlyCycleDialog,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'كشوفات ودورات الشيت المسجلة (${sheets.length}):',
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const HelpIconButton(topicId: 'attendance_monthly_cycle', size: 16),
          ],
        ),
        const SizedBox(height: 10),

        if (sheets.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(
                'لا توجد دورات شيت شهري مسجلة',
                style: GoogleFonts.cairo(color: AppColors.textMuted),
              ),
            ),
          )
        else
          ...sheets.map((sheet) => _buildMonthlySheetCard(sheet, records)),
      ],
    );
  }

  Widget _buildMonthlySheetCard(
    MonthlySheetModel sheet,
    List<AttendanceRecordModel> records,
  ) {
    Color statusColor;
    String statusLabel;
    if (sheet.isApproved) {
      statusColor = AppColors.emerald;
      statusLabel = 'معتمد للمرتبات';
    } else if (sheet.isClosed) {
      statusColor = AppColors.secondary;
      statusLabel = 'مغلق ومُرسل للاعتماد';
    } else {
      statusColor = AppColors.primary;
      statusLabel = 'دورة مفتوحة جارية';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: statusColor.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    sheet.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    statusLabel,
                    style: GoogleFonts.cairo(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Cutoff indicator badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'يوم الإغلاق المالي: ${sheet.cutoffDay} من الشهر',
                    style: GoogleFonts.cairo(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                if (sheet.notes != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      sheet.notes!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            Divider(height: 18, color: AppColors.cardBorder),

            // Metrics row: Hours, Overtime, Entries
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSheetMiniMetric(
                  'ساعات العمل',
                  '${sheet.totalWorkingHours.toStringAsFixed(0)} س',
                  AppColors.primary,
                ),
                _buildSheetMiniMetric(
                  'ساعات إضافي',
                  '${sheet.totalOvertimeHours.toStringAsFixed(1)} س',
                  AppColors.secondary,
                ),
                _buildSheetMiniMetric(
                  'التسجيلات',
                  '${sheet.entriesCount}',
                  AppColors.emerald,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Actions: Close & Submit to HR, and Export CSV
            Row(
              children: [
                if (sheet.isOpen)
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.lock_clock_rounded, size: 16),
                      label: Text(
                        'إغلاق واعتماد الدورة',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                      onPressed: () => _showCloseAndSubmitDialog(sheet),
                    ),
                  )
                else if (sheet.isClosed &&
                    (context.read<AuthCubit>().currentUser?.isAdmin == true ||
                        context
                                .read<AuthCubit>()
                                .currentUser
                                ?.isGeneralManager ==
                            true ||
                        context
                                .read<AuthCubit>()
                                .currentUser
                                ?.hasPermission('Attendance.Approve') ==
                            true)) ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emerald,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle_rounded, size: 16),
                      label: Text(
                        'اعتماد الكشف',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                      onPressed: () => _handleApproveSheet(sheet),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.rose,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => _handleRejectSheet(sheet),
                    child: const Icon(Icons.close_rounded, size: 16),
                  ),
                ] else
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 6,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: AppColors.emerald,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'معتمد رسمي للمرتبات ✓',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.emerald,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.emerald,
                    side: BorderSide(color: AppColors.emerald),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 10,
                    ),
                  ),
                  icon: const Icon(Icons.file_download_outlined, size: 16),
                  label: Text(
                    'تصدير Excel',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => _exportSheetCsv(sheet, records),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSheetMiniMetric(String label, String val, Color color) {
    return Column(
      children: [
        Text(
          val,
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: color,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.cairo(fontSize: 10, color: AppColors.textMuted),
        ),
      ],
    );
  }

  void _showCreateMonthlyCycleDialog() {
    int selectedYear = DateTime.now().year;
    int selectedMonth = DateTime.now().month;
    int selectedCutoff = 25; // 24 or 25
    final notesCtrl = TextEditingController(
      text: 'دورة شهر $selectedMonth-$selectedYear',
    );

    showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                backgroundColor: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: Row(
                  children: [
                    Icon(
                      Icons.add_chart_rounded,
                      color: AppColors.primaryText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'فتح دورة كشف شهري جديد',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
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
                        'تحديد يوم الإغلاق المالي المعتمد في شركتكم:',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              value: selectedMonth,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'الشهر',
                                labelStyle: GoogleFonts.cairo(fontSize: 11),
                              ),
                              dropdownColor: AppColors.card,
                              items:
                                  List.generate(12, (i) => i + 1)
                                      .map(
                                        (m) => DropdownMenuItem(
                                          value: m,
                                          child: Text(
                                            'شهر $m',
                                            style: GoogleFonts.cairo(
                                              fontSize: 12,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setDialogState(() {
                                    selectedMonth = val;
                                    notesCtrl.text =
                                        'دورة شهر $selectedMonth-$selectedYear';
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              value: selectedYear,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'السنة',
                                labelStyle: GoogleFonts.cairo(fontSize: 11),
                              ),
                              dropdownColor: AppColors.card,
                              items:
                                  [2025, 2026, 2027]
                                      .map(
                                        (y) => DropdownMenuItem(
                                          value: y,
                                          child: Text(
                                            '$y',
                                            style: GoogleFonts.outfit(
                                              fontSize: 12,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setDialogState(() => selectedYear = val);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'يوم إغلاق كشف الشهر (24 أو 25):',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const HelpIconButton(
                            topicId: 'attendance_cutoff',
                            size: 16,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: Text('يوم 24 في الشهر'),
                              selected: selectedCutoff == 24,
                              selectedColor: AppColors.primary,
                              backgroundColor: AppColors.card,
                              labelStyle: GoogleFonts.cairo(
                                fontSize: 11,
                                fontWeight:
                                    selectedCutoff == 24
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                color:
                                    selectedCutoff == 24
                                        ? Colors.white
                                        : AppColors.textPrimary,
                              ),
                              onSelected:
                                  (_) =>
                                      setDialogState(() => selectedCutoff = 24),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoiceChip(
                              label: Text('يوم 25 في الشهر'),
                              selected: selectedCutoff == 25,
                              selectedColor: AppColors.primary,
                              backgroundColor: AppColors.card,
                              labelStyle: GoogleFonts.cairo(
                                fontSize: 11,
                                fontWeight:
                                    selectedCutoff == 25
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                color:
                                    selectedCutoff == 25
                                        ? Colors.white
                                        : AppColors.textPrimary,
                              ),
                              onSelected:
                                  (_) =>
                                      setDialogState(() => selectedCutoff = 25),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: notesCtrl,
                        decoration: InputDecoration(
                          labelText: 'ملاحظات الدورة',
                          labelStyle: GoogleFonts.cairo(fontSize: 11),
                          filled: true,
                          fillColor: AppColors.card,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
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
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final cubit = context.read<AttendanceCubit>();
                      Navigator.pop(ctx);
                      final ok = await cubit.createMonthlyCycle(
                        year: selectedYear,
                        month: selectedMonth,
                        cutoffDay: selectedCutoff,
                        notes: notesCtrl.text.trim(),
                      );
                      if (mounted && ok) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'تم فتح دورة شيت شهر $selectedMonth-$selectedYear بإغلاق يوم $selectedCutoff بنجاح 📋',
                              style: GoogleFonts.cairo(),
                            ),
                            backgroundColor: AppColors.emerald,
                          ),
                        );
                      }
                    },
                    child: Text(
                      'فتح الدورة',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              );
            },
          ),
    );
  }

  void _handleApproveSheet(MonthlySheetModel sheet) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await context.read<AttendanceCubit>().approveSheet(
      sheet.id,
      notes: 'تم الاعتماد من تطبيق الهاتف',
    );
    if (mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'تم اعتماد كشف دورة ${sheet.title} بنجاح ✅'
                : 'فشل اعتماد الكشف',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: ok ? AppColors.emerald : AppColors.rose,
        ),
      );
    }
  }

  void _handleRejectSheet(MonthlySheetModel sheet) {
    final notesCtrl = TextEditingController(
      text: 'يرجى مراجعة ساعات العمل الإضافي',
    );
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: AppColors.rose),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'رفض كشف الحضور: ${sheet.title}',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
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
                    'سجل سبب الرفض لتنبيه المسؤول لإعادة التدقيق:',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'سبب الرفض والملاحظات',
                      labelStyle: GoogleFonts.cairo(fontSize: 11),
                      filled: true,
                      fillColor: AppColors.card,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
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
                  final ok = await context.read<AttendanceCubit>().rejectSheet(
                    sheet.id,
                    rejectReason: notesCtrl.text.trim(),
                  );
                  if (mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'تم رفض كشف الحضور وإعادته للتعديل ⚠️'
                              : 'حدث خطأ أثناء رفض الكشف',
                          style: GoogleFonts.cairo(),
                        ),
                        backgroundColor:
                            ok ? AppColors.rose : AppColors.cardBorder,
                      ),
                    );
                  }
                },
                child: Text(
                  'تأكيد الرفض',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );
  }

  void _showCloseAndSubmitDialog(MonthlySheetModel sheet) {
    String? recipient;
    final notesCtrl = TextEditingController(
      text: 'تمت مراجعة ساعات وتوقيعات الموقع واعتمادها',
    );

    showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                backgroundColor: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: Row(
                  children: [
                    Icon(
                      Icons.lock_clock_rounded,
                      color: AppColors.primaryText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'إغلاق الدورة والاعتماد المالي',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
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
                        'سيتم قفل دورة الشيت وإرسالها رسمياً للاعتماد. إذا لم تختر معتمداً محدداً، سيصل الإشعار تلقائياً للمدير العام وكل من لديه صلاحية اعتماد الحضور.',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        value: recipient,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'المسؤول المعتمد (اختياري)',
                          labelStyle: GoogleFonts.cairo(fontSize: 11),
                          filled: true,
                          fillColor: AppColors.card,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        dropdownColor: AppColors.card,
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              'تلقائي (المدير العام والمعتمدين)',
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryText,
                              ),
                            ),
                          ),
                          ..._recipients.map(
                            (r) => DropdownMenuItem<String?>(
                              value: r['id'],
                              child: Text(
                                r['name']!,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(fontSize: 11),
                              ),
                            ),
                          ),
                        ],
                        onChanged:
                            (val) => setDialogState(() => recipient = val),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: notesCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'ملاحظات الإغلاق والتوقيعات',
                          labelStyle: GoogleFonts.cairo(fontSize: 11),
                          filled: true,
                          fillColor: AppColors.card,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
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
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final cubit = context.read<AttendanceCubit>();
                      Navigator.pop(ctx);
                      final ok = await cubit.closeAndSubmitSheet(
                        sheet.id,
                        recipientUserId: recipient,
                        notes: notesCtrl.text.trim(),
                      );
                      if (mounted && ok) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'تم إغلاق دورة الشيت وإرسالها للاعتماد بنجاح 🚀',
                              style: GoogleFonts.cairo(),
                            ),
                            backgroundColor: AppColors.emerald,
                          ),
                        );
                      }
                    },
                    child: Text(
                      'إغلاق وإرسال الشيت',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              );
            },
          ),
    );
  }

  Future<void> _exportSheetCsv(
    MonthlySheetModel sheet,
    List<AttendanceRecordModel> records,
  ) async {
    final cubit = context.read<AttendanceCubit>();
    final exportData = await cubit.exportSheetToExcel(
      month: sheet.month,
      year: sheet.year,
      cutoffDay: sheet.cutoffDay,
      title: sheet.title,
    );
    if (mounted) {
      _showExcelPreviewModal(exportData, sheet.title);
    }
  }

  Future<void> _showExportDialog() async {
    final cubit = context.read<AttendanceCubit>();
    final now = DateTime.now();
    final exportData = await cubit.exportSheetToExcel(
      month: now.month,
      year: now.year,
      cutoffDay: 25,
      title: 'كشف الحضور الشامل',
    );
    if (mounted) {
      _showExcelPreviewModal(exportData, 'كشف الحضور الشامل');
    }
  }

  Widget _buildExportSummaryRow(
    String label,
    String value, {
    bool highlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color:
            highlight
                ? AppColors.emerald.withValues(alpha: 0.12)
                : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
                color: highlight ? AppColors.emerald : AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: highlight ? AppColors.emerald : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  void _showExcelPreviewModal(
    AttendanceExcelExportData exportData,
    String title,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (ctx) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.table_chart_rounded,
                      color: AppColors.emerald,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تصدير ملف Excel منسق (.xlsx): $title',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const HelpIconButton(
                      topicId: 'attendance_export',
                      size: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'ملف Excel أصلي (.xlsx) منسق بالكامل من اليمين لليسار ويحتوي على 3 شيتات منفصلة: (1) ملخص المرتبات، (2) سجل الحضور اليومي بمعادلات جمع تلقائية، (3) طلبات الأوفرتايم وحالات اعتمادها.',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    children: [
                      _buildExportSummaryRow(
                        'إجمالي أيام الحضور المسجلة',
                        '${exportData.daysCount} يوم',
                      ),
                      const Divider(height: 1),
                      _buildExportSummaryRow(
                        'ساعات العمل الأساسية',
                        '${exportData.totalRegularHours.toStringAsFixed(2)} ساعة',
                      ),
                      const Divider(height: 1),
                      _buildExportSummaryRow(
                        'إضافي الدوام اليومي',
                        '${exportData.totalAttendanceOvertime.toStringAsFixed(2)} ساعة',
                      ),
                      const Divider(height: 1),
                      _buildExportSummaryRow(
                        'طلبات الأوفرتايم المعتمدة',
                        '${exportData.approvedOvertimeHours.toStringAsFixed(2)} ساعة',
                      ),
                      const Divider(height: 1),
                      _buildExportSummaryRow(
                        'طلبات الأوفرتايم قيد المراجعة (${exportData.overtimeRequestsCount} طلب)',
                        '${exportData.pendingOvertimeHours.toStringAsFixed(2)} ساعة',
                      ),
                      const Divider(height: 6),
                      _buildExportSummaryRow(
                        'إجمالي ساعات الإضافي المستحقة',
                        '${exportData.grandTotalOvertime.toStringAsFixed(2)} ساعة',
                        highlight: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.emerald,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.file_download_rounded),
                  label: Text(
                    'تصدير وفتح ملف Excel المنسق (.xlsx)',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () async {
                    try {
                      final dir = await getTemporaryDirectory();
                      final ts = DateTime.now().millisecondsSinceEpoch;
                      final file = File(
                        '${dir.path}${Platform.pathSeparator}MTI_Attendance_Overtime_$ts.xlsx',
                      );
                      await file.writeAsBytes(
                        exportData.xlsxBytes,
                        flush: true,
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      final res = await OpenFilex.open(file.path);
                      if (!mounted) return;
                      if (res.type != ResultType.done) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'تم حفظ الكشف في ${file.path}، تعذر فتحه تلقائياً: ${res.message}',
                              style: GoogleFonts.cairo(),
                            ),
                            backgroundColor: Colors.orange.shade800,
                          ),
                        );
                      }
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'فشل تصدير كشف الحضور: $e',
                            style: GoogleFonts.cairo(),
                          ),
                          backgroundColor: AppColors.rose,
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
    );
  }
}
