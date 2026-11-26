import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../home/presentation/main_navigation_screen.dart';

class MaterialsAssetsScreen extends StatefulWidget {
  const MaterialsAssetsScreen({super.key});

  @override
  State<MaterialsAssetsScreen> createState() => _MaterialsAssetsScreenState();
}

class _MaterialsAssetsScreenState extends State<MaterialsAssetsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DioClient _dio = DioClient();

  bool _isLoading = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _inventory = [
    {
      'name': 'كاميرات مراقبة IP بدقة 8MP 4K خارجية مع Smart IR',
      'stock': '148',
      'unit': 'كاميرا',
      'site': 'المستودع المركزي - القاهرة',
      'status': 'متوفر كافي',
      'icon': Icons.videocam_rounded,
      'category': 'CCTV',
    },
    {
      'name': 'أجهزة تسجيل شبكية NVR 32 قناة مع دعم تحليلات الذكاء الاصطناعي',
      'stock': '18',
      'unit': 'جهاز',
      'site': 'المستودع المركزي - القاهرة',
      'status': 'متاح',
      'icon': Icons.dns_rounded,
      'category': 'NVR',
    },
    {
      'name': 'سويتشات شبكية 24 بورت PoE+ Gigabit لإدارة الكاميرات',
      'stock': '6',
      'unit': 'سويتش',
      'site': 'مستودع موقع العاصمة الإدارية',
      'status': 'قارب على النفاد',
      'icon': Icons.hub_rounded,
      'category': 'Network',
    },
    {
      'name': 'كابلات شبكة Cat6 UTP خارجية نحاس نقي مقاوم للشمس',
      'stock': '32',
      'unit': 'لفة (305م)',
      'site': 'مستودع موقع النرجس',
      'status': 'متوفر كافي',
      'icon': Icons.cable_rounded,
      'category': 'Cables',
    },
    {
      'name': 'أقفال ومغناطيسات كهرومغناطيسية 600lbs للتحكم بالأبواب',
      'stock': '40',
      'unit': 'طقم',
      'site': 'المستودع المركزي - القاهرة',
      'status': 'متوفر كافي',
      'icon': Icons.lock_clock_rounded,
      'category': 'AccessControl',
    },
    {
      'name': 'وحدات تغذية مستمرة UPS 10kVA On-Line لغرفة السيرفرات',
      'stock': '4',
      'unit': 'وحدة',
      'site': 'مستودع موقع العاصمة الإدارية',
      'status': 'متاح',
      'icon': Icons.battery_charging_full_rounded,
      'category': 'Power',
    },
  ];

  List<Map<String, dynamic>> _requests = [
    {
      'code': 'REQ-MTI-2026-089',
      'material': 'كاميرات مراقبة PTZ متحركة 32x',
      'project': 'مشروع العاصمة الإدارية R7',
      'date': '2026-10-31',
      'status': 'قيد التوريد والشحن',
      'color': AppColors.secondary,
    },
    {
      'code': 'REQ-MTI-2026-085',
      'material': 'كبائن سيرفرات خارجية Outdoor Racks IP66',
      'project': 'مستشفى المروة التخصصي',
      'date': '2026-10-29',
      'status': 'تم الاستلام بالموقع',
      'color': AppColors.emerald,
    },
    {
      'code': 'REQ-MTI-2026-082',
      'material': 'هاردات تخزين مراقبة WD Purple 12TB',
      'project': 'مشروع مول العاصمة الطبي',
      'date': '2026-10-26',
      'status': 'معتمد ومحول للمشتريات',
      'color': AppColors.primary,
    },
  ];

  List<Map<String, dynamic>> _assets = [
    {
      'name': 'جهاز فحص كابلات واختبار شبكات Fluke Networks',
      'code': 'AST-FLK-001',
      'custody': 'م. عبد الحميد اسماعيل',
      'status': 'يعمل بكفاءة',
      'battery': '94%',
    },
    {
      'name': 'جهاز اختبار وتوجيه كاميرات المراقبة المحمول CCTV Tester 4K',
      'code': 'AST-TST-004',
      'custody': 'م. خالد جمال',
      'status': 'يعمل بكفاءة',
      'battery': '88%',
    },
    {
      'name': 'ماكينة لحام ألياف بصرية Fusion Splicer للشبكات',
      'code': 'AST-FIB-002',
      'custody': 'فريق الشبكات',
      'status': 'في الصيانة الدورية',
      'battery': '--',
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    await Future.wait([_loadMaterials(), _loadRequests(), _loadAssets()]);
    if (mounted) setState(() => _isLoading = false);
  }

  IconData _getIconForCategory(String? cat, String? name) {
    final lower = '${cat ?? ""} ${name ?? ""}'.toLowerCase();
    if (lower.contains('cam') ||
        lower.contains('كامير') ||
        lower.contains('cctv')) {
      return Icons.videocam_rounded;
    }
    if (lower.contains('nvr') ||
        lower.contains('سيرفر') ||
        lower.contains('server')) {
      return Icons.dns_rounded;
    }
    if (lower.contains('switch') ||
        lower.contains('سويتش') ||
        lower.contains('شبك')) {
      return Icons.hub_rounded;
    }
    if (lower.contains('cable') ||
        lower.contains('كابل') ||
        lower.contains('سلك')) {
      return Icons.cable_rounded;
    }
    if (lower.contains('lock') ||
        lower.contains('قفل') ||
        lower.contains('access') ||
        lower.contains('دخول')) {
      return Icons.lock_clock_rounded;
    }
    if (lower.contains('ups') ||
        lower.contains('طاقة') ||
        lower.contains('power')) {
      return Icons.battery_charging_full_rounded;
    }
    return Icons.inventory_2_rounded;
  }

  Future<void> _loadMaterials() async {
    try {
      final res = await _dio.dio.get(ApiConstants.materials);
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
            _inventory =
                raw.map((item) {
                  final stock =
                      (item['stockQuantity'] ?? item['stock'] ?? 0).toString();
                  final isLow =
                      (item['stockQuantity'] ?? item['stock'] ?? 10) is num &&
                      (item['stockQuantity'] ?? item['stock'] ?? 10) <= 5;
                  return {
                    'name': item['name']?.toString() ?? 'صنف مخزني',
                    'stock': stock,
                    'unit': item['unit']?.toString() ?? 'وحدة',
                    'site':
                        item['location']?.toString() ??
                        item['warehouseName']?.toString() ??
                        'المستودع الرئيسي',
                    'status':
                        item['status']?.toString() ??
                        (isLow ? 'قارب على النفاد' : 'متوفر كافي'),
                    'icon': _getIconForCategory(
                      item['category']?.toString(),
                      item['name']?.toString(),
                    ),
                    'category': item['category']?.toString() ?? '',
                  };
                }).toList();
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _loadRequests() async {
    try {
      final res = await _dio.dio.get(ApiConstants.materialsRequests);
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
            _requests =
                raw.map((item) {
                  final status =
                      item['status']?.toString() ?? 'قيد التوريد والشحن';
                  Color col = AppColors.secondary;
                  if (status.contains('استلام') ||
                      status.toLowerCase().contains('received')) {
                    col = AppColors.emerald;
                  } else if (status.contains('معتمد') ||
                      status.toLowerCase().contains('approved')) {
                    col = AppColors.primary;
                  }
                  return {
                    'code':
                        item['code']?.toString() ??
                        item['requestNumber']?.toString() ??
                        'REQ-${item['id'] ?? ''}',
                    'material':
                        item['materialName']?.toString() ??
                        item['material']?.toString() ??
                        'مهمات موقع',
                    'project':
                        item['projectName']?.toString() ??
                        item['project']?.toString() ??
                        'مشروع الموقع',
                    'date':
                        item['date']?.toString().split('T').first ??
                        DateTime.now().toString().split(' ').first,
                    'status': status,
                    'color': col,
                  };
                }).toList();
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _loadAssets() async {
    try {
      final res = await _dio.dio.get(ApiConstants.assets);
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
            _assets =
                raw.map((item) {
                  return {
                    'name': item['name']?.toString() ?? 'جهاز فحص وعهدة',
                    'code':
                        item['code']?.toString() ??
                        item['serialNumber']?.toString() ??
                        'AST-${item['id'] ?? ''}',
                    'custody':
                        item['assignedToUserName']?.toString() ??
                        item['custody']?.toString() ??
                        'مسؤول الموقع',
                    'status': item['status']?.toString() ?? 'يعمل بكفاءة',
                    'battery':
                        item['batteryLevel'] != null
                            ? '${item['batteryLevel']}%'
                            : '90%',
                  };
                }).toList();
          });
        }
      }
    } catch (_) {}
  }

  void _showAddRequestDialog() {
    final formKey = GlobalKey<FormState>();
    final materialController = TextEditingController();
    final quantityController = TextEditingController(text: '1');
    final unitController = TextEditingController(text: 'عدد');
    final projectController = TextEditingController(
      text: 'مشروع العاصمة الإدارية',
    );
    final notesController = TextEditingController();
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
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.add_shopping_cart_rounded,
                              color: AppColors.primary,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'طلب توريد مهمات ومواد للموقع',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: materialController,
                        decoration: InputDecoration(
                          labelText: 'اسم الصنف أو المهمات المطلوبة *',
                          hintText: 'مثال: كاميرات مراقبة 8MP أو سويتش 24 بورت',
                          prefixIcon: const Icon(
                            Icons.inventory_rounded,
                            color: AppColors.primary,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator:
                            (v) =>
                                v == null || v.trim().isEmpty
                                    ? 'يرجى كتابة اسم الصنف'
                                    : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: quantityController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'الكمية المطلوبة *',
                                prefixIcon: const Icon(
                                  Icons.numbers_rounded,
                                  color: AppColors.primary,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              validator:
                                  (v) =>
                                      v == null || v.trim().isEmpty
                                          ? 'مطلوب'
                                          : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: unitController,
                              decoration: InputDecoration(
                                labelText: 'الوحدة',
                                hintText: 'كاميرا / لفة / جهاز',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: projectController,
                        decoration: InputDecoration(
                          labelText: 'المشروع والموقع الميداني *',
                          prefixIcon: const Icon(
                            Icons.apartment_rounded,
                            color: AppColors.primary,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator:
                            (v) =>
                                v == null || v.trim().isEmpty
                                    ? 'يرجى تحديد المشروع'
                                    : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: notesController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'ملاحظات وتفاصيل التوريد (اختياري)',
                          hintText:
                              'مثال: مطلوب توريد عاجل قبل موعد الفحص يوم الأحد',
                          prefixIcon: const Icon(
                            Icons.notes_rounded,
                            color: AppColors.primary,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed:
                            isSubmitting
                                ? null
                                : () async {
                                  if (formKey.currentState?.validate() ??
                                      false) {
                                    final messenger = ScaffoldMessenger.of(
                                      context,
                                    );
                                    final navigator = Navigator.of(
                                      modalContext,
                                    );
                                    setModalState(() => isSubmitting = true);
                                    try {
                                      final res = await _dio.dio.post(
                                        ApiConstants.materialsRequests,
                                        data: {
                                          'materialName':
                                              materialController.text.trim(),
                                          'quantity':
                                              double.tryParse(
                                                quantityController.text.trim(),
                                              ) ??
                                              1,
                                          'unit': unitController.text.trim(),
                                          'projectName':
                                              projectController.text.trim(),
                                          'notes': notesController.text.trim(),
                                        },
                                      );

                                      if (res.statusCode == 200 ||
                                          res.statusCode == 201) {
                                        final d = res.data;
                                        final inner =
                                            (d is Map && d['data'] is Map)
                                                ? d['data'] as Map
                                                : (d is Map ? d : const {});
                                        final serverCode =
                                            inner['code']?.toString() ??
                                            inner['requestNumber']
                                                ?.toString() ??
                                            inner['id']?.toString() ??
                                            'مسجل بالخادم';

                                        if (mounted) {
                                          setState(() {
                                            _requests.insert(0, {
                                              'code': serverCode,
                                              'material':
                                                  '${materialController.text} (${quantityController.text} ${unitController.text})',
                                              'project':
                                                  projectController.text,
                                              'date':
                                                  DateTime.now()
                                                      .toString()
                                                      .split(' ')[0],
                                              'status': 'قيد التوريد والشحن',
                                              'color': AppColors.secondary,
                                            });
                                          });
                                          navigator.pop();
                                          messenger.showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'تم إرسال طلب التوريد بنجاح للمستودع وإدارة المشتريات 📦',
                                              ),
                                              backgroundColor:
                                                  AppColors.emerald,
                                            ),
                                          );
                                        }
                                      } else {
                                        if (modalContext.mounted) {
                                          setModalState(
                                            () => isSubmitting = false,
                                          );
                                        }
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'تعذر إرسال طلب التوريد (رمز: ${res.statusCode ?? 'غير معروف'}).',
                                            ),
                                            backgroundColor: AppColors.rose,
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (modalContext.mounted) {
                                        setModalState(
                                          () => isSubmitting = false,
                                        );
                                      }
                                      messenger.showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'فشل إرسال طلب التوريد: تعذر الاتصال بالخادم أو البيانات غير صالحة.',
                                          ),
                                          backgroundColor: AppColors.rose,
                                        ),
                                      );
                                    }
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
                                  'إرسال طلب التوريد للمستودع',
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
          backgroundColor: Colors.white.withValues(alpha: 0.72),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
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
            'المواد والمستودعات والأنظمة الأمنية',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: const Color(0xFF0F172A),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            const HelpAppBarAction(topicId: 'materials_overview'),
            IconButton(
              tooltip: 'تحديث البيانات',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadAll,
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: AppColors.royalBlue,
            unselectedLabelColor: const Color(0xFF64748B),
            indicatorColor: AppColors.royalBlue,
            labelStyle: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          tabs: const [
            Tab(
              icon: Icon(Icons.inventory_2_outlined, size: 18),
              text: 'أرصدة الكاميرات والشبكات',
            ),
            Tab(
              icon: Icon(Icons.local_shipping_outlined, size: 18),
              text: 'طلبات التوريد للمواقع',
            ),
            Tab(
              icon: Icon(Icons.precision_manufacturing_outlined, size: 18),
              text: 'أجهزة الفحص والتتبع',
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'materials_supply_fab',
        backgroundColor: AppColors.royalBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
        label: Text(
          'طلب توريد جديد',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 12),
        ),
        onPressed: _showAddRequestDialog,
      ),
      body: CorporateGlassBackground(
        child: Column(
          children: [
            if (_isLoading)
              const LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.royalBlue,
              ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildInventoryTab(),
                  _buildRequestsTab(),
                  _buildAssetsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }

  Widget _buildInventoryTab() {
    final filtered =
        _inventory.where((inv) {
          if (_searchQuery.trim().isEmpty) return true;
          final q = _searchQuery.toLowerCase();
          final name = (inv['name'] ?? '').toString().toLowerCase();
          final site = (inv['site'] ?? '').toString().toLowerCase();
          final cat = (inv['category'] ?? '').toString().toLowerCase();
          return name.contains(q) || site.contains(q) || cat.contains(q);
        }).toList();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Search Bar
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'البحث في أرصدة المواد والمستودعات...',
              hintStyle: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              suffixIcon:
                  _searchQuery.isNotEmpty
                      ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                      )
                      : null,
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.85),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 0,
                horizontal: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
              ),
            ),
            onChanged: (val) => setState(() => _searchQuery = val),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'أرصدة معدات وأنظمة الأمان بالمستودعات:',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${filtered.length} صنف مسجل',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...filtered.map((inv) {
            final isLow = inv['status'] == 'قارب على النفاد';
            final iconData =
                inv['icon'] as IconData? ?? Icons.inventory_2_rounded;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              color: Colors.white.withValues(alpha: 0.80),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color:
                      isLow
                          ? AppColors.rose.withValues(alpha: 0.5)
                          : Colors.white.withValues(alpha: 0.9),
                  width: 1.2,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: (isLow ? AppColors.rose : AppColors.primary)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        iconData,
                        color: isLow ? AppColors.rose : AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            inv['name'].toString(),
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${inv['site']} • رصيد: ${inv['stock']} ${inv['unit']}',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: (isLow ? AppColors.rose : AppColors.emerald)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        inv['status'].toString(),
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isLow ? AppColors.rose : AppColors.emerald,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _buildRequestsTab() {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'أوامر الشراء وطلبات الصرف الميدانية للمواقع:',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${_requests.length} طلبات توريد',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._requests.map(
            (req) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              color: Colors.white.withValues(alpha: 0.80),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.9), width: 1.2),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: (req['color'] as Color).withValues(
                    alpha: 0.15,
                  ),
                  child: Icon(
                    Icons.local_shipping_rounded,
                    color: req['color'] as Color,
                    size: 18,
                  ),
                ),
                title: Text(
                  req['material'] as String,
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  'كود: ${req['code']} | المشروع: ${req['project']}\nالتاريخ: ${req['date']}',
                  style: GoogleFonts.cairo(fontSize: 11),
                ),
                isThreeLine: true,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: (req['color'] as Color).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    req['status'] as String,
                    style: GoogleFonts.cairo(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: req['color'] as Color,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _buildAssetsTab() {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'سجل عِدد الفحص والآليات المحمولة بالمواقع:',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.emerald.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${_assets.length} أجهزة فحص',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.emerald,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._assets.map(
            (ast) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              color: Colors.white.withValues(alpha: 0.80),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.9), width: 1.2),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                  child: const Icon(
                    Icons.handyman_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                ),
                title: Text(
                  ast['name']!,
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  'الكود: ${ast['code']} | العهدة: ${ast['custody']}',
                  style: GoogleFonts.cairo(fontSize: 11),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        ast['status']!,
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.emerald,
                        ),
                      ),
                    ),
                    if (ast['battery'] != null && ast['battery'] != '--') ...[
                      const SizedBox(height: 3),
                      Text(
                        'البطارية: ${ast['battery']}',
                        style: GoogleFonts.cairo(
                          fontSize: 9,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }
}
