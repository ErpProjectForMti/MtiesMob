import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../auth/logic/auth_cubit.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../core/widgets/media_attachment_thumbnail.dart';
import '../data/task_model.dart';
import '../data/tasks_repository.dart';
import '../logic/tasks_cubit.dart';
import '../../projects/logic/projects_cubit.dart';
import 'widgets/update_task_dialog.dart';
import 'widgets/create_task_dialog.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  String? _selectedFilter;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    context.read<TasksCubit>().loadTasks();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onFilterSelected(String? filter) {
    setState(() {
      _selectedFilter = filter;
    });
    context.read<TasksCubit>().loadTasks(status: filter);
  }

  void _openUpdateTaskDialog(TaskModel task) {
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        actionsIconTheme: IconThemeData(color: AppColors.textPrimary),
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 60,
        leadingWidth: 54,
        titleSpacing: 4,
        leading: const MtiBackButton(),
        title: const MtiAppBarTitle('المهام والتكليفات'),
        actions: [
          Center(
            child: MtiHeaderIconButton(
              icon: Icons.refresh_rounded,
              tooltip: 'تحديث المهام',
              onPressed:
                  () => context.read<TasksCubit>().loadTasks(
                    status: _selectedFilter,
                  ),
            ),
          ),
          const SizedBox(width: 6),
          const HelpAppBarAction(topicId: 'tasks_overview'),
          const SizedBox(width: 10),
        ],
      ),
      floatingActionButton:
          (context.watch<ProjectsCubit>().managedInfo.isAdmin ||
                  context
                      .watch<ProjectsCubit>()
                      .managedInfo
                      .projectIds
                      .isNotEmpty)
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
                  heroTag: 'tasks_create_fab',
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  icon: const Icon(Icons.add_task_rounded, color: Colors.white),
                  label: Text(
                    'تكليف مهمة جديدة',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: Colors.white,
                    ),
                  ),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => const CreateTaskDialog(),
                    );
                  },
                ),
              )
              : null,
      body: CorporateGlassBackground(
        child: Column(
        children: [
          // Search & Filter Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(
                bottom: BorderSide(color: AppColors.cardBorder, width: 1),
              ),
            ),
            child: Column(
              children: [
                // Search bar
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder, width: 1.2),
                  ),
                  child: TextField(
                    controller: _searchController,
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    onChanged:
                        (val) => setState(
                          () => _searchQuery = val.trim().toLowerCase(),
                        ),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      hintText: 'البحث باسم المهمة أو المشروع أو الموقع...',
                      hintStyle: GoogleFonts.cairo(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      suffixIcon:
                          _searchQuery.isNotEmpty
                              ? IconButton(
                                icon: Icon(
                                  Icons.clear_rounded,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                              : null,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Filter Chips Bar
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('الكل', null),
                      const SizedBox(width: 8),
                      _buildFilterChip('قيد التنفيذ', 'InProgress'),
                      const SizedBox(width: 8),
                      _buildFilterChip('معلقة', 'Pending'),
                      const SizedBox(width: 8),
                      _buildFilterChip('مكتملة', 'Completed'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tasks List
          Expanded(
            child: RefreshIndicator(
              onRefresh:
                  () => context.read<TasksCubit>().loadTasks(
                    status: _selectedFilter,
                  ),
              color: AppColors.royalBlue,
              backgroundColor: AppColors.surface,
              child: BlocBuilder<TasksCubit, TasksState>(
                builder: (context, state) {
                  if (state is TasksLoading) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.royalBlue,
                      ),
                    );
                  }

                  if (state is TasksError) {
                    return MtiErrorState(
                      message: state.message,
                      onRetry:
                          () => context.read<TasksCubit>().loadTasks(
                            status: _selectedFilter,
                          ),
                    );
                  }

                  if (state is TasksLoaded) {
                    final allTasks = state.tasks;
                    final filteredTasks =
                        allTasks.where((t) {
                          if (_searchQuery.isEmpty) return true;
                          final title = t.title.toLowerCase();
                          final desc = (t.description ?? '').toLowerCase();
                          final proj = (t.projectName ?? '').toLowerCase();
                          final site = (t.siteName ?? '').toLowerCase();
                          return title.contains(_searchQuery) ||
                              desc.contains(_searchQuery) ||
                              proj.contains(_searchQuery) ||
                              site.contains(_searchQuery);
                        }).toList();

                    if (filteredTasks.isEmpty) {
                      return LayoutBuilder(
                        builder:
                            (context, constraints) => SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(32),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(18),
                                          decoration: BoxDecoration(
                                            color: AppColors.surface,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.cardBorder,
                                              width: 1.5,
                                            ),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0x060F172A),
                                                blurRadius: 10,
                                                offset: Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: Icon(
                                            Icons.assignment_turned_in_outlined,
                                            size: 46,
                                            color: AppColors.primaryText,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'لا توجد مهام تطابق البحث',
                                          style: GoogleFonts.cairo(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'يمكنك إنشاء مهمة جديدة أو تغيير خيارات التصفية.',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 18),
                                        if (context
                                                .watch<ProjectsCubit>()
                                                .managedInfo
                                                .isAdmin ||
                                            context
                                                .watch<ProjectsCubit>()
                                                .managedInfo
                                                .projectIds
                                                .isNotEmpty)
                                          ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  AppColors.royalBlue,
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 18,
                                                    vertical: 10,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                            icon: const Icon(
                                              Icons.add_task_rounded,
                                              size: 18,
                                            ),
                                            label: Text(
                                              'تكليف مهمة جديدة',
                                              style: GoogleFonts.cairo(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            onPressed: () {
                                              showDialog(
                                                context: context,
                                                builder:
                                                    (ctx) =>
                                                        const CreateTaskDialog(),
                                              );
                                            },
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
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 85),
                      itemCount: filteredTasks.length,
                      itemBuilder: (context, index) {
                        final task = filteredTasks[index];
                        return _buildTaskCard(task);
                      },
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ],
      ),
      ),    );
  }

  Widget _buildFilterChip(String label, String? value) {
    final isSelected = _selectedFilter == value;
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
      onSelected: (_) => _onFilterSelected(value),
    );
  }

  Widget _buildTaskCard(TaskModel task) {
    Color priorityColor = AppColors.primary;
    String priorityText = 'متوسط';

    final prioLower = task.priority.toLowerCase();
    if (prioLower == 'critical' ||
        prioLower == 'urgent' ||
        prioLower == '4' ||
        prioLower == 'عاجل' ||
        prioLower == 'حرج') {
      priorityColor = AppColors.rose;
      priorityText = 'عاجل طارئ';
    } else if (prioLower == 'high' ||
        prioLower == '3' ||
        prioLower == 'مرتفع') {
      priorityColor = AppColors.amber;
      priorityText = 'مرتفع';
    } else if (prioLower == 'low' ||
        prioLower == '1' ||
        prioLower == 'منخفض') {
      priorityColor = AppColors.emerald;
      priorityText = 'منخفض';
    }

    return MtiCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      radius: 14,
      borderColor:
          task.isOverdue ? const Color(0xFFFECACA) : AppColors.cardBorder,
      onTap: () => _showTaskDetailsSheet(task),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: GoogleFonts.cairo(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (task.projectName != null || task.siteName != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.apartment_rounded,
                            size: 13.5,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              task.projectName ?? task.siteName ?? '',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              MtiStatusBadge(label: priorityText, color: priorityColor),
            ],
          ),
          if (task.description != null &&
              task.description!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              task.description!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Progress Bar & Due Date
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'نسبة الإنجاز: ',
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${task.progressPercentage.toInt()}%',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryText,
                    ),
                  ),
                ],
              ),
              if (task.isOverdue)
                MtiStatusBadge(
                  label: 'متأخرة عن الموعد',
                  color: AppColors.rose,
                  icon: Icons.alarm_rounded,
                )
              else if (task.dueAt != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 12,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      task.dueAt!.split('T').first,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (task.progressPercentage / 100).clamp(0.0, 1.0),
              backgroundColor: AppColors.surfaceSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(
                task.isOverdue ? AppColors.rose : AppColors.primary,
              ),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 12),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    backgroundColor: AppColors.surfaceSubtle,
                    side: BorderSide(
                      color: AppColors.cardBorder,
                      width: 1,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => _openUpdateTaskDialog(task),
                  icon: Icon(
                    Icons.edit_note_rounded,
                    size: 18,
                    color: AppColors.primaryText,
                  ),
                  label: Text(
                    'تحديث حالة ونسبة الإنجاز',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              if (context.read<AuthCubit>().currentUser?.canDelete == true) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'حذف المهمة',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.roseSoft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: AppColors.rose,
                  ),
                  onPressed: () => _confirmDeleteTask(task),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteTask(TaskModel task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text(
              'حذف المهمة',
              style: GoogleFonts.cairo(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              'هل أنت متأكد من حذف "${task.title}"؟',
              style: GoogleFonts.cairo(fontSize: 13),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.rose,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('حذف', style: GoogleFonts.cairo()),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;
    final cubit = context.read<TasksCubit>();
    final ok = await cubit.deleteTask(task.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'تم حذف المهمة بنجاح ✓'
                : (cubit.lastError ?? 'تعذر حذف المهمة'),
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: ok ? AppColors.emerald : AppColors.rose,
        ),
      );
    }
  }

  void _showTaskDetailsSheet(TaskModel task) {
    final repo = TasksRepository();
    final commentCtrl = TextEditingController();
    Future<Map<String, dynamic>?> detailsFuture = repo.getTaskDetails(
      task.id,
      forceRefresh: true,
    );
    bool isSendingComment = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.78,
              minChildSize: 0.5,
              maxChildSize: 0.94,
              expand: false,
              builder: (_, scrollController) {
                return FutureBuilder<Map<String, dynamic>?>(
                  future: detailsFuture,
                  initialData: repo.getCachedTaskDetails(task.id),
                  builder: (_, snapshot) {
                    final details = snapshot.data;
                    final description =
                        (details?['description'] ?? task.description ?? '')
                            .toString();
                    final comments =
                        (details?['comments'] is List)
                            ? (details!['comments'] as List)
                            : const [];
                    final history =
                        (details?['statusHistory'] is List)
                            ? (details!['statusHistory'] as List)
                            : const [];
                    final attachments =
                        (details?['attachments'] is List)
                            ? (details!['attachments'] as List)
                            : const [];
                    final isLoading =
                        snapshot.connectionState == ConnectionState.waiting;

                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
                      ),
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.all(20),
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
                          const SizedBox(height: 14),
                          if (isLoading)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: LinearProgressIndicator(minHeight: 2),
                            ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  task.title,
                                  style: GoogleFonts.cairo(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.royalBlue.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  task.displayStatus,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'الأولوية: ${task.displayPriority}  •  الإنجاز: ${task.progressPercentage.toInt()}%',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (task.projectName != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'المشروع: ${task.projectName}${task.siteName != null ? ' — ${task.siteName}' : ''}',
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          if (task.assignedToName != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'المسؤول: ${task.assignedToName}',
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSubtle,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AppColors.cardBorder,
                                ),
                              ),
                              child: Text(
                                description,
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  height: 1.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                          if (attachments.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text(
                              'المرفقات (${attachments.length}):',
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 88,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: attachments.length,
                                separatorBuilder:
                                    (_, __) => const SizedBox(width: 10),
                                itemBuilder: (_, idx) {
                                  final att = attachments[idx] as Map;
                                  return buildMediaAttachmentThumbnail(
                                    context,
                                    (att['mediaFileId'] ?? att['id'] ?? '')
                                        .toString(),
                                    (att['originalFileName'] ??
                                            'مرفق_${idx + 1}.jpg')
                                        .toString(),
                                  );
                                },
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'سجل المستجدات وتغييرات الحالة (${history.length}):',
                                style: GoogleFonts.cairo(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _openUpdateTaskDialog(task);
                                },
                                icon: const Icon(
                                  Icons.edit_note_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  'تحديث الحالة',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (history.isEmpty)
                            Text(
                              'لا توجد تغييرات مسجلة بعد.',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            )
                          else
                            ...history.map((h) {
                              final item = h as Map;
                              final newSt = (item['newStatus'] ?? '').toString();
                              final reason = (item['reason'] ?? '').toString();
                              final by =
                                  (item['changedByName'] ?? 'مستخدم').toString();
                              final at =
                                  (item['changedAt'] ?? '')
                                      .toString()
                                      .split('T')
                                      .first;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '$by → $newSt',
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primaryText,
                                          ),
                                        ),
                                        Text(
                                          at,
                                          style: GoogleFonts.outfit(
                                            fontSize: 11,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (reason.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        reason,
                                        style: GoogleFonts.cairo(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }),
                          const SizedBox(height: 14),
                          Text(
                            'التعليقات والملاحظات (${comments.length}):',
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (comments.isEmpty)
                            Text(
                              'لا توجد تعليقات بعد.',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            )
                          else
                            ...comments.map((c) {
                              final item = c as Map;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.royalBlue.withValues(
                                    alpha: 0.05,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (item['authorName'] ?? 'عضو').toString(),
                                      style: GoogleFonts.cairo(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      (item['content'] ?? '').toString(),
                                      style: GoogleFonts.cairo(
                                        fontSize: 12,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: commentCtrl,
                                  style: GoogleFonts.cairo(fontSize: 13),
                                  decoration: InputDecoration(
                                    hintText: 'أضف تعليقاً أو مستجداً...',
                                    hintStyle: GoogleFonts.cairo(fontSize: 12),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.royalBlue,
                                ),
                                onPressed:
                                    isSendingComment
                                        ? null
                                        : () async {
                                          final text = commentCtrl.text.trim();
                                          if (text.isEmpty) return;
                                          setSheetState(
                                            () => isSendingComment = true,
                                          );
                                          final ok = await repo.addTaskComment(
                                            task.id,
                                            text,
                                          );
                                          if (sheetCtx.mounted) {
                                            setSheetState(() {
                                              isSendingComment = false;
                                              if (ok) {
                                                commentCtrl.clear();
                                                detailsFuture = repo
                                                    .getTaskDetails(
                                                      task.id,
                                                      forceRefresh: true,
                                                    );
                                              }
                                            });
                                            if (!ok && mounted) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'تعذر إضافة التعليق، يرجى المحاولة مرة أخرى',
                                                    style: GoogleFonts.cairo(),
                                                  ),
                                                  backgroundColor: AppColors.rose,
                                                ),
                                              );
                                            }
                                          }
                                        },
                                icon:
                                    isSendingComment
                                        ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                        : const Icon(
                                          Icons.send_rounded,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
