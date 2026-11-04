import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../projects/data/project_model.dart';
import '../../../projects/logic/projects_cubit.dart';
import '../../logic/tasks_cubit.dart';

class CreateTaskDialog extends StatefulWidget {
  final String? initialProjectId;
  final String? initialSiteId;

  const CreateTaskDialog({
    super.key,
    this.initialProjectId,
    this.initialSiteId,
  });

  @override
  State<CreateTaskDialog> createState() => _CreateTaskDialogState();
}

class _CreateTaskDialogState extends State<CreateTaskDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _selectedProjectId;
  String? _selectedSiteId;
  String _selectedPriority = 'Medium';
  DateTime? _dueDate;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedProjectId = widget.initialProjectId;
    _selectedSiteId = widget.initialSiteId;

    // Load projects if not loaded
    final projState = context.read<ProjectsCubit>().state;
    if (projState is! ProjectsLoaded) {
      context.read<ProjectsCubit>().loadProjects();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now().add(const Duration(days: 2)),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      locale: const Locale('ar'),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProjectId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'برجاء اختيار المشروع التابع له المهمة',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.rose,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final success = await context.read<TasksCubit>().createTask(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      projectId: _selectedProjectId!,
      siteId: _selectedSiteId,
      priority: _selectedPriority,
      dueDate: _dueDate,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        navigator.pop(true);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'تم إنشاء وتكليف المهمة الميدانية بنجاح ✅',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'فشل إنشاء المهمة، تأكد من الاتصال بالخادم',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.royalBlue50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.add_task_rounded,
                        color: AppColors.royalBlue,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'إنشاء مهمة ميدانية جديدة',
                            style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            'تكليف المهندسين والفنيين بأعمال المواقع',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF64748B),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const Divider(height: 24, color: Color(0xFFF1F5F9)),

                // Task Title
                TextFormField(
                  controller: _titleController,
                  validator:
                      (v) =>
                          (v == null || v.trim().isEmpty)
                              ? 'عنوان المهمة مطلوب'
                              : null,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    labelText: 'عنوان المهمة *',
                    hintText: 'e.g. تركيب كاميرات الواجهة الشمالية وبرمجة NVR',
                    labelStyle: GoogleFonts.cairo(
                      fontSize: 12,
                      color: const Color(0xFF475569),
                    ),
                    hintStyle: GoogleFonts.cairo(
                      fontSize: 12,
                      color: const Color(0xFF94A3B8),
                    ),
                    prefixIcon: const Icon(
                      Icons.assignment_outlined,
                      size: 20,
                      color: AppColors.royalBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Project Selector
                BlocBuilder<ProjectsCubit, ProjectsState>(
                  builder: (context, state) {
                    final projects =
                        state is ProjectsLoaded
                            ? state.projects
                            : <ProjectModel>[];
                    if (_selectedProjectId == null && projects.isNotEmpty) {
                      _selectedProjectId = projects.first.id;
                    }

                    return DropdownButtonFormField<String>(
                      value: _selectedProjectId,
                      isExpanded: true,
                      dropdownColor: Colors.white,
                      decoration: InputDecoration(
                        labelText: 'المشروع التابع له *',
                        labelStyle: GoogleFonts.cairo(
                          fontSize: 12,
                          color: const Color(0xFF475569),
                        ),
                        prefixIcon: const Icon(
                          Icons.apartment_rounded,
                          size: 20,
                          color: Color(0xFF0EA5E9),
                        ),
                      ),
                      items:
                          projects.map((p) {
                            return DropdownMenuItem<String>(
                              value: p.id,
                              child: Text(
                                p.name,
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF0F172A),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedProjectId = val;
                          _selectedSiteId = null;
                        });
                      },
                    );
                  },
                ),
                const SizedBox(height: 14),

                // Priority & Due Date Row
                Row(
                  children: [
                    // Priority
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedPriority,
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        decoration: InputDecoration(
                          labelText: 'الأولوية',
                          labelStyle: GoogleFonts.cairo(
                            fontSize: 12,
                            color: const Color(0xFF475569),
                          ),
                          prefixIcon: const Icon(
                            Icons.flag_outlined,
                            size: 18,
                            color: Color(0xFF059669),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'Low',
                            child: Text(
                              'منخفض',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF0F172A),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Medium',
                            child: Text(
                              'متوسط',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF0F172A),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'High',
                            child: Text(
                              'مرتفع',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF0F172A),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Urgent',
                            child: Text(
                              'عاجل',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFDC2626),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedPriority = val);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Due Date
                    Expanded(
                      child: InkWell(
                        onTap: _pickDueDate,
                        borderRadius: BorderRadius.circular(10),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'موعد التسليم',
                            labelStyle: GoogleFonts.cairo(
                              fontSize: 12,
                              color: const Color(0xFF475569),
                            ),
                            prefixIcon: const Icon(
                              Icons.event_outlined,
                              size: 18,
                              color: AppColors.royalBlue,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                          ),
                          child: Text(
                            _dueDate != null
                                ? '${_dueDate!.year}-${_dueDate!.month.toString().padLeft(2, '0')}-${_dueDate!.day.toString().padLeft(2, '0')}'
                                : 'اختر التاريخ',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color:
                                  _dueDate != null
                                      ? const Color(0xFF0F172A)
                                      : const Color(0xFF94A3B8),
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Description
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    labelText: 'تفاصيل ومواصفات التكليف (اختياري)',
                    hintText:
                        'أدخل تعليمات التنفيذ، المواد المطلوبة، أو معايير الفحص...',
                    labelStyle: GoogleFonts.cairo(
                      fontSize: 12,
                      color: const Color(0xFF475569),
                    ),
                    hintStyle: GoogleFonts.cairo(
                      fontSize: 12,
                      color: const Color(0xFF94A3B8),
                    ),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 22),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            _isSubmitting
                                ? null
                                : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          'إلغاء',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.royalBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon:
                            _isSubmitting
                                ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                : const Icon(Icons.check_rounded, size: 18),
                        label: Text(
                          _isSubmitting
                              ? 'جاري الحفظ والتكليف...'
                              : 'حفظ وإسناد المهمة',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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
}
