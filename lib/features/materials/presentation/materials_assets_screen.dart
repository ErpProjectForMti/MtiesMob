import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          'المواد والمستودعات والأنظمة الأمنية',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: const [
          HelpAppBarAction(topicId: 'materials_overview'),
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
            Tab(icon: Icon(Icons.inventory_2_outlined, size: 18), text: 'أرصدة الكاميرات والشبكات'),
            Tab(icon: Icon(Icons.local_shipping_outlined, size: 18), text: 'طلبات التوريد للمواقع'),
            Tab(icon: Icon(Icons.precision_manufacturing_outlined, size: 18), text: 'أجهزة الفحص والتتبع'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildInventoryTab(),
          _buildRequestsTab(),
          _buildAssetsTab(),
        ],
      ),
    );
  }

  Widget _buildInventoryTab() {
    final inventory = [
      {'name': 'كاميرات مراقبة IP بدقة 8MP 4K خارجية مع Smart IR', 'stock': '148', 'unit': 'كاميرا', 'site': 'المستودع المركزي - القاهرة', 'status': 'متوفر كافي', 'icon': Icons.videocam_rounded},
      {'name': 'أجهزة تسجيل شبكية NVR 32 قناة مع دعم تحليلات الذكاء الاصطناعي', 'stock': '18', 'unit': 'جهاز', 'site': 'المستودع المركزي - القاهرة', 'status': 'متاح', 'icon': Icons.dns_rounded},
      {'name': 'سويتشات شبكية 24 بورت PoE+ Gigabit لإدارة الكاميرات', 'stock': '6', 'unit': 'سويتش', 'site': 'مستودع موقع العاصمة الإدارية', 'status': 'قارب على النفاد', 'icon': Icons.hub_rounded},
      {'name': 'كابلات شبكة Cat6 UTP خارجية نحاس نقي مقاوم للشمس', 'stock': '32', 'unit': 'لفة (305م)', 'site': 'مستودع موقع النرجس', 'status': 'متوفر كافي', 'icon': Icons.cable_rounded},
      {'name': 'أقفال ومغناطيسات كهرومغناطيسية 600lbs للتحكم بالأبواب', 'stock': '40', 'unit': 'طقم', 'site': 'المستودع المركزي - القاهرة', 'status': 'متوفر كافي', 'icon': Icons.lock_clock_rounded},
      {'name': 'وحدات تغذية مستمرة UPS 10kVA On-Line لغرفة السيرفرات', 'stock': '4', 'unit': 'وحدة', 'site': 'مستودع موقع العاصمة الإدارية', 'status': 'متاح', 'icon': Icons.battery_charging_full_rounded},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'أرصدة معدات وأنظمة الأمان بالمستودعات:',
              style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${inventory.length} صنف مسجل',
                style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...inventory.map((inv) {
          final isLow = inv['status'] == 'قارب على النفاد';
          final iconData = inv['icon'] as IconData;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: isLow ? AppColors.rose.withValues(alpha: 0.5) : AppColors.cardBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (isLow ? AppColors.rose : AppColors.primary).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(iconData, color: isLow ? AppColors.rose : AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          inv['name'].toString(),
                          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${inv['site']} • رصيد: ${inv['stock']} ${inv['unit']}',
                          style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: (isLow ? AppColors.rose : AppColors.emerald).withValues(alpha: 0.12),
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
      ],
    );
  }

  Widget _buildRequestsTab() {
    final requests = [
      {'code': 'REQ-MTI-2026-089', 'material': 'كاميرات مراقبة PTZ متحركة 32x', 'project': 'مشروع العاصمة الإدارية R7', 'date': '2026-10-31', 'status': 'قيد التوريد والشحن', 'color': AppColors.secondary},
      {'code': 'REQ-MTI-2026-085', 'material': 'كبائن سيرفرات خارجية Outdoor Racks IP66', 'project': 'مستشفى المروة التخصصي', 'date': '2026-10-29', 'status': 'تم الاستلام بالموقع', 'color': AppColors.emerald},
      {'code': 'REQ-MTI-2026-082', 'material': 'هاردات تخزين مراقبة WD Purple 12TB', 'project': 'مشروع مول العاصمة الطبي', 'date': '2026-10-26', 'status': 'معتمد ومحول للمشتريات', 'color': AppColors.primary},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'أوامر الشراء وطلبات الصرف الميدانية للمواقع:',
          style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...requests.map((req) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.cardBorder),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: (req['color'] as Color).withValues(alpha: 0.15),
                  child: Icon(Icons.local_shipping_rounded, color: req['color'] as Color, size: 18),
                ),
                title: Text(req['material'] as String, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('كود: ${req['code']} | المشروع: ${req['project']}', style: GoogleFonts.cairo(fontSize: 11)),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: (req['color'] as Color).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    req['status'] as String,
                    style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold, color: req['color'] as Color),
                  ),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildAssetsTab() {
    final assets = [
      {'name': 'جهاز فحص كابلات واختبار شبكات Fluke Networks', 'code': 'AST-FLK-001', 'custody': 'م. عبد الحميد اسماعيل', 'status': 'يعمل بكفاءة', 'battery': '94%'},
      {'name': 'جهاز اختبار وتوجيه كاميرات المراقبة المحمول CCTV Tester 4K', 'code': 'AST-TST-004', 'custody': 'م. خالد جمال', 'status': 'يعمل بكفاءة', 'battery': '88%'},
      {'name': 'ماكينة لحام ألياف بصرية Fusion Splicer للشبكات', 'code': 'AST-FIB-002', 'custody': 'فريق الشبكات', 'status': 'في الصيانة الدورية', 'battery': '--'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'سجل عِدد الفحص والآليات المحمولة بالمواقع:',
          style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...assets.map((ast) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.cardBorder),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                  child: const Icon(Icons.handyman_rounded, color: AppColors.primary, size: 18),
                ),
                title: Text(ast['name']!, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('الكود: ${ast['code']} | العهدة: ${ast['custody']}', style: GoogleFonts.cairo(fontSize: 11)),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    ast['status']!,
                    style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.emerald),
                  ),
                ),
              ),
            )),
      ],
    );
  }
}
