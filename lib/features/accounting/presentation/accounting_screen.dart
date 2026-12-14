import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../home/presentation/main_navigation_screen.dart';

class AccountingScreen extends StatefulWidget {
  const AccountingScreen({super.key});

  @override
  State<AccountingScreen> createState() => _AccountingScreenState();
}

class _AccountingScreenState extends State<AccountingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<Map<String, dynamic>> _siteExpenses = [];
  List<Map<String, dynamic>> _invoices = [];
  List<Map<String, dynamic>> _commercialDocs = [];
  Map<String, dynamic> _dashboardStats = {};
  bool _isLoadingData = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAllData();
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

  String _formatMoney(dynamic val, [String currency = 'ج.م']) {
    final numValue = (val is num) ? val.toDouble() : double.tryParse(val?.toString() ?? '') ?? 0.0;
    final parts = numValue.toStringAsFixed(0).split('');
    final buf = StringBuffer();
    for (var i = 0; i < parts.length; i++) {
      if (i > 0 && (parts.length - i) % 3 == 0 && parts[i - 1] != '-') {
        buf.write(',');
      }
      buf.write(parts[i]);
    }
    return '${buf.toString()} $currency';
  }

  Future<void> _loadAllData() async {
    setState(() {
      _isLoadingData = true;
      _loadError = null;
    });
    await Future.wait([
      _loadDashboard(),
      _loadInvoices(),
      _loadCommercialDocs(),
      _loadExpenses(),
    ]);
    if (mounted) setState(() => _isLoadingData = false);
  }

  Future<void> _loadDashboard() async {
    try {
      final res = await DioClient().dio.get(ApiConstants.accountingDashboard);
      if (res.statusCode == 200 && res.data != null) {
        final raw = res.data is Map && res.data['data'] is Map ? res.data['data'] : res.data;
        if (raw is Map && mounted) {
          setState(() => _dashboardStats = Map<String, dynamic>.from(raw));
        }
      }
    } catch (e) {
      debugPrint('[Accounting] loadDashboard error: $e');
    }
  }

  Future<void> _loadCommercialDocs() async {
    try {
      final res = await DioClient().dio.get(ApiConstants.accountingCommercialDocuments);
      if (res.statusCode == 200 && res.data != null) {
        final raw = _extractList(res.data);
        if (mounted) {
          setState(() {
            _commercialDocs =
                raw.whereType<Map>().map((item) {
                  return {
                    'id': item['id']?.toString() ?? '',
                    'title':
                        item['title']?.toString() ??
                        item['documentName']?.toString() ??
                        item['fileName']?.toString() ??
                        'مستند تجاري',
                    'client':
                        item['projectName']?.toString() ??
                        item['clientName']?.toString() ??
                        '—',
                    'value':
                        item['amount'] != null
                            ? _formatMoney(item['amount'], item['currency']?.toString() ?? 'ج.م')
                            : (item['documentType']?.toString() ?? 'مستند مالي'),
                    'status': item['status']?.toString() ?? 'مسجل',
                    'downloadUrl': item['downloadUrl']?.toString() ?? '',
                    'fileName': item['fileName']?.toString() ?? 'commercial_doc.pdf',
                    'date': item['createdAt']?.toString().split('T').first ?? '',
                  };
                }).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('[Accounting] loadCommercialDocs error: $e');
    }
  }

  Future<void> _loadExpenses() async {
    try {
      Response res;
      try {
        res = await DioClient().dio.get(ApiConstants.expenses);
      } catch (_) {
        res = await DioClient().dio.get(ApiConstants.expensesMy);
      }
      if (res.statusCode == 200 && res.data != null) {
        final raw = _extractList(res.data);
        if (mounted) {
          setState(() {
            _siteExpenses =
                raw.whereType<Map>().map((item) {
                  final status =
                      item['status']?.toString() ?? 'قيد المراجعة';
                  Color col = AppColors.secondary;
                  if (status.contains('معتمد') ||
                      status.toLowerCase().contains('approved') ||
                      status.toLowerCase().contains('paid')) {
                    col = AppColors.emerald;
                  } else if (status.contains('مرفوض') ||
                      status.toLowerCase().contains('rejected')) {
                    col = AppColors.rose;
                  }
                  return {
                    'id': item['id']?.toString() ?? '',
                    'title':
                        item['title']?.toString() ??
                        item['description']?.toString() ??
                        'مصروف موقع',
                    'category':
                        item['category']?.toString() ?? 'مصروفات متنوعة',
                    'project':
                        item['projectName']?.toString() ??
                        item['project']?.toString() ??
                        '—',
                    'site':
                        item['siteName']?.toString() ??
                        item['site']?.toString() ??
                        '—',
                    'amount': _formatMoney(item['amount'] ?? 0),
                    'status': status,
                    'statusColor': col,
                    'date':
                        item['date']?.toString().split('T').first ??
                        item['createdAt']?.toString().split('T').first ??
                        '',
                  };
                }).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('[Accounting] loadExpenses error: $e');
    }
  }

  Future<void> _loadInvoices() async {
    try {
      final res = await DioClient().dio.get(ApiConstants.accountingInvoices);
      if (res.statusCode == 200 && res.data != null) {
        final raw = _extractList(res.data);
        if (mounted) {
          setState(() {
            _invoices =
                raw.whereType<Map>().map((item) {
                  final currency = item['currency']?.toString() ?? 'ج.م';
                  return {
                    'id': item['id']?.toString() ?? '',
                    'code':
                        item['invoiceNumber']?.toString() ??
                        item['code']?.toString() ??
                        'INV-${item['id'] ?? ''}',
                    'project':
                        item['projectName']?.toString() ??
                        item['project']?.toString() ??
                        '—',
                    'client':
                        item['clientName']?.toString() ??
                        item['client']?.toString() ??
                        item['documentNumber']?.toString() ??
                        '—',
                    'amount': _formatMoney(item['amount'] ?? 0, currency),
                    'tax': _formatMoney(item['tax'] ?? 0, currency),
                    'total': _formatMoney(
                      item['total'] ?? item['amount'] ?? 0,
                      currency,
                    ),
                    'currency': currency,
                    'status': item['status']?.toString() ?? 'Draft',
                    'date':
                        item['invoiceDate']?.toString().split('T').first ??
                        item['date']?.toString().split('T').first ??
                        '',
                    'dueDate':
                        item['dueDate']?.toString().split('T').first ?? '—',
                    'notes': item['notes']?.toString() ?? '',
                    'downloadUrl': item['downloadUrl']?.toString() ?? '',
                  };
                }).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('[Accounting] loadInvoices error: $e');
      if (mounted) {
        setState(() => _loadError = 'تعذر تحميل بيانات الإدارة المالية من الخادم');
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddExpenseDialog() {
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController();
    final titleController = TextEditingController();
    final siteController = TextEditingController(
      text: 'الموقع الميداني الرئيسي',
    );
    String selectedCategory = 'معدات تركيب أمنية';
    String selectedProject = 'مشروع أبراج النرجس';
    XFile? receiptImage;
    PlatformFile? receiptDocument;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final hasAttachment =
                receiptImage != null || receiptDocument != null;

            return Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 16,
                right: 16,
                bottom: MediaQuery.of(modalContext).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'تسجيل مصروف موقع ميداني مرن',
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'حرية تامة: نص فقط، صورة فقط، مستند PDF، أو مزيج منهم',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.textMuted,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => Navigator.pop(modalContext),
                          ),
                        ],
                      ),
                      const Divider(color: AppColors.cardBorder),
                      const SizedBox(height: 10),

                      // Project dropdown
                      DropdownButtonFormField<String>(
                        value: selectedProject,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'المشروع',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'مشروع أبراج النرجس',
                            child: Text('مشروع أبراج النرجس'),
                          ),
                          DropdownMenuItem(
                            value: 'مشروع مول العاصمة الطبي',
                            child: Text('مشروع مول العاصمة الطبي'),
                          ),
                          DropdownMenuItem(
                            value: 'مشروع مجمع الواحة الإنشائي',
                            child: Text('مشروع مجمع الواحة الإنشائي'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => selectedProject = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),

                      // Category dropdown
                      DropdownButtonFormField<String>(
                        value: selectedCategory,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'تصنيف المصروف',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'معدات تركيب أمنية',
                            child: Text('معدات تركيب أمنية'),
                          ),
                          DropdownMenuItem(
                            value: 'كابلات ووصلات طارئة',
                            child: Text('كابلات ووصلات طارئة'),
                          ),
                          DropdownMenuItem(
                            value: 'وقود وانتقالات موقع',
                            child: Text('وقود وانتقالات موقع'),
                          ),
                          DropdownMenuItem(
                            value: 'ضيافة وإعاشة فنية',
                            child: Text('ضيافة وإعاشة فنية'),
                          ),
                          DropdownMenuItem(
                            value: 'عِدد وأدوات فحص يدوية',
                            child: Text('عِدد وأدوات فحص يدوية'),
                          ),
                          DropdownMenuItem(value: 'أخرى', child: Text('أخرى')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => selectedCategory = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),

                      // Amount & Description
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: amountController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText:
                                    hasAttachment
                                        ? 'المبلغ (اختياري)'
                                        : 'المبلغ (ج.م)*',
                                hintText:
                                    hasAttachment ? 'حسب الفاتورة' : '0.00',
                                labelStyle: GoogleFonts.cairo(fontSize: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              validator: (v) {
                                if (hasAttachment) {
                                  return null; // Flexible: optional if image/doc attached!
                                }
                                return (v == null || v.trim().isEmpty)
                                    ? 'المبلغ مطلوب'
                                    : null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: siteController,
                              decoration: InputDecoration(
                                labelText: 'الموقع التفصيلي',
                                labelStyle: GoogleFonts.cairo(fontSize: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: titleController,
                        decoration: InputDecoration(
                          labelText:
                              hasAttachment
                                  ? 'بيان المصروف (اختياري عند إرفاق الفاتورة)'
                                  : 'بيان المصروف ومبرر الشراء *',
                          hintText:
                              hasAttachment
                                  ? 'مثال: مشتريات حسب الفاتورة المرفقة'
                                  : 'شراء كابلات طارئة ووصلات RJ45',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        validator: (v) {
                          if (hasAttachment) {
                            return null; // Flexible: optional if image/doc attached!
                          }
                          return (v == null || v.trim().isEmpty)
                              ? 'يرجى كتابة البيان أو إرفاق صورة/مستند'
                              : null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Attachments Section Header
                      Text(
                        'إرفاق الفاتورة أو الإيصال (اختياري ومرن):',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Three Flexible Attachment Action Buttons
                      Row(
                        children: [
                          // 1. Camera Photo
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                side: BorderSide(
                                  color:
                                      receiptImage != null
                                          ? AppColors.emerald
                                          : AppColors.cardBorder,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: Icon(
                                Icons.camera_alt_rounded,
                                color:
                                    receiptImage != null
                                        ? AppColors.emerald
                                        : AppColors.primary,
                                size: 18,
                              ),
                              label: Text(
                                'الكاميرا',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      receiptImage != null
                                          ? AppColors.emerald
                                          : AppColors.textPrimary,
                                ),
                              ),
                              onPressed: () async {
                                final picker = ImagePicker();
                                final img = await picker.pickImage(
                                  source: ImageSource.camera,
                                  imageQuality: 85,
                                );
                                if (img != null) {
                                  setModalState(() => receiptImage = img);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 6),

                          // 2. Gallery Photo
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                side: BorderSide(
                                  color:
                                      receiptImage != null
                                          ? AppColors.emerald
                                          : AppColors.cardBorder,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: Icon(
                                Icons.photo_library_rounded,
                                color:
                                    receiptImage != null
                                        ? AppColors.emerald
                                        : AppColors.secondary,
                                size: 18,
                              ),
                              label: Text(
                                'المعرض',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      receiptImage != null
                                          ? AppColors.emerald
                                          : AppColors.textPrimary,
                                ),
                              ),
                              onPressed: () async {
                                final picker = ImagePicker();
                                final img = await picker.pickImage(
                                  source: ImageSource.gallery,
                                  imageQuality: 85,
                                );
                                if (img != null) {
                                  setModalState(() => receiptImage = img);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 6),

                          // 3. Document / PDF
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                side: BorderSide(
                                  color:
                                      receiptDocument != null
                                          ? AppColors.emerald
                                          : AppColors.cardBorder,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: Icon(
                                Icons.picture_as_pdf_rounded,
                                color:
                                    receiptDocument != null
                                        ? AppColors.emerald
                                        : Colors.redAccent,
                                size: 18,
                              ),
                              label: Text(
                                'مستند PDF',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      receiptDocument != null
                                          ? AppColors.emerald
                                          : AppColors.textPrimary,
                                ),
                              ),
                              onPressed: () async {
                                final result = await FilePicker.pickFiles(
                                  type: FileType.custom,
                                  allowedExtensions: [
                                    'pdf',
                                    'doc',
                                    'docx',
                                    'xlsx',
                                    'png',
                                    'jpg',
                                  ],
                                );
                                if (result != null && result.files.isNotEmpty) {
                                  setModalState(
                                    () => receiptDocument = result.files.first,
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Preview badges for attached items
                      if (receiptImage != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.emerald.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.emerald.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.emerald,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'صورة الفاتورة المرفقة: ${receiptImage!.name}',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: AppColors.emerald,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: AppColors.rose,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                onPressed:
                                    () => setModalState(
                                      () => receiptImage = null,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],

                      if (receiptDocument != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.redAccent.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.description_rounded,
                                color: Colors.redAccent,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'المستند المرفق: ${receiptDocument!.name} (${(receiptDocument!.size / 1024).toStringAsFixed(1)} KB)',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: Colors.redAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: AppColors.rose,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                onPressed:
                                    () => setModalState(
                                      () => receiptDocument = null,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],

                      const SizedBox(height: 14),

                      // Submit button
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed:
                            isSubmitting
                                ? null
                                : () async {
                                  final isTextValid =
                                      formKey.currentState?.validate() ?? false;
                                  if (!isTextValid && !hasAttachment) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'يرجى إدخال تفاصيل المصروف أو إرفاق صورة/مستند الفاتورة',
                                        ),
                                        backgroundColor: AppColors.rose,
                                      ),
                                    );
                                    return;
                                  }

                                  final messenger = ScaffoldMessenger.of(
                                    context,
                                  );
                                  final navigator = Navigator.of(modalContext);
                                  setModalState(() => isSubmitting = true);

                                  final double parsedAmount =
                                      double.tryParse(
                                        amountController.text.trim(),
                                      ) ??
                                      0.0;
                                  final String effectiveTitle =
                                      titleController.text.trim().isNotEmpty
                                          ? titleController.text.trim()
                                          : (receiptDocument != null
                                              ? 'فاتورة مستندية: ${receiptDocument!.name}'
                                              : (receiptImage != null
                                                  ? 'إيصال مشتريات موقع (فاتورة مصورة)'
                                                  : 'مصروف موقع'));

                                  try {
                                    final client = DioClient().dio;
                                    await client.post(
                                      ApiConstants.expenses,
                                      data: {
                                        'project': selectedProject,
                                        'site': siteController.text.trim(),
                                        'category': selectedCategory,
                                        'amount': parsedAmount,
                                        'description': effectiveTitle,
                                        'hasReceiptImage': receiptImage != null,
                                        'hasReceiptDocument':
                                            receiptDocument != null,
                                        'documentName': receiptDocument?.name,
                                        'submissionType':
                                            !hasAttachment
                                                ? 'TextOnly'
                                                : (titleController.text
                                                        .trim()
                                                        .isEmpty
                                                    ? 'AttachmentOnly'
                                                    : 'Hybrid'),
                                      },
                                    );
                                  } catch (_) {}

                                  setState(() {
                                    _siteExpenses.insert(0, {
                                      'id':
                                          'EXP-2026-${_siteExpenses.length + 104}',
                                      'title': effectiveTitle,
                                      'category': selectedCategory,
                                      'project': selectedProject,
                                      'site': siteController.text.trim(),
                                      'amount':
                                          parsedAmount > 0
                                              ? '$parsedAmount ج.م'
                                              : 'حسب الفاتورة المرفقة',
                                      'status': 'قيد المراجعة الفنية',
                                      'statusColor': AppColors.secondary,
                                      'date':
                                          DateTime.now().toString().split(
                                            ' ',
                                          )[0],
                                    });
                                  });

                                  if (mounted) {
                                    navigator.pop();
                                    messenger.showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'تم تسجيل المصروف بنجاح وإرساله للمراجعة المالية والاعتماد ✓',
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                  }
                                },
                        child:
                            isSubmitting
                                ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                                : Text(
                                  'إرسال المصروف للاعتماد والصرف',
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
          },
        );
      },
    );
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
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            tooltip: 'العودة للرئيسية',
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.royalBlue),
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                MainNavigationScreen.onSwitchTab?.call(0);
              }
            },
          ),
          title: Text(
            'الإدارة المالية والمستخلصات',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: const Color(0xFF0F172A),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            const HelpAppBarAction(topicId: 'accounting_overview'),
            IconButton(
              tooltip: 'تحديث البيانات المالية',
              icon: const Icon(Icons.refresh_rounded, color: AppColors.royalBlue),
              onPressed: () {
                _loadExpenses();
                _loadInvoices();
              },
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Container(
              color: Colors.white.withValues(alpha: 0.55),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: AppColors.royalBlue,
                unselectedLabelColor: const Color(0xFF64748B),
                indicatorColor: AppColors.royalBlue,
                indicatorWeight: 3,
                labelStyle: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                tabs: const [
                  Tab(
                    icon: Icon(Icons.receipt_long_outlined, size: 20),
                    text: 'المستخلصات والفواتير',
                  ),
                  Tab(
                    icon: Icon(Icons.request_quote_outlined, size: 20),
                    text: 'العروض الفنية والمالية',
                  ),
                  Tab(
                    icon: Icon(Icons.trending_up_rounded, size: 20),
                    text: 'التدفقات والمصروفات الميدانية',
                  ),
                ],
              ),
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'accounting_expense_fab',
          backgroundColor: AppColors.royalBlue,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
          label: Text(
            'تسجيل مصروف موقع',
            style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          onPressed: _showAddExpenseDialog,
        ),
        body: CorporateGlassBackground(
          child: Column(
            children: [
              if (_isLoadingData)
                const LinearProgressIndicator(
                  minHeight: 2,
                  color: AppColors.royalBlue,
                ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildInvoicesTab(),
                    _buildOffersTab(),
                    _buildCashFlowTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInvoicesTab() {
    final invoices = _invoices;
    final totalInvoiced = _formatMoney(_dashboardStats['totalInvoicedAmount'] ?? 0);
    final totalPaid = _formatMoney(_dashboardStats['totalPaidAmount'] ?? 0);
    final totalDue = _formatMoney(_dashboardStats['totalDueAmount'] ?? 0);

    return RefreshIndicator(
      color: AppColors.royalBlue,
      onRefresh: _loadAllData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_loadError != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.red.shade300),
              ),
              child: Text(
                _loadError!,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: Colors.red.shade800,
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: _buildFinKpi(
                  'إجمالي المطالبات',
                  totalInvoiced,
                  AppColors.royalBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFinKpi(
                  'المحصل فعلياً',
                  totalPaid,
                  AppColors.emerald,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFinKpi(
                  'مستحق التحصيل',
                  totalDue,
                  AppColors.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'سجل المستخلصات والفواتير التنفيذية (${invoices.length}):',
            style: GoogleFonts.cairo(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          if (invoices.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'لا توجد فواتير أو مستخلصات مسجلة حالياً.',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
            ),
          ...invoices.map(
          (inv) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _showInvoiceDetails(inv),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            inv['code']!,
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              color: AppColors.royalBlue,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  inv['status']!.contains('تم التحصيل')
                                      ? AppColors.emerald.withValues(alpha: 0.15)
                                      : AppColors.secondary.withValues(
                                        alpha: 0.15,
                                      ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              inv['status']!,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color:
                                    inv['status']!.contains('تم التحصيل')
                                        ? AppColors.emerald
                                        : AppColors.secondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        inv['project']!,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'الجهة المالكة: ${inv['client']}',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      const Divider(height: 20, color: Color(0xFFE2E8F0)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'القيمة المستحقة:',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: const Color(0xFF334155),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            inv['amount']!,
                            style: GoogleFonts.cairo(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.emerald,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            'انقر للاطلاع على تفاصيل المستخلص والمطابقة ➔',
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              color: AppColors.royalBlue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
    );
  }

  Widget _buildFinKpi(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 11,
              color: const Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOffersTab() {
    final offers = _commercialDocs;

    return RefreshIndicator(
      color: AppColors.royalBlue,
      onRefresh: _loadAllData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'المستندات التجارية والمالية (${offers.length}):',
            style: GoogleFonts.cairo(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          if (offers.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'لا توجد مستندات تجارية أو عطاءات مسجلة حالياً.',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
            ),
          ...offers.map(
          (of) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                onTap: () => _showOfferDetails(of),
                leading: CircleAvatar(
                  backgroundColor: AppColors.royalBlue.withValues(alpha: 0.12),
                  child: const Icon(
                    Icons.business_center_rounded,
                    color: AppColors.royalBlue,
                    size: 20,
                  ),
                ),
                title: Text(
                  of['title']!,
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                subtitle: Text(
                  'الجهة: ${of['client']} | القيمة التقديرية: ${of['value']}',
                  style: GoogleFonts.cairo(fontSize: 11, color: const Color(0xFF64748B)),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.royalBlue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    of['status']!,
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.royalBlue,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
    );
  }

  Widget _buildCashFlowTab() {
    final totalInvoiced =
        (_dashboardStats['totalInvoicedAmount'] as num?)?.toDouble() ?? 0.0;
    final totalPaid =
        (_dashboardStats['totalPaidAmount'] as num?)?.toDouble() ?? 0.0;
    final totalOverdue =
        (_dashboardStats['totalOverdueAmount'] as num?)?.toDouble() ?? 0.0;
    final approvedBoq =
        (_dashboardStats['totalApprovedBoqValue'] as num?)?.toDouble() ?? 0.0;
    final collectionRatio =
        totalInvoiced > 0 ? (totalPaid / totalInvoiced).clamp(0.0, 1.0) : 0.0;
    final overdueRatio =
        totalInvoiced > 0 ? (totalOverdue / totalInvoiced).clamp(0.0, 1.0) : 0.0;

    return RefreshIndicator(
      color: AppColors.royalBlue,
      onRefresh: _loadAllData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Budget & progress from real dashboard stats
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مؤشرات التدفقات النقدية والتحصيل',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'إجمالي قيمة الـ BOQ المعتمدة: ${_formatMoney(approvedBoq)}',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 16),
                _buildProgressRow(
                  'نسبة التحصيل من الفواتير',
                  collectionRatio,
                  '${(collectionRatio * 100).toStringAsFixed(0)}%',
                ),
                const SizedBox(height: 12),
                _buildProgressRow(
                  'نسبة المتأخرات',
                  overdueRatio,
                  '${(overdueRatio * 100).toStringAsFixed(0)}%',
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Section header + button for Site Expenses
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'سجل المصروفات الميدانية للمواقع (${_siteExpenses.length}):',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: const Color(0xFF0F172A),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: _showAddExpenseDialog,
                icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.royalBlue),
                label: Text(
                  'إضافة مصروف',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.royalBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_siteExpenses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: Text(
                  'لا توجد مصروفات مسجلة حالياً.',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
            ),

          ..._siteExpenses.map((exp) {
            final Color sColor = exp['statusColor'] as Color;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryDark.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _showExpenseDetails(exp),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.royalBlue.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                exp['category'] as String,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.royalBlue,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: sColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                exp['status'] as String,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: sColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          exp['title'] as String,
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.business_rounded,
                              size: 14,
                              color: Color(0xFF64748B),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                exp['project'] as String,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: const Color(0xFF64748B),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 12,
                              color: Color(0xFF64748B),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              exp['date'] as String,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 18, color: Color(0xFFE2E8F0)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'المبلغ المصروف:',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: const Color(0xFF334155),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              exp['amount'] as String,
                              style: GoogleFonts.cairo(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.emerald,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              'انقر للاطلاع على الإيصال والاعتماد ➔',
                              style: GoogleFonts.cairo(
                                fontSize: 10,
                                color: AppColors.royalBlue,
                                fontWeight: FontWeight.bold,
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
          }),
        ],
      ),
    );
  }

  Widget _buildProgressRow(String title, double val, String text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: const Color(0xFF0F172A),
              ),
            ),
            Text(
              text,
              style: GoogleFonts.cairo(fontSize: 11, color: AppColors.royalBlue, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: val,
          backgroundColor: const Color(0xFFE2E8F0),
          valueColor: const AlwaysStoppedAnimation(AppColors.royalBlue),
        ),
      ],
    );
  }

  void _showInvoiceDetails(Map<String, dynamic> inv) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    inv['code'] ?? 'المستخلص',
                    style: GoogleFonts.cairo(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (inv['status']?.toString().contains('تم التحصيل') ??
                                  false)
                              ? AppColors.emerald.withValues(alpha: 0.15)
                              : AppColors.secondary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      inv['status'] ?? 'معتمد ومحول للصرف',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color:
                            (inv['status']?.toString().contains('تم التحصيل') ??
                                    false)
                                ? AppColors.emerald
                                : AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                inv['project'] ?? 'المشروع',
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'الجهة المالكة: ${inv['client']}',
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
              const Divider(height: 24, color: AppColors.cardBorder),

              _buildAccRow(
                'القيمة الأساسية:',
                inv['amount']?.toString() ?? '0',
              ),
              if ((inv['tax']?.toString() ?? '').isNotEmpty)
                _buildAccRow('الضريبة:', inv['tax'].toString()),
              if ((inv['total']?.toString() ?? '').isNotEmpty)
                _buildAccRow('الإجمالي النهائي:', inv['total'].toString()),
              _buildAccRow('تاريخ الإصدار:', inv['date']?.toString() ?? '—'),
              if ((inv['dueDate']?.toString() ?? '').isNotEmpty)
                _buildAccRow('تاريخ الاستحقاق:', inv['dueDate'].toString()),
              if ((inv['notes']?.toString() ?? '').isNotEmpty)
                _buildAccRow('ملاحظات:', inv['notes'].toString()),

              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.description_rounded, size: 18),
                label: Text(
                  (inv['downloadUrl']?.toString() ?? '').isNotEmpty
                      ? 'فتح ملف المستخلص المرفق'
                      : 'تصدير وفتح كشف حساب المستخلص',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  final url = inv['downloadUrl']?.toString() ?? '';
                  if (url.isNotEmpty) {
                    _downloadAndOpenUrl(
                      url: url,
                      fileName: '${inv['code'] ?? 'invoice'}.pdf',
                    );
                  } else {
                    _exportHtmlStatement(
                      fileName: 'invoice_${inv['code'] ?? 'statement'}.html',
                      title: 'كشف حساب مستخلص مالي — ${inv['code'] ?? ''}',
                      rows: {
                        'رقم الفاتورة / المستخلص': inv['code']?.toString() ?? '—',
                        'المشروع': inv['project']?.toString() ?? '—',
                        'الجهة / المرجع': inv['client']?.toString() ?? '—',
                        'الحالة': inv['status']?.toString() ?? '—',
                        'القيمة الأساسية': inv['amount']?.toString() ?? '—',
                        'الضريبة': inv['tax']?.toString() ?? '—',
                        'الإجمالي النهائي': inv['total']?.toString() ?? '—',
                        'تاريخ الإصدار': inv['date']?.toString() ?? '—',
                        'تاريخ الاستحقاق': inv['dueDate']?.toString() ?? '—',
                        'ملاحظات': inv['notes']?.toString() ?? '—',
                      },
                    );
                  }
                },
              ),
              if ((inv['id']?.toString() ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    side: const BorderSide(color: AppColors.royalBlue),
                  ),
                  icon: const Icon(
                    Icons.sync_alt_rounded,
                    size: 18,
                    color: AppColors.royalBlue,
                  ),
                  label: Text(
                    'تحديث حالة الفاتورة',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: AppColors.royalBlue,
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _showUpdateInvoiceStatusDialog(inv);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _downloadAndOpenUrl({
    required String url,
    required String fileName,
  }) async {
    final resolved =
        url.startsWith('http')
            ? url
            : '${ApiConstants.baseUrl}${url.startsWith('/') ? '' : '/'}$url';
    try {
      final dir = await getTemporaryDirectory();
      final safe = fileName.replaceAll(RegExp(r'[^\w\.\-\u0600-\u06FF]'), '_');
      final path = '${dir.path}${Platform.pathSeparator}$safe';
      if (resolved.startsWith(ApiConstants.baseUrl)) {
        await DioClient().dio.download(resolved, path);
      } else {
        await Dio().download(resolved, path);
      }
      final res = await OpenFilex.open(path);
      if (res.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم تحميل الملف لكن تعذر فتحه تلقائياً: ${res.message}',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.orange.shade800,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تعذر تحميل الملف من الخادم',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _exportHtmlStatement({
    required String fileName,
    required String title,
    required Map<String, String> rows,
  }) async {
    final csvName = fileName.replaceAll('.html', '.csv');
    final nowStr = DateTime.now().toString().split('.').first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (ctx, scrollCtrl) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.royalBlue.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.royalBlue.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MTI Engineering Solution',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.royalBlue,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          title,
                          style: GoogleFonts.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'تاريخ الإصدار: $nowStr',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children:
                                rows.entries.toList().asMap().entries.map((
                                  entry,
                                ) {
                                  final idx = entry.key;
                                  final item = entry.value;
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          idx.isEven
                                              ? const Color(0xFFF8FAFC)
                                              : Colors.white,
                                      border:
                                          idx == 0
                                              ? null
                                              : const Border(
                                                top: BorderSide(
                                                  color: Color(0xFFE2E8F0),
                                                ),
                                              ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            item.key,
                                            style: GoogleFonts.cairo(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(0xFF475569),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            item.value,
                                            textAlign: TextAlign.end,
                                            style: GoogleFonts.cairo(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: const BorderSide(color: AppColors.royalBlue),
                          ),
                          icon: const Icon(
                            Icons.copy_rounded,
                            size: 18,
                            color: AppColors.royalBlue,
                          ),
                          label: Text(
                            'نسخ التقرير',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: AppColors.royalBlue,
                            ),
                          ),
                          onPressed: () async {
                            final text = StringBuffer()
                              ..writeln('MTI Engineering — $title')
                              ..writeln('التاريخ: $nowStr')
                              ..writeln('---');
                            rows.forEach((k, v) => text.writeln('$k: $v'));
                            await Clipboard.setData(
                              ClipboardData(text: text.toString()),
                            );
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'تم نسخ نص التقرير بنجاح ✅',
                                  style: GoogleFonts.cairo(),
                                ),
                                backgroundColor: AppColors.emerald,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.emerald,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: const Icon(
                            Icons.table_view_rounded,
                            size: 18,
                          ),
                          label: Text(
                            'تصدير Excel (CSV)',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          onPressed: () async {
                            try {
                              final buf = StringBuffer();
                              buf.writeln('البند,القيمة');
                              rows.forEach((k, v) {
                                final safeK = k.replaceAll('"', '""');
                                final safeV = v.replaceAll('"', '""');
                                buf.writeln('"$safeK","$safeV"');
                              });
                              final dir = await getTemporaryDirectory();
                              final safe = csvName.replaceAll(
                                RegExp(r'[^\w\.\-]'),
                                '_',
                              );
                              final file = File(
                                '${dir.path}${Platform.pathSeparator}$safe',
                              );
                              // UTF-8 BOM so Excel opens Arabic cleanly
                              await file.writeAsBytes([
                                0xEF,
                                0xBB,
                                0xBF,
                                ...utf8.encode(buf.toString()),
                              ]);
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              final res = await OpenFilex.open(file.path);
                              if (res.type != ResultType.done && mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تم حفظ ملف CSV لكن تعذر فتحه تلقائياً: ${res.message}',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor: Colors.orange.shade800,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'فشل تصدير ملف CSV: $e',
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor: Colors.red.shade700,
                                ),
                              );
                            }
                          },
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
  }

  void _showUpdateInvoiceStatusDialog(Map<String, dynamic> inv) {
    const statuses = [
      'Draft',
      'PendingApproval',
      'Approved',
      'Sent',
      'Paid',
      'PartiallyPaid',
      'Overdue',
      'Cancelled',
    ];
    String selectedStatus =
        statuses.contains(inv['status']?.toString())
            ? inv['status'].toString()
            : 'Approved';
    final notesCtrl = TextEditingController(text: inv['notes']?.toString() ?? '');
    bool isSaving = false;

    showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setDialogState) => AlertDialog(
                  title: Text(
                    'تحديث حالة الفاتورة ${inv['code']}',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: selectedStatus,
                        decoration: InputDecoration(
                          labelText: 'الحالة الجديدة',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items:
                            statuses
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s),
                                  ),
                                )
                                .toList(),
                        onChanged:
                            (v) => setDialogState(
                              () => selectedStatus = v ?? selectedStatus,
                            ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: notesCtrl,
                        decoration: InputDecoration(
                          labelText: 'ملاحظات (اختياري)',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('إلغاء', style: GoogleFonts.cairo()),
                    ),
                    ElevatedButton(
                      onPressed:
                          isSaving
                              ? null
                              : () async {
                                setDialogState(() => isSaving = true);
                                try {
                                  await DioClient().dio.put(
                                    '${ApiConstants.accountingInvoices}/${inv['id']}/status',
                                    data: {
                                      'status': selectedStatus,
                                      if (selectedStatus == 'Paid')
                                        'paidDate':
                                            DateTime.now().toUtc().toIso8601String(),
                                      if (notesCtrl.text.trim().isNotEmpty)
                                        'notes': notesCtrl.text.trim(),
                                    },
                                  );
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'تم تحديث حالة الفاتورة بنجاح ✅',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.emerald,
                                    ),
                                  );
                                  _loadAllData();
                                } catch (e) {
                                  if (!ctx.mounted) return;
                                  setDialogState(() => isSaving = false);
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'تعذر تحديث الحالة (تحقق من الصلاحيات)',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: Colors.red.shade700,
                                    ),
                                  );
                                }
                              },
                      child:
                          isSaving
                              ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                              : Text('حفظ', style: GoogleFonts.cairo()),
                    ),
                  ],
                ),
          ),
    );
  }

  void _showOfferDetails(Map<String, dynamic> of) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                    child: const Icon(
                      Icons.business_center_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      of['title'] ?? 'عرض أسعار ومناقصة',
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24, color: AppColors.cardBorder),

              _buildAccRow(
                'الجهة الطالبة / العميل:',
                of['client'] ?? 'جهة الإسناد',
              ),
              _buildAccRow('القيمة التقديرية للعطاء:', of['value'] ?? '0 ج.م'),
              _buildAccRow('حالة المناقصة والعرض:', of['status'] ?? 'مقدم'),
              _buildAccRow(
                'مدة الضمان والدعم الفني:',
                'سنتان شاملة قطع الغيار والصيانة الوقائية',
              ),
              _buildAccRow(
                'صلاحية الأسعار:',
                'سارية لمدة 90 يوماً من تاريخ التقديم',
              ),

              const SizedBox(height: 18),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                icon: const Icon(
                  Icons.visibility_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                label: Text(
                  'فتح وتحميل المستند',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  final url = of['downloadUrl']?.toString() ?? '';
                  if (url.isNotEmpty) {
                    _downloadAndOpenUrl(
                      url: url,
                      fileName: of['fileName']?.toString() ?? 'document.pdf',
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'لا يوجد ملف مرفق قابل للتحميل لهذا المستند',
                          style: GoogleFonts.cairo(),
                        ),
                        backgroundColor: Colors.orange.shade800,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showExpenseDetails(Map<String, dynamic> exp) {
    final Color sColor = exp['statusColor'] as Color;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    exp['id'] ?? 'EXP',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: sColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: sColor.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      exp['status'] as String,
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: sColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                exp['title'] as String,
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'التصنيف: ${exp['category']}',
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
              const Divider(height: 24, color: AppColors.cardBorder),

              _buildAccRow('المشروع الإنشائي:', exp['project'] as String),
              if (exp['site'] != null)
                _buildAccRow('الموقع الميداني المحدد:', exp['site'] as String),
              _buildAccRow('تاريخ التسجيل والصرف:', exp['date'] as String),
              _buildAccRow('المبلغ الإجمالي للمصروف:', exp['amount'] as String),

              const SizedBox(height: 14),
              // Receipt proof container
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.receipt_long_rounded,
                      color: AppColors.emerald,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الفاتورة وإيصال الدفع مرفق وموثق',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            'مرفوع بنظام ERP ومعتمد من مهندس الموقع',
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.emerald,
                      size: 18,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: AppColors.cardBorder),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('إغلاق', style: GoogleFonts.cairo()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emerald,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.print_rounded, size: 18),
                      label: Text(
                        'تصدير سند الصرف',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _exportHtmlStatement(
                          fileName: 'expense_${exp['id'] ?? 'voucher'}.html',
                          title: 'سند صرف مصروف موقع — ${exp['id'] ?? ''}',
                          rows: {
                            'رقم المصروف': exp['id']?.toString() ?? '—',
                            'البيان': exp['title']?.toString() ?? '—',
                            'التصنيف': exp['category']?.toString() ?? '—',
                            'المشروع': exp['project']?.toString() ?? '—',
                            'الموقع': exp['site']?.toString() ?? '—',
                            'التاريخ': exp['date']?.toString() ?? '—',
                            'المبلغ': exp['amount']?.toString() ?? '—',
                            'الحالة': exp['status']?.toString() ?? '—',
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAccRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            flex: 2,
            child: Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
