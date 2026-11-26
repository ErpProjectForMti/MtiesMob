import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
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
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.white.withValues(alpha: 0.75),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          iconTheme: const IconThemeData(color: AppColors.royalBlue),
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
            'الهيكل التنظيمي ومصفوفة RACI',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: const Color(0xFF0F172A),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: const [HelpAppBarAction(topicId: 'organization_overview')],
          bottom: TabBar(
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
                icon: Icon(Icons.account_tree_outlined, size: 20),
                text: 'الهيكل الإداري',
              ),
              Tab(
                icon: Icon(Icons.grid_view_rounded, size: 20),
                text: 'مصفوفة RACI',
              ),
              Tab(
                icon: Icon(Icons.groups_outlined, size: 20),
                text: 'ضغط فرق العمل',
              ),
            ],
          ),
        ),
        body: CorporateGlassBackground(
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFD97706).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFD97706).withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFD97706),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'بيانات توضيحية (قيد التطوير) — الهيكل ومصفوفة RACI وأحمال الفرق غير مرتبطة بالخادم حالياً ولا تُعتمد رسمياً.',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF92400E),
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
                      onRefresh: () async {
                        await Future.delayed(const Duration(milliseconds: 600));
                        if (mounted) setState(() {});
                      },
                      child: _buildDepartmentsTab(),
                    ),
                    RefreshIndicator(
                      color: AppColors.royalBlue,
                      backgroundColor: Colors.white,
                      onRefresh: () async {
                        await Future.delayed(const Duration(milliseconds: 600));
                        if (mounted) setState(() {});
                      },
                      child: _buildRaciTab(),
                    ),
                    RefreshIndicator(
                      color: AppColors.royalBlue,
                      backgroundColor: Colors.white,
                      onRefresh: () async {
                        await Future.delayed(const Duration(milliseconds: 600));
                        if (mounted) setState(() {});
                      },
                      child: _buildWorkloadTab(),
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

  Widget _buildDepartmentsTab() {
    final depts = [
      {
        'name': 'الإدارة العليا وهندسة الحلول (Executive & Solutions)',
        'lead': 'م/ أحمد محمود (الرئيس التنفيذي)',
        'count': '4 مدراء',
        'icon': Icons.stars_rounded,
        'color': AppColors.primary,
      },
      {
        'name': 'إدارة مشاريع CCTV والتيار الخفيف (Low-Current Projects)',
        'lead': 'م/ حسام الدين (مدير المشاريع الميدانية)',
        'count': '18 مهندساً وفنياً',
        'icon': Icons.videocam_rounded,
        'color': AppColors.secondary,
      },
      {
        'name': 'المكتب الفني وتصميم شبكات CAD (Technical Office)',
        'lead': 'م/ دينا عبد الرحمن (رئيس المكتب الفني)',
        'count': '10 مهندسين',
        'icon': Icons.architecture_rounded,
        'color': AppColors.emerald,
      },
      {
        'name': 'إدارة المشتريات ومستودعات الأجهزة الأمنية (Procurement)',
        'lead': 'أ/ محمود عثمان (مدير المشتريات والمخازن)',
        'count': '8 موظفين',
        'icon': Icons.warehouse_rounded,
        'color': AppColors.purple,
      },
      {
        'name': 'الصيانة وعقود الدعم الفني الميداني (SLA & Maintenance)',
        'lead': 'م/ خالد جلال (مدير عقود الصيانة)',
        'count': '12 فني صيانة',
        'icon': Icons.build_circle_rounded,
        'color': AppColors.teal,
      },
      {
        'name': 'الإدارة المالية ومستخلصات المشاريع (Finance)',
        'lead': 'أ/ ياسر الدسوقي (المدير المالي)',
        'count': '5 محاسبين',
        'icon': Icons.account_balance_rounded,
        'color': AppColors.rose,
      },
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'شجرة الإدارات التخصصية في مجموعة MTI للحلول الهندسية والأمنية:',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        ...depts.map((d) {
          final color = d['color'] as Color;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(d['icon'] as IconData, color: color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'المسؤول: ${d['lead']} • الكادر: ${d['count']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: const Color(0xFF475569),
                          ),
                        ),
                      ],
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

  Widget _buildRaciTab() {
    final raciItems = [
      {
        'process': 'برمجة وربط كاميرات المراقبة بالـ VMS والـ NVR',
        'r': 'مهندس الأنظمة',
        'a': 'مدير المشروع',
        'c': 'المكتب الفني',
        'i': 'الإدارة العليا',
      },
      {
        'process': 'اعتماد مخططات التوزيع وكابلات الشبكة (Shop Drawings)',
        'r': 'المكتب الفني',
        'a': 'استشاري المشروع',
        'c': 'مهندس الموقع',
        'i': 'فريق التركيب',
      },
      {
        'process': 'طلب وتوريد كاميرات المراقبة وسويتشات PoE والأجهزة',
        'r': 'مسؤول المشتريات',
        'a': 'مدير المشروع',
        'c': 'مهندس الموقع',
        'i': 'المحاسبة',
      },
      {
        'process':
            'الفحص والاختبار النهائي والتسليم (Commissioning & Handover)',
        'r': 'مهندس الموقع',
        'a': 'الاستشاري العام',
        'c': 'العميل',
        'i': 'إدارة الصيانة',
      },
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Legend Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildRaciBadge(
                  'R',
                  'Responsible',
                  'المسؤول المباشر',
                  AppColors.royalBlue,
                ),
              ),
              Expanded(
                child: _buildRaciBadge(
                  'A',
                  'Accountable',
                  'المعتمد النهائي',
                  AppColors.rose,
                ),
              ),
              Expanded(
                child: _buildRaciBadge(
                  'C',
                  'Consulted',
                  'المستشار الفني',
                  AppColors.secondary,
                ),
              ),
              Expanded(
                child: _buildRaciBadge(
                  'I',
                  'Informed',
                  'المطلَع إدارياً',
                  AppColors.emerald,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'مصفوفة الصلاحيات الهندسية لمشاريع الأنظمة الأمنية:',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        ...raciItems.map(
          (raci) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    raci['process']!,
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  Divider(
                    height: 18,
                    color: const Color(0xFFE2E8F0).withValues(alpha: 0.8),
                  ),
                  // Constrained Row with Expanded children to guarantee 0 overflow
                  Row(
                    children: [
                      Expanded(
                        child: _buildRaciRolePill(
                          'R',
                          raci['r']!,
                          AppColors.royalBlue,
                        ),
                      ),
                      Expanded(
                        child: _buildRaciRolePill(
                          'A',
                          raci['a']!,
                          AppColors.rose,
                        ),
                      ),
                      Expanded(
                        child: _buildRaciRolePill(
                          'C',
                          raci['c']!,
                          AppColors.secondary,
                        ),
                      ),
                      Expanded(
                        child: _buildRaciRolePill(
                          'I',
                          raci['i']!,
                          AppColors.emerald,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRaciBadge(String letter, String code, String desc, Color color) {
    return Column(
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: color.withValues(alpha: 0.18),
          child: Text(
            letter,
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          code,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          desc,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.cairo(
            fontSize: 8.5,
            color: const Color(0xFF64748B),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildRaciRolePill(String roleLetter, String person, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                roleLetter,
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          person,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.cairo(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF334155),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkloadTab() {
    final workloads = [
      {
        'engineer': 'م/ أحمد علي (مهندس أنظمة CCTV)',
        'site': 'الموقع A - برج الأعمال',
        'tasks': 6,
        'load': 0.85,
        'status': 'ضغط عمل مرتفع',
      },
      {
        'engineer': 'م/ كريم ممدوح (مهندس شبكات و Fluke)',
        'site': 'الموقع B - مول العاصمة',
        'tasks': 4,
        'load': 0.60,
        'status': 'حجم عمل متوازن',
      },
      {
        'engineer': 'م/ سارة إبراهيم (مكتب فني CAD)',
        'site': 'المكتب الرئيسي',
        'tasks': 7,
        'load': 0.90,
        'status': 'ضغط عمل مرتفع',
      },
      {
        'engineer': 'م/ طارق صبحي (مهندس Access Control)',
        'site': 'الموقع C - مجمع الواحة',
        'tasks': 3,
        'load': 0.45,
        'status': 'حجم عمل منخفض',
      },
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'متابعة حجم العمل وتوزيع المهام الهندسية بعدالة:',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        ...workloads.map((wl) {
          final load = wl['load'] as double;
          final isHigh = load > 0.8;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          wl['engineer'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (isHigh ? AppColors.rose : AppColors.emerald)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: (isHigh ? AppColors.rose : AppColors.emerald)
                                .withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          wl['status'] as String,
                          style: GoogleFonts.cairo(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isHigh ? AppColors.rose : AppColors.emerald,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${wl['site']} | المهام النشطة: ${wl['tasks']}',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: load,
                      backgroundColor: const Color(0xFFE2E8F0),
                      valueColor: AlwaysStoppedAnimation(
                        isHigh ? AppColors.rose : AppColors.royalBlue,
                      ),
                      minHeight: 6,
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
