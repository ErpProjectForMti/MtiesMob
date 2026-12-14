import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';
import '../../../core/services/media_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../projects/data/project_model.dart';
import '../../projects/data/projects_repository.dart';
import '../logic/daily_reports_cubit.dart';
import '../../sync/data/offline_sync_models.dart';
import '../../sync/data/offline_sync_service.dart';

class CreateReportScreen extends StatefulWidget {
  final String? initialProjectId;
  final String? initialSiteId;

  const CreateReportScreen({
    super.key,
    this.initialProjectId,
    this.initialSiteId,
  });

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final _projectsRepo = ProjectsRepository();

  List<ProjectModel> _availableProjects = [];
  List<SiteModel> _availableSites = [];
  String? _selectedProjectId;
  String? _selectedSiteId;
  bool _isLoadingProjects = true;

  // ERP V3.0 Media-First Fields
  String _selectedWorkType = 'Camera Installation';
  final String _workStatus = 'InProgress';
  double _workingHours = 8.0;

  final _shortNoteController = TextEditingController();
  final _problemsController = TextEditingController();
  final _customWorkTypeController = TextEditingController();

  final List<String> _uploadedMediaIds = [];
  final List<String> _mediaFileNames = [];
  bool _isUploadingMedia = false;
  bool _isSubmitting = false;

  final List<Map<String, dynamic>> _cctvWorkTypes = [
    {
      'key': 'Camera Installation',
      'label': 'تركيب كاميرات',
      'icon': Icons.videocam_rounded,
    },
    {
      'key': 'Camera Programming',
      'label': 'برمجة وضبط',
      'icon': Icons.settings_remote_rounded,
    },
    {
      'key': 'NVR Configuration',
      'label': 'تسجيل NVR',
      'icon': Icons.storage_rounded,
    },
    {
      'key': 'VMS Configuration',
      'label': 'منظومة VMS',
      'icon': Icons.desktop_windows_rounded,
    },
    {
      'key': 'Network Configuration',
      'label': 'شبكات وسويتشات',
      'icon': Icons.hub_rounded,
    },
    {
      'key': 'Access Control',
      'label': 'تحكم بالدخول',
      'icon': Icons.lock_clock_rounded,
    },
    {'key': 'Maintenance', 'label': 'صيانة دورية', 'icon': Icons.build_rounded},
    {
      'key': 'Troubleshooting',
      'label': 'استكشاف وحل الأعطال',
      'icon': Icons.troubleshoot_rounded,
    },
    {
      'key': 'Testing',
      'label': 'فحص واختبار الأنظمة',
      'icon': Icons.biotech_rounded,
    },
    {
      'key': 'Commissioning',
      'label': 'تشغيل وتسليم',
      'icon': Icons.verified_rounded,
    },
    {'key': 'Other', 'label': 'أعمال أخرى', 'icon': Icons.more_horiz_rounded},
  ];

  @override
  void initState() {
    super.initState();
    _loadProjectsAndSites();
  }

  @override
  void dispose() {
    _shortNoteController.dispose();
    _problemsController.dispose();
    _customWorkTypeController.dispose();
    super.dispose();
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

          if (widget.initialProjectId != null &&
              projects.any((p) => p.id == widget.initialProjectId)) {
            _selectedProjectId = widget.initialProjectId;
          } else if (projects.isNotEmpty) {
            final matched = projects.firstWhere(
              (p) => user?.assignedProjectIds.contains(p.id) ?? false,
              orElse: () => projects.first,
            );
            _selectedProjectId = matched.id;
          }

          final matchingSites =
              sites.where((s) => s.projectId == _selectedProjectId).toList();
          if (widget.initialSiteId != null &&
              matchingSites.any((s) => s.id == widget.initialSiteId)) {
            _selectedSiteId = widget.initialSiteId;
          } else if (matchingSites.isNotEmpty) {
            _selectedSiteId = matchingSites.first.id;
          } else if (sites.isNotEmpty) {
            _selectedSiteId = sites.first.id;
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

  Future<void> _pickPhotos(ImageSource source) async {
    final picker = ImagePicker();
    try {
      if (source == ImageSource.camera) {
        final photo = await picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
        );
        if (photo != null) {
          await _uploadFileBytes(await photo.readAsBytes(), photo.name);
        }
      } else {
        final photos = await picker.pickMultiImage(imageQuality: 80);
        for (final p in photos) {
          await _uploadFileBytes(await p.readAsBytes(), p.name);
        }
      }
    } catch (e) {
      _showError('تعذر التقاط الصورة: $e');
    }
  }

  Future<void> _recordVideo() async {
    final picker = ImagePicker();
    try {
      final video = await picker.pickVideo(
        source: ImageSource.camera,
        maxDuration: const Duration(minutes: 3),
      );
      if (video != null) {
        await _uploadFileBytes(await video.readAsBytes(), video.name);
      }
    } catch (e) {
      _showError('تعذر تسجيل الفيديو: $e');
    }
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'dwg',
          'dxf',
          'xlsx',
          'docx',
          'jpg',
          'png',
          'mp4',
        ],
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.bytes != null) {
          await _uploadFileBytes(file.bytes!, file.name);
        }
      }
    } catch (e) {
      _showError('تعذر اختيار الملف: $e');
    }
  }

  Future<void> _uploadFileBytes(List<int> bytes, String fileName) async {
    setState(() => _isUploadingMedia = true);
    try {
      final mediaId = await MediaService().uploadFile(
        fileBytes: bytes,
        fileName: fileName,
        entityType: 'DailySiteReport',
      );

      if (mediaId != null && mounted) {
        setState(() {
          _uploadedMediaIds.add(mediaId);
          _mediaFileNames.add(fileName);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم رفع وتوثيق الصورة في السحابة بنجاح 📸',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.emerald,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else if (mounted) {
        _showError('تعذر رفع الملف إلى السحابة. يرجى إعادة المحاولة.');
      }
    } catch (_) {
      _showError('فشل رفع الملف إلى السحابة. يرجى إعادة المحاولة.');
    } finally {
      if (mounted) setState(() => _isUploadingMedia = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.cairo()),
        backgroundColor: AppColors.rose,
      ),
    );
  }

  Future<void> _submitReport({required bool andSubmitForReview}) async {
    if (_selectedProjectId == null || _selectedSiteId == null) {
      _showError('يرجى تحديد المشروع والموقع الميداني أولاً.');
      return;
    }

    final customWorkType = _customWorkTypeController.text.trim();
    if (_selectedWorkType == 'Other' && customWorkType.isEmpty) {
      _showError('يرجى كتابة نوع الأعمال المخصص (أخرى).');
      return;
    }

    setState(() => _isSubmitting = true);

    final clientReportId = const Uuid().v4();

    final rawNote = _shortNoteController.text.trim();
    final effectiveWorkLabel =
        (_selectedWorkType == 'Other' && customWorkType.isNotEmpty)
            ? customWorkType
            : _selectedWorkType;
    final summary =
        rawNote.isNotEmpty
            ? (_selectedWorkType == 'Other' && customWorkType.isNotEmpty
                ? '[$customWorkType] $rawNote'
                : rawNote)
            : effectiveWorkLabel;
    final finalShortNote =
        (_selectedWorkType == 'Other' && customWorkType.isNotEmpty)
            ? '[$customWorkType]${rawNote.isNotEmpty ? ' — $rawNote' : ''}'
            : (rawNote.isEmpty ? null : rawNote);

    final reportPayload = {
      'projectId': _selectedProjectId,
      'siteId': _selectedSiteId,
      'reportDate': DateTime.now().toIso8601String(),
      'workType': _selectedWorkType,
      'workSummary': summary,
      'workStatus': _workStatus,
      'workingHours': _workingHours,
      'shortNote': finalShortNote,
      'problems':
          _problemsController.text.trim().isEmpty
              ? null
              : _problemsController.text.trim(),
      'mediaFileIds': _uploadedMediaIds,
      'manpowerCount': 1,
      'equipmentUsed': 'أجهزة الفحص وأدوات التركيب الميداني',
      'clientReportId': clientReportId,
      'clientOperationId': clientReportId,
      'status': andSubmitForReview ? 'Submitted' : 'Draft',
    };

    try {
      final cubit = context.read<DailyReportsCubit>();
      final report = await cubit.createReport(reportPayload);

      if (andSubmitForReview && report != null) {
        await cubit.submitReport(report.id);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              andSubmitForReview
                  ? 'تم إرسال التقرير اليومي بنجاح وهو الآن قيد الاعتماد 🚀'
                  : 'تم حفظ مسودة التقرير اليومي بنجاح 💾',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      try {
        await OfflineSyncService().queueDailyReport(
          OfflineDailyReportSyncItem(
            clientReportId: clientReportId,
            projectId: _selectedProjectId ?? '',
            siteId: _selectedSiteId ?? '',
            reportDate: DateTime.now().toIso8601String(),
            workType: _selectedWorkType,
            workStatus: _workStatus,
            workingHours: _workingHours,
            shortNote:
                _shortNoteController.text.trim().isEmpty
                    ? null
                    : _shortNoteController.text.trim(),
            problems:
                _problemsController.text.trim().isEmpty
                    ? null
                    : _problemsController.text.trim(),
            workersCount: 1,
            mediaFileIds: _uploadedMediaIds,
          ),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تم حفظ التقرير في طابور الأوفلاين المحلي وسيتم رفعه تلقائياً فور توفر الإنترنت 📡',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: AppColors.secondary,
            ),
          );
          Navigator.pop(context);
          return;
        }
      } catch (_) {}
      _showError('حدث خطأ أثناء حفظ التقرير: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredSites =
        _availableSites
            .where((s) => s.projectId == _selectedProjectId)
            .toList();

    return Theme(
      data: AppTheme.currentTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 64,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: IconThemeData(color: AppColors.textPrimary),
          title: Text(
            'تقرير ميداني سريع',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 19,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        bottomNavigationBar: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(
              top: BorderSide(color: AppColors.cardBorder, width: 1),
            ),
          ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(
                  'حفظ كمسودة',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed:
                    _isSubmitting
                        ? null
                        : () => _submitReport(andSubmitForReview: false),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.royalBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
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
                        : const Icon(Icons.send_rounded, size: 18),
                label: Text(
                  _isSubmitting
                      ? 'جاري الإرسال...'
                      : 'إرسال للاعتماد المباشر 🚀',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed:
                    _isSubmitting
                        ? null
                        : () => _submitReport(andSubmitForReview: true),
              ),
            ),
          ],
        ),
      ),
      body: CorporateGlassBackground(
        child:
            _isLoadingProjects
                ? const Center(
                  child: CircularProgressIndicator(color: AppColors.royalBlue),
                )
                : SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top Info Banner
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.cardBorder,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.primaryText,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'توثيق الأعمال الأمنية والميدانية بالوسائط الرقمية المعتمدة',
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
                      ),

                      // Section 1: Project & Site
                      _buildSectionCard(
                        title: 'المشروع والموقع الميداني',
                        icon: Icons.apartment_rounded,
                        child: Column(
                          children: [
                            DropdownButtonFormField<String>(
                              value: _selectedProjectId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'المشروع الهندسي',
                                labelStyle: GoogleFonts.cairo(fontSize: 12),
                                prefixIcon: Icon(
                                  Icons.business_rounded,
                                  color: AppColors.primaryText,
                                  size: 20,
                                ),
                              ),
                              items:
                                  _availableProjects
                                      .map(
                                        (p) => DropdownMenuItem(
                                          value: p.id,
                                          child: Text(
                                            p.name,
                                            style: GoogleFonts.cairo(
                                              fontSize: 13,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (val) {
                                setState(() {
                                  _selectedProjectId = val;
                                  final matching =
                                      _availableSites
                                          .where((s) => s.projectId == val)
                                          .toList();
                                  _selectedSiteId =
                                      matching.isNotEmpty
                                          ? matching.first.id
                                          : null;
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              value: _selectedSiteId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'الموقع الميداني التفصيلي',
                                labelStyle: GoogleFonts.cairo(fontSize: 12),
                                prefixIcon: Icon(
                                  Icons.place_rounded,
                                  color: AppColors.primaryText,
                                  size: 20,
                                ),
                              ),
                              items:
                                  filteredSites
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s.id,
                                          child: Text(
                                            s.name,
                                            style: GoogleFonts.cairo(
                                              fontSize: 13,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                              onChanged:
                                  (val) =>
                                      setState(() => _selectedSiteId = val),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Section 2: CCTV / Security Work Type
                      _buildSectionCard(
                        title: 'نوع العمل الميداني وساعات الإنجاز',
                        icon: Icons.videocam_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Quick selection wrap
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children:
                                  _cctvWorkTypes.map((wt) {
                                    final isSelected =
                                        _selectedWorkType == wt['key'];
                                    final IconData iconData =
                                        wt['icon'] as IconData;
                                    return InkWell(
                                      onTap:
                                          () => setState(
                                            () =>
                                                _selectedWorkType =
                                                    wt['key'] as String,
                                          ),
                                      borderRadius: BorderRadius.circular(10),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              isSelected
                                                  ? AppColors.primarySoft
                                                  : AppColors.surfaceSubtle,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color:
                                                isSelected
                                                    ? AppColors.primary
                                                    : AppColors.outline,
                                            width: isSelected ? 1.5 : 1.0,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              iconData,
                                              size: 14,
                                              color:
                                                  isSelected
                                                      ? AppColors.primaryText
                                                      : AppColors.textSecondary,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              wt['label'] as String,
                                              style: GoogleFonts.cairo(
                                                fontSize: 11,
                                                fontWeight:
                                                    isSelected
                                                        ? FontWeight.bold
                                                        : FontWeight.w600,
                                                color:
                                                    isSelected
                                                        ? AppColors.primaryText
                                                        : AppColors.textPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                            ),
                            if (_selectedWorkType == 'Other') ...[
                              const SizedBox(height: 12),
                              TextField(
                                controller: _customWorkTypeController,
                                style: GoogleFonts.cairo(
                                  fontSize: 13,
                                  color: AppColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'حدد نوع الأعمال (أخرى) *',
                                  hintText: 'اكتب وصف نوع العمل المنفذ...',
                                  labelStyle: GoogleFonts.cairo(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                  filled: true,
                                  fillColor: AppColors.background,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Divider(
                              height: 1,
                              color: AppColors.cardBorder,
                            ),
                            const SizedBox(height: 14),

                            // Hours Counter Stepper
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'ساعات العمل الميدانية',
                                        style: GoogleFonts.cairo(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textPrimary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        'حدد الوقت الفعلي المنقضي في الموقع',
                                        style: GoogleFonts.cairo(
                                          fontSize: 10,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      side: BorderSide(
                                        color: AppColors.cardBorder,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.remove, size: 18),
                                  onPressed:
                                      _workingHours > 1
                                          ? () => setState(
                                            () => _workingHours -= 0.5,
                                          )
                                          : null,
                                ),
                                Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.royalBlue.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppColors.royalBlue.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    '$_workingHours س',
                                    style: GoogleFonts.outfit(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryText,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      side: BorderSide(
                                        color: AppColors.cardBorder,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.add, size: 18),
                                  onPressed:
                                      _workingHours < 16
                                          ? () => setState(
                                            () => _workingHours += 0.5,
                                          )
                                          : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Section 3: Media-First Evidence Capture
                      _buildSectionCard(
                        title: 'توثيق الأدلة الميدانية بالكاميرا والمرفقات',
                        icon: Icons.camera_alt_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'التقط صور الكاميرات، كبائن Racks، لوحات التغذية، وشهادات الفحص:',
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _buildMediaActionTile(
                                  icon: Icons.photo_camera_rounded,
                                  label: 'الكاميرا',
                                  color: AppColors.primary,
                                  onTap:
                                      _isUploadingMedia
                                          ? null
                                          : () =>
                                              _pickPhotos(ImageSource.camera),
                                ),
                                const SizedBox(width: 8),
                                _buildMediaActionTile(
                                  icon: Icons.photo_library_rounded,
                                  label: 'الاستوديو',
                                  color: AppColors.secondary,
                                  onTap:
                                      _isUploadingMedia
                                          ? null
                                          : () =>
                                              _pickPhotos(ImageSource.gallery),
                                ),
                                const SizedBox(width: 8),
                                _buildMediaActionTile(
                                  icon: Icons.videocam_rounded,
                                  label: 'فيديو',
                                  color: AppColors.rose,
                                  onTap:
                                      _isUploadingMedia ? null : _recordVideo,
                                ),
                                const SizedBox(width: 8),
                                _buildMediaActionTile(
                                  icon: Icons.attach_file_rounded,
                                  label: 'مستند/CAD',
                                  color: AppColors.emerald,
                                  onTap: _isUploadingMedia ? null : _pickFile,
                                ),
                              ],
                            ),
                            if (_isUploadingMedia) ...[
                              const SizedBox(height: 14),
                              const LinearProgressIndicator(
                                color: AppColors.royalBlue,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'جاري رفع وتأمين الملفات في سحابة Backblaze B2...',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.cairo(
                                  fontSize: 10,
                                  color: AppColors.primaryText,
                                ),
                              ),
                            ],
                            if (_mediaFileNames.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: List.generate(
                                  _mediaFileNames.length,
                                  (i) {
                                    return Chip(
                                      backgroundColor: AppColors.surface,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        side: BorderSide(
                                          color: AppColors.cardBorder,
                                        ),
                                      ),
                                      avatar: Icon(
                                        Icons.check_circle_rounded,
                                        size: 14,
                                        color: AppColors.emerald,
                                      ),
                                      label: Text(
                                        _mediaFileNames[i],
                                        style: GoogleFonts.cairo(fontSize: 10),
                                      ),
                                      deleteIcon: Icon(
                                        Icons.close,
                                        size: 14,
                                        color: AppColors.rose,
                                      ),
                                      onDeleted: () {
                                        setState(() {
                                          _uploadedMediaIds.removeAt(i);
                                          _mediaFileNames.removeAt(i);
                                        });
                                      },
                                    );
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Section 4: Fast Optional Notes
                      _buildSectionCard(
                        title: 'ملاحظات سريعة ومعوقات (اختياري)',
                        icon: Icons.edit_note_rounded,
                        child: Column(
                          children: [
                            TextField(
                              controller: _shortNoteController,
                              maxLines: 2,
                              style: GoogleFonts.cairo(fontSize: 13),
                              decoration: InputDecoration(
                                hintText:
                                    'ملاحظة سريعة حول ما تم إنجازه في الموقع...',
                                hintStyle: GoogleFonts.cairo(fontSize: 12),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _problemsController,
                              maxLines: 2,
                              style: GoogleFonts.cairo(fontSize: 13),
                              decoration: InputDecoration(
                                hintText:
                                    'أي عطل، مشكلة توريد أو معوق فني واجه الفريق...',
                                hintStyle: GoogleFonts.cairo(fontSize: 12),
                                prefixIcon: Icon(
                                  Icons.warning_amber_rounded,
                                  color: AppColors.primaryText,
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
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

  Widget _buildMediaActionTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.royalBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppColors.primaryText, size: 16),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Divider(height: 18, color: Colors.grey.withValues(alpha: 0.2)),
          child,
        ],
      ),
    );
  }
}
