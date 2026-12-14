import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../home/presentation/main_navigation_screen.dart';
import '../../projects/logic/projects_cubit.dart';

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

  List<Map<String, dynamic>> _inventory = [];
  List<Map<String, dynamic>> _requests = [];
  List<Map<String, dynamic>> _assets = [];
  List<Map<String, dynamic>> _projects = [];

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

  String _parseDioError(Object e) {
    if (e is DioException) {
      final status = e.response?.statusCode;
      if (status == 403) {
        return 'ليس لديك صلاحية تنفيذ هذا الإجراء من الخادم (403)';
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
      return 'خطأ في الاتصال (${status ?? "شبكة"})';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<List<Map<String, dynamic>>> _ensureProjectsLoaded() async {
    if (_projects.isNotEmpty) return _projects;
    try {
      final res = await _dio.dio.get(ApiConstants.projects);
      if (res.statusCode == 200 && res.data != null) {
        _projects =
            _extractList(res.data)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
      }
    } catch (e) {
      debugPrint('[Materials] loadProjects error: $e');
    }
    return _projects;
  }

  Future<List<Map<String, dynamic>>> _loadSitesForProject(
    String projectId,
  ) async {
    try {
      final res = await _dio.dio.get('${ApiConstants.projects}/$projectId/sites');
      if (res.statusCode == 200 && res.data != null) {
        return _extractList(res.data)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      debugPrint('[Materials] loadSites error: $e');
    }
    return [];
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && mounted) {
        setState(() {});
      }
    });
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
        final raw = _extractList(res.data);
        if (mounted) {
          setState(() {
            _inventory =
                raw.whereType<Map>().map((item) {
                  final stockNum =
                      (item['inStockQuantity'] ??
                              item['stockQuantity'] ??
                              item['stock'] ??
                              0)
                          as num;
                  final minThreshold =
                      (item['minimumThreshold'] as num?) ?? 5;
                  final isLow = stockNum <= minThreshold;
                  return {
                    'id': item['id']?.toString() ?? '',
                    'projectId': item['projectId']?.toString() ?? '',
                    'code': item['code']?.toString() ?? '',
                    'name': item['name']?.toString() ?? 'صنف مخزني',
                    'stock': stockNum.toString(),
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
    } catch (e) {
      debugPrint('[Materials] loadMaterials error: $e');
    }
  }

  Future<void> _loadRequests() async {
    try {
      final res = await _dio.dio.get(ApiConstants.materialsRequests);
      if (res.statusCode == 200 && res.data != null) {
        final raw = _extractList(res.data);
        if (mounted) {
          setState(() {
            _requests =
                raw.whereType<Map>().map((item) {
                  final status = item['status']?.toString() ?? 'Pending';
                  Color col = AppColors.secondary;
                  if (status.contains('استلام') ||
                      status.toLowerCase().contains('received') ||
                      status.toLowerCase().contains('delivered')) {
                    col = AppColors.emerald;
                  } else if (status.contains('معتمد') ||
                      status.toLowerCase().contains('approved')) {
                    col = AppColors.primary;
                  } else if (status.toLowerCase().contains('rejected')) {
                    col = AppColors.rose;
                  }
                  String materialSummary =
                      item['materialName']?.toString() ??
                      item['material']?.toString() ??
                      '';
                  if (materialSummary.isEmpty && item['items'] is List) {
                    final items = item['items'] as List;
                    materialSummary = items
                        .whereType<Map>()
                        .map(
                          (it) =>
                              '${it['materialName'] ?? it['name'] ?? 'صنف'} (${it['quantityRequested'] ?? it['quantity'] ?? 1})',
                        )
                        .join('، ');
                  }
                  return {
                    'id': item['id']?.toString() ?? '',
                    'projectId': item['projectId']?.toString() ?? '',
                    'code':
                        item['requestNumber']?.toString() ??
                        item['code']?.toString() ??
                        'REQ-${(item['id']?.toString() ?? '').length >= 6 ? (item['id']?.toString() ?? '').substring(0, 6) : (item['id']?.toString() ?? '')}',
                    'material':
                        materialSummary.isNotEmpty
                            ? materialSummary
                            : (item['notes']?.toString() ?? 'طلب توريد مواد'),
                    'project':
                        '${item['projectName'] ?? 'مشروع'}${item['siteName'] != null ? ' • ${item['siteName']}' : ''}',
                    'date':
                        item['requiredDate']?.toString().split('T').first ??
                        item['createdAt']?.toString().split('T').first ??
                        '',
                    'status': status,
                    'color': col,
                  };
                }).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('[Materials] loadRequests error: $e');
    }
  }

  Future<void> _loadAssets() async {
    try {
      final res = await _dio.dio.get(ApiConstants.assets);
      if (res.statusCode == 200 && res.data != null) {
        final raw = _extractList(res.data);
        if (mounted) {
          setState(() {
            _assets =
                raw.whereType<Map>().map((item) {
                  return {
                    'id': item['id']?.toString() ?? '',
                    'name': item['name']?.toString() ?? 'جهاز فحص وعهدة',
                    'code':
                        item['assetTag']?.toString() ??
                        item['assetCode']?.toString() ??
                        item['serialNumber']?.toString() ??
                        'AST',
                    'custody':
                        item['assignedToUserName']?.toString() ??
                        item['assignedToSiteName']?.toString() ??
                        'بالمستودع',
                    'status': item['status']?.toString() ?? 'Active',
                    'battery': item['model']?.toString() ?? '—',
                  };
                }).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('[Materials] loadAssets error: $e');
    }
  }

  Future<void> _showAddRequestDialog() async {
    await Future.wait([
      _ensureProjectsLoaded(),
      if (_inventory.every((m) => (m['id']?.toString() ?? '').isEmpty))
        _loadMaterials(),
    ]);
    if (!mounted) return;

    final validMaterials =
        _inventory
            .where((m) => (m['id']?.toString() ?? '').isNotEmpty)
            .toList();

    final formKey = GlobalKey<FormState>();
    final quantityController = TextEditingController(text: '1');
    final notesController = TextEditingController();
    String? selectedProjectId =
        _projects.isNotEmpty ? _projects.first['id']?.toString() : null;
    String? selectedSiteId;
    List<Map<String, dynamic>> sites = [];
    String? selectedMaterialId =
        validMaterials.isNotEmpty ? validMaterials.first['id']?.toString() : null;
    DateTime requiredDate = DateTime.now().add(const Duration(days: 2));
    bool isSubmitting = false;
    bool sitesLoadedOnce = false;
    String? submitError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            if (!sitesLoadedOnce && selectedProjectId != null) {
              sitesLoadedOnce = true;
              _loadSitesForProject(selectedProjectId!).then((loaded) {
                if (modalContext.mounted) {
                  setModalState(() {
                    sites = loaded;
                    selectedSiteId =
                        loaded.isNotEmpty ? loaded.first['id']?.toString() : null;
                  });
                }
              });
            }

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
                      DropdownButtonFormField<String>(
                        initialValue: selectedProjectId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'المشروع *',
                          prefixIcon: const Icon(
                            Icons.apartment_rounded,
                            color: AppColors.primary,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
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
                        onChanged: (v) async {
                          setModalState(() {
                            selectedProjectId = v;
                            selectedSiteId = null;
                            sites = [];
                          });
                          if (v != null) {
                            final loaded = await _loadSitesForProject(v);
                            if (modalContext.mounted) {
                              setModalState(() {
                                sites = loaded;
                                selectedSiteId =
                                    loaded.isNotEmpty
                                        ? loaded.first['id']?.toString()
                                        : null;
                              });
                            }
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedSiteId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'الموقع الميداني *',
                          prefixIcon: const Icon(
                            Icons.location_on_rounded,
                            color: AppColors.primary,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items:
                            sites
                                .map(
                                  (s) => DropdownMenuItem<String>(
                                    value: s['id']?.toString(),
                                    child: Text(
                                      s['name']?.toString() ?? 'موقع',
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.cairo(fontSize: 13),
                                    ),
                                  ),
                                )
                                .toList(),
                        validator:
                            (v) =>
                                (v == null || v.isEmpty)
                                    ? 'يرجى اختيار الموقع الميداني'
                                    : null,
                        onChanged:
                            (v) => setModalState(() => selectedSiteId = v),
                      ),
                      const SizedBox(height: 12),
                      if (validMaterials.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.amber.shade300),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'لا توجد أصناف مسجلة في المستودع بعد. أضف صنفاً أولاً لتتمكن من طلبه.',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    color: Colors.amber.shade900,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(modalContext);
                                  _showAddMaterialDialog();
                                },
                                child: Text(
                                  'إضافة صنف',
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        DropdownButtonFormField<String>(
                          initialValue: selectedMaterialId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'الصنف / المادة المطلوبة *',
                            prefixIcon: const Icon(
                              Icons.inventory_rounded,
                              color: AppColors.primary,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          items:
                              validMaterials
                                  .map(
                                    (m) => DropdownMenuItem<String>(
                                      value: m['id'].toString(),
                                      child: Text(
                                        '${m['name']} (${m['unit']})',
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.cairo(fontSize: 13),
                                      ),
                                    ),
                                  )
                                  .toList(),
                          validator:
                              (v) =>
                                  (v == null || v.isEmpty)
                                      ? 'يرجى اختيار الصنف'
                                      : null,
                          onChanged:
                              (v) =>
                                  setModalState(() => selectedMaterialId = v),
                        ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: quantityController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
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
                              validator: (v) {
                                final n = double.tryParse(v ?? '');
                                if (n == null || n <= 0) return 'رقم صحيح';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(
                                Icons.calendar_today_rounded,
                                size: 16,
                              ),
                              label: Text(
                                requiredDate.toIso8601String().split('T').first,
                                style: GoogleFonts.outfit(fontSize: 12),
                              ),
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: modalContext,
                                  initialDate: requiredDate,
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime.now().add(
                                    const Duration(days: 365),
                                  ),
                                );
                                if (picked != null) {
                                  setModalState(() => requiredDate = picked);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: notesController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'ملاحظات وتفاصيل التوريد (اختياري)',
                          prefixIcon: const Icon(
                            Icons.notes_rounded,
                            color: AppColors.primary,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      if (submitError != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.red.shade300),
                          ),
                          child: Text(
                            submitError!,
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: Colors.red.shade800,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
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
                            isSubmitting || validMaterials.isEmpty
                                ? null
                                : () async {
                                  if (!(formKey.currentState?.validate() ??
                                      false)) {
                                    return;
                                  }
                                  setModalState(() {
                                    isSubmitting = true;
                                    submitError = null;
                                  });
                                  try {
                                    await _dio.dio.post(
                                      ApiConstants.materialsRequests,
                                      data: {
                                        'projectId': selectedProjectId,
                                        'siteId': selectedSiteId,
                                        'requiredDate':
                                            requiredDate.toUtc().toIso8601String(),
                                        'notes': notesController.text.trim(),
                                        'items': [
                                          {
                                            'materialId': selectedMaterialId,
                                            'quantityRequested': double.parse(
                                              quantityController.text.trim(),
                                            ),
                                            'notes':
                                                notesController.text.trim(),
                                          },
                                        ],
                                      },
                                    );
                                    if (!modalContext.mounted) return;
                                    Navigator.pop(modalContext);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم إرسال طلب التوريد بنجاح للمستودع 📦',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                    _loadAll();
                                  } catch (e) {
                                    debugPrint(
                                      '[Materials] createRequest error: $e',
                                    );
                                    if (!modalContext.mounted) return;
                                    setModalState(() {
                                      isSubmitting = false;
                                      submitError = _parseDioError(e);
                                    });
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

  void _showAddMaterialDialog() {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'عدد');
    final stockCtrl = TextEditingController(text: '10');
    final categoryCtrl = TextEditingController(text: 'CCTV');
    bool isSubmitting = false;
    String? submitError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                20,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'إضافة صنف جديد للمستودع',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: codeCtrl,
                              decoration: InputDecoration(
                                labelText: 'كود الصنف *',
                                hintText: 'MAT-001',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              validator:
                                  (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'مطلوب'
                                          : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: categoryCtrl,
                              decoration: InputDecoration(
                                labelText: 'التصنيف',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: nameCtrl,
                        decoration: InputDecoration(
                          labelText: 'اسم الصنف *',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'مطلوب'
                                    : null,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: unitCtrl,
                              decoration: InputDecoration(
                                labelText: 'الوحدة *',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              validator:
                                  (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'مطلوب'
                                          : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: stockCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: 'الرصيد المتاح',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (submitError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          submitError!,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed:
                            isSubmitting
                                ? null
                                : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() {
                                    isSubmitting = true;
                                    submitError = null;
                                  });
                                  try {
                                    await _dio.dio.post(
                                      ApiConstants.materials,
                                      data: {
                                        'code': codeCtrl.text.trim(),
                                        'name': nameCtrl.text.trim(),
                                        'unit': unitCtrl.text.trim(),
                                        'inStockQuantity':
                                            double.tryParse(
                                              stockCtrl.text.trim(),
                                            ) ??
                                            0,
                                        'minimumThreshold': 5,
                                        'category': categoryCtrl.text.trim(),
                                      },
                                    );
                                    if (!ctx.mounted) return;
                                    Navigator.pop(ctx);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم إضافة الصنف للمستودع بنجاح ✅',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                    _loadAll();
                                  } catch (e) {
                                    if (!ctx.mounted) return;
                                    setModalState(() {
                                      isSubmitting = false;
                                      submitError = _parseDioError(e);
                                    });
                                  }
                                },
                        child:
                            isSubmitting
                                ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                                : Text(
                                  'حفظ الصنف',
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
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
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: const IconThemeData(color: AppColors.textPrimary),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          toolbarHeight: 64,
          leadingWidth: 66,
          leading: Center(
            child: MtiHeaderIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'العودة للرئيسية',
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  MainNavigationScreen.onSwitchTab?.call(0);
                }
              },
            ),
          ),
          title: Text(
            'المواد والمستودعات',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 19,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            Center(
              child: MtiHeaderIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'تحديث البيانات',
                onPressed: _loadAll,
              ),
            ),
            const SizedBox(width: 8),
            const HelpAppBarAction(topicId: 'materials_overview'),
            const SizedBox(width: 10),
          ],
          bottom: MtiPillTabBar(
            controller: _tabController,
            items: const [
              MtiPillTabItem(
                icon: Icons.inventory_2_outlined,
                label: 'أرصدة الكاميرات والشبكات',
              ),
              MtiPillTabItem(
                icon: Icons.local_shipping_outlined,
                label: 'طلبات التوريد للمواقع',
              ),
              MtiPillTabItem(
                icon: Icons.precision_manufacturing_outlined,
                label: 'أجهزة الفحص والتتبع',
              ),
            ],
          ),
      ),
      floatingActionButton:
          _tabController.index == 0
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
                  heroTag: 'materials_add_item_fab',
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  icon: const Icon(Icons.add_box_rounded, size: 18),
                  label: Text(
                    'إضافة صنف',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  onPressed: _showAddMaterialDialog,
                ),
              )
              : _tabController.index == 1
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
                  heroTag: 'materials_supply_fab',
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                  label: Text(
                    'طلب توريد جديد',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  onPressed: _showAddRequestDialog,
                ),
              )
              : null,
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
          ..._requests.map((req) {
            final user = context.read<AuthCubit>().currentUser;
            final projectId = req['projectId']?.toString() ?? '';
            final reqId = req['id']?.toString() ?? '';
            final statusStr = (req['status'] ?? '').toString();
            final isPending = statusStr.toLowerCase() == 'pending';
            final canApprove =
                reqId.isNotEmpty &&
                isPending &&
                user != null &&
                (user.isGeneralManager ||
                    (projectId.isNotEmpty &&
                        context.read<ProjectsCubit>().canManageProject(
                          projectId,
                        )));
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              color: Colors.white.withValues(alpha: 0.85),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: Colors.white.withValues(alpha: 0.9),
                  width: 1.2,
                ),
              ),
              child: Column(
                children: [
                  ListTile(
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
                        statusStr,
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: req['color'] as Color,
                        ),
                      ),
                    ),
                  ),
                  if (canApprove)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.emerald,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                              ),
                              icon: const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 16,
                              ),
                              label: Text(
                                'اعتماد الطلب',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              onPressed:
                                  () => _updateRequestStatus(
                                    reqId,
                                    'Approved',
                                  ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.rose,
                                side: const BorderSide(color: AppColors.rose),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                              ),
                              icon: const Icon(Icons.cancel_outlined, size: 16),
                              label: Text(
                                'رفض',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              onPressed: () => _showRejectRequestDialog(reqId),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          }),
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

  Future<void> _updateRequestStatus(
    String requestId,
    String status, {
    String? rejectionReason,
  }) async {
    try {
      await _dio.dio.put(
        '${ApiConstants.materialsRequests}/$requestId/status',
        data: {
          'status': status,
          if (rejectionReason != null && rejectionReason.isNotEmpty)
            'rejectionReason': rejectionReason,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'Approved'
                ? 'تم اعتماد طلب التوريد بنجاح ✅'
                : 'تم رفض طلب التوريد',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor:
              status == 'Approved' ? AppColors.emerald : Colors.orange.shade800,
        ),
      );
      _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_parseDioError(e), style: GoogleFonts.cairo()),
          backgroundColor: AppColors.rose,
        ),
      );
    }
  }

  void _showRejectRequestDialog(String requestId) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(
              'رفض طلب التوريد',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            content: TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'سبب الرفض *',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.rose,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (reasonCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx);
                  _updateRequestStatus(
                    requestId,
                    'Rejected',
                    rejectionReason: reasonCtrl.text.trim(),
                  );
                },
                child: Text('تأكيد الرفض', style: GoogleFonts.cairo()),
              ),
            ],
          ),
    );
  }
}
