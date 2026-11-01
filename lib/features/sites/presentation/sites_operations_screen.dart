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
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 12),
          tabs: const [
            Tab(icon: Icon(Icons.pin_drop_outlined, size: 20), text: 'دليل المواقع الميدانية'),
            Tab(icon: Icon(Icons.engineering_outlined, size: 20), text: 'العمليات وسجل الصب'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Sites
          _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : RefreshIndicator(
                  onRefresh: _loadSites,
                  color: AppColors.primary,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      TextField(
                        onChanged: (val) => setState(() => _searchQuery = val.trim()),
                        decoration: InputDecoration(
                          hintText: 'ابحث باسم الموقع أو الكود أو الإحداثيات...',
                          hintStyle: GoogleFonts.cairo(fontSize: 12),
                          prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                          filled: true,
                          fillColor: AppColors.card,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.cardBorder),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (filtered.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Text(
                              'لا توجد مواقع مسجلة مطابقة للبحث',
                              style: GoogleFonts.cairo(color: AppColors.textMuted),
                            ),
                          ),
                        )
                      else
                        ...filtered.map((s) => _buildSiteCard(s)),
                    ],
                  ),
                ),

          // Tab 2: Operations Tracker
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
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.emerald.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    status,
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.emerald,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.qr_code_2_rounded, size: 14, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(
                  'كود: $code',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 16),
                const Icon(Icons.place_outlined, size: 14, color: AppColors.textMuted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            if (lat != null && lng != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.cardBorder.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.gps_fixed_rounded, size: 12, color: AppColors.secondary),
                    const SizedBox(width: 6),
                    Text(
                      'الإحداثيات: $lat, $lng',
                      style: GoogleFonts.outfit(fontSize: 11, color: AppColors.secondary),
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
      {'title': 'أعمال صب الخرسانة المسلحة للأعمدة', 'site': 'الموقع A - برج النرجس', 'status': 'مجدولة اليوم', 'color': AppColors.primary},
      {'title': 'اختبار مقاومة الضغط لعينات الخرسانة (7 أيام)', 'site': 'الموقع B - مول العاصمة', 'status': 'قيد الفحص المخبري', 'color': AppColors.secondary},
      {'title': 'أعمال الحفر وتجهيز الأساسات', 'site': 'الموقع C - مجمع الواحة', 'status': 'مكتمل بنسبة 85%', 'color': AppColors.emerald},
      {'title': 'توريد واختبار حديد التسليح (عز 400)', 'site': 'الموقع A - برج النرجس', 'status': 'تم الفحص الهندسي', 'color': AppColors.purple},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'سجل العمليات الميدانية النشطة واختبارات الجودة:',
          style: GoogleFonts.cairo(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ...operations.map((op) {
          final color = op['color'] as Color;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(Icons.handyman_rounded, color: color, size: 20),
              ),
              title: Text(
                op['title'] as String,
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              subtitle: Text(
                op['site'] as String,
                style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted),
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  op['status'] as String,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
