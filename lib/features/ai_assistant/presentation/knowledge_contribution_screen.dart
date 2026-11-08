import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../data/ai_models.dart';
import '../logic/knowledge_contribution_cubit.dart';
import '../logic/knowledge_contribution_state.dart';

class KnowledgeContributionScreen extends StatefulWidget {
  const KnowledgeContributionScreen({super.key});

  @override
  State<KnowledgeContributionScreen> createState() =>
      _KnowledgeContributionScreenState();
}

class _KnowledgeContributionScreenState
    extends State<KnowledgeContributionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _deviceModelController = TextEditingController();
  final TextEditingController _firmwareController = TextEditingController();
  final TextEditingController _errorCodeController = TextEditingController();
  final TextEditingController _stepsAttemptedController =
      TextEditingController();
  final TextEditingController _proposedSolutionController =
      TextEditingController();

  String _selectedCategory = 'CCTV';
  final List<String> _categories = [
    'CCTV',
    'NVR/DVR',
    'VMS',
    'Access Control',
    'Network',
    'Server',
    'Storage',
    'Fire Alarm',
    'General',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final cubit = context.read<KnowledgeContributionCubit>();
    cubit.loadSubmissions();
    cubit.loadDraft().then((_) {
      _populateFromDraft(cubit.state.loadedDraft);
    });
  }

  void _populateFromDraft(Map<String, dynamic>? draft) {
    if (draft != null && mounted) {
      setState(() {
        _titleController.text = draft['title'] ?? '';
        _deviceModelController.text = draft['deviceModel'] ?? '';
        _firmwareController.text = draft['firmwareVersion'] ?? '';
        _errorCodeController.text = draft['errorCode'] ?? '';
        _stepsAttemptedController.text = draft['stepsAttempted'] ?? '';
        _proposedSolutionController.text = draft['proposedSolution'] ?? '';
        if (_categories.contains(draft['category'])) {
          _selectedCategory = draft['category'];
        }
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleController.dispose();
    _deviceModelController.dispose();
    _firmwareController.dispose();
    _errorCodeController.dispose();
    _stepsAttemptedController.dispose();
    _proposedSolutionController.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'docx',
          'xlsx',
          'csv',
          'txt',
          'png',
          'jpg',
          'jpeg',
          'log',
        ],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        if (mounted) {
          await context.read<KnowledgeContributionCubit>().uploadAttachment(
            file,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر اختيار الملف: $e', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    }
  }

  void _saveCurrentAsDraft() {
    final draft = {
      'title': _titleController.text,
      'category': _selectedCategory,
      'deviceModel': _deviceModelController.text,
      'firmwareVersion': _firmwareController.text,
      'errorCode': _errorCodeController.text,
      'stepsAttempted': _stepsAttemptedController.text,
      'proposedSolution': _proposedSolutionController.text,
    };
    context.read<KnowledgeContributionCubit>().saveDraft(draft);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم حفظ المسودة بنجاح محلياً',
          style: GoogleFonts.cairo(),
        ),
        backgroundColor: AppColors.emerald,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _clearForm() {
    _titleController.clear();
    _deviceModelController.clear();
    _firmwareController.clear();
    _errorCodeController.clear();
    _stepsAttemptedController.clear();
    _proposedSolutionController.clear();
    context.read<KnowledgeContributionCubit>().clearDraft();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم تفريغ النموذج ومسح المسودة',
          style: GoogleFonts.cairo(),
        ),
        backgroundColor: AppColors.surface,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _submitContribution() async {
    if (!_formKey.currentState!.validate()) return;

    final cubit = context.read<KnowledgeContributionCubit>();
    final newId = 'contrib-${DateTime.now().millisecondsSinceEpoch}';

    final model = KnowledgeContributionModel(
      id: newId,
      title: _titleController.text.trim(),
      description:
          _stepsAttemptedController.text.trim().isNotEmpty
              ? _stepsAttemptedController.text.trim()
              : _titleController.text.trim(),
      category: _selectedCategory,
      deviceModel:
          _deviceModelController.text.trim().isNotEmpty
              ? _deviceModelController.text.trim()
              : null,
      firmwareVersion:
          _firmwareController.text.trim().isNotEmpty
              ? _firmwareController.text.trim()
              : null,
      errorCode:
          _errorCodeController.text.trim().isNotEmpty
              ? _errorCodeController.text.trim()
              : null,
      stepsAttempted:
          _stepsAttemptedController.text.trim().isNotEmpty
              ? _stepsAttemptedController.text.trim()
              : null,
      proposedSolution: _proposedSolutionController.text.trim(),
      attachments: cubit.state.pendingAttachments.map((a) => a.id).toList(),
      status: 'submitted',
      createdAt: DateTime.now(),
    );

    final ok = await cubit.submitContribution(model);
    if (ok && mounted) {
      _titleController.clear();
      _deviceModelController.clear();
      _firmwareController.clear();
      _errorCodeController.clear();
      _stepsAttemptedController.clear();
      _proposedSolutionController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم إرسال المشكلة والحل إلى المكتب الفني للمراجعة والاعتماد ✅',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.emerald,
          duration: const Duration(seconds: 3),
        ),
      );
      _tabController.animateTo(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.white.withValues(alpha: 0.75),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          iconTheme: const IconThemeData(color: AppColors.royalBlue),
          title: Text(
            'المساهمة المعرفية الهندسية',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
              fontSize: 16,
            ),
          ),
          centerTitle: true,
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: AppColors.royalBlue,
            labelColor: AppColors.royalBlue,
            unselectedLabelColor: const Color(0xFF64748B),
            labelStyle: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            tabs: const [
              Tab(
                icon: Icon(Icons.add_task_rounded, size: 20),
                text: 'مساهمة جديدة',
              ),
              Tab(
                icon: Icon(Icons.history_edu_rounded, size: 20),
                text: 'مساهماتي السابقة',
              ),
            ],
          ),
        ),
        body: CorporateGlassBackground(
          child: BlocConsumer<
            KnowledgeContributionCubit,
            KnowledgeContributionState
          >(
            listener: (context, state) {
              if (state.errorMessage != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      state.errorMessage!,
                      style: GoogleFonts.cairo(),
                    ),
                    backgroundColor: AppColors.rose,
                  ),
                );
              }
            },
            builder: (context, state) {
              return TabBarView(
                controller: _tabController,
                children: [
                  _buildNewContributionTab(state),
                  _buildMySubmissionsTab(state),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildNewContributionTab(KnowledgeContributionState state) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildInfoBanner(),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _titleController,
            label: 'عنوان العطل أو المشكلة الفنية *',
            hint:
                'مثال: انقطاع بث كاميرات IP في الموقع الخارجي عند تفعيل الـ WDR',
            icon: Icons.title_rounded,
            validator:
                (v) =>
                    (v == null || v.trim().isEmpty)
                        ? 'يرجى إدخال عنوان المشكلة'
                        : null,
          ),
          const SizedBox(height: 14),
          _buildCategoryDropdown(),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _deviceModelController,
                  label: 'الشركة والموديل',
                  hint: 'مثال: Hikvision DS-2CD2043G2',
                  icon: Icons.precision_manufacturing_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildTextField(
                  controller: _firmwareController,
                  label: 'إصدار Firmware / VMS',
                  hint: 'مثال: v5.7.1 build 220110',
                  icon: Icons.memory_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildTextField(
            controller: _errorCodeController,
            label: 'كود الخطأ أو الأعراض الملاحظة',
            hint:
                'مثال: Error Code 0x80004005 أو وميض لمبة الـ PoE بلون كهرماني',
            icon: Icons.error_outline_rounded,
            maxLines: 2,
          ),
          const SizedBox(height: 14),
          _buildTextField(
            controller: _stepsAttemptedController,
            label: 'الخطوات التي تم تجربتها مسبقاً',
            hint:
                'مثال: إعادة تشغيل السويتش، اختبار كابل الـ CAT6 عبر الـ Fluke Tester...',
            icon: Icons.checklist_rounded,
            maxLines: 3,
          ),
          const SizedBox(height: 14),
          _buildTextField(
            controller: _proposedSolutionController,
            label: 'الحل الهندسي المنفذ أو المقترح *',
            hint:
                'اشرح بدقة الخطوات التي أدت لحل المشكلة أو التوصية الفنية المعتمدة...',
            icon: Icons.check_circle_outline_rounded,
            validator:
                (v) =>
                    (v == null || v.trim().isEmpty)
                        ? 'يرجى توضيح الحل المقترح'
                        : null,
            maxLines: 4,
          ),
          const SizedBox(height: 16),
          _buildAttachmentsSection(state),
          const SizedBox(height: 24),
          _buildActionButtons(state),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.school_rounded,
            color: AppColors.royalBlue,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'مساهمتك تُعرض على المكتب الفني للاعتماد، وتُضاف تلقائياً لقاعدة المعرفة الذكية للشركة لخدمة كافة مهندسي MTI في الميدان.',
              style: GoogleFonts.cairo(
                color: const Color(0xFF334155),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCategory,
          isExpanded: true,
          dropdownColor: Colors.white,
          icon: const Icon(
            Icons.arrow_drop_down_rounded,
            color: AppColors.royalBlue,
          ),
          items:
              _categories.map((c) {
                return DropdownMenuItem<String>(
                  value: c,
                  child: Text(
                    'التصنيف الهندسي: $c',
                    style: GoogleFonts.cairo(
                      color: const Color(0xFF0F172A),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedCategory = val);
          },
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      style: GoogleFonts.cairo(color: AppColors.textPrimary, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.cairo(color: AppColors.textMuted, fontSize: 13),
        hintText: hint,
        hintStyle: GoogleFonts.cairo(
          color: AppColors.textMuted.withValues(alpha: 0.5),
          fontSize: 12,
        ),
        prefixIcon: Icon(icon, color: AppColors.royalBlue, size: 20),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.85),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.95)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.95)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.royalBlue),
        ),
      ),
    );
  }

  Widget _buildAttachmentsSection(KnowledgeContributionState state) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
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
                  const Icon(
                    Icons.attach_file_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'المرفقات وسجلات الأعطال (Logs / Images)',
                    style: GoogleFonts.cairo(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: state.isUploadingAttachment ? null : _pickAttachment,
                icon:
                    state.isUploadingAttachment
                        ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                        : const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  'إضافة ملف',
                  style: GoogleFonts.cairo(fontSize: 12),
                ),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              ),
            ],
          ),
          if (state.pendingAttachments.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'يمكنك إرفاق صور للمشكلة، مخططات، أو ملفات Log (بحد أقصى 25 ميجابايت).',
                style: GoogleFonts.cairo(
                  color: AppColors.textMuted,
                  fontSize: 11,
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  state.pendingAttachments.map((att) {
                    return Chip(
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: AppColors.cardBorder),
                      avatar: const Icon(
                        Icons.insert_drive_file_rounded,
                        size: 16,
                        color: AppColors.secondary,
                      ),
                      label: Text(
                        att.fileName,
                        style: GoogleFonts.cairo(
                          color: AppColors.textPrimary,
                          fontSize: 11,
                        ),
                      ),
                      deleteIcon: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: AppColors.rose,
                      ),
                      onDeleted: () {
                        context
                            .read<KnowledgeContributionCubit>()
                            .removeAttachment(att.id);
                      },
                    );
                  }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(KnowledgeContributionState state) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: state.isSubmitting ? null : _submitContribution,
            icon:
                state.isSubmitting
                    ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                    : const Icon(Icons.send_rounded, size: 20),
            label: Text(
              state.isSubmitting
                  ? 'جارٍ الإرسال...'
                  : 'إرسال للمكتب الفني للاعتماد',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.royalBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _saveCurrentAsDraft,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(
                  'حفظ كمسودة',
                  style: GoogleFonts.cairo(fontSize: 12),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  side: const BorderSide(color: AppColors.cardBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _clearForm,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text(
                  'تفريغ النموذج',
                  style: GoogleFonts.cairo(fontSize: 12),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.rose,
                  side: BorderSide(
                    color: AppColors.rose.withValues(alpha: 0.3),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMySubmissionsTab(KnowledgeContributionState state) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.submissions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.history_edu_rounded,
                size: 54,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 16),
              Text(
                'لا توجد مساهمات معرفية مسجلة حتى الآن',
                style: GoogleFonts.cairo(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'شارك الحلول والأعطال التي واجهتك في الميدان لمساعدة زملائك وتعزيز قاعدة المعرفة المركزية لـ MTI.',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh:
          () => context.read<KnowledgeContributionCubit>().loadSubmissions(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.submissions.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (ctx, idx) {
          final item = state.submissions[idx];
          return _buildSubmissionCard(item);
        },
      ),
    );
  }

  Widget _buildSubmissionCard(KnowledgeContributionModel item) {
    final (badgeColor, badgeText, badgeIcon) = _getStatusBadge(item.status);
    final dateStr = DateFormat('yyyy/MM/dd - hh:mm a').format(item.createdAt);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(badgeIcon, color: badgeColor, size: 20),
        ),
        title: Text(
          item.title,
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
            fontSize: 13,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Text(
                  item.category,
                  style: GoogleFonts.cairo(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                dateStr,
                style: GoogleFonts.cairo(
                  color: AppColors.textMuted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
          ),
          child: Text(
            badgeText,
            style: GoogleFonts.cairo(
              color: badgeColor,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.deviceModel != null)
                  _buildDetailRow('الجهاز / الموديل:', item.deviceModel!),
                if (item.firmwareVersion != null)
                  _buildDetailRow('إصدار الفيرموير:', item.firmwareVersion!),
                if (item.errorCode != null)
                  _buildDetailRow('كود الخطأ:', item.errorCode!),
                const SizedBox(height: 8),
                Text(
                  'الحل الهندسي المنفذ:',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.proposedSolution ?? item.description,
                    style: GoogleFonts.cairo(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (item.reviewerFeedback != null &&
                    item.reviewerFeedback!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.secondary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ملاحظات المكتب الفني:',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            color: AppColors.secondary,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.reviewerFeedback!,
                          style: GoogleFonts.cairo(
                            color: AppColors.textPrimary,
                            fontSize: 11,
                          ),
                        ),
                      ],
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

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text(
            label,
            style: GoogleFonts.cairo(color: AppColors.textMuted, fontSize: 11),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.cairo(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  (Color, String, IconData) _getStatusBadge(String status) {
    switch (status) {
      case 'draft':
        return (AppColors.textMuted, 'مسودة', Icons.edit_note_rounded);
      case 'submitted':
        return (AppColors.secondary, 'تم التقديم', Icons.outgoing_mail);
      case 'under_review':
        return (AppColors.primary, 'قيد المراجعة', Icons.hourglass_top_rounded);
      case 'approved':
        return (AppColors.emerald, 'معتمد رسمياً', Icons.verified_rounded);
      case 'rejected':
        return (AppColors.rose, 'يحتاج تعديل', Icons.highlight_off_rounded);
      case 'published':
        return (AppColors.purple, 'منشور بالمكتبة', Icons.auto_stories_rounded);
      default:
        return (AppColors.primary, status, Icons.info_outline_rounded);
    }
  }
}
