import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';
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

  final List<String> _uploadedMediaIds = [];
  final List<String> _mediaFileNames = [];
  bool _isUploadingMedia = false;
  bool _isSubmitting = false;

  final List<Map<String, String>> _cctvWorkTypes = [
    {'key': 'Camera Installation', 'label': 'تركيب كاميرات مراقبة (CCTV)', 'icon': 'videocam'},
    {'key': 'Camera Programming', 'label': 'برمجة وتوجيه الكاميرات', 'icon': 'settings_remote'},
    {'key': 'NVR Configuration', 'label': 'تهيئة أجهزة التسجيل NVR', 'icon': 'storage'},
    {'key': 'VMS Configuration', 'label': 'منظومة إدارة الفيديو VMS', 'icon': 'desktop_windows'},
    {'key': 'Network Configuration', 'label': 'الشبكات والراوترات والسويتشات', 'icon': 'hub'},
    {'key': 'Access Control', 'label': 'أنظمة التحكم في الدخول (Access)', 'icon': 'door_sliding'},
    {'key': 'Maintenance', 'label': 'صيانة دورية أو طارئة', 'icon': 'build'},
    {'key': 'Troubleshooting', 'label': 'تشخيص وفحص الأعطال', 'icon': 'search'},
    {'key': 'Testing', 'label': 'اختبارات التشغيل والبث', 'icon': 'fact_check'},
    {'key': 'Commissioning', 'label': 'التشغيل والتسليم النهائي', 'icon': 'verified'},
    {'key': 'Other', 'label': 'أعمال تمديدات وأخرى', 'icon': 'more_horiz'},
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

  Future<void> _pickPhotos(ImageSource source) async {
    final picker = ImagePicker();
    try {
      if (source == ImageSource.camera) {
        final photo = await picker.pickImage(source: ImageSource.camera, imageQuality: 80);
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

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'dwg', 'dxf', 'xlsx', 'docx', 'jpg', 'png', 'mp4'],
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
      SnackBar(content: Text(msg, style: GoogleFonts.cairo()), backgroundColor: AppColors.rose),
    );
  }

  Future<void> _submitReport({required bool andSubmitForReview}) async {
    if (_selectedProjectId == null || _selectedSiteId == null) {
      _showError('يرجى تحديد المشروع والموقع الميداني أولاً.');
      return;
    }

    setState(() => _isSubmitting = true);

    final clientReportId = const Uuid().v4(); // Idempotency key per spec

    final reportPayload = {
      'projectId': _selectedProjectId,
      'siteId': _selectedSiteId,
      'reportDate': DateTime.now().toIso8601String(),
      'workType': _selectedWorkType,
      'workStatus': _workStatus,
      'workingHours': _workingHours,
      'shortNote': _shortNoteController.text.trim().isEmpty ? null : _shortNoteController.text.trim(),
      'problems': _problemsController.text.trim().isEmpty ? null : _problemsController.text.trim(),
      'mediaFileIds': _uploadedMediaIds,
      'clientReportId': clientReportId,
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
      _showError('حدث خطأ أثناء حفظ التقرير: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredSites = _availableSites
        .where((s) => s.projectId == _selectedProjectId)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'تقرير ميداني سريع (Media-First)',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      body: _isLoadingProjects
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Section 1: Project & Site
                    _buildSectionCard(
                      title: 'المشروع والموقع الميداني',
                      icon: Icons.location_on_rounded,
                      child: Column(
                        children: [
                          DropdownButtonFormField<String>(
                            value: _selectedProjectId,
                            decoration: InputDecoration(
                              labelText: 'المشروع',
                              labelStyle: GoogleFonts.cairo(fontSize: 12),
                              prefixIcon: const Icon(Icons.apartment_rounded, color: AppColors.primary, size: 20),
                            ),
                            items: _availableProjects
                                .map((p) => DropdownMenuItem(
                                      value: p.id,
                                      child: Text(p.name, style: GoogleFonts.cairo(fontSize: 13), overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedProjectId = val;
                                final matching = _availableSites.where((s) => s.projectId == val).toList();
                                _selectedSiteId = matching.isNotEmpty ? matching.first.id : null;
                              });
                            },
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            value: _selectedSiteId,
                            decoration: InputDecoration(
                              labelText: 'الموقع الميداني',
                              labelStyle: GoogleFonts.cairo(fontSize: 12),
                              prefixIcon: const Icon(Icons.pin_drop_rounded, color: AppColors.secondary, size: 20),
                            ),
                            items: filteredSites
                                .map((s) => DropdownMenuItem(
                                      value: s.id,
                                      child: Text(s.name, style: GoogleFonts.cairo(fontSize: 13), overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            onChanged: (val) => setState(() => _selectedSiteId = val),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Section 2: CCTV / Security Work Type
                    _buildSectionCard(
                      title: 'نوع العمل الميداني (أنظمة أمنية)',
                      icon: Icons.videocam_rounded,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<String>(
                            value: _selectedWorkType,
                            decoration: InputDecoration(
                              labelText: 'التخصص وطبيعة العمل',
                              labelStyle: GoogleFonts.cairo(fontSize: 12),
                              prefixIcon: const Icon(Icons.engineering_rounded, color: AppColors.primary, size: 20),
                            ),
                            items: _cctvWorkTypes
                                .map((wt) => DropdownMenuItem(
                                      value: wt['key'],
                                      child: Text(wt['label']!, style: GoogleFonts.cairo(fontSize: 13)),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedWorkType = val);
                            },
                          ),
                          const SizedBox(height: 12),

                          // Hours Counter Stepper
                          Row(
                            children: [
                              Expanded(
                                child: Text('ساعات العمل الميدانية:', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                              ),
                              IconButton(
                                style: IconButton.styleFrom(backgroundColor: AppColors.card),
                                icon: const Icon(Icons.remove, size: 18),
                                onPressed: _workingHours > 1
                                    ? () => setState(() => _workingHours -= 0.5)
                                    : null,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.primary),
                                ),
                                child: Text(
                                  '$_workingHours س',
                                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                                ),
                              ),
                              IconButton(
                                style: IconButton.styleFrom(backgroundColor: AppColors.card),
                                icon: const Icon(Icons.add, size: 18),
                                onPressed: _workingHours < 16
                                    ? () => setState(() => _workingHours += 0.5)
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
                            'التقط صور الكاميرات، الـ Racks، كبائن التغذية، واختبارات البث:',
                            style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(color: AppColors.primary),
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                  icon: const Icon(Icons.photo_camera_rounded, size: 18),
                                  label: Text('الكاميرا', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold)),
                                  onPressed: _isUploadingMedia ? null : () => _pickPhotos(ImageSource.camera),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.secondary,
                                    side: const BorderSide(color: AppColors.secondary),
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                  icon: const Icon(Icons.photo_library_rounded, size: 18),
                                  label: Text('الاستوديو', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold)),
                                  onPressed: _isUploadingMedia ? null : () => _pickPhotos(ImageSource.gallery),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: const BorderSide(color: AppColors.cardBorder),
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                  icon: const Icon(Icons.attach_file_rounded, size: 18),
                                  label: Text('مستند/CAD', style: GoogleFonts.cairo(fontSize: 12)),
                                  onPressed: _isUploadingMedia ? null : _pickFile,
                                ),
                              ),
                            ],
                          ),
                          if (_isUploadingMedia) ...[
                            const SizedBox(height: 12),
                            const LinearProgressIndicator(color: AppColors.primary),
                            const SizedBox(height: 6),
                            Text('جاري رفع وتأمين الملفات في سحابة Backblaze B2...', textAlign: TextAlign.center, style: GoogleFonts.cairo(fontSize: 10, color: AppColors.primary)),
                          ],
                          if (_mediaFileNames.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: List.generate(_mediaFileNames.length, (i) {
                                return Chip(
                                  avatar: const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.emerald),
                                  label: Text(_mediaFileNames[i], style: GoogleFonts.cairo(fontSize: 10)),
                                  deleteIcon: const Icon(Icons.close, size: 14),
                                  onDeleted: () {
                                    setState(() {
                                      _uploadedMediaIds.removeAt(i);
                                      _mediaFileNames.removeAt(i);
                                    });
                                  },
                                );
                              }),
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
                            decoration: InputDecoration(
                              hintText: 'ملاحظة سريعة حول ما تم إنجازه (اختياري)',
                              hintStyle: GoogleFonts.cairo(fontSize: 12),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _problemsController,
                            maxLines: 2,
                            decoration: InputDecoration(
                              hintText: 'أي عطل، مشكلة توريد أو معوق فني (اختياري)',
                              hintStyle: GoogleFonts.cairo(fontSize: 12),
                              prefixIcon: const Icon(Icons.warning_amber_rounded, color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Action Buttons (Draft & Instant Submit)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textPrimary,
                              side: const BorderSide(color: AppColors.cardBorder),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.save_outlined, size: 18),
                            label: Text('حفظ كمسودة', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                            onPressed: _isSubmitting ? null : () => _submitReport(andSubmitForReview: false),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.black87,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.send_rounded, size: 18),
                            label: Text('إرسال للاعتماد المباشر 🚀', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                            onPressed: _isSubmitting ? null : () => _submitReport(andSubmitForReview: true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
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
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Divider(height: 18, color: AppColors.cardBorder),
          child,
        ],
      ),
    );
  }
}
