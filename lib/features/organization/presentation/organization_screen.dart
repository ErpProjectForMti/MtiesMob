import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/presentation/main_navigation_screen.dart';

class OrganizationScreen extends StatefulWidget {
  const OrganizationScreen({super.key});

  @override
  State<OrganizationScreen> createState() => _OrganizationScreenState();
}

class _OrganizationScreenState extends State<OrganizationScreen>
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
          'الهيكل التنظيمي و RACI',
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
            Tab(icon: Icon(Icons.account_tree_outlined, size: 20), text: 'الهيكل الإداري والأقسام'),
            Tab(icon: Icon(Icons.grid_view_rounded, size: 20), text: 'مصفوفة RACI الهندسية'),
            Tab(icon: Icon(Icons.groups_outlined, size: 20), text: 'توزيع فرق العمل والضغط'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDepartmentsTab(),
          _buildRaciTab(),
          _buildWorkloadTab(),
        ],
      ),
    );
  }

  Widget _buildDepartmentsTab() {
    final depts = [
      {'name': 'الإدارة التنفيذية والعليا (Executive)', 'lead': 'م/ أحمد محمود (الرئيس التنفيذي)', 'count': '4 مدراء', 'icon': Icons.stars_rounded},
      {'name': 'إدارة المشاريع الميدانية (Project Management)', 'lead': 'م/ حسام الدين (مدير إدارة المشاريع)', 'count': '18 مهندساً', 'icon': Icons.apartment_rounded},
      {'name': 'المكتب الفني والتصميمات (Technical Office)', 'lead': 'م/ دينا عبد الرحمن (رئيس المكتب الفني)', 'count': '12 مهندساً ومعمارياً', 'icon': Icons.architecture_rounded},
      {'name': 'إدارة المشتريات والمستودعات (Procurement)', 'lead': 'أ/ محمود عثمان (مدير المشتريات)', 'count': '8 موظفين', 'icon': Icons.local_shipping_rounded},
      {'name': 'إدارة السلامة والصحة المهنية (HSE)', 'lead': 'م/ خالد جلال (مدير السلامة)', 'count': '6 مشرفي سلامة', 'icon': Icons.health_and_safety_rounded},
      {'name': 'الإدارة المالية والمحاسبة (Finance)', 'lead': 'أ/ ياسر الدسوقي (المدير المالي)', 'count': '5 محاسبين', 'icon': Icons.account_balance_rounded},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'شجرة الإدارات والأقسام في مجموعة MTI:',
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...depts.map((d) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                  child: Icon(d['icon'] as IconData, color: AppColors.primary, size: 22),
                ),
                title: Text(d['name'] as String, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('المسؤول: ${d['lead']} | الحجم: ${d['count']}', style: GoogleFonts.cairo(fontSize: 11)),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
              ),
            )),
      ],
    );
  }

  Widget _buildRaciTab() {
    final raciItems = [
      {'process': 'إعداد التقرير الميداني اليومي', 'r': 'مهندس الموقع', 'a': 'مدير المشروع', 'c': 'المكتب الفني', 'i': 'الإدارة العليا'},
      {'process': 'اعتماد مخططات التنفيذ (Shop Drawings)', 'r': 'المكتب الفني', 'a': 'استشاري المشروع', 'c': 'مدير المشروع', 'i': 'مهندس الموقع'},
      {'process': 'طلب وتوريد حديد التسليح والخرسانة', 'r': 'مسؤول المشتريات', 'a': 'مدير المشروع', 'c': 'مهندس الموقع', 'i': 'المحاسبة'},
      {'process': 'رفع مستخلصات المشروع المالية', 'r': 'المكتب الفني & المحاسبة', 'a': 'الرئيس التنفيذي', 'c': 'مدير المشروع', 'i': 'العميل'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildRaciBadge('R', 'Responsible', 'المسؤول عن التنفيذ', AppColors.primary),
              _buildRaciBadge('A', 'Accountable', 'صاحب القرار والاعتماد', AppColors.rose),
              _buildRaciBadge('C', 'Consulted', 'يتم استشارته فنياً', AppColors.secondary),
              _buildRaciBadge('I', 'Informed', 'يتم إشعاره بالنتيجة', AppColors.emerald),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'مصفوفة توزيع الصلاحيات والمسؤوليات الهندسية:',
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...raciItems.map((raci) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      raci['process']!,
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                    ),
                    const Divider(height: 16, color: AppColors.cardBorder),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildRaciRolePill('R', raci['r']!, AppColors.primary),
                        _buildRaciRolePill('A', raci['a']!, AppColors.rose),
                        _buildRaciRolePill('C', raci['c']!, AppColors.secondary),
                        _buildRaciRolePill('I', raci['i']!, AppColors.emerald),
                      ],
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildRaciBadge(String letter, String code, String desc, Color color) {
    return Column(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: color.withValues(alpha: 0.2),
          child: Text(letter, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
        ),
        const SizedBox(height: 4),
        Text(code, style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
        Text(desc, style: GoogleFonts.cairo(fontSize: 9, color: AppColors.textMuted)),
      ],
    );
  }

  Widget _buildRaciRolePill(String roleLetter, String person, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(roleLetter, style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
        Text(person, style: GoogleFonts.cairo(fontSize: 10, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildWorkloadTab() {
    final workloads = [
      {'engineer': 'م/ أحمد علي (مهندس موقع)', 'site': 'الموقع A - برج النرجس', 'tasks': 6, 'load': 0.85, 'status': 'ضغط عمل مرتفع'},
      {'engineer': 'م/ كريم ممدوح (مهندس موقع)', 'site': 'الموقع B - مول العاصمة', 'tasks': 4, 'load': 0.60, 'status': 'حجم عمل متوازن'},
      {'engineer': 'م/ سارة إبراهيم (مكتب فني)', 'site': 'المكتب الرئيسي', 'tasks': 7, 'load': 0.90, 'status': 'ضغط عمل مرتفع'},
      {'engineer': 'م/ طارق صبحي (مهندس تنفيذ)', 'site': 'الموقع C - مجمع الواحة', 'tasks': 3, 'load': 0.45, 'status': 'حجم عمل منخفض'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'متابعة حجم العمل وتوزيع المهام الميدانية بعدالة:',
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...workloads.map((wl) {
          final load = wl['load'] as double;
          final isHigh = load > 0.8;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(wl['engineer'] as String, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(
                        wl['status'] as String,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isHigh ? AppColors.rose : AppColors.emerald,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${wl['site']} | المهام النشطة: ${wl['tasks']}', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted)),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: load,
                    backgroundColor: AppColors.cardBorder,
                    valueColor: AlwaysStoppedAnimation(isHigh ? AppColors.rose : AppColors.primary),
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

