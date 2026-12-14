import 'dart:io';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/media_service.dart';
import '../../../../core/theme/app_colors.dart';

class AddExpenseSheet extends StatefulWidget {
  final VoidCallback? onSuccess;
  const AddExpenseSheet({super.key, this.onSuccess});

  static Future<bool?> show(BuildContext context, {VoidCallback? onSuccess}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AddExpenseSheet(onSuccess: onSuccess),
    );
  }

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _taxCtrl = TextEditingController(text: '0');
  final _notesCtrl = TextEditingController();
  final _customCategoryCtrl = TextEditingController();

  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _sites = [];
  String? _selectedProjectId;
  String? _selectedSiteId;
  String _selectedCategory = 'Materials';
  String _currency = 'EGP';
  DateTime _expenseDate = DateTime.now();

  File? _receiptImage;
  PlatformFile? _receiptDocument;
  bool _loadingProjects = true;
  bool _loadingSites = false;
  bool _isSubmitting = false;
  String? _submitError;

  static const _categories = [
    {'value': 'Materials', 'label': 'مواد ومستلزمات تركيب'},
    {'value': 'Transportation', 'label': 'انتقالات ومواصلات'},
    {'value': 'Fuel', 'label': 'وقود ومولدات'},
    {'value': 'Meals', 'label': 'وجبات وضيافة موقع'},
    {'value': 'EquipmentRental', 'label': 'إيجار معدات'},
    {'value': 'Maintenance', 'label': 'صيانة وإصلاح'},
    {'value': 'Tools', 'label': 'عدد وأدوات'},
    {'value': 'Subcontractor', 'label': 'مقاول باطن'},
    {'value': 'GovernmentFees', 'label': 'رسوم حكومية وتصاريح'},
    {'value': 'Other', 'label': 'أخرى'},
  ];

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _taxCtrl.dispose();
    _notesCtrl.dispose();
    _customCategoryCtrl.dispose();
    super.dispose();
  }

  List<dynamic> _extractList(dynamic d) {
    if (d is List) return d;
    if (d is Map) {
      final data = d['data'];
      if (data is List) return data;
      if (data is Map && data['items'] is List) return data['items'] as List;
      if (d['items'] is List) return d['items'] as List;
    }
    return [];
  }

  Future<void> _loadProjects() async {
    setState(() => _loadingProjects = true);
    try {
      final res = await DioClient().dio.get(ApiConstants.projects);
      final raw = _extractList(res.data);
      final list =
          raw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
      if (!mounted) return;
      setState(() {
        _projects = list;
        _selectedProjectId = list.isNotEmpty ? list.first['id']?.toString() : null;
        _loadingProjects = false;
      });
      if (_selectedProjectId != null) {
        _loadSites(_selectedProjectId!);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingProjects = false;
        _submitError = 'تعذر تحميل المشاريع المتاحة لحسابك';
      });
    }
  }

  Future<void> _loadSites(String projectId) async {
    setState(() {
      _loadingSites = true;
      _sites = [];
      _selectedSiteId = null;
    });
    try {
      final res = await DioClient().dio.get(
        '${ApiConstants.projects}/$projectId/sites',
      );
      final raw = _extractList(res.data);
      final list =
          raw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
      if (!mounted) return;
      setState(() {
        _sites = list;
        _loadingSites = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingSites = false);
    }
  }

  String _parseDioError(Object e) {
    if (e is DioException) {
      final status = e.response?.statusCode;
      if (status == 403) {
        return 'ليس لديك صلاحية تسجيل مصروف على هذا المشروع (403)';
      }
      final data = e.response?.data;
      if (data is Map) {
        if (data['errors'] is Map) {
          final msgs = <String>[];
          (data['errors'] as Map).forEach((k, v) {
            if (v is List && v.isNotEmpty) {
              msgs.add('$k: ${v.join(", ")}');
            } else if (v != null) {
              msgs.add('$k: $v');
            }
          });
          if (msgs.isNotEmpty) return msgs.join('\n');
        }
        final msg = data['message'] ?? data['title'] ?? data['detail'];
        if (msg != null && msg.toString().isNotEmpty) return msg.toString();
      }
      return 'خطأ في الاتصال بالخادم (${status ?? "شبكة"})';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedProjectId == null || _selectedProjectId!.isEmpty) {
      setState(() => _submitError = 'يرجى اختيار المشروع أولاً');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final uploadedMediaIds = <String>[];

      if (_receiptImage != null) {
        final bytes = await _receiptImage!.readAsBytes();
        final fileName =
            _receiptImage!.path.split(Platform.pathSeparator).last;
        final mediaId = await MediaService().uploadFile(
          fileBytes: bytes,
          fileName: fileName,
          entityType: 'Expense',
          projectId: _selectedProjectId,
          siteId: _selectedSiteId,
        );
        if (mediaId == null || mediaId.isEmpty) {
          throw Exception('فشل رفع صورة الفاتورة إلى السحابة، يرجى المحاولة مجدداً');
        }
        uploadedMediaIds.add(mediaId);
      }

      if (_receiptDocument != null && _receiptDocument!.path != null) {
        final file = File(_receiptDocument!.path!);
        final bytes = await file.readAsBytes();
        final mediaId = await MediaService().uploadFile(
          fileBytes: bytes,
          fileName: _receiptDocument!.name,
          entityType: 'Expense',
          projectId: _selectedProjectId,
          siteId: _selectedSiteId,
        );
        if (mediaId == null || mediaId.isEmpty) {
          throw Exception('فشل رفع ملف الفاتورة إلى السحابة، يرجى المحاولة مجدداً');
        }
        uploadedMediaIds.add(mediaId);
      }

      final notesParts = <String>[];
      if (_selectedCategory == 'Other' &&
          _customCategoryCtrl.text.trim().isNotEmpty) {
        notesParts.add('التصنيف: ${_customCategoryCtrl.text.trim()}');
      }
      if (_notesCtrl.text.trim().isNotEmpty) {
        notesParts.add(_notesCtrl.text.trim());
      }

      final amount = double.parse(_amountCtrl.text.trim());
      final tax = double.tryParse(_taxCtrl.text.trim()) ?? 0.0;

      await DioClient().dio.post(
        ApiConstants.expenses,
        data: {
          'projectId': _selectedProjectId,
          if (_selectedSiteId != null && _selectedSiteId!.isNotEmpty)
            'siteId': _selectedSiteId,
          'title': _titleCtrl.text.trim(),
          'category': _selectedCategory,
          'amount': amount,
          'tax': tax,
          'currency': _currency,
          'expenseDate': _expenseDate.toUtc().toIso8601String(),
          if (notesParts.isNotEmpty) 'notes': notesParts.join(' | '),
          if (uploadedMediaIds.isNotEmpty)
            'receiptMediaFileId': uploadedMediaIds.first,
          if (uploadedMediaIds.isNotEmpty) 'mediaFileIds': uploadedMediaIds,
        },
      );

      widget.onSuccess?.call();
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم تسجيل ورفع المصروف الميداني بنجاح ✅',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
    } catch (e) {
      debugPrint('[AddExpenseSheet] submit error: $e');
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = _parseDioError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        16,
        18,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.royalBlue.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: AppColors.royalBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'تسجيل مصروف موقع جديد',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_loadingProjects)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: _selectedProjectId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'المشروع *',
                    labelStyle: GoogleFonts.cairo(fontSize: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items:
                      _projects
                          .map(
                            (p) => DropdownMenuItem<String>(
                              value: p['id']?.toString(),
                              child: Text(
                                p['name']?.toString() ?? 'مشروع',
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(fontSize: 13),
                              ),
                            ),
                          )
                          .toList(),
                  validator:
                      (v) =>
                          (v == null || v.isEmpty)
                              ? 'يرجى اختيار المشروع'
                              : null,
                  onChanged: (v) {
                    setState(() => _selectedProjectId = v);
                    if (v != null) _loadSites(v);
                  },
                ),
              if (_loadingSites)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              else if (_sites.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: _selectedSiteId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'الموقع الميداني (اختياري)',
                    labelStyle: GoogleFonts.cairo(fontSize: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        'عام على المشروع',
                        style: GoogleFonts.cairo(fontSize: 13),
                      ),
                    ),
                    ..._sites.map(
                      (s) => DropdownMenuItem<String?>(
                        value: s['id']?.toString(),
                        child: Text(
                          s['name']?.toString() ?? 'موقع',
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(fontSize: 13),
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _selectedSiteId = v),
                ),
              ],
              const SizedBox(height: 10),
              TextFormField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: 'بيان / عنوان المصروف *',
                  hintText: 'مثال: شراء كابلات Cat6 ووصلات RJ45',
                  labelStyle: GoogleFonts.cairo(fontSize: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator:
                    (v) =>
                        (v == null || v.trim().isEmpty)
                            ? 'يرجى كتابة بيان المصروف'
                            : null,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'التصنيف *',
                  labelStyle: GoogleFonts.cairo(fontSize: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items:
                    _categories
                        .map(
                          (c) => DropdownMenuItem<String>(
                            value: c['value'],
                            child: Text(
                              c['label']!,
                              style: GoogleFonts.cairo(fontSize: 13),
                            ),
                          ),
                        )
                        .toList(),
                onChanged:
                    (v) => setState(
                      () => _selectedCategory = v ?? 'Materials',
                    ),
              ),
              if (_selectedCategory == 'Other') ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _customCategoryCtrl,
                  decoration: InputDecoration(
                    labelText: 'حدد التصنيف (أخرى) *',
                    labelStyle: GoogleFonts.cairo(fontSize: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator:
                      (v) =>
                          (_selectedCategory == 'Other' &&
                                  (v == null || v.trim().isEmpty))
                              ? 'يرجى تحديد التصنيف'
                              : null,
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'المبلغ *',
                        labelStyle: GoogleFonts.cairo(fontSize: 13),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (v) {
                        final n = double.tryParse(v ?? '');
                        if (n == null || n <= 0) return 'أدخل مبلغاً صحيحاً';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _taxCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'الضريبة',
                        labelStyle: GoogleFonts.cairo(fontSize: 13),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: _currency,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'العملة',
                        labelStyle: GoogleFonts.cairo(fontSize: 12),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items:
                          const ['EGP', 'USD', 'SAR']
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    c,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => setState(() => _currency = v ?? 'EGP'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text(
                  'تاريخ المصروف: ${_expenseDate.toIso8601String().split('T').first}',
                  style: GoogleFonts.cairo(fontSize: 12),
                ),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _expenseDate,
                    firstDate: DateTime(2024),
                    lastDate: DateTime.now().add(const Duration(days: 7)),
                  );
                  if (picked != null) setState(() => _expenseDate = picked);
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'ملاحظات إضافية (اختياري)',
                  labelStyle: GoogleFonts.cairo(fontSize: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'إرفاق صورة الإيصال أو ملف الفاتورة:',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.camera_alt_outlined, size: 16),
                      label: Text('كاميرا', style: GoogleFonts.cairo(fontSize: 11)),
                      onPressed: () async {
                        final img = await ImagePicker().pickImage(
                          source: ImageSource.camera,
                          imageQuality: 80,
                        );
                        if (img != null) {
                          setState(() => _receiptImage = File(img.path));
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.photo_library_outlined, size: 16),
                      label: Text('معرض', style: GoogleFonts.cairo(fontSize: 11)),
                      onPressed: () async {
                        final img = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 80,
                        );
                        if (img != null) {
                          setState(() => _receiptImage = File(img.path));
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.attach_file_rounded, size: 16),
                      label: Text('PDF/ملف', style: GoogleFonts.cairo(fontSize: 11)),
                      onPressed: () async {
                        final res = await FilePicker.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
                        );
                        if (res != null && res.files.single.path != null) {
                          setState(() => _receiptDocument = res.files.single);
                        }
                      },
                    ),
                  ),
                ],
              ),
              if (_receiptImage != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: AppColors.emerald,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'صورة إيصال مرفقة: ${_receiptImage!.path.split(Platform.pathSeparator).last}',
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.emerald,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () => setState(() => _receiptImage = null),
                    ),
                  ],
                ),
              ],
              if (_receiptDocument != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.description_rounded,
                      size: 16,
                      color: AppColors.royalBlue,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'ملف مرفق: ${_receiptDocument!.name}',
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.royalBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () => setState(() => _receiptDocument = null),
                    ),
                  ],
                ),
              ],
              if (_submitError != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Text(
                    _submitError!,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: Colors.red.shade800,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.royalBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isSubmitting ? null : _submit,
                child:
                    _isSubmitting
                        ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                        : Text(
                          'حفظ ورفع المصروف',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
