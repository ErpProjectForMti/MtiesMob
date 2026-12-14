import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher_string.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../attendance/logic/attendance_cubit.dart';
import '../../daily_reports/presentation/create_report_screen.dart';
import '../../home/presentation/main_navigation_screen.dart';
import '../../projects/logic/projects_cubit.dart';
import '../../tasks/data/tasks_repository.dart';
import '../../tasks/presentation/widgets/create_task_dialog.dart';

class SitesOperationsScreen extends StatefulWidget {
  const SitesOperationsScreen({super.key});

  @override
  State<SitesOperationsScreen> createState() => _SitesOperationsScreenState();
}

class _SitesOperationsScreenState extends State<SitesOperationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DioClient _dio = DioClient();
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _sites = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  List<Map<String, dynamic>> _operations = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSites();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<dynamic> _extractList(dynamic data) {
    if (data == null) return [];
    if (data is List) return data;
    if (data is Map) {
      final nestedData =
          data['data'] ?? data['Data'] ?? data['result'] ?? data['Result'];
      if (nestedData is List) return nestedData;
      if (nestedData is Map) {
        final innerItems =
            nestedData['items'] ??
            nestedData['Items'] ??
            nestedData['data'] ??
            nestedData['Data'] ??
            nestedData['values'] ??
            nestedData['Values'];
        if (innerItems is List) return innerItems;
      }
      final directItems =
          data['items'] ??
          data['Items'] ??
          data['values'] ??
          data['Values'] ??
          data['records'] ??
          data['Records'];
      if (directItems is List) return directItems;
    }
    return [];
  }

  Future<void> _loadSites() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    List<dynamic> loadedSites = [];
    bool sitesEndpointFailed = false;
    try {
      final res = await _dio.dio.get(ApiConstants.sites);
      if (res.statusCode == 200 && res.data != null) {
        loadedSites = _extractList(res.data);
        debugPrint(
          '[SitesOperationsScreen] GET /api/Sites -> ${loadedSites.length} sites',
        );
      }
    } catch (e, stack) {
      sitesEndpointFailed = true;
      debugPrint('[SitesOperationsScreen] loadSites error: $e\n$stack');
    }

    // Fallback: if /api/Sites returned empty or failed, aggregate sites per accessible project
    if (loadedSites.isEmpty && mounted) {
      try {
        final projState = context.read<ProjectsCubit>().state;
        final projects =
            projState is ProjectsLoaded ? projState.projects : [];
        if (projects.isNotEmpty) {
          final seenIds = <String>{};
          for (final p in projects) {
            try {
              final res = await _dio.dio.get(
                '${ApiConstants.projects}/${p.id}/sites',
              );
              if (res.statusCode == 200 && res.data != null) {
                for (final raw in _extractList(res.data)) {
                  if (raw is Map) {
                    final id = raw['id']?.toString() ?? '';
                    if (id.isEmpty || seenIds.add(id)) {
                      loadedSites.add(raw);
                    }
                  }
                }
              }
            } catch (_) {}
          }
          debugPrint(
            '[SitesOperationsScreen] Fallback /Projects/{id}/sites -> ${loadedSites.length} sites',
          );
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _sites = loadedSites;
        if (sitesEndpointFailed && loadedSites.isEmpty) {
          _errorMessage = 'تعذر تحميل المواقع الميدانية من الخادم.';
        }
      });
    }

    try {
      final tasks = await TasksRepository().getTasks(allActive: false);
      if (mounted) {
        setState(() {
          _operations = tasks.map((t) {
            Color color = AppColors.primary;
            IconData icon = Icons.cable_rounded;
            final statusLower = t.status.toLowerCase();
            if (statusLower.contains('done') || statusLower.contains('complete')) {
              color = AppColors.emerald;
              icon = Icons.check_circle_outline_rounded;
            } else if (statusLower.contains('progress')) {
              color = AppColors.secondary;
              icon = Icons.pending_actions_rounded;
            } else if (t.priority.toLowerCase() == 'high' ||
                t.priority.toLowerCase() == 'critical') {
              color = AppColors.rose;
              icon = Icons.priority_high_rounded;
            }
            return {
              'id': t.id,
              'title': t.title,
              'site': t.siteName ?? t.projectName ?? 'الموقع الميداني',
              'status': t.displayStatus,
              'progress': t.progressPercentage.toInt(),
              'notes': t.description ?? '',
              'color': color,
              'icon': icon,
            };
          }).toList();
        });
      }
    } catch (e) {
      debugPrint('[SitesOperationsScreen] loadTasks error: $e');
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _showSiteActionsModal(dynamic site) {
    final siteId = site['id']?.toString() ?? '';
    final projectId = site['projectId']?.toString();
    final name = site['name']?.toString() ?? 'موقع ميداني';
    final code = site['code']?.toString() ?? 'SITE';
    final location = site['location']?.toString() ?? '';
    final lat = site['latitude'];
    final lng = site['longitude'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.teal.withValues(alpha: 0.15),
                    child: const Icon(
                      Icons.location_city_rounded,
                      color: AppColors.teal,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'كود: $code ${location.isNotEmpty ? "• $location" : ""}',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24, color: AppColors.cardBorder),

              Text(
                'التحكم والإجراءات الميدانية للموقع:',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),

              // Action 1: Check-in
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                leading: const Icon(
                  Icons.pin_drop_rounded,
                  color: AppColors.emerald,
                ),
                title: Text(
                  'تسجيل حضور في هذا الموقع',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  'إثبات تواجد مهندس الموقع بنظام ERP',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final messenger = ScaffoldMessenger.of(context);
                  final ok = await context.read<AttendanceCubit>().checkIn(
                    siteId: siteId,
                    projectId: projectId,
                    notes: 'تسجيل سريع من دليل المواقع',
                  );
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'تم تسجيل الحضور في $name بنجاح ✅'
                            : 'فشل تسجيل الحضور',
                      ),
                      backgroundColor: ok ? AppColors.emerald : AppColors.rose,
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),

              // Action 2: Start Work Session
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                leading: const Icon(
                  Icons.play_circle_fill_rounded,
                  color: AppColors.primary,
                ),
                title: Text(
                  'بدء جلسة عمل ميدانية (Work Session)',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  'احتساب الساعات التشغيلية لمشاريع المراقبة',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await _dio.dio.post(
                      ApiConstants.workSessionsStart,
                      data: {
                        if (projectId != null) 'projectId': projectId,
                        if (siteId.isNotEmpty) 'siteId': siteId,
                        'notes': 'بدء جلسة من دليل المواقع للموقع $name',
                      },
                    );
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'بدأت جلسة العمل الميدانية للموقع $name ⏱',
                          style: GoogleFonts.cairo(),
                        ),
                        backgroundColor: AppColors.emerald,
                      ),
                    );
                  } catch (e) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'تعذر بدء جلسة العمل للموقع $name — تأكد من عدم وجود جلسة نشطة أو من الاتصال بالخادم',
                          style: GoogleFonts.cairo(),
                        ),
                        backgroundColor: AppColors.rose,
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 8),

              // Action 3: Create Daily Report
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                leading: const Icon(
                  Icons.assignment_add,
                  color: AppColors.secondary,
                ),
                title: Text(
                  'رفع تقرير إنجاز يومي للموقع',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  'توثيق الأعمال والعمالة والمرفقات الهندسية',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (c) => CreateReportScreen(
                            initialProjectId: projectId,
                            initialSiteId: siteId,
                          ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),

              // Action 4: Create Task (only if user can manage this site's project)
              if (context.read<ProjectsCubit>().canManageProject(projectId))
                ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                leading: const Icon(
                  Icons.add_task_rounded,
                  color: AppColors.purple,
                ),
                title: Text(
                  'تكليف مهمة جديدة في هذا الموقع',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  'إسناد أعمال سحب كابلات أو تركيبات للفنيين',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  showDialog(
                    context: context,
                    builder:
                        (c) => CreateTaskDialog(
                          initialProjectId: projectId,
                          initialSiteId: siteId,
                        ),
                  );
                },
              ),

              // Action 5: Map GPS
              if (lat != null && lng != null) ...[
                const SizedBox(height: 8),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: AppColors.cardBorder),
                  ),
                  leading: const Icon(Icons.map_rounded, color: AppColors.teal),
                  title: Text(
                    'فتح موقع الـ GPS على الخريطة',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: Text(
                    'المسار الجغرافي وإحداثيات الموقع: $lat, $lng',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final url =
                        'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
                    await launchUrlString(
                      url,
                      mode: LaunchMode.externalApplication,
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _showOperationUpdateModal(Map<String, dynamic> op) {
    String currentStatus = op['status'] as String;
    double currentProgress = ((op['progress'] ?? 50) as num).toDouble();
    final notesController = TextEditingController(
      text: op['notes']?.toString() ?? '',
    );

    final statuses = [
      'مجدولة اليوم',
      'قيد المعايرة الفنية',
      'مكتمل بنسبة 85%',
      'تم الفحص والاختبار',
      'بانتظار موافقة الاستشاري',
      'مكتمل بنسبة 100%',
    ];

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: (op['color'] as Color).withValues(
                      alpha: 0.15,
                    ),
                    child: Icon(
                      op['icon'] as IconData,
                      color: op['color'] as Color,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'تحديث عملية الفحص والجودة',
                      style: GoogleFonts.cairo(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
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
                      op['title'] as String,
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      op['site'] as String,
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const Divider(height: 20, color: AppColors.cardBorder),

                    // Status Dropdown
                    Text(
                      'الحالة التشغيلية / الاعتماد:',
                      style: GoogleFonts.cairo(fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value:
                          statuses.contains(currentStatus)
                              ? currentStatus
                              : statuses.first,
                      isExpanded: true,
                      items:
                          statuses
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(
                                    s,
                                    style: GoogleFonts.cairo(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => currentStatus = val);
                        }
                      },
                    ),
                    const SizedBox(height: 14),

                    // Progress Slider
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'نسبة الإنجاز الفعلي:',
                          style: GoogleFonts.cairo(fontSize: 12),
                        ),
                        Text(
                          '${currentProgress.toInt()}%',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: currentProgress,
                      min: 0,
                      max: 100,
                      divisions: 20,
                      activeColor: AppColors.primary,
                      onChanged:
                          (val) => setDialogState(() => currentProgress = val),
                    ),
                    const SizedBox(height: 10),

                    // Notes
                    TextField(
                      controller: notesController,
                      maxLines: 3,
                      style: GoogleFonts.cairo(fontSize: 12),
                      decoration: InputDecoration(
                        labelText: 'ملاحظات الفحص والمعايرة الفنية',
                        labelStyle: GoogleFonts.cairo(fontSize: 12),
                        hintText:
                            'e.g. تم اختبار سرعة النقل والتأكد من جودة الصورة...',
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
                    final newProgress = currentProgress.toInt();
                    final newNotes = notesController.text.trim();
                    setState(() {
                      op['status'] = currentStatus;
                      op['progress'] = newProgress;
                      op['notes'] = newNotes;
                      if (currentProgress >= 100) {
                        op['color'] = AppColors.emerald;
                      }
                    });
                    final taskId = op['id']?.toString() ?? '';
                    if (taskId.isNotEmpty && !taskId.startsWith('op-')) {
                      await TasksRepository().updateTaskStatus(
                        id: taskId,
                        status: currentStatus,
                        progressPercentage: newProgress,
                        notes: newNotes,
                      );
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            'تم حفظ وتحديث حالة العملية الميدانية بنجاح ✅',
                            style: GoogleFonts.cairo(),
                          ),
                          backgroundColor: AppColors.emerald,
                        ),
                      );
                    }
                  },
                  child: Text(
                    'حفظ التحديث',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered =
        _sites.where((s) {
          if (_searchQuery.isEmpty) return true;
          final q = _searchQuery.toLowerCase();
          final name = (s['name'] ?? '').toString().toLowerCase();
          final code = (s['code'] ?? '').toString().toLowerCase();
          final loc = (s['location'] ?? '').toString().toLowerCase();
          return name.contains(q) || code.contains(q) || loc.contains(q);
        }).toList();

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
          leadingWidth: 66,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: const IconThemeData(color: AppColors.textPrimary),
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
            'المواقع والعمليات',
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
                tooltip: 'تحديث المواقع',
                onPressed: _loadSites,
              ),
            ),
            const SizedBox(width: 8),
            const HelpAppBarAction(topicId: 'sites_overview'),
            const SizedBox(width: 10),
          ],
          bottom: MtiPillTabBar(
            controller: _tabController,
            items: const [
              MtiPillTabItem(
                icon: Icons.pin_drop_rounded,
                label: 'دليل المواقع الميدانية',
              ),
              MtiPillTabItem(
                icon: Icons.security_rounded,
                label: 'التركيبات والاختبارات',
              ),
            ],
          ),
        ),
        body: CorporateGlassBackground(
          child: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Sites List
              _isLoading
                  ? const Center(
                    child: CircularProgressIndicator(color: AppColors.royalBlue),
                  )
                  : RefreshIndicator(
                    onRefresh: _loadSites,
                    color: AppColors.royalBlue,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (_errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: AppColors.rose.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.rose.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  color: AppColors.rose,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      color: AppColors.rose,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        // Search Bar
                        TextField(
                          controller: _searchController,
                          onChanged:
                              (val) => setState(() => _searchQuery = val.trim()),
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: const Color(0xFF0F172A),
                          ),
                          decoration: InputDecoration(
                            hintText:
                                'ابحث باسم الموقع أو الكود أو الإحداثيات...',
                            hintStyle: GoogleFonts.cairo(
                              fontSize: 12,
                              color: const Color(0xFF94A3B8),
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppColors.royalBlue,
                            ),
                            suffixIcon:
                                _searchQuery.isNotEmpty
                                    ? IconButton(
                                      icon: const Icon(
                                        Icons.clear_rounded,
                                        size: 18,
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                    : null,
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.85),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: 0.95),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: 0.95),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.royalBlue,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Sites Count Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'المواقع المسجلة بالمشاريع (${filtered.length}):',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: const Color(0xFF0F172A),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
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
                                'اضغط للتحكم والعمليات',
                                style: GoogleFonts.cairo(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.royalBlue,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (filtered.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.location_off_rounded,
                                    size: 48,
                                    color: Color(0xFF94A3B8),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'لا توجد مواقع مسجلة مطابقة للبحث',
                                    style: GoogleFonts.cairo(
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          ...filtered.map((s) => _buildSiteCard(s)),
                      ],
                    ),
                  ),

              // Tab 2: CCTV & Low-Current Operations Tracker
              _buildOperationsTracker(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSiteCard(dynamic site) {
    final name = site['name']?.toString() ?? 'موقع ميداني';
    final code = site['code']?.toString() ?? 'SITE';
    final location = site['location']?.toString() ?? 'غير محدد';
    final lat = site['latitude'];
    final lng = site['longitude'];
    final status = site['status']?.toString() ?? 'نشط';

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
          onTap: () => _showSiteActionsModal(site),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor:
                          AppColors.royalBlue.withValues(alpha: 0.12),
                      child: const Icon(
                        Icons.location_city_rounded,
                        color: AppColors.royalBlue,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: const Color(0xFF0F172A),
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
                        color: AppColors.emerald.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.emerald.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        status,
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.emerald,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.royalBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'كود: $code',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.royalBlue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(
                      Icons.place_outlined,
                      size: 13,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
                if (lat != null && lng != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.gps_fixed_rounded,
                          size: 12,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'الإحداثيات: $lat, $lng',
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'انقر لفتح لوحة العمليات والحضور ➔',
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

  Widget _buildOperationsTracker() {
    if (_operations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.engineering_outlined,
                  size: 48,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'لا توجد عمليات ميدانية حالياً',
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'لم يتم تعيين عمليات أو مهام فنية لمواقعك بعد.',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'سجل العمليات والتركيبات الميدانية واختبارات الجودة (CCTV & Low-Current):',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'اضغط على أي عملية لتحديث نسبة الإنجاز وحالة المعايرة الفنية.',
          style: GoogleFonts.cairo(
            fontSize: 11,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 12),
        ..._operations.map((op) {
          final color = op['color'] as Color;
          final icon = op['icon'] as IconData;
          final progress = (op['progress'] ?? 50) as int;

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
                onTap: () => _showOperationUpdateModal(op),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: color.withValues(alpha: 0.15),
                            child: Icon(icon, color: color, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  op['title'] as String,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  op['site'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: color.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              op['status'] as String,
                              style: GoogleFonts.cairo(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: color,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'نسبة الإنجاز الفني:',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                          Text(
                            '$progress%',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (progress / 100.0).clamp(0.0, 1.0),
                          backgroundColor: const Color(0xFFE2E8F0),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                          minHeight: 5,
                        ),
                      ),
                      if (op['notes'] != null &&
                          op['notes'].toString().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'ملاحظات: ${op['notes']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
