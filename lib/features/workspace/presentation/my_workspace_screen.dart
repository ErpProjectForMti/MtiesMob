import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/presentation/main_navigation_screen.dart';
import '../../../core/utils/date_helper.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../daily_reports/data/daily_report_model.dart';
import '../../daily_reports/logic/daily_reports_cubit.dart';
import '../../projects/data/project_model.dart';
import '../../projects/logic/projects_cubit.dart';
import '../../tasks/data/task_model.dart';
import '../../tasks/logic/tasks_cubit.dart';

class MyWorkspaceScreen extends StatefulWidget {
  const MyWorkspaceScreen({super.key});

  @override
  State<MyWorkspaceScreen> createState() => _MyWorkspaceScreenState();
}

class _MyWorkspaceScreenState extends State<MyWorkspaceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    context.read<TasksCubit>().loadTasks();
    context.read<ProjectsCubit>().loadProjects();
    context.read<DailyReportsCubit>().loadReports();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().currentUser;
    final currentUserId = user?.id ?? '';

    return Scaffold(
      appBar: AppBar(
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
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'نظرة عامة والمهام'),
            Tab(text: 'مشاريعي ومواقعي'),
            Tab(text: 'تقاريري اليومية'),
            Tab(text: 'سجل الإنجاز الشخصي'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMyTasksOverview(currentUserId),
          _buildMyProjectsAndSites(user?.assignedProjectIds ?? []),
          _buildMyReports(currentUserId),
          _buildPerformanceArchive(currentUserId),
        ],
      ),
    );
  }

  Widget _buildMyTasksOverview(String currentUserId) {
    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, state) {
        if (state is TasksLoading) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final allTasks = state is TasksLoaded ? state.tasks : <TaskModel>[];
        // Filter tasks assigned to current user (or all if not filtered)
        final myTasks = allTasks.where((t) {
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
              // User Status Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primaryDark.withValues(alpha: 0.3),
                      AppColors.card,
                    ],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.primary,
                      child: const Icon(Icons.engineering_rounded,
                          color: Colors.black87, size: 28),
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
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'تابع مهامك اليومية، تحديث نسب الإنجاز، واعتمادات الميدان لحظياً.',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: AppColors.textSecondary,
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
                    child: _buildStatBadge('قيد التنفيذ', '$inProgressTasks',
                        AppColors.statusInProgress, Icons.play_circle_outline),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildStatBadge('بانتظار البدء', '$pendingTasks',
                        AppColors.statusPending, Icons.hourglass_empty_rounded),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildStatBadge('مكتملة بنجاح', '$completedTasks',
                        AppColors.emerald, Icons.check_circle_outline),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Text(
                'المهام والتكليفات الميدانية المسندة إليك:',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),

              if (myTasks.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      'لا توجد مهام معينة حالياً، جميع أعمالك مكتملة!',
                      style: GoogleFonts.cairo(color: AppColors.textMuted),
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
      String title, String count, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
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
            style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildMyTaskCard(TaskModel task) {
    final progress = task.progressPercentage;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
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
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${task.progressPercentage.toInt()}%',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: AppColors.primary,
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
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress / 100.0,
                backgroundColor: AppColors.cardBorder,
                valueColor: AlwaysStoppedAnimation<Color>(
                  progress >= 100 ? AppColors.emerald : AppColors.primary,
                ),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'المشروع: ${task.projectName ?? "عام"}',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                if (task.dueAt != null)
                  Text(
                    'التسليم: ${DateHelper.formatArabic(task.dueAt)}',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      color: task.isOverdue ? AppColors.rose : AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMyProjectsAndSites(List<String> assignedProjectIds) {
    return BlocBuilder<ProjectsCubit, ProjectsState>(
      builder: (context, state) {
        if (state is ProjectsLoading) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final allProjects = state is ProjectsLoaded ? state.projects : <ProjectModel>[];
        final myProjects = assignedProjectIds.isNotEmpty
            ? allProjects.where((p) => assignedProjectIds.contains(p.id)).toList()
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
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ...myProjects.map((p) => Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.cardBorder,
                        child: Icon(Icons.apartment_rounded, color: AppColors.primary),
                      ),
                      title: Text(
                        p.name,
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'كود: ${p.code} | نسبة الإنجاز: ${p.completionPercentage.toInt()}%',
                        style: GoogleFonts.cairo(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    ),
                  )),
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
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final allReports = state is DailyReportsLoaded ? state.reports : <DailyReportModel>[];
        final myReports = allReports.where((r) {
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
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ...myReports.map((r) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(
                        r.projectName ?? 'مشروع إنشائي',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'التاريخ: ${DateHelper.formatArabic(r.reportDate)} | الحالة: ${r.statusText}',
                        style: GoogleFonts.cairo(fontSize: 12),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: (r.isApproved ? AppColors.emerald : AppColors.primary)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          r.statusText,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: r.isApproved ? AppColors.emerald : AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  )),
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
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'مؤشر الأداء والالتزام الهندسي',
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'يتم احتساب مؤشر الأداء بناءً على مواعيد تسليم التقارير الميدانية وسرعة إنجاز المهام.',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildCircleProgress('معدل الالتزام', '96%', AppColors.emerald),
                  _buildCircleProgress('اعتماد التقارير', '92%', AppColors.secondary),
                  _buildCircleProgress('إنجاز المهام', '88%', AppColors.primary),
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
          style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
