import '../../../core/widgets/corporate_glass_background.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../core/storage/storage_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../attendance/logic/attendance_cubit.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../daily_reports/presentation/create_report_screen.dart';
import '../../documents/presentation/documents_screen.dart';
import '../../tasks/presentation/tasks_screen.dart';
import '../data/project_model.dart';
import '../data/projects_repository.dart';
import '../logic/projects_cubit.dart';

class ProjectDetailsScreen extends StatefulWidget {
  final ProjectModel project;

  const ProjectDetailsScreen({super.key, required this.project});

  @override
  State<ProjectDetailsScreen> createState() => _ProjectDetailsScreenState();
}

class _ProjectDetailsScreenState extends State<ProjectDetailsScreen> {
  final ProjectsRepository _repository = ProjectsRepository();
  late ProjectModel _project;
  List<SiteModel> _sites = [];
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _teams = [];
  bool _isLoadingDetails = false;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _project = widget.project;
    _sites = widget.project.sites;
    _fetchLatestDetails();
  }

  Future<void> _fetchLatestDetails() async {
    setState(() => _isLoadingDetails = true);
    try {
      final details = await _repository.getProjectDetails(_project.id);
      final sites = await _repository.getSites(projectId: _project.id);
      final members = await _repository.getProjectMembers(_project.id);
      final teams = await _repository.getProjectTeams(_project.id);

      if (mounted) {
        setState(() {
          if (details != null) _project = details;
          _sites = sites;
          _members = members;
          _teams = teams;
          _isLoadingDetails = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingDetails = false);
    }
  }

  Future<void> _updateProgress(double newProgress) async {
    setState(() => _isUpdating = true);
    final updatedData = {
      'name': _project.name,
      if (_project.clientName != null) 'clientName': _project.clientName,
      if (_project.description != null) 'description': _project.description,
      'progressPercentage': newProgress,
      'status': _project.status ?? 'Active',
    };

    final success = await _repository.updateProject(_project.id, updatedData);
    if (mounted) {
      setState(() {
        _isUpdating = false;
        if (success) {
          _project = _project.copyWith(progressPercentage: newProgress);
        }
      });

      if (success) {
        context.read<ProjectsCubit>().loadProjectsAndSites(silent: true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم تحديث نسبة الإنجاز الهندسي إلى ${newProgress.toStringAsFixed(0)}% بنجاح 🚀',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _repository.lastError ??
                  'تعذر حفظ التحديث على السيرفر، يرجى المحاولة لاحقاً',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    }
  }

  Future<void> _updateStatus(String newStatus) async {
    setState(() => _isUpdating = true);
    final updatedData = {
      'name': _project.name,
      if (_project.clientName != null) 'clientName': _project.clientName,
      if (_project.description != null) 'description': _project.description,
      'progressPercentage': _project.progressPercentage,
      'status': newStatus,
    };

    final success = await _repository.updateProject(_project.id, updatedData);
    if (mounted) {
      setState(() {
        _isUpdating = false;
        if (success) {
          _project = _project.copyWith(status: newStatus);
        }
      });

      if (success) {
        context.read<ProjectsCubit>().loadProjectsAndSites(silent: true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم تغيير حالة المشروع بنجاح ✅',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _repository.lastError ?? 'تعذر تغيير حالة المشروع على السيرفر',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    }
  }

  void _showEditProjectDialog() {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: _project.name);
    final clientCtrl = TextEditingController(text: _project.clientName ?? '');
    final descCtrl = TextEditingController(text: _project.description ?? '');
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'تعديل بيانات المشروع',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameCtrl,
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'اسم المشروع مطلوب'
                                    : null,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'اسم المشروع *',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: clientCtrl,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'اسم العميل',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: descCtrl,
                        maxLines: 3,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'الوصف',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: Text('إلغاء', style: GoogleFonts.cairo()),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed:
                      isSaving
                          ? null
                          : () async {
                            if (!formKey.currentState!.validate()) return;
                            setDialogState(() => isSaving = true);
                            final name = nameCtrl.text.trim();
                            final client = clientCtrl.text.trim();
                            final desc = descCtrl.text.trim();
                            final ok = await _repository
                                .updateProject(_project.id, {
                                  'name': name,
                                  'clientName': client.isNotEmpty ? client : null,
                                  'description': desc.isNotEmpty ? desc : null,
                                  'progressPercentage':
                                      _project.progressPercentage,
                                  'status': _project.status ?? 'Active',
                                });
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              if (ok) {
                                setState(() {
                                  _project = _project.copyWith(
                                    name: name,
                                    clientName: client.isNotEmpty ? client : null,
                                    description: desc.isNotEmpty ? desc : null,
                                  );
                                });
                                this.context
                                    .read<ProjectsCubit>()
                                    .loadProjectsAndSites(silent: true);
                              }
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'تم تحديث بيانات المشروع بنجاح ✅'
                                        : (_repository.lastError ??
                                            'فشل تحديث بيانات المشروع'),
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor:
                                      ok ? AppColors.emerald : AppColors.rose,
                                ),
                              );
                            }
                          },
                  child: Text(
                    isSaving ? 'جاري الحفظ...' : 'حفظ التعديلات',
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

  void _showAddSiteDialog() {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'إضافة موقع ميداني للمشروع',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: codeCtrl,
                        style: GoogleFonts.outfit(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'كود الموقع (اختياري)',
                          hintText: 'SITE-01',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: nameCtrl,
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'اسم الموقع مطلوب'
                                    : null,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'اسم الموقع *',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: addressCtrl,
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'عنوان الموقع مطلوب'
                                    : null,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'العنوان *',
                          hintText: 'مثال: القاهرة الجديدة - التجمع الخامس',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: descCtrl,
                        maxLines: 2,
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'وصف الموقع مطلوب'
                                    : null,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'وصف الموقع *',
                          hintText: 'مثال: مبنى الإدارة والمراقبة',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: Text('إلغاء', style: GoogleFonts.cairo()),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed:
                      isSaving
                          ? null
                          : () async {
                            if (!formKey.currentState!.validate()) return;
                            setDialogState(() => isSaving = true);
                            final code =
                                codeCtrl.text.trim().isNotEmpty
                                    ? codeCtrl.text.trim()
                                    : 'SITE-${DateTime.now().millisecondsSinceEpoch % 10000}';
                            final ok = await _repository
                                .createSite(_project.id, {
                                  'code': code,
                                  'name': nameCtrl.text.trim(),
                                  'address': addressCtrl.text.trim(),
                                  'description': descCtrl.text.trim(),
                                  'status': 'Active',
                                });
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              if (ok) {
                                await _fetchLatestDetails();
                                this.context
                                    .read<ProjectsCubit>()
                                    .loadProjectsAndSites(silent: true);
                              }
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'تمت إضافة الموقع الميداني بنجاح ✅'
                                        : (_repository.lastError ??
                                            'فشل إضافة الموقع'),
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor:
                                      ok ? AppColors.emerald : AppColors.rose,
                                ),
                              );
                            }
                          },
                  child: Text(
                    isSaving ? 'جاري الحفظ...' : 'إضافة الموقع',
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

  void _confirmDeleteProject() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(
            'حذف المشروع',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'هل أنت متأكد من حذف مشروع "${_project.name}"؟',
            style: GoogleFonts.cairo(fontSize: 13),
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
                Navigator.pop(ctx);
                setState(() => _isUpdating = true);
                final ok = await _repository.deleteProject(_project.id);
                if (!mounted) return;
                setState(() => _isUpdating = false);
                if (ok) {
                  context.read<ProjectsCubit>().loadProjectsAndSites(
                    silent: true,
                  );
                  Navigator.of(context).pop();
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'تم حذف المشروع بنجاح'
                          : (_repository.lastError ?? 'تعذر حذف المشروع'),
                      style: GoogleFonts.cairo(),
                    ),
                    backgroundColor: ok ? AppColors.emerald : AppColors.rose,
                  ),
                );
              },
              child: Text(
                'حذف',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Color statusColor = const Color(0xFF059669);
    String statusLabel = _project.status ?? 'Active';
    final stLower = statusLabel.toLowerCase();
    if (stLower.contains('active') || stLower.contains('نشط')) {
      statusColor = const Color(0xFF059669);
      statusLabel = 'نشط ميدانياً';
    } else if (stLower.contains('complete') || stLower.contains('مكتمل')) {
      statusColor = const Color(0xFF7C3AED);
      statusLabel = 'مكتمل ومسلّم';
    } else if (stLower.contains('pending') || stLower.contains('معلق')) {
      statusColor = const Color(0xFFD97706);
      statusLabel = 'قيد التحضير';
    } else {
      statusColor = AppColors.royalBlue;
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.brandNavy,
        iconTheme: const IconThemeData(color: AppColors.brandNavy),
        actionsIconTheme: const IconThemeData(color: AppColors.primary),
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.brandNavy,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          _project.name,
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: AppColors.brandNavy,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: AppColors.neonBlue.withValues(alpha: 0.45),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث بيانات المشروع',
            icon:
                (_isLoadingDetails || _isUpdating)
                    ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                    : const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.primary,
                    ),
            onPressed:
                (_isLoadingDetails || _isUpdating) ? null : _fetchLatestDetails,
          ),
          if (context.watch<ProjectsCubit>().canManageProject(_project.id) ||
              (context.watch<AuthCubit>().currentUser != null &&
                  (context.watch<AuthCubit>().currentUser!.isAdmin ||
                      context.watch<AuthCubit>().currentUser!.hasPermission(
                        'Projects.Delete',
                      ))))
            PopupMenuButton<String>(
              icon: const Icon(
                Icons.more_vert_rounded,
                color: AppColors.brandNavy,
              ),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              onSelected: (val) {
                if (val == 'progress') {
                  _showProgressDialog();
                } else if (val == 'status') {
                  _showStatusDialog();
                } else if (val == 'edit') {
                  _showEditProjectDialog();
                } else if (val == 'add_site') {
                  _showAddSiteDialog();
                } else if (val == 'delete') {
                  _confirmDeleteProject();
                }
              },
              itemBuilder: (ctx) {
                final canManage =
                    ctx.read<ProjectsCubit>().canManageProject(_project.id);
                final user = ctx.read<AuthCubit>().currentUser;
                final canDelete = user != null && user.canDelete;
                return [
                  if (canManage) ...[
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.edit_rounded,
                            size: 18,
                            color: AppColors.royalBlue,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'تعديل بيانات المشروع',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'add_site',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.add_location_alt_rounded,
                            size: 18,
                            color: AppColors.emerald,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'إضافة موقع ميداني',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'progress',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.trending_up_rounded,
                            size: 18,
                            color: AppColors.royalBlue,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'تعديل نسبة الإنجاز',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'status',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.flag_rounded,
                            size: 18,
                            color: Color(0xFF0EA5E9),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'تغيير حالة المشروع',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (canDelete)
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.rose,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'حذف المشروع',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.rose,
                            ),
                          ),
                        ],
                      ),
                    ),
                ];
              },
            ),
        ],
      ),
      body: CorporateGlassBackground(
        logoOpacity: 0.12,
        child: RefreshIndicator(
          onRefresh: _fetchLatestDetails,
          color: AppColors.royalBlue,
          backgroundColor: Colors.white,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Project Header Card with Cover Image & Status
                _buildHeaderCard(statusColor, statusLabel),
                const SizedBox(height: 16),

                // Interactive Progress Cockpit
                _buildProgressCockpitCard(),
                const SizedBox(height: 18),

                // Quick Actions Hub
                _buildSectionTitle(
                  'لوحة التحكم والإجراءات السريعة للمشروع',
                  Icons.dashboard_customize_rounded,
                ),
                const SizedBox(height: 12),
                _buildQuickActionsGrid(),
                const SizedBox(height: 20),

                // Sub-sites List
                _buildSectionTitle(
                  'المواقع الميدانية التابعة للمشروع (${_sites.length})',
                  Icons.location_on_rounded,
                ),
                const SizedBox(height: 12),
                _buildSitesList(),
                const SizedBox(height: 20),

                // Project Members & Teams Assignments
                _buildSectionTitle(
                  'الأعضاء والفرق المعينة (${_members.length + _teams.length})',
                  Icons.group_add_rounded,
                ),
                const SizedBox(height: 12),
                _buildProjectAssignmentsSection(),
                const SizedBox(height: 20),

                // Project Contract & Meta Info
                _buildSectionTitle(
                  'بيانات وتفاصيل العقد الهندسي',
                  Icons.info_outline_rounded,
                ),
                const SizedBox(height: 12),
                _buildProjectDetailsMetaCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.royalBlue50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: AppColors.royalBlue),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: const Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderCard(Color statusColor, String statusLabel) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              if (_project.coverImageUrl != null &&
                  _project.coverImageUrl!.isNotEmpty)
                Image.network(
                  _project.coverImageUrl!,
                  headers: StorageService.authHeaders,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder:
                      (_, __, ___) => Image.asset(
                        AppAssets.buildingExterior,
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                )
              else
                Image.asset(
                  AppAssets.buildingExterior,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.1),
                        Colors.black.withValues(alpha: 0.6),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            statusLabel,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_project.code != null)
                Positioned(
                  top: 12,
                  right: 12,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.royalBlue.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          _project.code!,
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.royalBlue,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _project.name,
                  style: GoogleFonts.cairo(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                if (_project.clientName != null &&
                    _project.clientName!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.business_center_rounded,
                        size: 14,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'العميل: ${_project.clientName}',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ],
                if (_project.description != null &&
                    _project.description!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _project.description!,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: const Color(0xFF475569),
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCockpitCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.royalBlue50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.trending_up_rounded,
                      size: 16,
                      color: AppColors.royalBlue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'نسبة الإنجاز الميداني الإجمالية',
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              Text(
                '${_project.progressPercentage.toStringAsFixed(0)}%',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.royalBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (_project.progressPercentage / 100).clamp(0.0, 1.0),
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.royalBlue,
              ),
              minHeight: 10,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (context.watch<ProjectsCubit>().canManageProject(_project.id))
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _showProgressDialog,
                  icon: const Icon(Icons.edit_road_rounded, size: 16),
                  label: Text(
                    'تحديث نسبة الإنجاز 📈',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.30,
      children: [
        _buildActionTile(
          icon: Icons.add_photo_alternate_rounded,
          title: 'رفع تقرير ميداني',
          subtitle: 'توثيق الأعمال بالصور',
          color: AppColors.royalBlue,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (_) => CreateReportScreen(initialProjectId: _project.id),
              ),
            );
          },
        ),
        _buildActionTile(
          icon: Icons.draw_rounded,
          title: 'مخططات ومستندات',
          subtitle: 'CAD وشهادات الفحص',
          color: const Color(0xFF0EA5E9),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DocumentsScreen()),
            );
          },
        ),
        _buildActionTile(
          icon: Icons.checklist_rounded,
          title: 'مهام المشروع',
          subtitle: 'قوائم المهام والمسؤولين',
          color: const Color(0xFF0D9488),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TasksScreen()),
            );
          },
        ),
        _buildActionTile(
          icon: Icons.how_to_reg_rounded,
          title: 'تسجيل حضور بالمشروع',
          subtitle: 'إثبات الحضور بنقرة زر',
          color: const Color(0xFF059669),
          onTap: _quickCheckInProject,
        ),
      ],
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x060F172A),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 11.5,
                height: 1.2,
                color: const Color(0xFF0F172A),
              ),
              maxLines: 2,
              softWrap: true,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.cairo(
                fontSize: 10,
                height: 1.2,
                color: const Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
              maxLines: 2,
              softWrap: true,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSitesList() {
    if (_sites.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
        ),
        child: Center(
          child: Column(
            children: [
              const Icon(
                Icons.location_off_rounded,
                color: Color(0xFF94A3B8),
                size: 36,
              ),
              const SizedBox(height: 8),
              Text(
                'لم يتم ربط مواقع تنفيذية بهذا المشروع بعد',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children:
          _sites.map((site) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x060F172A),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0EA5E9).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: Color(0xFF0284C7),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          site.name,
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: const Color(0xFF0F172A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (site.location != null)
                          Text(
                            site.location!,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: const Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.royalBlue,
                      side: const BorderSide(color: Color(0xFFBFDBFE)),
                      backgroundColor: AppColors.royalBlue50,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (_) => CreateReportScreen(
                                initialProjectId: _project.id,
                                initialSiteId: site.id,
                              ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.post_add_rounded, size: 15),
                    label: Text(
                      'تقرير',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
    );
  }

  Future<Map<String, Set<String>>> _fetchSystemRolesByUserId() async {
    final map = <String, Set<String>>{};
    try {
      final res = await DioClient().dio.get(ApiConstants.chatContacts);
      final raw = res.data;
      final list =
          raw is List
              ? raw
              : (raw is Map && raw['data'] is List ? raw['data'] as List : []);
      for (final u in list) {
        if (u is! Map) continue;
        final id = (u['id'] ?? u['userId'])?.toString() ?? '';
        if (id.isEmpty) continue;
        final roles = <String>{};
        if (u['roles'] is List) {
          for (final r in (u['roles'] as List)) {
            roles.add(r.toString().trim().toLowerCase());
          }
        }
        final singleRole = u['role']?.toString().trim().toLowerCase();
        if (singleRole != null && singleRole.isNotEmpty) {
          roles.add(singleRole);
        }
        map[id] = roles;
      }
    } catch (_) {}
    return map;
  }

  bool _canUserBeProjectManager(Set<String>? systemRoles) {
    if (systemRoles == null || systemRoles.isEmpty) return false;
    return systemRoles.contains('projectmanager') ||
        systemRoles.contains('generalmanager') ||
        systemRoles.contains('admin') ||
        systemRoles.contains('superadmin') ||
        systemRoles.contains('systemadmin');
  }

  Future<void> _showAddMemberDialog() async {
    final dio = DioClient().dio;
    final existingIds =
        _members.map((m) => m['userId']?.toString() ?? '').toSet();
    final systemRolesById = await _fetchSystemRolesByUserId();

    final departments = <Map<String, String>>[];
    try {
      final res = await dio.get(ApiConstants.orgDepartments);
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
        if (d is List) {
          for (final dept in d) {
            if (dept is! Map) continue;
            final id = dept['id']?.toString() ?? '';
            if (id.isEmpty) continue;
            departments.add({
              'id': id,
              'name': dept['name']?.toString() ?? 'قسم',
            });
          }
        }
      }
    } catch (_) {}

    if (!mounted) return;
    if (departments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'لا توجد أقسام متاحة لجلب الأعضاء منها حالياً.',
            style: GoogleFonts.cairo(),
          ),
        ),
      );
      return;
    }

    String? selectedDeptId = departments.first['id'];
    List<Map<String, String>> candidates = [];
    String? selectedUserId;
    bool loadingDept = true;
    bool initialLoaded = false;
    String selectedRole = 'SiteEngineer';
    bool isPrimary = false;
    bool submitting = false;

    await showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder: (ctx, setModalState) {
              Future<void> fetchDeptMembers(String deptId) async {
                setModalState(() {
                  loadingDept = true;
                  candidates = [];
                  selectedUserId = null;
                });
                final list = <Map<String, String>>[];
                final seen = <String>{};
                try {
                  final res = await dio.get(
                    '${ApiConstants.orgDepartments}/$deptId/members',
                  );
                  if (res.statusCode == 200 && res.data != null) {
                    final d =
                        res.data is Map
                            ? (res.data['data'] ?? res.data)
                            : res.data;
                    if (d is List) {
                      for (final item in d) {
                        if (item is! Map) continue;
                        final id =
                            (item['userId'] ?? item['id'])?.toString() ?? '';
                        if (id.isEmpty ||
                            existingIds.contains(id) ||
                            !seen.add(id)) {
                          continue;
                        }
                        final name =
                            (item['userName'] ??
                                    item['fullName'] ??
                                    item['name'])
                                ?.toString() ??
                            'عضو';
                        final role = item['role']?.toString() ?? '';
                        list.add({'id': id, 'name': name, 'role': role});
                      }
                    }
                  }
                } catch (_) {}
                if (ctx.mounted && selectedDeptId == deptId) {
                  setModalState(() {
                    candidates = list;
                    selectedUserId =
                        list.isNotEmpty ? list.first['id'] : null;
                    loadingDept = false;
                  });
                }
              }

              if (!initialLoaded && selectedDeptId != null) {
                initialLoaded = true;
                Future(() => fetchDeptMembers(selectedDeptId!));
              }

              return AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                title: Text(
                  'إضافة عضو للمشروع',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedDeptId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'اختر القسم',
                        labelStyle: GoogleFonts.cairo(fontSize: 12),
                      ),
                      items:
                          departments
                              .map(
                                (d) => DropdownMenuItem<String>(
                                  value: d['id'],
                                  child: Text(
                                    d['name']!,
                                    style: GoogleFonts.cairo(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() => selectedDeptId = v);
                          fetchDeptMembers(v);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedUserId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText:
                            loadingDept
                                ? 'جاري تحميل أعضاء القسم...'
                                : candidates.isEmpty
                                ? 'لا يوجد أعضاء متاحون بهذا القسم'
                                : 'اختر الموظف من القسم',
                        labelStyle: GoogleFonts.cairo(fontSize: 12),
                      ),
                      items:
                          candidates
                              .map(
                                (u) => DropdownMenuItem<String>(
                                  value: u['id'],
                                  child: Text(
                                    u['role']!.isNotEmpty
                                        ? '${u['name']} (${u['role']})'
                                        : u['name']!,
                                    style: GoogleFonts.cairo(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (v) {
                        setModalState(() {
                          selectedUserId = v;
                          if (selectedRole == 'ProjectManager' &&
                              !_canUserBeProjectManager(systemRolesById[v])) {
                            selectedRole = 'SiteEngineer';
                          }
                        });
                      },
                    ),
                      const SizedBox(height: 12),
                      Builder(
                        builder: (_) {
                          final canBePm = _canUserBeProjectManager(
                            systemRolesById[selectedUserId],
                          );
                          final roleOptions = [
                            const ('SiteEngineer', 'مهندس موقع'),
                            if (canBePm)
                              const ('ProjectManager', 'مدير مشروع'),
                            const ('Supervisor', 'مشرف ميداني'),
                            const ('Coordinator', 'منسق مشروع'),
                            const ('Observer', 'مراقب'),
                          ];
                          if (!roleOptions.any((r) => r.$1 == selectedRole)) {
                            selectedRole = 'SiteEngineer';
                          }
                          return DropdownButtonFormField<String>(
                            value: selectedRole,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'الدور في المشروع',
                              labelStyle: GoogleFonts.cairo(fontSize: 12),
                            ),
                            items:
                                roleOptions
                                    .map(
                                      (r) => DropdownMenuItem<String>(
                                        value: r.$1,
                                        child: Text(
                                          r.$2,
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setModalState(() => selectedRole = v);
                              }
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'عضو رئيسي بالمشروع',
                          style: GoogleFonts.cairo(fontSize: 12),
                        ),
                        value: isPrimary,
                        onChanged: (v) => setModalState(() => isPrimary = v),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: submitting ? null : () => Navigator.pop(ctx),
                      child: Text('إلغاء', style: GoogleFonts.cairo()),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.royalBlue,
                        foregroundColor: Colors.white,
                      ),
                      onPressed:
                          submitting || selectedUserId == null
                              ? null
                              : () async {
                                setModalState(() => submitting = true);
                                final ok = await _repository.addProjectMember(
                                  _project.id,
                                  userId: selectedUserId!,
                                  projectRole: selectedRole,
                                  isPrimary: isPrimary,
                                );
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                                if (ok) {
                                  await _fetchLatestDetails();
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تمت إضافة العضو للمشروع بنجاح ✓',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                  }
                                } else if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        _repository.lastError ??
                                            'فشل إضافة العضو',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                }
                              },
                      child:
                          submitting
                              ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                              : Text('إضافة', style: GoogleFonts.cairo()),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Future<void> _showAddTeamDialog() async {
    final dio = DioClient().dio;
    List<dynamic> rawList = [];
    try {
      final res = await dio.get(ApiConstants.orgTeams);
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
        if (d is List) rawList = d;
      }
    } catch (_) {}

    final existingTeamIds =
        _teams.map((t) => t['teamId']?.toString() ?? '').toSet();
    final candidates = <Map<String, String>>[];
    for (final item in rawList) {
      if (item is! Map) continue;
      final id = item['id']?.toString() ?? '';
      if (id.isEmpty || existingTeamIds.contains(id)) continue;
      final name = item['name']?.toString() ?? 'فريق';
      final dept = item['departmentName']?.toString() ?? '';
      final count = (item['membersCount'] as num?)?.toInt() ?? 0;
      candidates.add({
        'id': id,
        'name': name,
        'dept': dept,
        'count': '$count',
      });
    }

    if (!mounted) return;
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'لا توجد أقسام أو فرق إضافية متاحة للتعيين حالياً.',
            style: GoogleFonts.cairo(),
          ),
        ),
      );
      return;
    }

    String? selectedTeamId = candidates.first['id'];
    final roleCtrl = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setModalState) => AlertDialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  title: Text(
                    'إسناد قسم / فريق للمشروع',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        value: selectedTeamId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'اختر القسم / الفريق',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                        items:
                            candidates
                                .map(
                                  (t) => DropdownMenuItem<String>(
                                    value: t['id'],
                                    child: Text(
                                      t['dept']!.isNotEmpty
                                          ? '${t['dept']} - ${t['name']} (${t['count']} عضو)'
                                          : '${t['name']} (${t['count']} عضو)',
                                      style: GoogleFonts.cairo(fontSize: 12),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                        onChanged:
                            (v) => setModalState(() => selectedTeamId = v),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: roleCtrl,
                        decoration: InputDecoration(
                          labelText: 'دور الفريق بالمشروع (اختياري)',
                          hintText: 'مثال: تنفيذ التركيبات / التطوير',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: submitting ? null : () => Navigator.pop(ctx),
                      child: Text('إلغاء', style: GoogleFonts.cairo()),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emerald,
                        foregroundColor: Colors.white,
                      ),
                      onPressed:
                          submitting || selectedTeamId == null
                              ? null
                              : () async {
                                setModalState(() => submitting = true);
                                final ok = await _repository.assignProjectTeam(
                                  _project.id,
                                  teamId: selectedTeamId!,
                                  teamRole: roleCtrl.text.trim(),
                                );
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                                if (ok) {
                                  await _fetchLatestDetails();
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم إسناد الفريق للمشروع بنجاح ✓',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                  }
                                } else if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        _repository.lastError ??
                                            'فشل إسناد الفريق',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                }
                              },
                      child:
                          submitting
                              ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                              : Text('إسناد', style: GoogleFonts.cairo()),
                    ),
                  ],
                ),
          ),
    );
  }

  Future<void> _showEditMemberRoleDialog(Map<String, dynamic> member) async {
    final memberId = member['id']?.toString() ?? '';
    if (memberId.isEmpty) return;
    final userId = member['userId']?.toString() ?? '';
    final name = member['userName']?.toString() ?? 'عضو';
    final systemRolesById = await _fetchSystemRolesByUserId();
    if (!mounted) return;
    final rawRole = member['projectRole']?.toString() ?? 'SiteEngineer';
    final canBePm =
        _canUserBeProjectManager(systemRolesById[userId]) ||
        rawRole == 'ProjectManager';
    final roleOptions = [
      if (canBePm) const ('ProjectManager', 'مدير مشروع'),
      const ('SiteEngineer', 'مهندس موقع'),
      const ('Supervisor', 'مشرف ميداني'),
      const ('Coordinator', 'منسق مشروع'),
      const ('Observer', 'مراقب'),
    ];
    String selectedRole =
        roleOptions.any((r) => r.$1 == rawRole) ? rawRole : 'SiteEngineer';
    bool isPrimary = member['isPrimary'] == true;
    bool submitting = false;

    await showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setModalState) => AlertDialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  title: Text(
                    'تغيير دور: $name',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        value: selectedRole,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'الدور في المشروع',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                        items:
                            roleOptions
                                .map(
                                  (r) => DropdownMenuItem<String>(
                                    value: r.$1,
                                    child: Text(
                                      r.$2,
                                      style: GoogleFonts.cairo(fontSize: 12),
                                    ),
                                  ),
                                )
                                .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => selectedRole = v);
                        },
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'عضو رئيسي بالمشروع',
                          style: GoogleFonts.cairo(fontSize: 12),
                        ),
                        value: isPrimary,
                        onChanged: (v) => setModalState(() => isPrimary = v),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: submitting ? null : () => Navigator.pop(ctx),
                      child: Text('إلغاء', style: GoogleFonts.cairo()),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.royalBlue,
                        foregroundColor: Colors.white,
                      ),
                      onPressed:
                          submitting
                              ? null
                              : () async {
                                setModalState(() => submitting = true);
                                final ok = await _repository
                                    .updateProjectMember(
                                      _project.id,
                                      memberId,
                                      projectRole: selectedRole,
                                      isPrimary: isPrimary,
                                    );
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                                if (ok) {
                                  await _fetchLatestDetails();
                                  if (mounted) {
                                    this.context
                                        .read<ProjectsCubit>()
                                        .loadManagedIds();
                                    ScaffoldMessenger.of(
                                      this.context,
                                    ).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم تحديث دور العضو بنجاح ✓',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                  }
                                } else if (mounted) {
                                  ScaffoldMessenger.of(
                                    this.context,
                                  ).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        _repository.lastError ??
                                            'تعذر تحديث دور العضو',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                }
                              },
                      child:
                          submitting
                              ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                              : Text('حفظ', style: GoogleFonts.cairo()),
                    ),
                  ],
                ),
          ),
    );
  }

  Widget _buildProjectAssignmentsSection() {
    final canManage =
        context.watch<ProjectsCubit>().canManageProject(_project.id);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الأعضاء (${_members.length})',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: const Color(0xFF0F172A),
                ),
              ),
              if (canManage)
                TextButton.icon(
                  onPressed: _showAddMemberDialog,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                  label: Text(
                    'إضافة عضو',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          if (_members.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'لا يوجد أعضاء معينون على هذا المشروع بعد.',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
            )
          else
            ..._members.map((m) {
              final memberId = m['id']?.toString() ?? '';
              final name = m['userName']?.toString() ?? 'عضو';
              final role = m['projectRole']?.toString() ?? '';
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.royalBlue.withValues(alpha: 0.1),
                  child: const Icon(
                    Icons.person_rounded,
                    size: 16,
                    color: AppColors.royalBlue,
                  ),
                ),
                title: Text(
                  name,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle:
                    role.isNotEmpty
                        ? Text(
                          role,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: const Color(0xFF64748B),
                          ),
                        )
                        : null,
                trailing:
                    canManage && memberId.isNotEmpty
                        ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'تغيير الدور',
                              icon: const Icon(
                                Icons.manage_accounts_rounded,
                                size: 18,
                                color: AppColors.royalBlue,
                              ),
                              onPressed: () => _showEditMemberRoleDialog(m),
                            ),
                            IconButton(
                              tooltip: 'إزالة العضو',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: AppColors.rose,
                              ),
                              onPressed: () async {
                                final ok = await _repository
                                    .removeProjectMember(
                                      _project.id,
                                      memberId,
                                    );
                                if (ok) {
                                  await _fetchLatestDetails();
                                  if (mounted) {
                                    context
                                        .read<ProjectsCubit>()
                                        .loadManagedIds();
                                  }
                                } else if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        _repository.lastError ??
                                            'تعذر إزالة العضو',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.rose,
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        )
                        : null,
              );
            }),
          const Divider(height: 20, color: Color(0xFFE2E8F0)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الأقسام والفرق (${_teams.length})',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: const Color(0xFF0F172A),
                ),
              ),
              if (canManage)
                TextButton.icon(
                  onPressed: _showAddTeamDialog,
                  icon: const Icon(
                    Icons.groups_rounded,
                    size: 16,
                    color: AppColors.emerald,
                  ),
                  label: Text(
                    'إسناد قسم/فريق',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.emerald,
                    ),
                  ),
                ),
            ],
          ),
          if (_teams.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'لا توجد فرق أو أقسام معينة على هذا المشروع بعد.',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
            )
          else
            ..._teams.map((t) {
              final ptId = t['id']?.toString() ?? '';
              final teamName = t['teamName']?.toString() ?? 'فريق';
              final teamRole = t['teamRole']?.toString() ?? '';
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.emerald.withValues(alpha: 0.1),
                  child: const Icon(
                    Icons.groups_rounded,
                    size: 16,
                    color: AppColors.emerald,
                  ),
                ),
                title: Text(
                  teamName,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle:
                    teamRole.isNotEmpty
                        ? Text(
                          teamRole,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: const Color(0xFF64748B),
                          ),
                        )
                        : null,
                trailing:
                    canManage && ptId.isNotEmpty
                        ? IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.rose,
                          ),
                          onPressed: () async {
                            final ok = await _repository.removeProjectTeam(
                              _project.id,
                              ptId,
                            );
                            if (ok) {
                              await _fetchLatestDetails();
                            } else if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    _repository.lastError ??
                                        'تعذر إزالة الفريق',
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor: AppColors.rose,
                                ),
                              );
                            }
                          },
                        )
                        : null,
              );
            }),
        ],
        ),
      ),
    );
  }

  Widget _buildProjectDetailsMetaCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildMetaRow('كود المشروع:', _project.code ?? 'غير مسجل'),
          const Divider(height: 18, color: Color(0xFFF1F5F9)),
          _buildMetaRow(
            'العميل المستفيد:',
            _project.clientName ?? 'شركة العاصمة للاستثمار الطبي',
          ),
          const Divider(height: 18, color: Color(0xFFF1F5F9)),
          _buildMetaRow(
            'تاريخ البدء:',
            _project.startDate?.split('T').first ?? 'محدد في العقد',
          ),
          const Divider(height: 18, color: Color(0xFFF1F5F9)),
          _buildMetaRow(
            'تاريخ التسليم المتوقع:',
            _project.endDate?.split('T').first ?? 'مستمر حتى الإنجاز',
          ),
        ],
      ),
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 12,
              color: const Color(0xFF64748B),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }

  void _quickCheckInProject() async {
    final cubit = context.read<AttendanceCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final firstSiteId = _sites.isNotEmpty ? _sites.first.id : null;

    final success = await cubit.checkIn(
      projectId: _project.id,
      siteId: firstSiteId,
      notes: 'تسجيل حضور سريع من شاشة إدارة المشروع: ${_project.name}',
    );

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'تم تسجيل حضورك في مشروع ${_project.name} بنجاح ⏱'
              : 'أنت مسجل حضورك بالفعل في هذا المشروع اليوم',
          style: GoogleFonts.cairo(),
        ),
        backgroundColor: success ? AppColors.emerald : AppColors.royalBlue,
      ),
    );
  }

  void _showProgressDialog() {
    double tempVal = _project.progressPercentage;
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              title: Text(
                'تحديث نسبة الإنجاز الهندسي',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: const Color(0xFF0F172A),
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${tempVal.toStringAsFixed(0)}%',
                    style: GoogleFonts.outfit(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: AppColors.royalBlue,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Slider(
                    value: tempVal,
                    min: 0,
                    max: 100,
                    divisions: 100,
                    activeColor: AppColors.royalBlue,
                    inactiveColor: const Color(0xFFE2E8F0),
                    onChanged: (val) => setDialogState(() => tempVal = val),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: Text(
                    'إلغاء',
                    style: GoogleFonts.cairo(
                      color: const Color(0xFF64748B),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(dialogCtx);
                    _updateProgress(tempVal);
                  },
                  child: Text(
                    'حفظ ونشر التحديث',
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

  void _showStatusDialog() {
    String selectedStatus = _project.status ?? 'Active';
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              title: Text(
                'تغيير حالة المشروع',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: const Color(0xFF0F172A),
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RadioListTile<String>(
                      title: Text(
                        'نشط ميدانياً (Active)',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      value: 'Active',
                      groupValue: selectedStatus,
                      activeColor: const Color(0xFF059669),
                      onChanged:
                          (v) => setDialogState(() => selectedStatus = v!),
                    ),
                    RadioListTile<String>(
                      title: Text(
                        'قيد التحضير (In Progress)',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      value: 'InProgress',
                      groupValue: selectedStatus,
                      activeColor: AppColors.royalBlue,
                      onChanged:
                          (v) => setDialogState(() => selectedStatus = v!),
                    ),
                    RadioListTile<String>(
                      title: Text(
                        'مكتمل ومسلّم (Completed)',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      value: 'Completed',
                      groupValue: selectedStatus,
                      activeColor: const Color(0xFF7C3AED),
                      onChanged:
                          (v) => setDialogState(() => selectedStatus = v!),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: Text(
                    'إلغاء',
                    style: GoogleFonts.cairo(
                      color: const Color(0xFF64748B),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(dialogCtx);
                    _updateStatus(selectedStatus);
                  },
                  child: Text(
                    'حفظ الحالة',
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
}
