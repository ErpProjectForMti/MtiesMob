import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/presentation/main_navigation_screen.dart';

class SitesOperationsScreen extends StatefulWidget {
  const SitesOperationsScreen({super.key});

  @override
  State<SitesOperationsScreen> createState() => _SitesOperationsScreenState();
}

class _SitesOperationsScreenState extends State<SitesOperationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DioClient _dio = DioClient();
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _sites = [];
  bool _isLoading = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSites();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSites() async {
    setState(() => _isLoading = true);
    try {
      final res = await _dio.dio.get(ApiConstants.sites);
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        if (d is List) {
          _sites = d;
        } else if (d is Map && d['data'] is List) {
          _sites = d['data'];
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _sites.where((s) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      final name = (s['name'] ?? '').toString().toLowerCase();
      final code = (s['code'] ?? '').toString().toLowerCase();
      final loc = (s['location'] ?? '').toString().toLowerCase();
      return name.contains(q) || code.contains(q) || loc.contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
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
          'المواقع والعمليات الميدانية',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث المواقع',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadSites,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(
              icon: Icon(Icons.pin_drop_rounded, size: 20),
              text: 'دليل المواقع الميدانية',
            ),
            Tab(
              icon: Icon(Icons.security_rounded, size: 20),
              text: 'التركيبات والاختبارات',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Sites List
          _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary))
              : RefreshIndicator(
                  onRefresh: _loadSites,
                  color: AppColors.primary,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Search Bar
                      TextField(
                        controller: _searchController,
                        onChanged: (val) =>
                            setState(() => _searchQuery = val.trim()),
                        decoration: InputDecoration(
                          hintText:
                              'ابحث باسم الموقع أو الكود أو الإحداثيات...',
                          hintStyle: GoogleFonts.cairo(
                              fontSize: 12, color: AppColors.textMuted),
                          prefixIcon: const Icon(Icons.search_rounded,
                              color: AppColors.primary),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded,
                                      size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: AppColors.card,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.cardBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.cardBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                                color: AppColors.primary, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Sites Count Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'المواقع المسجلة بالمشاريع (${filtered.length}):',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.teal.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'تحديث لحظي',
                              style: GoogleFonts.cairo(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.teal,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (filtered.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Column(
                              children: [
                                const Icon(Icons.location_off_rounded,
                                    size: 48, color: AppColors.textMuted),
                                const SizedBox(height: 12),
                                Text(
                                  'لا توجد مواقع مسجلة مطابقة للبحث',
                                  style: GoogleFonts.cairo(
                                      color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ...filtered.map((s) => _buildSiteCard(s)),
                    ],
                  ),
                ),

          // Tab 2: CCTV & Low-Current Operations Tracker
          _buildOperationsTracker(),
        ],
      ),
    );
  }

  Widget _buildSiteCard(dynamic site) {
    final name = site['name']?.toString() ?? 'موقع ميداني';
    final code = site['code']?.toString() ?? 'SITE';
    final location = site['location']?.toString() ?? 'غير محدد';
    final lat = site['latitude'];
    final lng = site['longitude'];
    final status = site['status']?.toString() ?? 'نشط';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.teal.withValues(alpha: 0.15),
                  child: const Icon(Icons.location_city_rounded,
                      color: AppColors.teal, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                        color: AppColors.emerald.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    status,
                    style: GoogleFonts.cairo(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.emerald,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'كود: $code',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.place_outlined,
                    size: 13, color: AppColors.textMuted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            if (lat != null && lng != null) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.gps_fixed_rounded,
                        size: 12, color: AppColors.secondary),
                    const SizedBox(width: 6),
                    Text(
                      'الإحداثيات: $lat, $lng',
                      style: GoogleFonts.outfit(
                          fontSize: 10, color: AppColors.secondary),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOperationsTracker() {
    final operations = [
      {
        'title': 'سحب واختبار كابلات Cat6 وفحص Fluke المعتمد',
        'site': 'الموقع A - برج الأعمال المركزي',
        'status': 'مجدولة اليوم',
        'color': AppColors.primary,
        'icon': Icons.cable_rounded,
      },
      {
        'title': 'تركيب وتوجيه كاميرات المراقبة 8MP الخارجية وتوصيل NVR',
        'site': 'الموقع B - مول العاصمة الطبي',
        'status': 'قيد المعايرة الفنية',
        'color': AppColors.secondary,
        'icon': Icons.videocam_rounded,
      },
      {
        'title': 'برمجة لوحات الدخول الذكي Access Control والأقفال المغناطيسية',
        'site': 'الموقع C - مجمع الواحة الإداري',
        'status': 'مكتمل بنسبة 85%',
        'color': AppColors.emerald,
        'icon': Icons.sensor_door_rounded,
      },
      {
        'title': 'تجهيز راكات السيرفرات 42U وربط سويتشات الـ PoE مع الـ VMS',
        'site': 'الموقع A - غرفة التحكم المركزية',
        'status': 'تم الفحص والاختبار',
        'color': AppColors.purple,
        'icon': Icons.dns_rounded,
      },
      {
        'title': 'اختبار تكامل منظومة الإنذار المبكر مع كاميرات الرؤية الحرارية',
        'site': 'الموقع D - مستودع المواد الرئيسي',
        'status': 'بانتظار موافقة الاستشاري',
        'color': AppColors.rose,
        'icon': Icons.local_fire_department_rounded,
      },
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'سجل العمليات والتركيبات الميدانية واختبارات الجودة (CCTV & Low-Current):',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ...operations.map((op) {
          final color = op['color'] as Color;
          final icon = op['icon'] as IconData;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.cardBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          op['title'] as String,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          op['site'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: color.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      op['status'] as String,
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
