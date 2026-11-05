import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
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
  bool _isLoading = false;
  String _selectedDiscipline = 'All';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    await Future.wait([_loadDrawings(), _loadDatasheets(), _loadBoq()]);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _loadDatasheets() async {
    try {
      final res = await _dio.dio.get(ApiConstants.drawingsDatasheets);
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        if (d is List) {
          _datasheets = d;
        } else if (d is Map && d['data'] is List) {
          _datasheets = d['data'];
        }
      }
    } catch (_) {}
  }

  Future<void> _loadBoq() async {
    try {
      final res = await _dio.dio.get(ApiConstants.drawingsBoq);
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        if (d is List) {
          _boq = d;
        } else if (d is Map && d['data'] is List) {
          _boq = d['data'];
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadDrawings() async {
    setState(() => _isLoading = true);
    try {
      final res = await _dio.dio.get(ApiConstants.drawings);
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        if (d is List) {
          _drawings = d;
        } else if (d is Map && d['data'] is List) {
          _drawings = d['data'];
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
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
            'المكتب الفني واللوحات الهندسية',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: const Color(0xFF0F172A),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            const HelpAppBarAction(topicId: 'cad_overview'),
            IconButton(
              tooltip: 'تحديث المخططات',
              icon: const Icon(Icons.refresh_rounded, color: AppColors.royalBlue),
              onPressed: _loadAll,
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Container(
              color: Colors.white.withValues(alpha: 0.55),
              child: TabBar(
                controller: _tabController,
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
                    icon: Icon(Icons.layers_outlined, size: 20),
                    text: 'المخططات التنفيذية',
                  ),
                  Tab(
                    icon: Icon(Icons.verified_outlined, size: 20),
                    text: 'المواصفات الفنية للمعدات',
                  ),
                  Tab(
                    icon: Icon(Icons.calculate_outlined, size: 20),
                    text: 'جداول حصر الكميات والمقايسات',
                  ),
                ],
              ),
            ),
          ),
        ),
        body: CorporateGlassBackground(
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
      {'key': 'Networking', 'label': 'الشبكات والفيبر'},
      {'key': 'ServerRoom', 'label': 'غرف السيرفرات VMS'},
      {'key': 'FireAlarm', 'label': 'إنذار الحريق FAS'},
    ];

    final mockDrawings = [
      {
        'number': 'CCTV-DWG-001',
        'title': 'مخطط توزيع كاميرات المراقبة الخارجية 8MP وزوايا الرؤية FOV',
        'discipline': 'CCTV',
        'rev': 'Rev 2.1',
        'status': 'Approved',
        'scale': '1:100',
      },
      {
        'number': 'ACS-DWG-102',
        'title':
            'مخطط بوابات الدخول الذكي والأقفال المغناطيسية وربط لوحات ZKTeco',
        'discipline': 'AccessControl',
        'rev': 'Rev 1.2',
        'status': 'Approved',
        'scale': '1:50',
      },
      {
        'number': 'NET-DWG-201',
        'title':
            'مسارات وتمديدات كابلات Cat6 UTP ومسار الألياف الضوئية الرئيسي',
        'discipline': 'Networking',
        'rev': 'Rev 1.0',
        'status': 'PendingReview',
        'scale': '1:200',
      },
      {
        'number': 'SRV-DWG-305',
        'title':
            'المسقط الهندسي لراكات السيرفرات 42U وتوزيع وحدات الـ PDU والـ UPS',
        'discipline': 'ServerRoom',
        'rev': 'Rev 2.0',
        'status': 'Approved',
        'scale': '1:25',
      },
      {
        'number': 'FAS-DWG-401',
        'title':
            'شبكة حساسات إنذار الحريق المعنونة وربطها التلقائي بنظام كاميرات CCTV',
        'discipline': 'FireAlarm',
        'rev': 'Rev 1.1',
        'status': 'Approved',
        'scale': '1:100',
      },
    ];

    final displayList = _drawings.isNotEmpty ? _drawings : mockDrawings;
    final filtered =
        displayList.where((d) {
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
                              isSel ? AppColors.royalBlue : Colors.white.withValues(alpha: 0.95),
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
                              color: AppColors.royalBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item['number'] ?? 'DWG',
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
                              item['rev'] ?? 'Rev 1.0',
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
                        item['title'] ?? 'مخطط تنفيذي',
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
                              backgroundColor: Colors.white.withValues(alpha: 0.9),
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
    final datasheets = [
      {
        'title': 'كاميرات مراقبة هيكفيجن 8MP 4K DarkFighter IP Bullet',
        'brand': 'Hikvision Digital Technology',
        'code': 'DS-2CD2T87G2-L',
        'date': 'معتمد للمشروع',
        'type': 'CCTV Camera',
      },
      {
        'title': 'سويتش شبكات 24 منفذ PoE+ جيجابت مع منافذ SFP+ للألياف',
        'brand': 'Ruijie Networks RG-NBS',
        'code': 'DS-POE-24P-370W',
        'date': 'معتمد للمشروع',
        'type': 'Networking',
      },
      {
        'title': 'لوحات تحكم في الدخول الذكي للتحكم في 4 أبواب مع قارئ بيومتري',
        'brand': 'ZKTeco ProID / InBio Pro',
        'code': 'DS-ACS-INBIO460',
        'date': 'معتمد للمشروع',
        'type': 'Access Control',
      },
      {
        'title':
            'كابلات شبكة Cat6 UTP نحاس خالص 100% غير مهدر للمسافات الطويلة',
        'brand': 'Belden / Schneider Actassi',
        'code': 'DS-CAB-CAT6-305M',
        'date': 'معتمد للمشروع',
        'type': 'Cabling',
      },
      {
        'title':
            'وحدة تزويد طاقة غير منقطعة UPS أونلاين 3000VA مع كارت شبكة SNMP',
        'brand': 'APC Smart-UPS On-Line',
        'code': 'DS-UPS-SRT3000',
        'date': 'معتمد للمشروع',
        'type': 'Power & Rack',
      },
    ];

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
        ...((_datasheets.isNotEmpty ? _datasheets : datasheets).map((item) {
          final ds = {
            'title':
                item['title']?.toString() ??
                item['name']?.toString() ??
                'مواصفة معتمدة',
            'brand':
                item['brand']?.toString() ??
                item['manufacturer']?.toString() ??
                'معتمد للمشروع',
            'code':
                item['code']?.toString() ??
                item['model']?.toString() ??
                'DS-DOC',
            'date': item['date']?.toString() ?? 'معتمد للمشروع',
            'type':
                item['type']?.toString() ??
                item['category']?.toString() ??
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
    final boqItems = [
      {
        'item': 'كاميرات مراقبة خارجية 8MP 4K Bullet مع إضاءة ذكية',
        'unit': 'كاميرا',
        'planned': '180',
        'executed': '154',
        'progress': 0.86,
      },
      {
        'item': 'سحب وتمديد كابلات Cat6 UTP نحاس مع فحص Fluke',
        'unit': 'بكرة (305م)',
        'planned': '45',
        'executed': '42',
        'progress': 0.93,
      },
      {
        'item': 'سويتشات شبكة 24-Port PoE+ Managed مع وحدات SFP+',
        'unit': 'سويتش',
        'planned': '16',
        'executed': '14',
        'progress': 0.88,
      },
      {
        'item': 'أبواب تحكم دخول Access Control مع أقفال مغناطيسية 600lbs',
        'unit': 'باب',
        'planned': '32',
        'executed': '28',
        'progress': 0.87,
      },
      {
        'item': 'راكات سيرفرات 42U مجهزة بوحدات PDU مراقبة وشاشات KVM',
        'unit': 'راك كامل',
        'planned': '4',
        'executed': '4',
        'progress': 1.0,
      },
    ];

    final displayBoq = _boq.isNotEmpty ? _boq : boqItems;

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
        ...displayBoq.map((raw) {
          final b = {
            'item':
                raw['item']?.toString() ??
                raw['name']?.toString() ??
                'بند أعمال',
            'unit': raw['unit']?.toString() ?? 'عدد',
            'planned':
                raw['planned']?.toString() ??
                raw['quantity']?.toString() ??
                '1',
            'executed':
                raw['executed']?.toString() ??
                raw['executedQuantity']?.toString() ??
                '0',
            'progress': (raw['progress'] as num?)?.toDouble() ?? 0.85,
          };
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
                            child: Text(
                              b['item'] as String,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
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
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress.clamp(0.0, 1.0),
                          backgroundColor: const Color(0xFFE2E8F0),
                          valueColor: AlwaysStoppedAnimation(
                            pct >= 100 ? AppColors.emerald : AppColors.royalBlue,
                          ),
                          minHeight: 6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'المنفذ والمختبر: ${b['executed']} من إجمالي مخطط: ${b['planned']} ${b['unit']}',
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
                            'انقر لتفاصيل البند وتحديث الكميات ➔',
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

  void _showDrawingViewer(Map<String, dynamic> item) {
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
                          item['number'] ?? 'DWG',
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
                          item['rev'] ?? 'Rev 1.0',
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
                    item['title'] ?? 'مخطط تنفيذي',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'التخصص: ${item['discipline']} • مقياس الرسم: ${item['scale'] ?? "1:100"}',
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
                            'فتح مخطط PDF عالي الدقة',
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
                                  'جاري تحميل وعرض المخطط عالي الدقة: ${item['number']}',
                                  style: GoogleFonts.cairo(),
                                ),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          side: const BorderSide(color: AppColors.cardBorder),
                        ),
                        icon: const Icon(
                          Icons.download_rounded,
                          size: 18,
                          color: AppColors.secondary,
                        ),
                        label: Text(
                          'DWG',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            color: AppColors.secondary,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'بدأ تنزيل ملف الكاد CAD (.dwg) للمشروع',
                                style: GoogleFonts.cairo(),
                              ),
                              backgroundColor: AppColors.secondary,
                            ),
                          );
                        },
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

              _buildSpecRow(
                'الجهة المصنّعة المعتمدة:',
                ds['brand'] ?? 'معتمد للمشروع',
              ),
              _buildSpecRow(
                'رقم الموديل والكود الهندسي:',
                ds['code'] ?? 'DS-DOC',
              ),
              _buildSpecRow(
                'معيار المقاومة والعزل:',
                'IP67 / IK10 مضاد للعوامل الجوية',
              ),
              _buildSpecRow(
                'بروتوكولات التوافق:',
                'ONVIF Profile S/G/T, PoE IEEE 802.3at',
              ),
              _buildSpecRow(
                'حالة الاعتماد الاستشاري:',
                'معتمد للاستخدام والتوريد الفوري بالمواقع',
              ),

              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.emerald,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.file_download_rounded, size: 18),
                label: Text(
                  'تحميل الكتيب الفني الرسمي (Datasheet PDF)',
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
                        'جاري تحميل كتيب المواصفات الفنية لـ ${ds['code']}',
                        style: GoogleFonts.cairo(),
                      ),
                      backgroundColor: AppColors.emerald,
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

              _buildSpecRow(
                'الكمية التعاقدية المخططة:',
                '${b['planned']} ${b['unit']}',
              ),
              _buildSpecRow(
                'الكمية الموردة والمنفذة فعلياً:',
                '${b['executed']} ${b['unit']}',
              ),
              _buildSpecRow(
                'المتبقي للتنفيذ والاختبار:',
                '${int.tryParse(b['planned'].toString()) != null && int.tryParse(b['executed'].toString()) != null ? (int.parse(b['planned'].toString()) - int.parse(b['executed'].toString())) : 0} ${b['unit']}',
              ),
              _buildSpecRow(
                'نسبة الإنجاز المالي والكمي:',
                '${((b['progress'] as double) * 100).toInt()}%',
              ),

              const SizedBox(height: 18),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                icon: const Icon(
                  Icons.edit_note_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                label: Text(
                  'تحديث كميات التنفيذ الميداني للمقايسة',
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
                        'تم تسجيل طلب تحديث حصر الكميات للمكتب الفني ✅',
                        style: GoogleFonts.cairo(),
                      ),
                      backgroundColor: AppColors.emerald,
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
