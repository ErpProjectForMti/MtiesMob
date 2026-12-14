import 'dart:io';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../home/presentation/main_navigation_screen.dart';

class TechnicalOfficeScreen extends StatefulWidget {
  const TechnicalOfficeScreen({super.key});

  @override
  State<TechnicalOfficeScreen> createState() => _TechnicalOfficeScreenState();
}

class _TechnicalOfficeScreenState extends State<TechnicalOfficeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DioClient _dio = DioClient();
  List<dynamic> _drawings = [];
  List<dynamic> _datasheets = [];
  List<dynamic> _boq = [];
  List<dynamic> _technicalOffers = [];
  List<dynamic> _commercialOffers = [];
  List<Map<String, dynamic>> _projects = [];
  String? _selectedOffersProjectId;
  bool _loadingOffers = false;
  bool _isLoading = false;
  String? _errorMessage;
  String _selectedDiscipline = 'All';

  bool get _canManageTechnicalOffice {
    final user = context.read<AuthCubit>().currentUser;
    if (user == null) return false;
    return user.isAdmin ||
        user.isTechnicalOffice ||
        user.isProjectManager ||
        user.isGeneralManager;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && mounted) {
        setState(() {});
        if (_tabController.index == 3 && _projects.isEmpty) {
          _initOffersTab();
        }
      }
    });
    _loadAll();
  }

  Future<void> _initOffersTab() async {
    await _ensureProjectsLoaded();
    if (!mounted) return;
    if (_projects.isNotEmpty && _selectedOffersProjectId == null) {
      setState(() {
        _selectedOffersProjectId = _projects.first['id']?.toString();
      });
      await _loadOffersForProject(_selectedOffersProjectId!);
    }
  }

  Future<void> _loadOffersForProject(String projectId) async {
    setState(() => _loadingOffers = true);
    try {
      final results = await Future.wait([
        _dio.dio.get(ApiConstants.projectTechnicalOffers(projectId)),
        _dio.dio.get(ApiConstants.projectCommercialOffers(projectId)),
      ]);
      if (mounted) {
        setState(() {
          _technicalOffers = _extractList(results[0].data);
          _commercialOffers = _extractList(results[1].data);
          _loadingOffers = false;
        });
      }
    } catch (e) {
      debugPrint('[TechnicalOffice] loadOffers error: $e');
      if (mounted) {
        setState(() => _loadingOffers = false);
      }
    }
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

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    await Future.wait([_loadDrawings(), _loadDatasheets(), _loadBoq()]);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _loadDatasheets() async {
    try {
      final res = await _dio.dio.get(ApiConstants.drawingsDatasheets);
      if (res.statusCode == 200 && res.data != null) {
        _datasheets = _extractList(res.data);
      }
    } catch (e) {
      debugPrint('[TechnicalOffice] loadDatasheets error: $e');
      _errorMessage ??= 'تعذر تحميل بعض بيانات المكتب الفني من الخادم';
    }
  }

  Future<void> _loadBoq() async {
    try {
      final res = await _dio.dio.get(ApiConstants.drawingsBoq);
      if (res.statusCode == 200 && res.data != null) {
        _boq = _extractList(res.data);
      }
    } catch (e) {
      debugPrint('[TechnicalOffice] loadBoq error: $e');
      _errorMessage ??= 'تعذر تحميل بعض بيانات المكتب الفني من الخادم';
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadDrawings() async {
    try {
      final res = await _dio.dio.get(ApiConstants.drawings);
      if (res.statusCode == 200 && res.data != null) {
        _drawings = _extractList(res.data);
      }
    } catch (e) {
      debugPrint('[TechnicalOffice] loadDrawings error: $e');
      _errorMessage ??= 'تعذر تحميل بعض بيانات المكتب الفني من الخادم';
    }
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
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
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
            'المكتب الفني واللوحات',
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
                tooltip: 'تحديث المخططات',
                onPressed: _loadAll,
              ),
            ),
            const SizedBox(width: 8),
            const HelpAppBarAction(topicId: 'cad_overview'),
            const SizedBox(width: 10),
          ],
          bottom: MtiPillTabBar(
            controller: _tabController,
            items: const [
              MtiPillTabItem(
                icon: Icons.layers_outlined,
                label: 'المخططات التنفيذية',
              ),
              MtiPillTabItem(
                icon: Icons.verified_outlined,
                label: 'المواصفات الفنية',
              ),
              MtiPillTabItem(
                icon: Icons.calculate_outlined,
                label: 'حصر الكميات (BOQ)',
              ),
              MtiPillTabItem(
                icon: Icons.request_quote_outlined,
                label: 'العروض الفنية والتجارية',
              ),
            ],
          ),
        ),
        floatingActionButton:
            _canManageTechnicalOffice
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
                    heroTag: 'technical_office_add_fab',
                    onPressed: _onAddPressed,
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(
                      _tabController.index == 0
                          ? 'إضافة مخطط'
                          : _tabController.index == 1
                          ? 'إضافة مواصفة'
                          : _tabController.index == 2
                          ? 'إضافة بند BOQ'
                          : 'إضافة عرض',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                )
                : null,
        body: CorporateGlassBackground(
          child: Column(
            children: [
              if (_errorMessage != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFDC2626).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: Color(0xFFDC2626),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: const Color(0xFFDC2626),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _loadAll,
                        child: Text(
                          'إعادة المحاولة',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    RefreshIndicator(
                      color: AppColors.royalBlue,
                      backgroundColor: Colors.white,
                      onRefresh: _loadAll,
                      child: _buildDrawingsTab(),
                    ),
                    RefreshIndicator(
                      color: AppColors.royalBlue,
                      backgroundColor: Colors.white,
                      onRefresh: _loadAll,
                      child: _buildDataSheetsTab(),
                    ),
                    RefreshIndicator(
                      color: AppColors.royalBlue,
                      backgroundColor: Colors.white,
                      onRefresh: _loadAll,
                      child: _buildBoqTab(),
                    ),
                    RefreshIndicator(
                      color: AppColors.royalBlue,
                      backgroundColor: Colors.white,
                      onRefresh: () async {
                        if (_selectedOffersProjectId != null) {
                          await _loadOffersForProject(_selectedOffersProjectId!);
                        } else {
                          await _initOffersTab();
                        }
                      },
                      child: _buildOffersTab(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawingsTab() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    final disciplines = [
      {'key': 'All', 'label': 'الكل'},
      {'key': 'CCTV', 'label': 'كاميرات المراقبة CCTV'},
      {'key': 'AccessControl', 'label': 'التحكم بالدخول ACS'},
      {'key': 'Network', 'label': 'الشبكات والفيبر'},
      {'key': 'ServerRoom', 'label': 'غرف السيرفرات VMS'},
      {'key': 'FireAlarm', 'label': 'إنذار الحريق FAS'},
    ];

    final filtered =
        _drawings.where((d) {
          if (_selectedDiscipline == 'All') return true;
          return d['discipline'] == _selectedDiscipline;
        }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Discipline Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children:
                disciplines.map((disc) {
                  final isSel = _selectedDiscipline == disc['key'];
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(disc['label']!),
                      selected: isSel,
                      selectedColor: AppColors.royalBlue,
                      backgroundColor: Colors.white.withValues(alpha: 0.85),
                      labelStyle: GoogleFonts.cairo(
                        color: isSel ? Colors.white : const Color(0xFF334155),
                        fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                        fontSize: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color:
                              isSel
                                  ? AppColors.royalBlue
                                  : Colors.white.withValues(alpha: 0.95),
                        ),
                      ),
                      onSelected:
                          (val) => setState(
                            () => _selectedDiscipline = disc['key']!,
                          ),
                    ),
                  );
                }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        ...filtered.map((item) {
          final isApproved = item['status'] == 'Approved';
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
                onTap: () => _showDrawingViewer(item),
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
                              color: AppColors.royalBlue.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item['drawingNumber']?.toString() ??
                                  item['number']?.toString() ??
                                  'DWG',
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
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
                              color: (isApproved
                                      ? AppColors.emerald
                                      : AppColors.royalBlue)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: (isApproved
                                        ? AppColors.emerald
                                        : AppColors.royalBlue)
                                    .withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              'Rev ${item['revision'] ?? item['rev'] ?? 'A'}',
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                                color:
                                    isApproved
                                        ? AppColors.emerald
                                        : AppColors.royalBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item['drawingTitle']?.toString() ??
                            item['title']?.toString() ??
                            'مخطط تنفيذي',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'التخصص: ${item['discipline']} ${item['scale'] != null ? "• مقياس ${item['scale']}" : ""}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.9,
                              ),
                              foregroundColor: AppColors.royalBlue,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: const BorderSide(
                                  color: Color(0xFFCBD5E1),
                                ),
                              ),
                            ),
                            icon: const Icon(
                              Icons.remove_red_eye_outlined,
                              size: 15,
                            ),
                            label: Text(
                              'عرض اللوحة الهندسية',
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onPressed: () => _showDrawingViewer(item),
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
    );
  }

  Widget _buildDataSheetsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'لوائح المواصفات الفنية والمواد الأمنية المعتمدة من الاستشاري:',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        if (_datasheets.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'لا توجد مواصفات فنية مسجلة حالياً.',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: const Color(0xFF64748B),
                ),
              ),
            ),
          )
        else
          ...(_datasheets.map((item) {
            final ds = {
              'title':
                  item['product']?.toString() ??
                  item['title']?.toString() ??
                  item['name']?.toString() ??
                  'مواصفة معتمدة',
              'brand':
                  item['manufacturer']?.toString() ??
                  item['brand']?.toString() ??
                  'معتمد للمشروع',
              'code':
                  item['model']?.toString() ??
                  item['code']?.toString() ??
                  'DS-DOC',
              'partNumber': item['partNumber']?.toString() ?? '',
              'projectName': item['projectName']?.toString() ?? '',
              'fileName': item['fileName']?.toString() ?? 'datasheet.pdf',
              'downloadUrl': item['downloadUrl']?.toString() ?? '',
              'date':
                  item['uploadedAt']?.toString() ??
                  item['date']?.toString() ??
                  '',
              'type':
                  item['category']?.toString() ??
                  item['type']?.toString() ??
                  'مستند فني',
            };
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
                  onTap: () => _showDatasheetViewer(ds),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.emerald.withValues(
                            alpha: 0.15,
                          ),
                          child: const Icon(
                            Icons.verified_rounded,
                            color: AppColors.emerald,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ds['title']!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'المصنّع: ${ds['brand']} | الموديل: ${ds['code']}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(
                            Icons.remove_red_eye_rounded,
                            color: AppColors.royalBlue,
                          ),
                          tooltip: 'معاينة المواصفات والكتيب',
                          onPressed: () => _showDatasheetViewer(ds),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          })),
      ],
    );
  }

  Widget _buildBoqTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'مطابقة جداول كميات الأنظمة الأمنية (BOQ) بالتنفيذ الفعلي:',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        if (_boq.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'لا توجد بنود كميات (BOQ) مسجلة حالياً.',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: const Color(0xFF64748B),
                ),
              ),
            ),
          )
        else
          ..._boq.map((raw) {
            final plannedNum =
                double.tryParse(
                  (raw['planned'] ?? raw['quantity'] ?? '0').toString(),
                ) ??
                0.0;
            final executedNum =
                double.tryParse(
                  (raw['executed'] ?? raw['executedQuantity'] ?? '0')
                      .toString(),
                ) ??
                0.0;
            final computedProgress =
                (raw['progress'] as num?)?.toDouble() ??
                (plannedNum > 0
                    ? (executedNum / plannedNum).clamp(0.0, 1.0)
                    : 0.0);
            final b = {
              'id': raw['id']?.toString() ?? '',
              'code': raw['itemCode']?.toString() ?? '',
              'item':
                  raw['description']?.toString() ??
                  raw['item']?.toString() ??
                  raw['name']?.toString() ??
                  'بند أعمال',
              'unit': raw['unit']?.toString() ?? 'عدد',
              'planned':
                  raw['quantity']?.toString() ??
                  raw['planned']?.toString() ??
                  '0',
              'executed':
                  raw['executedQuantity']?.toString() ??
                  raw['executed']?.toString() ??
                  '0',
              'unitPrice': raw['unitPrice']?.toString() ?? '',
              'totalPrice':
                  raw['totalPrice']?.toString() ??
                  raw['estimatedCost']?.toString() ??
                  '',
              'category': raw['category']?.toString() ?? '',
              'notes': raw['notes']?.toString() ?? '',
              'hasExecution':
                  raw['executedQuantity'] != null ||
                  raw['executed'] != null ||
                  raw['progress'] != null,
              'progress': computedProgress,
            };
            final hasExecution = b['hasExecution'] == true;
            final progress = b['progress'] as double;
            final pct = (progress * 100).toInt();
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
                  onTap: () => _showBoqItemDetails(b),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if ((b['code']?.toString() ?? '').isNotEmpty)
                                    Container(
                                      margin: const EdgeInsets.only(bottom: 4),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.royalBlue.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        b['code'].toString(),
                                        style: GoogleFonts.outfit(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.royalBlue,
                                        ),
                                      ),
                                    ),
                                  Text(
                                    b['item'] as String,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (hasExecution)
                              Text(
                                '$pct%',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color:
                                      pct >= 100
                                          ? AppColors.emerald
                                          : AppColors.royalBlue,
                                ),
                              )
                            else if ((b['totalPrice']?.toString() ?? '')
                                .isNotEmpty)
                              Text(
                                '${b['totalPrice']} ج.م',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.emerald,
                                ),
                              ),
                          ],
                        ),
                        if (hasExecution) ...[
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress.clamp(0.0, 1.0),
                              backgroundColor: const Color(0xFFE2E8F0),
                              valueColor: AlwaysStoppedAnimation(
                                pct >= 100
                                    ? AppColors.emerald
                                    : AppColors.royalBlue,
                              ),
                              minHeight: 6,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          hasExecution
                              ? 'المنفذ والمختبر: ${b['executed']} من إجمالي مخطط: ${b['planned']} ${b['unit']}'
                              : 'الكمية: ${b['planned']} ${b['unit']}${(b['unitPrice']?.toString() ?? '').isNotEmpty ? ' • سعر الوحدة: ${b['unitPrice']} ج.م' : ''}',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: const Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              'انقر لتفاصيل البند أو تعديله ➔',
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
    );
  }

  Future<void> _downloadAndOpenFile({
    required String? downloadUrl,
    required String fileName,
  }) async {
    if (downloadUrl == null || downloadUrl.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'لا يوجد رابط ملف مرفق متاح للفتح لهذا العنصر',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    final resolvedUrl =
        downloadUrl.startsWith('http')
            ? downloadUrl
            : '${ApiConstants.baseUrl}${downloadUrl.startsWith('/') ? '' : '/'}$downloadUrl';

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'جاري تحميل وفتح الملف: $fileName...',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.royalBlue,
          duration: const Duration(seconds: 2),
        ),
      );
    }

    try {
      final dir = await getTemporaryDirectory();
      final safeName = fileName.replaceAll(
        RegExp(r'[^\w\.\-\u0600-\u06FF]'),
        '_',
      );
      final savePath = '${dir.path}${Platform.pathSeparator}$safeName';
      final isApiUrl = resolvedUrl.startsWith(ApiConstants.baseUrl);
      if (isApiUrl) {
        await _dio.dio.download(resolvedUrl, savePath);
      } else {
        await Dio().download(resolvedUrl, savePath);
      }
      final result = await OpenFilex.open(savePath);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم تحميل الملف لكن تعذر فتحه تلقائياً: ${result.message}',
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
            'تعذر تحميل الملف: ${_parseDioError(e)}',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void _showDrawingViewer(Map<String, dynamic> item) {
    final drawingNumber =
        item['drawingNumber']?.toString() ??
        item['number']?.toString() ??
        'DWG';
    final drawingTitle =
        item['drawingTitle']?.toString() ??
        item['title']?.toString() ??
        'مخطط تنفيذي';
    final revision =
        item['revision']?.toString() ?? item['rev']?.toString() ?? 'A';
    final fileName =
        item['fileName']?.toString() ??
        '$drawingNumber${item['fileExtension'] ?? '.pdf'}';
    final downloadUrl = item['downloadUrl']?.toString();
    final fileExt = (item['fileExtension']?.toString() ?? '.pdf').toUpperCase();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          drawingNumber,
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emerald.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.emerald.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          'Rev $revision',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: AppColors.emerald,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textMuted,
                        ),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    drawingTitle,
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'التخصص: ${item['discipline'] ?? '—'} • النوع: ${item['drawingType'] ?? '—'}${item['projectName'] != null ? ' • ${item['projectName']}' : ''}',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // CAD Drawing Blueprint Simulation Box
                  Container(
                    width: double.infinity,
                    height: 180,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F1E36),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.secondary.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Grid lines
                        Positioned.fill(
                          child: CustomPaint(painter: _BlueprintGridPainter()),
                        ),
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.layers_rounded,
                                color: AppColors.secondary,
                                size: 40,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'مخطط أوتوكاد معتمد للتنفيذ (Approved CAD)',
                                style: GoogleFonts.cairo(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                'نظام الإحداثيات والطبقات الهندسية فعال',
                                style: GoogleFonts.cairo(
                                  color: AppColors.textMuted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Stamp
                        Positioned(
                          bottom: 12,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.emerald.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.emerald),
                            ),
                            child: Text(
                              'APPROVED FOR CONSTRUCTION',
                              style: GoogleFonts.outfit(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: AppColors.emerald,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Drawing Actions
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.black87,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: const Icon(
                            Icons.picture_as_pdf_rounded,
                            size: 18,
                          ),
                          label: Text(
                            'فتح وتحميل المخطط ($fileExt)',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _downloadAndOpenFile(
                              downloadUrl: downloadUrl,
                              fileName: fileName,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  if (_canManageTechnicalOffice &&
                      (item['id']?.toString() ?? '').isNotEmpty &&
                      item['status']?.toString() != 'Approved') ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.emerald,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 11),
                            ),
                            icon: const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                            ),
                            label: Text(
                              'اعتماد المخطط',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _approveDrawing(item['id'].toString());
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                              side: BorderSide(color: Colors.red.shade300),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                            ),
                            icon: const Icon(
                              Icons.cancel_outlined,
                              size: 18,
                            ),
                            label: Text(
                              'رفض المخطط',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _rejectDrawing(item['id'].toString());
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showDatasheetViewer(Map<String, dynamic> ds) {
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
                    radius: 22,
                    backgroundColor: AppColors.emerald.withValues(alpha: 0.15),
                    child: const Icon(
                      Icons.verified_rounded,
                      color: AppColors.emerald,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ds['title'] ?? 'مواصفة تقنية معتمدة',
                          style: GoogleFonts.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'الموديل: ${ds['code']} • ${ds['brand']}',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24, color: AppColors.cardBorder),

              Text(
                'المواصفات الفنية والمطابقة الميدانية:',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),

              _buildSpecRow('الجهة المصنّعة:', ds['brand'] ?? '—'),
              _buildSpecRow('الموديل:', ds['code'] ?? '—'),
              if ((ds['partNumber']?.toString() ?? '').isNotEmpty)
                _buildSpecRow(
                  'رقم القطعة (Part No):',
                  ds['partNumber'].toString(),
                ),
              _buildSpecRow('التصنيف:', ds['type'] ?? '—'),
              if ((ds['projectName']?.toString() ?? '').isNotEmpty)
                _buildSpecRow('المشروع:', ds['projectName'].toString()),

              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.emerald,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.file_download_rounded, size: 18),
                label: Text(
                  'فتح وتحميل ملف المواصفة',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _downloadAndOpenFile(
                    downloadUrl: ds['downloadUrl']?.toString(),
                    fileName: ds['fileName']?.toString() ?? 'datasheet.pdf',
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSpecRow(String label, String value) {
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
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  void _showBoqItemDetails(Map<String, dynamic> b) {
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
                      Icons.calculate_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b['item'] as String,
                          style: GoogleFonts.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'وحدة القياس: ${b['unit']}',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24, color: AppColors.cardBorder),

              if ((b['code']?.toString() ?? '').isNotEmpty)
                _buildSpecRow('كود البند:', b['code'].toString()),
              if ((b['category']?.toString() ?? '').isNotEmpty)
                _buildSpecRow('التصنيف:', b['category'].toString()),
              _buildSpecRow(
                'الكمية التعاقدية:',
                '${b['planned']} ${b['unit']}',
              ),
              if ((b['unitPrice']?.toString() ?? '').isNotEmpty)
                _buildSpecRow('سعر الوحدة:', '${b['unitPrice']} ج.م'),
              if ((b['totalPrice']?.toString() ?? '').isNotEmpty)
                _buildSpecRow('إجمالي التكلفة:', '${b['totalPrice']} ج.م'),
              if ((b['notes']?.toString() ?? '').isNotEmpty)
                _buildSpecRow('ملاحظات:', b['notes'].toString()),

              if (_canManageTechnicalOffice &&
                  (b['id']?.toString() ?? '').isNotEmpty) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.royalBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.edit_note_rounded, size: 18),
                        label: Text(
                          'تعديل البند',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _showEditBoqSheet(b);
                        },
                      ),
                    ),
                    if (context.read<AuthCubit>().currentUser?.canDelete ==
                        true) ...[
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade300),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: Text(
                          'حذف',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await _confirmDeleteBoq(b['id'].toString());
                        },
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _showEditBoqSheet(Map<String, dynamic> b) {
    final formKey = GlobalKey<FormState>();
    final descCtrl = TextEditingController(text: b['item']?.toString() ?? '');
    final unitCtrl = TextEditingController(text: b['unit']?.toString() ?? '');
    final qtyCtrl = TextEditingController(text: b['planned']?.toString() ?? '');
    final priceCtrl = TextEditingController(
      text: b['unitPrice']?.toString() ?? '0',
    );
    final categoryCtrl = TextEditingController(
      text: b['category']?.toString() ?? '',
    );
    final notesCtrl = TextEditingController(text: b['notes']?.toString() ?? '');
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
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
                      Text(
                        'تعديل بند حصر الكميات (BOQ)',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: descCtrl,
                        decoration: InputDecoration(
                          labelText: 'وصف البند *',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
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
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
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
                              controller: qtyCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: 'الكمية *',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (v) {
                                final n = double.tryParse(v ?? '');
                                if (n == null || n <= 0) return 'رقم صحيح';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: priceCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: 'سعر الوحدة *',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (v) {
                                final n = double.tryParse(v ?? '');
                                if (n == null || n < 0) return 'رقم صحيح';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: categoryCtrl,
                        decoration: InputDecoration(
                          labelText: 'التصنيف',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: notesCtrl,
                        decoration: InputDecoration(
                          labelText: 'ملاحظات',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.royalBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed:
                            isSubmitting
                                ? null
                                : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() => isSubmitting = true);
                                  try {
                                    final qty = double.parse(
                                      qtyCtrl.text.trim(),
                                    );
                                    final price = double.parse(
                                      priceCtrl.text.trim(),
                                    );
                                    await _dio.dio.put(
                                      '${ApiConstants.technicalOfficeBoq}/${b['id']}',
                                      data: {
                                        'description': descCtrl.text.trim(),
                                        'unit': unitCtrl.text.trim(),
                                        'quantity': qty,
                                        'unitPrice': price,
                                        'estimatedCost': qty * price,
                                        'category': categoryCtrl.text.trim(),
                                        'notes': notesCtrl.text.trim(),
                                      },
                                    );
                                    if (!ctx.mounted) return;
                                    Navigator.pop(ctx);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم تحديث بند BOQ بنجاح ✅',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                    _loadAll();
                                  } catch (e) {
                                    if (!ctx.mounted) return;
                                    setModalState(() => isSubmitting = false);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          _parseDioError(e),
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: Colors.red.shade700,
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
                                  'حفظ التعديلات',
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

  Future<void> _confirmDeleteBoq(String boqId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(
              'حذف بند BOQ',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            content: Text(
              'هل أنت متأكد من حذف هذا البند نهائياً؟',
              style: GoogleFonts.cairo(fontSize: 13),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('حذف', style: GoogleFonts.cairo()),
              ),
            ],
          ),
    );
    if (confirmed != true) return;
    try {
      await _dio.dio.delete('${ApiConstants.technicalOfficeBoq}/$boqId');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم حذف بند BOQ بنجاح ✅', style: GoogleFonts.cairo()),
          backgroundColor: AppColors.emerald,
        ),
      );
      _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_parseDioError(e), style: GoogleFonts.cairo()),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<List<Map<String, dynamic>>> _ensureProjectsLoaded() async {
    if (_projects.isNotEmpty) return _projects;
    try {
      final res = await _dio.dio.get(ApiConstants.projects);
      if (res.statusCode == 200 && res.data != null) {
        final raw = _extractList(res.data);
        _projects =
            raw
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
      }
    } catch (e) {
      debugPrint('[TechnicalOffice] loadProjects error: $e');
    }
    return _projects;
  }

  Future<List<Map<String, dynamic>>> _loadSitesForProject(
    String projectId,
  ) async {
    try {
      final res = await _dio.dio.get(
        '${ApiConstants.projects}/$projectId/sites',
      );
      if (res.statusCode == 200 && res.data != null) {
        final raw = _extractList(res.data);
        return raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      debugPrint('[TechnicalOffice] loadSites error: $e');
    }
    return [];
  }

  String _guessContentType(String fileName) {
    final ext =
        fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
    switch (ext) {
      case 'pdf':
        return 'application/pdf';
      case 'dwg':
        return 'application/acad';
      case 'dxf':
        return 'application/dxf';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'webp':
        return 'image/webp';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      default:
        return 'application/octet-stream';
    }
  }

  Future<Map<String, dynamic>> _uploadPickedFile({
    required File file,
    required String targetType,
    String? projectId,
    String? siteId,
  }) async {
    final fileName = file.path.split(Platform.pathSeparator).last;
    final bytes = await file.readAsBytes();
    final ext =
        fileName.contains('.')
            ? '.${fileName.split('.').last.toLowerCase()}'
            : '';
    final contentType = _guessContentType(fileName);

    try {
      final authRes = await _dio.dio.post(
        ApiConstants.mediaAuthorize,
        data: {
          'targetType': targetType,
          'fileName': fileName,
          'contentType': contentType,
          'fileSize': bytes.length,
          if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
          if (siteId != null && siteId.isNotEmpty) 'siteId': siteId,
        },
      );
      final data = authRes.data is Map ? authRes.data : {};
      final mediaFileId = data['mediaFileId']?.toString();
      final objectKey = data['objectKey']?.toString();
      final uploadUrl = data['uploadUrl']?.toString();

      if (mediaFileId != null && uploadUrl != null && uploadUrl.isNotEmpty) {
        final s3Dio = Dio();
        await s3Dio.put(
          uploadUrl,
          data: Stream.fromIterable([bytes]),
          options: Options(
            headers: {
              'Content-Type': contentType,
              'Content-Length': bytes.length,
            },
          ),
        );
        await _dio.dio.post(
          ApiConstants.mediaFinalize,
          data: {'mediaFileId': mediaFileId},
        );
        return {
          'storageKey':
              (objectKey != null && objectKey.isNotEmpty)
                  ? objectKey
                  : mediaFileId,
          'fileName': fileName,
          'fileExtension': ext,
          'fileSizeBytes': bytes.length,
        };
      }
    } catch (e) {
      debugPrint('[TechnicalOffice] direct upload failed, trying proxy: $e');
    }

    // Fallback to proxy upload
    final formData = FormData.fromMap({
      'File': await MultipartFile.fromFile(file.path, filename: fileName),
      'EntityType': targetType,
      if (projectId != null && projectId.isNotEmpty) 'ProjectId': projectId,
      if (siteId != null && siteId.isNotEmpty) 'SiteId': siteId,
    });
    final proxyRes = await _dio.dio.post(
      ApiConstants.mediaUpload,
      data: formData,
    );
    final pData =
        proxyRes.data is Map
            ? (proxyRes.data['data'] is Map
                ? proxyRes.data['data']
                : proxyRes.data)
            : {};
    final storageKey =
        pData['objectKey']?.toString() ?? pData['id']?.toString() ?? fileName;
    return {
      'storageKey': storageKey,
      'fileName': fileName,
      'fileExtension': ext,
      'fileSizeBytes': bytes.length,
    };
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

  Future<void> _onAddPressed() async {
    await _ensureProjectsLoaded();
    if (!mounted) return;
    if (_tabController.index == 0) {
      _showAddDrawingSheet();
    } else if (_tabController.index == 1) {
      _showAddDatasheetSheet();
    } else if (_tabController.index == 2) {
      _showAddBoqSheet();
    } else {
      _showAddOfferChooser();
    }
  }

  Future<void> _approveDrawing(String drawingId) async {
    try {
      await _dio.dio.post('${ApiConstants.drawings}/$drawingId/approve');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم اعتماد وقفل المخطط بنجاح ✅',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
      _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_parseDioError(e), style: GoogleFonts.cairo()),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _rejectDrawing(String drawingId) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(
              'رفض المخطط الهندسي',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            content: TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'سبب الرفض / التعديلات المطلوبة *',
                labelStyle: GoogleFonts.cairo(fontSize: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (reasonCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx, true);
                },
                child: Text('تأكيد الرفض', style: GoogleFonts.cairo()),
              ),
            ],
          ),
    );
    if (confirmed != true) return;
    try {
      await _dio.dio.post(
        '${ApiConstants.drawings}/$drawingId/reject',
        data: {'status': 'Rejected', 'reason': reasonCtrl.text.trim()},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم رفض المخطط وإرسال السبب', style: GoogleFonts.cairo()),
          backgroundColor: Colors.orange.shade800,
        ),
      );
      _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_parseDioError(e), style: GoogleFonts.cairo()),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Widget _buildOffersTab() {
    if (_projects.isEmpty && !_loadingOffers) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 40),
          Center(
            child: Text(
              'لا توجد مشاريع متاحة لعرض العروض الفنية والتجارية.',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 13,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton.icon(
              onPressed: _initOffersTab,
              icon: const Icon(Icons.refresh_rounded),
              label: Text('تحديث المشاريع', style: GoogleFonts.cairo()),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<String>(
          initialValue: _selectedOffersProjectId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'اختر المشروع',
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.9),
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
          onChanged: (v) {
            setState(() => _selectedOffersProjectId = v);
            if (v != null) _loadOffersForProject(v);
          },
        ),
        const SizedBox(height: 16),
        if (_loadingOffers)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.royalBlue),
            ),
          )
        else ...[
          Text(
            'العروض الفنية (${_technicalOffers.length})',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          if (_technicalOffers.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'لا توجد عروض فنية مسجلة لهذا المشروع.',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
            )
          else
            ..._technicalOffers.map((o) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.95),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            o['title']?.toString() ?? 'عرض فني',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.royalBlue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'v${o['version'] ?? 1} • ${o['status'] ?? 'Draft'}',
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.royalBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if ((o['scopeOfWork']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'نطاق العمل: ${o['scopeOfWork']}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: const Color(0xFF475569),
                        ),
                      ),
                    ],
                    if ((o['deliverables']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'المخرجات: ${o['deliverables']}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          const SizedBox(height: 12),
          Text(
            'العروض التجارية (${_commercialOffers.length})',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          if (_commercialOffers.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'لا توجد عروض تجارية مسجلة لهذا المشروع.',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
            )
          else
            ..._commercialOffers.map((o) {
              final currency = o['currency']?.toString() ?? 'EGP';
              final finalAmt = o['finalAmount'] ?? o['totalAmount'] ?? 0;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.95),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            o['title']?.toString() ?? 'عرض تجاري',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        Text(
                          '$finalAmt $currency',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppColors.emerald,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'الحالة: ${o['status'] ?? 'Draft'} • الصلاحية: ${o['validityDays'] ?? 30} يوم',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    if ((o['paymentTerms']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'شروط الدفع: ${o['paymentTerms']}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
        ],
        const SizedBox(height: 70),
      ],
    );
  }

  void _showAddOfferChooser() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (ctx) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'اختر نوع العرض المطلوب إضافته',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(
                    Icons.engineering_rounded,
                    color: AppColors.royalBlue,
                  ),
                  title: Text(
                    'عرض فني (Technical Offer)',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'نطاق العمل، المواصفات، والمخرجات',
                    style: GoogleFonts.cairo(fontSize: 11),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showAddTechnicalOfferSheet();
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.request_quote_rounded,
                    color: AppColors.emerald,
                  ),
                  title: Text(
                    'عرض تجاري (Commercial Offer)',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'القيمة المالية، الخصم، الضريبة، وشروط الدفع',
                    style: GoogleFonts.cairo(fontSize: 11),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showAddCommercialOfferSheet();
                  },
                ),
              ],
            ),
          ),
    );
  }

  void _showAddTechnicalOfferSheet() {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final scopeCtrl = TextEditingController();
    final deliverablesCtrl = TextEditingController();
    String? selectedProjectId =
        _selectedOffersProjectId ??
        (_projects.isNotEmpty ? _projects.first['id']?.toString() : null);
    bool isSubmitting = false;
    String? submitError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'إضافة عرض فني جديد',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedProjectId,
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
                        onChanged:
                            (v) => setModalState(() => selectedProjectId = v),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: titleCtrl,
                        decoration: InputDecoration(
                          labelText: 'عنوان العرض الفني *',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'مطلوب'
                                    : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: scopeCtrl,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'نطاق العمل (Scope of Work) *',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'مطلوب'
                                    : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: deliverablesCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'المخرجات (Deliverables)',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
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
                          backgroundColor: AppColors.royalBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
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
                                      ApiConstants.technicalOfficeOffers,
                                      data: {
                                        'projectId': selectedProjectId,
                                        'title': titleCtrl.text.trim(),
                                        'scopeOfWork': scopeCtrl.text.trim(),
                                        'specificationsJson': '{}',
                                        'deliverables':
                                            deliverablesCtrl.text.trim(),
                                      },
                                    );
                                    if (!ctx.mounted) return;
                                    Navigator.pop(ctx);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم إضافة العرض الفني بنجاح ✅',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                    setState(
                                      () =>
                                          _selectedOffersProjectId =
                                              selectedProjectId,
                                    );
                                    if (selectedProjectId != null) {
                                      _loadOffersForProject(selectedProjectId!);
                                    }
                                  } catch (e) {
                                    debugPrint(
                                      '[TechnicalOffice] createTechnicalOffer error: $e',
                                    );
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
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                                : Text(
                                  'حفظ العرض الفني',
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

  void _showAddCommercialOfferSheet() {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final discountCtrl = TextEditingController(text: '0');
    final taxCtrl = TextEditingController(text: '14');
    final validityCtrl = TextEditingController(text: '30');
    final termsCtrl = TextEditingController();
    String currency = 'EGP';
    String? selectedProjectId =
        _selectedOffersProjectId ??
        (_projects.isNotEmpty ? _projects.first['id']?.toString() : null);
    bool isSubmitting = false;
    String? submitError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'إضافة عرض تجاري جديد',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedProjectId,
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
                        onChanged:
                            (v) => setModalState(() => selectedProjectId = v),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: titleCtrl,
                        decoration: InputDecoration(
                          labelText: 'عنوان العرض التجاري *',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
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
                            flex: 2,
                            child: TextFormField(
                              controller: amountCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: 'الإجمالي *',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (v) {
                                final n = double.tryParse(v ?? '');
                                if (n == null || n <= 0) return 'رقم صحيح';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: currency,
                              decoration: InputDecoration(
                                labelText: 'العملة',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items:
                                  const ['EGP', 'USD', 'SAR', 'AED']
                                      .map(
                                        (c) => DropdownMenuItem(
                                          value: c,
                                          child: Text(c),
                                        ),
                                      )
                                      .toList(),
                              onChanged:
                                  (v) =>
                                      setModalState(() => currency = v ?? 'EGP'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: discountCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: 'الخصم',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: taxCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                            child: TextFormField(
                              controller: validityCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'الصلاحية (يوم)',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: termsCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'شروط الدفع',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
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
                          backgroundColor: AppColors.emerald,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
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
                                      ApiConstants.commercialOfficeOffers,
                                      data: {
                                        'projectId': selectedProjectId,
                                        'title': titleCtrl.text.trim(),
                                        'totalAmount': double.parse(
                                          amountCtrl.text.trim(),
                                        ),
                                        'discount':
                                            double.tryParse(
                                              discountCtrl.text.trim(),
                                            ) ??
                                            0.0,
                                        'tax':
                                            double.tryParse(
                                              taxCtrl.text.trim(),
                                            ) ??
                                            0.0,
                                        'currency': currency,
                                        'paymentTerms': termsCtrl.text.trim(),
                                        'validityDays':
                                            int.tryParse(
                                              validityCtrl.text.trim(),
                                            ) ??
                                            30,
                                      },
                                    );
                                    if (!ctx.mounted) return;
                                    Navigator.pop(ctx);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم إضافة العرض التجاري بنجاح ✅',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                    setState(
                                      () =>
                                          _selectedOffersProjectId =
                                              selectedProjectId,
                                    );
                                    if (selectedProjectId != null) {
                                      _loadOffersForProject(selectedProjectId!);
                                    }
                                  } catch (e) {
                                    debugPrint(
                                      '[TechnicalOffice] createCommercialOffer error: $e',
                                    );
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
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                                : Text(
                                  'حفظ العرض التجاري',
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

  void _showAddDrawingSheet() {
    final formKey = GlobalKey<FormState>();
    final numberCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final revisionCtrl = TextEditingController(text: 'A');
    final reasonCtrl = TextEditingController();
    final customDisciplineCtrl = TextEditingController();
    final customTypeCtrl = TextEditingController();
    String? selectedProjectId =
        _projects.isNotEmpty ? _projects.first['id']?.toString() : null;
    String? selectedSiteId;
    List<Map<String, dynamic>> sites = [];
    String discipline = 'CCTV';
    String drawingType = 'ShopDrawing';
    File? pickedFile;
    bool isSubmitting = false;
    bool sitesLoadedOnce = false;

    const disciplineOptions = [
      {'value': 'CCTV', 'label': 'كاميرات المراقبة CCTV'},
      {'value': 'AccessControl', 'label': 'التحكم بالدخول ACS'},
      {'value': 'Network', 'label': 'الشبكات والفيبر'},
      {'value': 'FireAlarm', 'label': 'إنذار الحريق FAS'},
      {'value': 'Electrical', 'label': 'كهرباء'},
      {'value': 'Mechanical', 'label': 'ميكانيكا'},
      {'value': 'Security', 'label': 'أمن وسلامة'},
      {'value': 'Architecture', 'label': 'معماري'},
      {'value': 'Civil', 'label': 'مدني'},
      {'value': 'Other', 'label': 'أخرى'},
    ];

    const typeOptions = [
      {'value': 'ShopDrawing', 'label': 'مخطط تنفيذي (Shop Drawing)'},
      {'value': 'AsBuiltDrawing', 'label': 'مخطط كما نُفذ (As-Built)'},
      {'value': 'CADDrawing', 'label': 'مخطط CAD'},
      {'value': 'TechnicalDrawing', 'label': 'مخطط فني'},
      {'value': 'PDFDrawing', 'label': 'مخطط PDF'},
      {'value': 'ImageDrawing', 'label': 'صورة مخطط'},
      {'value': 'Other', 'label': 'أخرى'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            if (!sitesLoadedOnce && selectedProjectId != null) {
              sitesLoadedOnce = true;
              _loadSitesForProject(selectedProjectId!).then((list) {
                if (ctx.mounted) {
                  setModalState(() => sites = list);
                }
              });
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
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
                      Text(
                        'إضافة مخطط هندسي جديد',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedProjectId,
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
                        onChanged: (v) async {
                          setModalState(() {
                            selectedProjectId = v;
                            selectedSiteId = null;
                            sites = [];
                          });
                          if (v != null) {
                            final loaded = await _loadSitesForProject(v);
                            if (ctx.mounted) {
                              setModalState(() => sites = loaded);
                            }
                          }
                        },
                      ),
                      if (sites.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: selectedSiteId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'الموقع (اختياري)',
                            labelStyle: GoogleFonts.cairo(fontSize: 13),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: [
                            DropdownMenuItem<String>(
                              value: null,
                              child: Text(
                                'بدون موقع محدد',
                                style: GoogleFonts.cairo(fontSize: 13),
                              ),
                            ),
                            ...sites.map(
                              (s) => DropdownMenuItem<String>(
                                value: s['id']?.toString(),
                                child: Text(
                                  s['name']?.toString() ?? 'موقع',
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(fontSize: 13),
                                ),
                              ),
                            ),
                          ],
                          onChanged:
                              (v) => setModalState(() => selectedSiteId = v),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: numberCtrl,
                              decoration: InputDecoration(
                                labelText: 'رقم المخطط *',
                                hintText: 'مثال: DWG-CCTV-001',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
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
                              controller: revisionCtrl,
                              decoration: InputDecoration(
                                labelText: 'الإصدار',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: titleCtrl,
                        decoration: InputDecoration(
                          labelText: 'عنوان المخطط *',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'يرجى إدخال عنوان المخطط'
                                    : null,
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: discipline,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'التخصص الهندسي',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items:
                            disciplineOptions
                                .map(
                                  (d) => DropdownMenuItem<String>(
                                    value: d['value'],
                                    child: Text(
                                      d['label']!,
                                      style: GoogleFonts.cairo(fontSize: 13),
                                    ),
                                  ),
                                )
                                .toList(),
                        onChanged:
                            (v) =>
                                setModalState(() => discipline = v ?? 'CCTV'),
                      ),
                      if (discipline == 'Other') ...[
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: customDisciplineCtrl,
                          decoration: InputDecoration(
                            labelText: 'حدد التخصص الهندسي (أخرى) *',
                            hintText: 'مثال: صوتيات / طاقة شمسية...',
                            labelStyle: GoogleFonts.cairo(fontSize: 13),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          validator:
                              (v) =>
                                  (discipline == 'Other' &&
                                          (v == null || v.trim().isEmpty))
                                      ? 'يرجى كتابة التخصص الهندسي'
                                      : null,
                        ),
                      ],
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: drawingType,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'نوع المخطط',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items:
                            typeOptions
                                .map(
                                  (t) => DropdownMenuItem<String>(
                                    value: t['value'],
                                    child: Text(
                                      t['label']!,
                                      style: GoogleFonts.cairo(fontSize: 13),
                                    ),
                                  ),
                                )
                                .toList(),
                        onChanged:
                            (v) => setModalState(
                              () => drawingType = v ?? 'ShopDrawing',
                            ),
                      ),
                      if (drawingType == 'Other') ...[
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: customTypeCtrl,
                          decoration: InputDecoration(
                            labelText: 'حدد نوع المخطط (أخرى) *',
                            hintText: 'مثال: مخطط تفصيلي / 3D...',
                            labelStyle: GoogleFonts.cairo(fontSize: 13),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          validator:
                              (v) =>
                                  (drawingType == 'Other' &&
                                          (v == null || v.trim().isEmpty))
                                      ? 'يرجى كتابة نوع المخطط'
                                      : null,
                        ),
                      ],
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: reasonCtrl,
                        decoration: InputDecoration(
                          labelText: 'ملاحظات / سبب الإصدار (اختياري)',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.attach_file_rounded),
                        label: Text(
                          pickedFile != null
                              ? 'الملف: ${pickedFile!.path.split(Platform.pathSeparator).last}'
                              : 'اختيار ملف المخطط (PDF / DWG / صورة) *',
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(fontSize: 12),
                        ),
                        onPressed: () async {
                          final res = await FilePicker.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: [
                              'pdf',
                              'dwg',
                              'dxf',
                              'png',
                              'jpg',
                              'jpeg',
                            ],
                          );
                          if (res != null && res.files.single.path != null) {
                            setModalState(
                              () => pickedFile = File(res.files.single.path!),
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.royalBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed:
                            isSubmitting
                                ? null
                                : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  if (pickedFile == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'يرجى اختيار ملف المخطط أولاً',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: Colors.red.shade700,
                                      ),
                                    );
                                    return;
                                  }
                                  setModalState(() => isSubmitting = true);
                                  try {
                                    final uploaded = await _uploadPickedFile(
                                      file: pickedFile!,
                                      targetType: 'Drawing',
                                      projectId: selectedProjectId,
                                      siteId: selectedSiteId,
                                    );
                                    final noteParts = <String>[];
                                    if (discipline == 'Other' &&
                                        customDisciplineCtrl.text
                                            .trim()
                                            .isNotEmpty) {
                                      noteParts.add(
                                        'التخصص: ${customDisciplineCtrl.text.trim()}',
                                      );
                                    }
                                    if (drawingType == 'Other' &&
                                        customTypeCtrl.text.trim().isNotEmpty) {
                                      noteParts.add(
                                        'النوع: ${customTypeCtrl.text.trim()}',
                                      );
                                    }
                                    if (reasonCtrl.text.trim().isNotEmpty) {
                                      noteParts.add(reasonCtrl.text.trim());
                                    }
                                    final finalReason = noteParts.join(' | ');
                                    await _dio.dio.post(
                                      ApiConstants.drawings,
                                      data: {
                                        'projectId': selectedProjectId,
                                        if (selectedSiteId != null)
                                          'siteId': selectedSiteId,
                                        'drawingNumber': numberCtrl.text.trim(),
                                        'drawingTitle': titleCtrl.text.trim(),
                                        'discipline': discipline,
                                        'drawingType': drawingType,
                                        'revision':
                                            revisionCtrl.text.trim().isEmpty
                                                ? 'A'
                                                : revisionCtrl.text.trim(),
                                        'storageKey': uploaded['storageKey'],
                                        'fileName': uploaded['fileName'],
                                        'fileExtension':
                                            uploaded['fileExtension'],
                                        'fileSizeBytes':
                                            uploaded['fileSizeBytes'],
                                        if (finalReason.isNotEmpty)
                                          'changeReason': finalReason,
                                      },
                                    );
                                    if (!ctx.mounted) return;
                                    Navigator.pop(ctx);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم رفع وتسجيل المخطط بنجاح ✅',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                    _loadAll();
                                  } catch (e) {
                                    if (!ctx.mounted) return;
                                    setModalState(() => isSubmitting = false);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          _parseDioError(e),
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: Colors.red.shade700,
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
                                  'رفع وحفظ المخطط',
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

  void _showAddDatasheetSheet() {
    final formKey = GlobalKey<FormState>();
    final productCtrl = TextEditingController();
    final manufacturerCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    final partNumberCtrl = TextEditingController();
    final categoryCtrl = TextEditingController(text: 'CCTV');
    String? selectedProjectId =
        _projects.isNotEmpty ? _projects.first['id']?.toString() : null;
    File? pickedFile;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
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
                      Text(
                        'إضافة مواصفة فنية لمعدة (Datasheet)',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_projects.isNotEmpty) ...[
                        DropdownButtonFormField<String>(
                          initialValue: selectedProjectId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'المشروع (اختياري)',
                            labelStyle: GoogleFonts.cairo(fontSize: 13),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: [
                            DropdownMenuItem<String>(
                              value: null,
                              child: Text(
                                'عام (بدون مشروع محدد)',
                                style: GoogleFonts.cairo(fontSize: 13),
                              ),
                            ),
                            ..._projects.map(
                              (p) => DropdownMenuItem<String>(
                                value: p['id']?.toString(),
                                child: Text(
                                  p['name']?.toString() ?? 'مشروع',
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(fontSize: 13),
                                ),
                              ),
                            ),
                          ],
                          onChanged:
                              (v) => setModalState(() => selectedProjectId = v),
                        ),
                        const SizedBox(height: 10),
                      ],
                      TextFormField(
                        controller: productCtrl,
                        decoration: InputDecoration(
                          labelText: 'اسم المنتج / المعدة *',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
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
                              controller: manufacturerCtrl,
                              decoration: InputDecoration(
                                labelText: 'الشركة المصنعة *',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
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
                              controller: modelCtrl,
                              decoration: InputDecoration(
                                labelText: 'الموديل *',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator:
                                  (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'مطلوب'
                                          : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: partNumberCtrl,
                              decoration: InputDecoration(
                                labelText: 'رقم القطعة (Part No)',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: categoryCtrl,
                              decoration: InputDecoration(
                                labelText: 'التصنيف',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.picture_as_pdf_rounded),
                        label: Text(
                          pickedFile != null
                              ? 'الملف: ${pickedFile!.path.split(Platform.pathSeparator).last}'
                              : 'اختيار ملف المواصفة (PDF / صورة) *',
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(fontSize: 12),
                        ),
                        onPressed: () async {
                          final res = await FilePicker.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
                          );
                          if (res != null && res.files.single.path != null) {
                            setModalState(
                              () => pickedFile = File(res.files.single.path!),
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.royalBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed:
                            isSubmitting
                                ? null
                                : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  if (pickedFile == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'يرجى اختيار ملف المواصفة أولاً',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: Colors.red.shade700,
                                      ),
                                    );
                                    return;
                                  }
                                  setModalState(() => isSubmitting = true);
                                  try {
                                    final uploaded = await _uploadPickedFile(
                                      file: pickedFile!,
                                      targetType: 'DataSheet',
                                      projectId: selectedProjectId,
                                    );
                                    await _dio.dio.post(
                                      ApiConstants.dataSheets,
                                      data: {
                                        if (selectedProjectId != null)
                                          'projectId': selectedProjectId,
                                        'product': productCtrl.text.trim(),
                                        'manufacturer':
                                            manufacturerCtrl.text.trim(),
                                        'model': modelCtrl.text.trim(),
                                        if (partNumberCtrl.text
                                            .trim()
                                            .isNotEmpty)
                                          'partNumber':
                                              partNumberCtrl.text.trim(),
                                        'category':
                                            categoryCtrl.text.trim().isEmpty
                                                ? 'General'
                                                : categoryCtrl.text.trim(),
                                        'storageKey': uploaded['storageKey'],
                                        'fileName': uploaded['fileName'],
                                        'fileSizeBytes':
                                            uploaded['fileSizeBytes'],
                                      },
                                    );
                                    if (!ctx.mounted) return;
                                    Navigator.pop(ctx);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم رفع المواصفة الفنية بنجاح ✅',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                    _loadAll();
                                  } catch (e) {
                                    if (!ctx.mounted) return;
                                    setModalState(() => isSubmitting = false);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          _parseDioError(e),
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: Colors.red.shade700,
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
                                  'رفع وحفظ المواصفة',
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

  void _showAddBoqSheet() {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'عدد');
    final qtyCtrl = TextEditingController();
    final unitPriceCtrl = TextEditingController();
    final categoryCtrl = TextEditingController(text: 'CCTV');
    final notesCtrl = TextEditingController();
    String? selectedProjectId =
        _projects.isNotEmpty ? _projects.first['id']?.toString() : null;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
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
                      Text(
                        'إضافة بند حصر كميات (BOQ)',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedProjectId,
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
                        onChanged:
                            (v) => setModalState(() => selectedProjectId = v),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: codeCtrl,
                              decoration: InputDecoration(
                                labelText: 'كود البند *',
                                hintText: 'BOQ-01',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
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
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: descCtrl,
                        decoration: InputDecoration(
                          labelText: 'وصف البند *',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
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
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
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
                              controller: qtyCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: 'الكمية *',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (v) {
                                final n = double.tryParse(v ?? '');
                                if (n == null || n <= 0) return 'رقم صحيح';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: unitPriceCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: 'سعر الوحدة *',
                                labelStyle: GoogleFonts.cairo(fontSize: 13),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (v) {
                                final n = double.tryParse(v ?? '');
                                if (n == null || n < 0) return 'رقم صحيح';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: notesCtrl,
                        decoration: InputDecoration(
                          labelText: 'ملاحظات (اختياري)',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.royalBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed:
                            isSubmitting
                                ? null
                                : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() => isSubmitting = true);
                                  try {
                                    final qty = double.parse(
                                      qtyCtrl.text.trim(),
                                    );
                                    final price = double.parse(
                                      unitPriceCtrl.text.trim(),
                                    );
                                    await _dio.dio.post(
                                      ApiConstants.technicalOfficeBoq,
                                      data: {
                                        'projectId': selectedProjectId,
                                        'itemCode': codeCtrl.text.trim(),
                                        'description': descCtrl.text.trim(),
                                        'unit': unitCtrl.text.trim(),
                                        'quantity': qty,
                                        'unitPrice': price,
                                        'estimatedCost': qty * price,
                                        'category':
                                            categoryCtrl.text.trim().isEmpty
                                                ? 'General'
                                                : categoryCtrl.text.trim(),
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
                                          'تم إضافة بند BOQ بنجاح ✅',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                    _loadAll();
                                  } catch (e) {
                                    if (!ctx.mounted) return;
                                    setModalState(() => isSubmitting = false);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          _parseDioError(e),
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: Colors.red.shade700,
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
                                  'حفظ البند',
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
}

class _BlueprintGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = const Color(0xFF1E3A5F).withValues(alpha: 0.4)
          ..strokeWidth = 0.5;

    const double step = 20.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
