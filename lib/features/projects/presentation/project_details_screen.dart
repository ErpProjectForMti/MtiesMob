import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../attendance/logic/attendance_cubit.dart';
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

      if (mounted) {
        setState(() {
          if (details != null) _project = details;
          _sites = sites;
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
      'clientName': _project.clientName ?? 'شركة العاصمة للاستثمار الطبي',
      'description': _project.description ?? 'مشروع هندسي ميداني متكامل',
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
      'clientName': _project.clientName ?? 'شركة العاصمة للاستثمار الطبي',
      'description': _project.description ?? 'مشروع هندسي ميداني متكامل',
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
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Color statusColor = AppColors.emerald;
    String statusLabel = _project.status ?? 'Active';
    final stLower = statusLabel.toLowerCase();
    if (stLower.contains('active') || stLower.contains('نشط')) {
      statusColor = AppColors.emerald;
      statusLabel = 'نشط ميدانياً';
    } else if (stLower.contains('complete') || stLower.contains('مكتمل')) {
      statusColor = AppColors.secondary;
      statusLabel = 'مكتمل';
    } else if (stLower.contains('pending') || stLower.contains('معلق')) {
      statusColor = AppColors.primary;
      statusLabel = 'قيد التحضير';
    } else {
      statusColor = AppColors.teal;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _project.name,
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          overflow: TextOverflow.ellipsis,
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
                    : const Icon(Icons.refresh_rounded),
            onPressed:
                (_isLoadingDetails || _isUpdating) ? null : _fetchLatestDetails,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (val) {
              if (val == 'progress') {
                _showProgressDialog();
              } else if (val == 'status') {
                _showStatusDialog();
              }
            },
            itemBuilder:
                (_) => [
                  PopupMenuItem(
                    value: 'progress',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.trending_up_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'تعديل نسبة الإنجاز',
                          style: GoogleFonts.cairo(fontSize: 12),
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
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'تغيير حالة المشروع',
                          style: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchLatestDetails,
        color: AppColors.primary,
        backgroundColor: AppColors.surface,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Project Header Card with Image & Status
              _buildHeaderCard(statusColor, statusLabel),
              const SizedBox(height: 14),

              // Interactive Progress Cockpit
              _buildProgressCockpitCard(),
              const SizedBox(height: 16),

              // Quick Actions Hub (لوحة التحكم السريعة للمشروع)
              _buildSectionTitle(
                'لوحة التحكم والإجراءات السريعة للمشروع',
                Icons.dashboard_customize_rounded,
              ),
              const SizedBox(height: 10),
              _buildQuickActionsGrid(),
              const SizedBox(height: 18),

              // Sub-sites List
              _buildSectionTitle(
                'المواقع الميدانية التابعة للمشروع (${_sites.length})',
                Icons.location_on_rounded,
              ),
              const SizedBox(height: 10),
              _buildSitesList(),
              const SizedBox(height: 18),

              // Project Contract & Meta Info
              _buildSectionTitle(
                'بيانات وتفاصيل العقد الهندسي',
                Icons.info_outline_rounded,
              ),
              const SizedBox(height: 10),
              _buildProjectDetailsMetaCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderCard(Color statusColor, String statusLabel) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              if (_project.coverImageUrl != null &&
                  _project.coverImageUrl!.isNotEmpty)
                Image.network(
                  _project.coverImageUrl!,
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder:
                      (_, __, ___) => Image.asset(
                        AppAssets.buildingExterior,
                        height: 140,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                )
              else
                Image.asset(
                  AppAssets.buildingExterior,
                  height: 140,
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
                        Colors.transparent,
                        AppColors.card.withValues(alpha: 0.95),
                      ],
                      stops: const [0.3, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        statusLabel,
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_project.code != null)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      _project.code!,
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _project.name,
                  style: GoogleFonts.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (_project.clientName != null &&
                    _project.clientName!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.business_center_rounded,
                        size: 13,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'العميل: ${_project.clientName}',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.textSecondary,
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
  }

  Widget _buildProgressCockpitCard() {
    return Container(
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'نسبة الإنجاز الميداني الإجمالية',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${_project.progressPercentage.toStringAsFixed(0)}%',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: (_project.progressPercentage / 100).clamp(0.0, 1.0),
              backgroundColor: AppColors.inputBackground,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
              minHeight: 9,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: _showProgressDialog,
                icon: const Icon(Icons.edit_road_rounded, size: 16),
                label: Text(
                  'تحديث نسبة الإنجاز 📈',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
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
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.45,
      children: [
        _buildActionTile(
          icon: Icons.add_photo_alternate_rounded,
          title: 'رفع تقرير ميداني',
          subtitle: 'توثيق الأعمال بالصور',
          color: AppColors.primary,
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
          color: AppColors.secondary,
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
          color: AppColors.teal,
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
          color: AppColors.emerald,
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
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              subtitle,
              style: GoogleFonts.cairo(
                fontSize: 10,
                color: AppColors.textMuted,
              ),
              maxLines: 1,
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
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Center(
          child: Column(
            children: [
              const Icon(
                Icons.location_off_rounded,
                color: AppColors.textMuted,
                size: 32,
              ),
              const SizedBox(height: 8),
              Text(
                'لم يتم ربط مواقع تنفيذية بهذا المشروع بعد',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: AppColors.textSecondary,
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
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.cardBorder),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.teal.withValues(alpha: 0.15),
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: AppColors.teal,
                        size: 18,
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
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (site.location != null)
                            Text(
                              site.location!,
                              style: GoogleFonts.cairo(
                                fontSize: 10,
                                color: AppColors.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    TextButton.icon(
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
                      icon: const Icon(Icons.post_add_rounded, size: 16),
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
              ),
            );
          }).toList(),
    );
  }

  Widget _buildProjectDetailsMetaCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          _buildMetaRow('كود المشروع:', _project.code ?? 'غير مسجل'),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildMetaRow(
            'العميل المستفيد:',
            _project.clientName ?? 'شركة العاصمة للاستثمار الطبي',
          ),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildMetaRow(
            'تاريخ البدء:',
            _project.startDate?.split('T').first ?? 'محدد في العقد',
          ),
          const Divider(height: 14, color: AppColors.cardBorder),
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
        Text(
          label,
          style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted),
        ),
        Text(
          value,
          style: GoogleFonts.cairo(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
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
        backgroundColor: success ? AppColors.emerald : AppColors.primary,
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
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'تحديث نسبة الإنجاز الهندسي',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${tempVal.toStringAsFixed(0)}%',
                    style: GoogleFonts.outfit(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  Slider(
                    value: tempVal,
                    min: 0,
                    max: 100,
                    divisions: 100,
                    activeColor: AppColors.primary,
                    inactiveColor: AppColors.inputBackground,
                    onChanged: (val) => setDialogState(() => tempVal = val),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: Text('إلغاء', style: GoogleFonts.cairo()),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black87,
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
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'تغيير حالة المشروع',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RadioListTile<String>(
                      title: Text(
                        'نشط ميدانياً (Active)',
                        style: GoogleFonts.cairo(fontSize: 12),
                      ),
                      value: 'Active',
                      groupValue: selectedStatus,
                      activeColor: AppColors.emerald,
                      onChanged:
                          (v) => setDialogState(() => selectedStatus = v!),
                    ),
                    RadioListTile<String>(
                      title: Text(
                        'قيد التحضير (In Progress)',
                        style: GoogleFonts.cairo(fontSize: 12),
                      ),
                      value: 'InProgress',
                      groupValue: selectedStatus,
                      activeColor: AppColors.primary,
                      onChanged:
                          (v) => setDialogState(() => selectedStatus = v!),
                    ),
                    RadioListTile<String>(
                      title: Text(
                        'مكتمل ومسلّم (Completed)',
                        style: GoogleFonts.cairo(fontSize: 12),
                      ),
                      value: 'Completed',
                      groupValue: selectedStatus,
                      activeColor: AppColors.secondary,
                      onChanged:
                          (v) => setDialogState(() => selectedStatus = v!),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: Text('إلغاء', style: GoogleFonts.cairo()),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black87,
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
