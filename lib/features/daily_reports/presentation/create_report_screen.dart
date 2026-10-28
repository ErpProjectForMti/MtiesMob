import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/services/media_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../projects/data/project_model.dart';
import '../../projects/data/projects_repository.dart';
import '../logic/daily_reports_cubit.dart';

class CreateReportScreen extends StatefulWidget {
  const CreateReportScreen({super.key});

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final _formKey = GlobalKey<FormState>();

  final _projectsRepo = ProjectsRepository();

  List<ProjectModel> _availableProjects = [];
  List<SiteModel> _availableSites = [];
  String? _selectedProjectId;
  String? _selectedSiteId;
  bool _isLoadingProjects = true;

  final _weatherController = TextEditingController();
  final _workersCountController = TextEditingController();
  final _manpowerController = TextEditingController();
  final _workCompletedController = TextEditingController();
  final _workInProgressController = TextEditingController();
  final _materialsReceivedController = TextEditingController();
  final _materialsUsedController = TextEditingController();
  final _equipmentController = TextEditingController();
  final _safetyNotesController = TextEditingController();
  final _tomorrowPlanController = TextEditingController();
  final _problemsController = TextEditingController();

  final List<String> _uploadedMediaIds = [];
  bool _isUploadingPhoto = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadProjectsAndSites();
  }

  Future<void> _loadProjectsAndSites() async {
    final user = context.read<AuthCubit>().currentUser;
    try {
      final projects = await _projectsRepo.getProjects();
      final sites = await _projectsRepo.getSites();

      if (mounted) {
        setState(() {
          _availableProjects = projects;
          _availableSites = sites;

          if (projects.isNotEmpty) {
            final matched = projects.firstWhere(
              (p) => user?.assignedProjectIds.contains(p.id) ?? false,
              orElse: () => projects.first,
            );
            _selectedProjectId = matched.id;
          }

          if (sites.isNotEmpty) {
            final matchedSite = sites.firstWhere(
              (s) => s.projectId == _selectedProjectId,
              orElse: () => sites.first,
            );
            _selectedSiteId = matchedSite.id;
          }

          _isLoadingProjects = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingProjects = false);
      }
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'اختيار مصدر صورة التقرير الميداني',
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildSourceTile(
                    icon: Icons.camera_alt_rounded,
                    label: 'الكاميرا الميدانية',
                    color: AppColors.primary,
                    onTap: () {
                      Navigator.pop(ctx);
                      _executePhotoUpload(ImageSource.camera);
                    },
                  ),
                  _buildSourceTile(
                    icon: Icons.photo_library_rounded,
                    label: 'معرض الصور',
                    color: AppColors.secondary,
                    onTap: () {
                      Navigator.pop(ctx);
                      _executePhotoUpload(ImageSource.gallery);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSourceTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 130,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _executePhotoUpload(ImageSource source) async {
    try {
      setState(() {
        _isUploadingPhoto = true;
      });

      final id = await MediaService().pickAndUploadImage(
        source: source,
        entityType: 'DailySiteReport',
        projectId: _selectedProjectId,
        siteId: _selectedSiteId,
      );

      if (id != null) {
        setState(() {
          _uploadedMediaIds.add(id);
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم رفع وتوثيق صورة الموقع بنجاح'),
              backgroundColor: AppColors.emerald,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل رفع الصورة: '),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingPhoto = false;
        });
      }
    }
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final user = context.read<AuthCubit>().currentUser;
    final projectId =
        _selectedProjectId ?? user?.assignedProjectIds.firstOrNull;
    final siteId = _selectedSiteId ?? user?.assignedSiteIds.firstOrNull;

    setState(() {
      _isSubmitting = true;
    });

    final payload = {
      if (projectId != null) 'projectId': projectId,
      if (siteId != null) 'siteId': siteId,
      'reportDate': DateTime.now().toUtc().toIso8601String(),
      'weather': _weatherController.text.trim(),
      'workersCount': int.tryParse(_workersCountController.text.trim()) ?? 0,
      'manpower': _manpowerController.text.trim(),
      'workCompleted': _workCompletedController.text.trim(),
      'workInProgress': _workInProgressController.text.trim(),
      'materialsReceived': _materialsReceivedController.text.trim(),
      'materialsUsed': _materialsUsedController.text.trim(),
      'equipment': _equipmentController.text.trim(),
      'safetyNotes': _safetyNotesController.text.trim(),
      'tomorrowPlan': _tomorrowPlanController.text.trim(),
      'problems': _problemsController.text.trim(),
      'mediaFileIds': _uploadedMediaIds,
    };

    final ok = await context
        .read<DailyReportsCubit>()
        .createAndSubmitReport(payload);

    setState(() {
      _isSubmitting = false;
    });

    if (mounted) {
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ التقرير وتقديمه للاعتماد الإداري بنجاح'),
            backgroundColor: AppColors.emerald,
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('حدث خطأ أثناء حفظ التقرير في الخادم'),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _weatherController.dispose();
    _workersCountController.dispose();
    _manpowerController.dispose();
    _workCompletedController.dispose();
    _workInProgressController.dispose();
    _materialsReceivedController.dispose();
    _materialsUsedController.dispose();
    _equipmentController.dispose();
    _safetyNotesController.dispose();
    _tomorrowPlanController.dispose();
    _problemsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'إنشاء تقرير موقع يومي',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.today_rounded,
                        color: AppColors.primary, size: 24),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تاريخ التقرير الميداني',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          DateTime.now().toString().split(' ').first,
                          style: GoogleFonts.outfit(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Section: Project & Site
              _buildSectionTitle('المشروع والموقع الميداني'),
              const SizedBox(height: 10),
              if (_isLoadingProjects)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                )
              else ...[
                if (_availableProjects.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: _selectedProjectId,
                    decoration: const InputDecoration(
                      labelText: 'المشروع الهندسي',
                      prefixIcon: Icon(Icons.apartment_rounded),
                    ),
                    items: _availableProjects.map((p) {
                      return DropdownMenuItem(
                        value: p.id,
                        child: Text(p.name, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedProjectId = val;
                        final relatedSites = _availableSites
                            .where((s) => s.projectId == val)
                            .toList();
                        _selectedSiteId = relatedSites.isNotEmpty
                            ? relatedSites.first.id
                            : null;
                      });
                    },
                  ),
                if (_availableSites.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _selectedSiteId,
                    decoration: const InputDecoration(
                      labelText: 'الموقع الميداني',
                      prefixIcon: Icon(Icons.location_on_rounded),
                    ),
                    items: _availableSites
                        .where((s) =>
                            _selectedProjectId == null ||
                            s.projectId == _selectedProjectId)
                        .map((s) {
                      return DropdownMenuItem(
                        value: s.id,
                        child: Text(s.name, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedSiteId = val;
                      });
                    },
                  ),
                ],
              ],
              const SizedBox(height: 22),

              // Section 1: Weather & Labor
              _buildSectionTitle('1. حالة الطقس والقوى العاملة'),
              const SizedBox(height: 10),
              TextFormField(
                controller: _weatherController,
                decoration: const InputDecoration(
                  labelText: 'الطقس والمناخ',
                  hintText: 'مثال: مشمس 28° مئوية',
                  prefixIcon: Icon(Icons.wb_sunny_outlined),
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'يرجى إدخال حالة الطقس'
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 120,
                    child: TextFormField(
                      controller: _workersCountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'عدد العمال',
                        hintText: 'مثال: 20',
                        prefixIcon: Icon(Icons.groups_outlined),
                      ),
                      validator: (val) => val == null || val.trim().isEmpty
                          ? 'مطلوب'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _manpowerController,
                      decoration: const InputDecoration(
                        labelText: 'توزيع العمالة',
                        hintText: 'مثال: 8 حدادين، 6 نجارين، 4 عمال',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Section 2: Progress
              _buildSectionTitle('2. الأعمال المنفذة والجارية'),
              const SizedBox(height: 10),
              TextFormField(
                controller: _workCompletedController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'الأعمال المنجزة لليوم',
                  hintText: 'تفاصيل الأعمال التي تم الانتهاء منها...',
                  prefixIcon: Icon(Icons.check_circle_outline),
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'يرجى كتابة الأعمال المنجزة لليوم'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _workInProgressController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'الأعمال الجارية في الموقع',
                  hintText: 'تفاصيل الأعمال قيد التنفيذ حالياً...',
                  prefixIcon: Icon(Icons.construction_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tomorrowPlanController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'خطة عمل الغد المقررة',
                  hintText: 'المهام المستهدفة غداً في الموقع...',
                  prefixIcon: Icon(Icons.next_plan_outlined),
                ),
              ),
              const SizedBox(height: 22),

              // Section 3: Materials & Equipment
              _buildSectionTitle('3. المواد والمعدات'),
              const SizedBox(height: 10),
              TextFormField(
                controller: _materialsReceivedController,
                decoration: const InputDecoration(
                  labelText: 'المواد المستلمة في الموقع',
                  hintText: 'مثال: 10 طن حديد تسليح، 200 شيكارة أسمنت',
                  prefixIcon: Icon(Icons.input_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _materialsUsedController,
                decoration: const InputDecoration(
                  labelText: 'المواد المستهلكة اليوم',
                  hintText: 'مثال: استهلاك 4 طن حديد و 100 شيكارة',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _equipmentController,
                decoration: const InputDecoration(
                  labelText: 'المعدات العاملة بالموقع',
                  hintText: 'مثال: ونش، خلاطة، هزاز خرسانة',
                  prefixIcon: Icon(Icons.handyman_outlined),
                ),
              ),
              const SizedBox(height: 22),

              // Section 4: Safety & Remarks
              _buildSectionTitle('4. السلامة المهنية والملاحظات'),
              const SizedBox(height: 10),
              TextFormField(
                controller: _safetyNotesController,
                decoration: const InputDecoration(
                  labelText: 'ملاحظات الصحة والسلامة المهنية (HSE)',
                  hintText: 'مثال: الالتزام بارتداء الخوذ ومهمات الوقاية PPE',
                  prefixIcon: Icon(Icons.health_and_safety_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _problemsController,
                decoration: const InputDecoration(
                  labelText: 'معوقات أو مشكلات إن وجدت',
                  hintText: 'أي معوقات واجهت سير العمل اليوم',
                  prefixIcon: Icon(Icons.report_problem_outlined),
                ),
              ),
              const SizedBox(height: 24),

              // Section 5: Media Attachments
              _buildSectionTitle('5. الصور والتوثيق الميداني'),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'الصور المرفقة (${_uploadedMediaIds.length})',
                          style: GoogleFonts.cairo(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed:
                              _isUploadingPhoto ? null : _pickAndUploadPhoto,
                          icon: _isUploadingPhoto
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.black87,
                                  ),
                                )
                              : const Icon(Icons.camera_alt, size: 18),
                          label: Text(
                            'التقاط صورة',
                            style: GoogleFonts.cairo(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    if (_uploadedMediaIds.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: _uploadedMediaIds.map((id) {
                          return Chip(
                            avatar: const Icon(Icons.image,
                                size: 16, color: AppColors.emerald),
                            label: Text(
                              'صورة موقع ${id.substring(0, 6)}...',
                              style: GoogleFonts.cairo(fontSize: 11),
                            ),
                            backgroundColor: AppColors.surface,
                            deleteIcon: const Icon(Icons.close, size: 14),
                            onDeleted: () {
                              setState(() {
                                _uploadedMediaIds.remove(id);
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.black87,
                          ),
                        )
                      : Text(
                          'حفظ وإرسال للاعتماد الإداري',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.cairo(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
      ),
    );
  }
}
