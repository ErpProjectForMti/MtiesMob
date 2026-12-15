import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/storage/storage_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../auth/logic/auth_cubit.dart';
import '../data/project_model.dart';
import '../data/projects_repository.dart';
import '../../attendance/logic/attendance_cubit.dart';
import '../../daily_reports/presentation/create_report_screen.dart';
import '../logic/projects_cubit.dart';
import 'project_details_screen.dart';

class ProjectsScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;
  const ProjectsScreen({super.key, this.onNavigateTab});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedStatusFilter =
      'All'; // 'All', 'Active', 'In Progress', 'Completed'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    context.read<ProjectsCubit>().loadProjectsAndSites();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().currentUser;
    final projectsCubit = context.watch<ProjectsCubit>();
    final canCreateProject =
        projectsCubit.canCreateProjects ||
        (user != null && user.hasPermission('Projects.Create'));

    return Theme(
      data: AppTheme.currentTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton:
            canCreateProject
                ? Container(
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x66D6283A),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: FloatingActionButton.extended(
                    heroTag: 'projects_create_fab',
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    onPressed: _showCreateProjectDialog,
                    icon: const Icon(Icons.add_rounded, size: 22),
                    label: Text(
                      'مشروع جديد',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                )
                : null,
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
          leading: const MtiBackButton(),
          title: const MtiAppBarTitle('المشروعات والمواقع'),
          actions: [
            Center(
              child: MtiHeaderIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'تحديث البيانات',
                onPressed:
                    () => context.read<ProjectsCubit>().loadProjectsAndSites(),
              ),
            ),
            const SizedBox(width: 6),
            const HelpAppBarAction(topicId: 'projects_overview'),
            const SizedBox(width: 10),
          ],
          bottom: MtiPillTabBar(
            controller: _tabController,
            items: const [
              MtiPillTabItem(
                label: 'المشروعات الهندسية',
              ),
              MtiPillTabItem(
                label: 'المواقع الميدانية',
              ),
            ],
          ),
        ),
        body: CorporateGlassBackground(
          child: RefreshIndicator(
            onRefresh:
                () => context.read<ProjectsCubit>().loadProjectsAndSites(),
            color: AppColors.primary,
            backgroundColor: AppColors.surface,
            child: BlocBuilder<ProjectsCubit, ProjectsState>(
              builder: (context, state) {
                if (state is ProjectsLoading) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                if (state is ProjectsError) {
                  return MtiErrorState(
                    message: state.message,
                    onRetry:
                        () =>
                            context
                                .read<ProjectsCubit>()
                                .loadProjectsAndSites(),
                  );
                }

                if (state is ProjectsLoaded) {
                  return TabBarView(
                    controller: _tabController,
                    children: [
                      _buildProjectsTab(state.projects),
                      _buildSitesTab(state.sites),
                    ],
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );
  }

  // ==========================
  // PROJECTS TAB
  // ==========================
  Widget _buildProjectsTab(List<ProjectModel> projects) {
    // Calculate Mini KPI summary
    final totalProjects = projects.length;
    final activeProjects =
        projects.where((p) {
          final s = (p.status ?? '').toLowerCase();
          return s.contains('active') || s.contains('نشط') || s.contains('جار');
        }).length;
    final avgProgress =
        totalProjects > 0
            ? (projects.fold<double>(
                  0,
                  (sum, p) => sum + p.progressPercentage,
                ) /
                totalProjects)
            : 0.0;

    // Filter projects by search and status
    final filtered =
        projects.where((p) {
          if (_selectedStatusFilter != 'All') {
            final st = (p.status ?? '').toLowerCase();
            if (_selectedStatusFilter == 'Active' &&
                !st.contains('active') &&
                !st.contains('نشط')) {
              return false;
            }
            if (_selectedStatusFilter == 'Completed' &&
                !st.contains('complete') &&
                !st.contains('مكتمل')) {
              return false;
            }
          }

          if (_searchQuery.isNotEmpty) {
            final q = _searchQuery.toLowerCase();
            final name = p.name.toLowerCase();
            final code = (p.code ?? '').toLowerCase();
            final desc = (p.description ?? '').toLowerCase();
            return name.contains(q) || code.contains(q) || desc.contains(q);
          }
          return true;
        }).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        // Top 3 Mini-KPI Cards
        Row(
          children: [
            Expanded(
              child: _buildMiniKpi(
                title: 'إجمالي المشاريع',
                value: '$totalProjects',
                icon: Icons.apartment_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildMiniKpi(
                title: 'مشاريع نشطة',
                value: '$activeProjects',
                icon: Icons.play_circle_filled_rounded,
                color: AppColors.emerald,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildMiniKpi(
                title: 'متوسط الإنجاز',
                value: '${avgProgress.toStringAsFixed(0)}%',
                icon: Icons.pie_chart_outline_rounded,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Search Bar
        TextField(
          controller: _searchController,
          onChanged: (val) => setState(() => _searchQuery = val.trim()),
          decoration: InputDecoration(
            hintText: 'ابحث باسم المشروع، الكود، أو الوصف الفني...',
            hintStyle: GoogleFonts.cairo(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: AppColors.primaryText,
            ),
            suffixIcon:
                _searchQuery.isNotEmpty
                    ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                    : null,
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: AppColors.cardBorder,
                width: 1.5,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: AppColors.cardBorder,
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.royalBlue,
                width: 2.0,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Status Choice Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip('الكل', 'All'),
              const SizedBox(width: 8),
              _buildFilterChip('مشاريع نشطة', 'Active'),
              const SizedBox(width: 8),
              _buildFilterChip('مكتملة', 'Completed'),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Project Items List
        if (filtered.isEmpty)
          MtiEmptyState(
            icon: Icons.apartment_rounded,
            title:
                _searchQuery.isNotEmpty
                    ? 'لا توجد مشاريع هندسية مطابقة لبحثك'
                    : 'لا توجد مشاريع هندسية مخصصة لحسابك',
            subtitle:
                'يتم مزامنة المشاريع تلقائياً من خادم MTI حسب صلاحياتك الميدانية.',
          )
        else
          ...filtered.map((project) => _buildProjectCard(project)),
      ],
    );
  }

  Widget _buildMiniKpi({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return MtiCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      radius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 15, color: color),
              ),
              Text(
                value,
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 2,
            softWrap: true,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 10.5,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedStatusFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      showCheckmark: false,
      selectedColor: AppColors.chipActive,
      backgroundColor: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      labelStyle: GoogleFonts.cairo(
        fontSize: 13,
        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
        color: isSelected ? Colors.white : AppColors.tabText,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: isSelected ? AppColors.chipActive : AppColors.outline,
          width: 1.5,
        ),
      ),
      onSelected: (_) => setState(() => _selectedStatusFilter = value),
    );
  }

  Widget _buildProjectCard(ProjectModel project) {
    Color statusColor;
    String statusLabel = project.status ?? 'Active';
    final stLower = statusLabel.toLowerCase();
    if (stLower.contains('active') || stLower.contains('نشط')) {
      statusColor = AppColors.emerald;
      statusLabel = 'نشط ميدانياً';
    } else if (stLower.contains('complete') || stLower.contains('مكتمل')) {
      statusColor = AppColors.primary;
      statusLabel = 'مكتمل';
    } else if (stLower.contains('pending') || stLower.contains('معلق')) {
      statusColor = AppColors.amber;
      statusLabel = 'قيد المراجعة';
    } else {
      statusColor = AppColors.teal;
    }

    final hasCustomCover =
        project.coverImageUrl != null && project.coverImageUrl!.isNotEmpty;

    return MtiCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.zero,
      radius: 14,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProjectDetailsScreen(project: project),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(13),
            ),
            child:
                hasCustomCover
                    ? CachedNetworkImage(
                      imageUrl: project.coverImageUrl!,
                      httpHeaders: StorageService.authHeaders,
                      height: 110,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      memCacheWidth: 800,
                      placeholder:
                          (_, __) => Image.asset(
                            AppAssets.buildingExterior,
                            height: 110,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            cacheWidth: 720,
                          ),
                      errorWidget:
                          (_, __, ___) => Image.asset(
                            AppAssets.buildingExterior,
                            height: 110,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            cacheWidth: 720,
                          ),
                    )
                    : Image.asset(
                      AppAssets.buildingExterior,
                      height: 110,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      cacheWidth: 720,
                    ),
          ),

          // Project Details Area (Swiss Minimalist Layout)
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Status + Sites + Code Row
                Row(
                  children: [
                    MtiStatusBadge(label: statusLabel, color: statusColor),
                    if (project.sitesCount > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 13,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${project.sitesCount} مواقع',
                              style: GoogleFonts.cairo(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (project.code != null && project.code!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          project.code!,
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryText,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // Project Title
                Text(
                  project.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),

                if (project.description != null &&
                    project.description!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    project.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // Progress Bar & Percentage
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'نسبة الإنجاز الهندسي',
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      '${project.progressPercentage.toStringAsFixed(0)}%',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (project.progressPercentage / 100).clamp(0.0, 1.0),
                    backgroundColor: AppColors.cardEdge,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                    minHeight: 8,
                  ),
                ),

                // Dates info if available
                if (project.startDate != null || project.endDate != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${project.startDate ?? "بدء غير محدد"} ➔ ${project.endDate ?? "مستمر"}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                        Icon(
                          Icons.dashboard_customize_rounded,
                          size: 16,
                          color: AppColors.primaryText,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'دخول لوحة تحكم وإدارة المشروع ➔',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
    );
  }

  // ==========================
  // SITES TAB
  // ==========================
  Widget _buildSitesTab(List<SiteModel> sites) {
    if (sites.isEmpty) {
      return LayoutBuilder(
        builder:
            (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: const Icon(
                            Icons.location_on_rounded,
                            size: 46,
                            color: AppColors.teal,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'المواقع الميدانية التابعة للمشاريع',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'ستظهر هنا نقاط ومواقع العمل التنفيذية المخصصة لفرق التركيب والصيانة.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.textSecondary,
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

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: sites.length,
      itemBuilder: (context, index) {
        final site = sites[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AppColors.cardBorder),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _showSiteQuickActions(context, site),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.teal.withValues(alpha: 0.15),
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: AppColors.teal,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          site.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (site.code != null) ...[
                              Text(
                                'كود: ${site.code}',
                                style: GoogleFonts.outfit(
                                  fontSize: 11,
                                  color: AppColors.primaryText,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (site.location != null)
                              Expanded(
                                child: Text(
                                  site.location!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                          ],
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
                      color: AppColors.emerald.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.emerald.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      site.status ?? 'Active',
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
        );
      },
    );
  }

  void _showSiteQuickActions(BuildContext context, SiteModel site) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
                      Icons.location_on_rounded,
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
                          site.name,
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        if (site.location != null)
                          Text(
                            site.location!,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.how_to_reg_rounded,
                    color: AppColors.emerald,
                    size: 22,
                  ),
                ),
                title: Text(
                  'تسجيل حضور فوري بهذا الموقع',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  'إثبات الحضور الميداني بنقرة زر',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final success = await context.read<AttendanceCubit>().checkIn(
                    projectId: site.projectId,
                    siteId: site.id,
                    notes: 'تسجيل حضور من قائمة المواقع: ',
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          success
                              ? 'تم تسجيل حضورك بموقع  بنجاح ⏱'
                              : 'أنت مسجل حضورك بالفعل اليوم',
                          style: GoogleFonts.cairo(),
                        ),
                        backgroundColor:
                            success ? AppColors.emerald : AppColors.primary,
                      ),
                    );
                  }
                },
              ),
              Divider(height: 10, color: AppColors.cardBorder),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.post_add_rounded,
                    color: AppColors.primaryText,
                    size: 22,
                  ),
                ),
                title: Text(
                  'رفع تقرير ميداني لهذا الموقع',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  'توثيق الأعمال بالصور لهذا الموقع تحديداً',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (_) => CreateReportScreen(
                            initialProjectId: site.projectId,
                            initialSiteId: site.id,
                          ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  void _showCreateProjectDialog() {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final clientCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String selectedStatus = 'Active';
    bool isSaving = false;
    bool loadedOptions = false;
    final selectedDepartmentIds = <String>{};
    final loadingDeptIds = <String>{};
    final deptMembersCache = <String, List<Map<String, String>>>{};
    final userSystemRolesById = <String, Set<String>>{};
    List<Map<String, String>> departments = [];
    List<Map<String, dynamic>> allTeams = [];
    final selectedMemberIds = <String>{};
    final selectedTeamIds = <String>{};
    String? selectedManagerUserId;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> loadDeptMembers(String deptId, String deptName) async {
              if (deptMembersCache.containsKey(deptId) ||
                  loadingDeptIds.contains(deptId)) {
                return;
              }
              setDialogState(() => loadingDeptIds.add(deptId));
              final dio = DioClient().dio;
              final parsed = <Map<String, String>>[];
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
                    for (final u in d) {
                      if (u is! Map) continue;
                      final id = (u['userId'] ?? u['id'])?.toString() ?? '';
                      if (id.isEmpty || !seen.add(id)) continue;
                      final n =
                          (u['userName'] ?? u['fullName'] ?? u['name'])
                              ?.toString() ??
                          'عضو';
                      parsed.add({'id': id, 'name': n, 'dept': deptName});
                    }
                  }
                }
              } catch (_) {}
              if (ctx.mounted) {
                setDialogState(() {
                  deptMembersCache[deptId] = parsed;
                  loadingDeptIds.remove(deptId);
                });
              }
            }

            if (!loadedOptions) {
              loadedOptions = true;
              Future(() async {
                final dio = DioClient().dio;
                final parsedDepts = <Map<String, String>>[];
                try {
                  final cRes = await dio.get(ApiConstants.chatContacts);
                  final cRaw = cRes.data;
                  final cList =
                      cRaw is List
                          ? cRaw
                          : (cRaw is Map && cRaw['data'] is List
                              ? cRaw['data'] as List
                              : []);
                  for (final u in cList) {
                    if (u is! Map) continue;
                    final uid = (u['id'] ?? u['userId'])?.toString() ?? '';
                    if (uid.isEmpty) continue;
                    final rSet = <String>{};
                    if (u['roles'] is List) {
                      for (final r in (u['roles'] as List)) {
                        rSet.add(r.toString().trim().toLowerCase());
                      }
                    }
                    final singleR = u['role']?.toString().trim().toLowerCase();
                    if (singleR != null && singleR.isNotEmpty) {
                      rSet.add(singleR);
                    }
                    userSystemRolesById[uid] = rSet;
                  }
                } catch (_) {}
                try {
                  final res = await dio.get(ApiConstants.orgDepartments);
                  if (res.statusCode == 200 && res.data != null) {
                    final d =
                        res.data is Map
                            ? (res.data['data'] ?? res.data)
                            : res.data;
                    if (d is List) {
                      for (final dept in d) {
                        if (dept is! Map) continue;
                        final id = dept['id']?.toString() ?? '';
                        if (id.isEmpty) continue;
                        parsedDepts.add({
                          'id': id,
                          'name': dept['name']?.toString() ?? 'قسم',
                        });
                      }
                    }
                  }
                } catch (_) {}

                final parsedTeams = <Map<String, dynamic>>[];
                try {
                  final res = await dio.get(ApiConstants.orgTeams);
                  if (res.statusCode == 200 && res.data != null) {
                    final d =
                        res.data is Map
                            ? (res.data['data'] ?? res.data)
                            : res.data;
                    if (d is List) {
                      for (final t in d) {
                        if (t is! Map) continue;
                        final id = t['id']?.toString() ?? '';
                        if (id.isEmpty) continue;
                        parsedTeams.add({
                          'id': id,
                          'name': t['name']?.toString() ?? 'فريق',
                          'departmentId': t['departmentId']?.toString() ?? '',
                          'membersCount':
                              (t['membersCount'] as num?)?.toInt() ?? 0,
                        });
                      }
                    }
                  }
                } catch (_) {}

                if (ctx.mounted) {
                  setDialogState(() {
                    departments = parsedDepts;
                    allTeams = parsedTeams;
                  });
                }
              });
            }

            return AlertDialog(
              backgroundColor: AppColors.surface.withValues(alpha: 0.96),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'إنشاء مشروع هندسي جديد',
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
                          labelText: 'كود المشروع (اختياري)',
                          hintText: 'PRJ-2026-01',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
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
                          labelText: 'اسم العميل / الجهة',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: descCtrl,
                        maxLines: 2,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'وصف المشروع',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: selectedStatus,
                        decoration: InputDecoration(
                          labelText: 'الحالة',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'Active',
                            child: Text(
                              'نشط ميدانياً (Active)',
                              style: GoogleFonts.cairo(fontSize: 12),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Planning',
                            child: Text(
                              'قيد التخطيط (Planning)',
                              style: GoogleFonts.cairo(fontSize: 12),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'OnHold',
                            child: Text(
                              'معلق مؤقتاً (OnHold)',
                              style: GoogleFonts.cairo(fontSize: 12),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selectedStatus = val);
                          }
                        },
                      ),
                      if (departments.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            'الأقسام المشاركة بالمشروع (اختر قسماً أو أكثر):',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children:
                                departments.map((d) {
                                  final deptId = d['id']!;
                                  final deptName = d['name']!;
                                  final selected = selectedDepartmentIds
                                      .contains(deptId);
                                  return FilterChip(
                                    label: Text(
                                      deptName,
                                      style: GoogleFonts.cairo(fontSize: 11),
                                    ),
                                    selected: selected,
                                    selectedColor: AppColors.primary.withValues(
                                      alpha: 0.16,
                                    ),
                                    onSelected: (v) {
                                      setDialogState(() {
                                        if (v) {
                                          selectedDepartmentIds.add(deptId);
                                        } else {
                                          selectedDepartmentIds.remove(deptId);
                                          final validUserIds = <String>{};
                                          for (final id
                                              in selectedDepartmentIds) {
                                            for (final m
                                                in (deptMembersCache[id] ??
                                                    const [])) {
                                              validUserIds.add(m['id']!);
                                            }
                                          }
                                          selectedMemberIds.removeWhere(
                                            (uid) =>
                                                !validUserIds.contains(uid),
                                          );
                                          final validTeamIds =
                                              allTeams
                                                  .where(
                                                    (t) => selectedDepartmentIds
                                                        .contains(
                                                          t['departmentId'],
                                                        ),
                                                  )
                                                  .map(
                                                    (t) => t['id'].toString(),
                                                  )
                                                  .toSet();
                                          selectedTeamIds.removeWhere(
                                            (tid) =>
                                                !validTeamIds.contains(tid),
                                          );
                                        }
                                      });
                                      if (v) {
                                        loadDeptMembers(deptId, deptName);
                                      }
                                    },
                                  );
                                }).toList(),
                          ),
                        ),
                      ],
                      if (selectedDepartmentIds.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        if (loadingDeptIds.isNotEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        Builder(
                          builder: (_) {
                            final visibleUsers = <Map<String, String>>[];
                            final seenU = <String>{};
                            for (final dId in selectedDepartmentIds) {
                              for (final u
                                  in (deptMembersCache[dId] ?? const [])) {
                                if (seenU.add(u['id']!)) {
                                  visibleUsers.add(u);
                                }
                              }
                            }
                            final deptTeams =
                                allTeams
                                    .where(
                                      (t) =>
                                          selectedDepartmentIds.contains(
                                            t['departmentId'],
                                          ) &&
                                          ((t['membersCount'] as int?) ?? 0) >
                                              0,
                                    )
                                    .toList();

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (visibleUsers.isEmpty &&
                                    loadingDeptIds.isEmpty)
                                  Text(
                                    'لا يوجد أعضاء مسجلون في الأقسام المختارة.',
                                    style: GoogleFonts.cairo(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  )
                                else if (visibleUsers.isNotEmpty) ...[
                                  Text(
                                    'أعضاء الأقسام المختارة (${visibleUsers.length}):',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children:
                                        visibleUsers.map((u) {
                                          final id = u['id']!;
                                          final selected = selectedMemberIds
                                              .contains(id);
                                          return FilterChip(
                                            label: Text(
                                              '${u['name']} (${u['dept']})',
                                              style: GoogleFonts.cairo(
                                                fontSize: 11,
                                              ),
                                            ),
                                            selected: selected,
                                            selectedColor: AppColors.royalBlue
                                                .withValues(alpha: 0.16),
                                            onSelected: (v) {
                                              setDialogState(() {
                                                if (v) {
                                                  selectedMemberIds.add(id);
                                                } else {
                                                  selectedMemberIds.remove(id);
                                                }
                                              });
                                            },
                                          );
                                        }).toList(),
                                  ),
                                ],
                                if (deptTeams.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    'الفرق النشطة في الأقسام المختارة:',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children:
                                        deptTeams.map((t) {
                                          final id = t['id'].toString();
                                          final selected = selectedTeamIds
                                              .contains(id);
                                          return FilterChip(
                                            label: Text(
                                              '${t['name']} (${t['membersCount']})',
                                              style: GoogleFonts.cairo(
                                                fontSize: 11,
                                              ),
                                            ),
                                            selected: selected,
                                            selectedColor: AppColors.emerald
                                                .withValues(alpha: 0.18),
                                            onSelected: (v) {
                                              setDialogState(() {
                                                if (v) {
                                                  selectedTeamIds.add(id);
                                                } else {
                                                  selectedTeamIds.remove(id);
                                                }
                                              });
                                            },
                                          );
                                        }).toList(),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ],
                      if (selectedMemberIds.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Builder(
                          builder: (_) {
                            final selectedUsersList = <Map<String, String>>[];
                            final seenS = <String>{};
                            bool isEligiblePm(String? uid) {
                              if (uid == null) return false;
                              final rSet = userSystemRolesById[uid];
                              if (rSet == null || rSet.isEmpty) return false;
                              return rSet.contains('projectmanager') ||
                                  rSet.contains('generalmanager') ||
                                  rSet.contains('admin') ||
                                  rSet.contains('superadmin') ||
                                  rSet.contains('systemadmin');
                            }
                            for (final dId in selectedDepartmentIds) {
                              for (final u
                                  in (deptMembersCache[dId] ?? const [])) {
                                if (selectedMemberIds.contains(u['id']) &&
                                    isEligiblePm(u['id']) &&
                                    seenS.add(u['id']!)) {
                                  selectedUsersList.add(u);
                                }
                              }
                            }
                            if (selectedManagerUserId != null &&
                                !selectedUsersList.any(
                                  (u) => u['id'] == selectedManagerUserId,
                                )) {
                              selectedManagerUserId = null;
                            }
                            return DropdownButtonFormField<String?>(
                              value: selectedManagerUserId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'تحديد مدير للمشروع (اختياري)',
                                labelStyle: GoogleFonts.cairo(fontSize: 12),
                                prefixIcon: Icon(
                                  Icons.admin_panel_settings_outlined,
                                  size: 18,
                                  color: AppColors.primaryText,
                                ),
                              ),
                              items: [
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text(
                                    'بدون تحديد (الكل مهندسو موقع)',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                ...selectedUsersList.map(
                                  (u) => DropdownMenuItem<String?>(
                                    value: u['id'],
                                    child: Text(
                                      '${u['name']} (${u['dept']})',
                                      style: GoogleFonts.cairo(fontSize: 12),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged:
                                  (v) => setDialogState(
                                    () => selectedManagerUserId = v,
                                  ),
                            );
                          },
                        ),
                      ],
                      if (selectedMemberIds.isNotEmpty ||
                          selectedTeamIds.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            'المختارون للمشروع: ${selectedMemberIds.length} عضو • ${selectedTeamIds.length} فريق',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.emerald,
                            ),
                          ),
                        ),
                      ],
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
                            final repo = ProjectsRepository();
                            final name = nameCtrl.text.trim();
                            final code =
                                codeCtrl.text.trim().isNotEmpty
                                    ? codeCtrl.text.trim()
                                    : 'PRJ-${DateTime.now().millisecondsSinceEpoch % 100000}';
                            final ok = await repo.createProject({
                              'code': code,
                              'name': name,
                              if (clientCtrl.text.trim().isNotEmpty)
                                'clientName': clientCtrl.text.trim(),
                              if (descCtrl.text.trim().isNotEmpty)
                                'description': descCtrl.text.trim(),
                              'status': selectedStatus,
                              'progressPercentage': 0,
                              'startDate': DateTime.now().toIso8601String(),
                            });
                            final createdId = repo.lastCreatedProjectId;
                            if (ok &&
                                createdId != null &&
                                createdId.isNotEmpty &&
                                (selectedMemberIds.isNotEmpty ||
                                    selectedTeamIds.isNotEmpty)) {
                              await Future.wait([
                                ...selectedMemberIds.map(
                                  (uid) => repo.addProjectMember(
                                    createdId,
                                    userId: uid,
                                    projectRole:
                                        uid == selectedManagerUserId
                                            ? 'ProjectManager'
                                            : 'SiteEngineer',
                                    isPrimary: uid == selectedManagerUserId,
                                  ),
                                ),
                                ...selectedTeamIds.map(
                                  (tid) => repo.assignProjectTeam(
                                    createdId,
                                    teamId: tid,
                                  ),
                                ),
                              ]);
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              if (ok) {
                                await context
                                    .read<ProjectsCubit>()
                                    .loadProjectsAndSites();
                              }
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'تم إنشاء المشروع بنجاح ✅'
                                        : (repo.lastError ??
                                            'فشل إنشاء المشروع'),
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor:
                                      ok ? AppColors.emerald : AppColors.rose,
                                ),
                              );
                            }
                          },
                  child: Text(
                    isSaving ? 'جاري الحفظ...' : 'إنشاء المشروع',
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
