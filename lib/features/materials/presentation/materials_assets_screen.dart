import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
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
          'المواد والمستودعات والأصول',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 12),
          tabs: const [
            Tab(icon: Icon(Icons.inventory_2_outlined, size: 20), text: 'أرصدة المواد والمخزون'),
            Tab(icon: Icon(Icons.local_shipping_outlined, size: 20), text: 'طلبات التوريد للموقع'),
            Tab(icon: Icon(Icons.precision_manufacturing_outlined, size: 20), text: 'تتبع المعدات والآليات'),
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
      {'name': 'أسمنت بورتلاندي عادي رتبة 42.5', 'stock': '1,420', 'unit': 'شيكارة', 'site': 'المستودع الرئيسي - التجمع', 'status': 'متوفر كافي'},
      {'name': 'حديد تسليح عالي المقاومة قطر 16 مم', 'stock': '45', 'unit': 'طن', 'site': 'مستودع الموقع A - النرجس', 'status': 'متاح'},
      {'name': 'حديد تسليح عالي المقاومة قطر 12 مم', 'stock': '12', 'unit': 'طن', 'site': 'مستودع الموقع A - النرجس', 'status': 'قارب على النفاد'},
      {'name': 'رمل حرش مغسول لأعمال الخرسانات', 'stock': '650', 'unit': 'م³', 'site': 'مستودع الموقع B - العاصمة', 'status': 'متوفر كافي'},
      {'name': 'سن (ركام كبير) مقاس 1 و 2', 'stock': '820', 'unit': 'م³', 'site': 'مستودع الموقع B - العاصمة', 'status': 'متوفر كافي'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'أرصدة المواد في مستودعات الشركة والمواقع الميدانية:',
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...inventory.map((inv) {
          final isLow = inv['status'] == 'قارب على النفاد';
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: (isLow ? AppColors.rose : AppColors.primary).withValues(alpha: 0.15),
                child: Icon(Icons.category_rounded, color: isLow ? AppColors.rose : AppColors.primary, size: 20),
              ),
              title: Text(inv['name']!, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
              subtitle: Text('${inv['site']} | الرصيد: ${inv['stock']} ${inv['unit']}', style: GoogleFonts.cairo(fontSize: 11)),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (isLow ? AppColors.rose : AppColors.emerald).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  inv['status']!,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isLow ? AppColors.rose : AppColors.emerald,
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildRequestsTab() {
    final requests = [
      {'code': 'REQ-2026-104', 'material': 'خرسانة جاهزة رتبة C35 كمية 240 م³', 'site': 'موقع برج النرجس', 'date': 'اليوم 09:30 ص', 'status': 'تم اعتماد الصرف'},
      {'code': 'REQ-2026-102', 'material': 'حديد تسليح 12 مم كمية 20 طن', 'site': 'موقع مول العاصمة', 'date': 'أمس 02:15 م', 'status': 'جاري الشحن للموقع'},
      {'code': 'REQ-2026-099', 'material': 'مواسير PVC قطر 4 بوصة عدد 150', 'site': 'موقع مجمع الواحة', 'date': '2026-10-28', 'status': 'مكتمل ومستلم'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'أوامر وطلبات التوريد الميدانية (Site Material Requests):',
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...requests.map((req) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.cardBorder,
                  child: Icon(Icons.local_shipping_rounded, color: AppColors.secondary, size: 20),
                ),
                title: Text(req['material']!, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('رقم الطلب: ${req['code']} | ${req['site']} | ${req['date']}', style: GoogleFonts.cairo(fontSize: 11)),
                trailing: Text(
                  req['status']!,
                  style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildAssetsTab() {
    final assets = [
      {'name': 'مضخة خرسانة ذراع 42 متر (Putzmeister)', 'code': 'PUMP-01', 'site': 'الموقع A - النرجس', 'status': 'في الخدمة الميدانية', 'maintenance': '2026-11-20'},
      {'name': 'حفار كاتربيلر 320D مع جاك هامر', 'code': 'CAT-EX-02', 'site': 'الموقع C - مجمع الواحة', 'status': 'في الخدمة الميدانية', 'maintenance': '2026-11-15'},
      {'name': 'محطة خلط خرسانة مركزية 120 م³/ساعة', 'code': 'BATCH-01', 'site': 'المصنع المركزي - العاشر', 'status': 'في الخدمة', 'maintenance': '2026-12-01'},
      {'name': 'جهاز مساحة Total Station (Leica TS07)', 'code': 'TS-03', 'site': 'مكتب المساحة الميداني', 'status': 'معايرة سارية', 'maintenance': '2026-12-10'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'تتبع معدات وآليات الشركة الثقيلة وأجهزة المساحة:',
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...assets.map((ast) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.cardBorder,
                  child: Icon(Icons.build_circle_rounded, color: AppColors.primary, size: 22),
                ),
                title: Text(ast['name']!, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('كود: ${ast['code']} | الموقع: ${ast['site']} | الصيانة القادمة: ${ast['maintenance']}', style: GoogleFonts.cairo(fontSize: 11)),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    ast['status']!,
                    style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.emerald),
                  ),
                ),
              ),
            )),
      ],
    );
  }
}

