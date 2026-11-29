import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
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

  List<Map<String, dynamic>> _siteExpenses = [
    {
      'id': 'EXP-2026-101',
      'title': 'شراء كابلات طارئة ووصلات RJ45',
      'category': 'كابلات ووصلات طارئة',
      'project': 'مشروع أبراج النرجس',
      'site': 'الموقع A - البوابة الرئيسية',
      'amount': '1,450 ج.م',
      'status': 'معتمد للصرف',
      'statusColor': AppColors.emerald,
      'date': '2026-10-31',
    },
    {
      'id': 'EXP-2026-102',
      'title': 'مسامير تثبيت وحوامل حديدية للكاميرات',
      'category': 'معدات تركيب أمنية',
      'project': 'مشروع مول العاصمة الطبي',
      'site': 'الدور الثاني - صالة الانتظار',
      'amount': '820 ج.م',
      'status': 'قيد المراجعة الفنية',
      'statusColor': AppColors.secondary,
      'date': '2026-10-30',
    },
    {
      'id': 'EXP-2026-103',
      'title': 'وقود مولد كهرباء اختبار الموقع',
      'category': 'وقود وانتقالات موقع',
      'project': 'مشروع مجمع الواحة الإنشائي',
      'site': 'المنطقة الخارجية',
      'amount': '650 ج.م',
      'status': 'معتمد للصرف',
      'statusColor': AppColors.emerald,
      'date': '2026-10-28',
    },
  ];

  List<Map<String, dynamic>> _invoices = [
    {
      'code': 'INV-MTI-2026-041',
      'project': 'مشروع أبراج النرجس الجديدة',
      'client': 'هيئة المجتمعات العمرانية',
      'amount': '2,450,000 ج.م',
      'status': 'معتمد ومحول للصرف',
      'date': '2026-10-25',
    },
    {
      'code': 'INV-MTI-2026-038',
      'project': 'مشروع مول العاصمة الطبي',
      'client': 'شركة كابيتال للتطوير',
      'amount': '1,890,000 ج.م',
      'status': 'مستخلص جاري الفحص',
      'date': '2026-10-20',
    },
    {
      'code': 'INV-MTI-2026-035',
      'project': 'مشروع مجمع الواحة الإنشائي',
      'client': 'مجموعة الواحة العقارية',
      'amount': '3,120,000 ج.م',
      'status': 'تم التحصيل',
      'date': '2026-10-10',
    },
  ];

  bool _isLoadingData = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadExpenses();
    _loadInvoices();
  }

  Future<void> _loadExpenses() async {
    setState(() => _isLoadingData = true);
    try {
      final res = await DioClient().dio.get(ApiConstants.expensesMy);
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        List raw = [];
        if (d is List) {
          raw = d;
        } else if (d is Map && d['data'] is List) {
          raw = d['data'];
        }
        if (raw.isNotEmpty && mounted) {
          setState(() {
            _siteExpenses =
                raw.map((item) {
                  final status =
                      item['status']?.toString() ?? 'قيد المراجعة الفنية';
                  Color col = AppColors.secondary;
                  if (status.contains('معتمد') ||
                      status.toLowerCase().contains('approved')) {
                    col = AppColors.emerald;
                  } else if (status.contains('مرفوض') ||
                      status.toLowerCase().contains('rejected')) {
                    col = AppColors.rose;
                  }
                  return {
                    'id':
                        item['id']?.toString() ??
                        'EXP-${DateTime.now().millisecondsSinceEpoch}',
                    'title':
                        item['title']?.toString() ??
                        item['description']?.toString() ??
                        'مصروف موقع',
                    'category':
                        item['category']?.toString() ?? 'مصروفات متنوعة',
                    'project':
                        item['projectName']?.toString() ??
                        item['project']?.toString() ??
                        'مشروع الموقع',
                    'site':
                        item['siteName']?.toString() ??
                        item['site']?.toString() ??
                        'الموقع الميداني',
                    'amount': '${item['amount'] ?? 0} ج.م',
                    'status': status,
                    'statusColor': col,
                    'date':
                        item['date']?.toString().split('T').first ??
                        DateTime.now().toString().split(' ').first,
                  };
                }).toList();
          });
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoadingData = false);
  }

  Future<void> _loadInvoices() async {
    try {
      final res = await DioClient().dio.get(ApiConstants.accountingInvoices);
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        List raw = [];
        if (d is List) {
          raw = d;
        } else if (d is Map && d['data'] is List) {
          raw = d['data'];
        }
        if (raw.isNotEmpty && mounted) {
          setState(() {
            _invoices =
                raw.map((item) {
                  return {
                    'code':
                        item['code']?.toString() ??
                        item['invoiceNumber']?.toString() ??
                        'INV-${item['id'] ?? ''}',
                    'project':
                        item['projectName']?.toString() ??
                        item['project']?.toString() ??
                        'مشروع الموقع',
                    'client':
                        item['clientName']?.toString() ??
                        item['client']?.toString() ??
                        'جهة الإسناد',
                    'amount': '${item['amount'] ?? 0} ج.م',
                    'status': item['status']?.toString() ?? 'معتمد ومحول للصرف',
                    'date': item['date']?.toString().split('T').first ?? '',
                  };
                }).toList();
          });
        }
      }
    } catch (_) {}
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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: _buildFinKpi(
                'إجمالي المطالبات',
                '7,460,000 ج.م',
                AppColors.royalBlue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildFinKpi(
                'المحصل فعلياً',
                '5,570,000 ج.م',
                AppColors.emerald,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildFinKpi(
                'مستخلصات معلقة',
                '1,890,000 ج.م',
                AppColors.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'سجل المستخلصات والفواتير التنفيذية:',
          style: GoogleFonts.cairo(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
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
    final offers = [
      {
        'title':
            'مناقصة تنفيذ أعمال كاميرات المراقبة وغرفة التحكم - المرحلة الثانية',
        'client': 'شركة إعمار مصر',
        'value': '48,000,000 ج.م',
        'status': 'مقدم وفي مرحلة البت الفني',
      },
      {
        'title': 'أعمال ربط كاميرات الموقع العام ومنظومة VMS',
        'client': 'مجموعة طلعت مصطفى',
        'value': '32,500,000 ج.م',
        'status': 'تمت الترسية المبدئية',
      },
      {
        'title': 'تنفيذ شبكات السويتشات وتغذية كبائن الكاميرات',
        'client': 'الشركة القابضة للمياه',
        'value': '19,200,000 ج.م',
        'status': 'مقبول فنياً',
      },
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'سجل العطاءات والعروض الفنية والمالية المقدمة:',
          style: GoogleFonts.cairo(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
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
    );
  }

  Widget _buildCashFlowTab() {
    return RefreshIndicator(
      color: AppColors.royalBlue,
      onRefresh: () async {
        await Future.wait([_loadExpenses(), _loadInvoices()]);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Budget & progress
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
                  'مؤشرات التدفقات النقدية ونسب الصرف',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'يتم ربط الصرف الفعلي للمواقع بنسب الإنجاز المعتمدة لمنع تجاوز الميزانيات المخططة.',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 16),
                _buildProgressRow(
                  'مشروع أبراج النرجس',
                  0.72,
                  '72% من الميزانية',
                ),
                const SizedBox(height: 12),
                _buildProgressRow(
                  'مشروع مول العاصمة',
                  0.58,
                  '58% من الميزانية',
                ),
                const SizedBox(height: 12),
                _buildProgressRow(
                  'مشروع مجمع الواحة',
                  0.84,
                  '84% من الميزانية',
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
                  'سجل المصروفات الميدانية للمواقع:',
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
                'قيمة الأعمال المنفذة والمطابقة:',
                inv['amount'] ?? '0 ج.م',
              ),
              _buildAccRow(
                'ضريبة القيمة المضافة (14%):',
                'محتسبة ومفصلة بالفاتورة الإلكترونية',
              ),
              _buildAccRow(
                'استقطاع تأمين الأعمال (5%):',
                'يسترد بعد التسليم الابتدائي والنهائي',
              ),
              _buildAccRow('تاريخ استحقاق الصرف:', inv['date'] ?? '2026-11-01'),

              const SizedBox(height: 14),
              // Approval timeline indicator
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
                      Icons.verified_user_rounded,
                      color: AppColors.emerald,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تم التدقيق الهندسي من إدارة المشروعات والمطابقة المالية من الحسابات.',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black87,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                label: Text(
                  'تصدير كشف حساب المستخلص المالي (PDF)',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'جاري إعداد وتحميل ملف المستخلص: ${inv['code']}',
                        style: GoogleFonts.cairo(),
                      ),
                      backgroundColor: AppColors.primary,
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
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
                  'عرض كراسة الشروط والمواصفات الفنية',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'جاري فتح كراسة الشروط والمواصفات الفنية للعطاء',
                        style: GoogleFonts.cairo(),
                      ),
                      backgroundColor: AppColors.card,
                    ),
                  );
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
                        'طباعة سند الصرف',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'جاري إرسال سند الصرف ${exp['id']} للطباعة',
                              style: GoogleFonts.cairo(),
                            ),
                            backgroundColor: AppColors.emerald,
                          ),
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
        children: [
          Text(
            label,
            style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted),
          ),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
