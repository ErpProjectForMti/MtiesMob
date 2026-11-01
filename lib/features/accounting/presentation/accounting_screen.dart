import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/presentation/main_navigation_screen.dart';

class AccountingScreen extends StatefulWidget {
  const AccountingScreen({super.key});

  @override
  State<AccountingScreen> createState() => _AccountingScreenState();
}

class _AccountingScreenState extends State<AccountingScreen>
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
          'الإدارة المالية والمستخلصات',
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
            Tab(icon: Icon(Icons.receipt_long_outlined, size: 20), text: 'المستخلصات والفواتير'),
            Tab(icon: Icon(Icons.request_quote_outlined, size: 20), text: 'العروض الفنية والمالية'),
            Tab(icon: Icon(Icons.trending_up_rounded, size: 20), text: 'التدفقات النقدية والمصروفات'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildInvoicesTab(),
          _buildOffersTab(),
          _buildCashFlowTab(),
        ],
      ),
    );
  }

  Widget _buildInvoicesTab() {
    final invoices = [
      {'code': 'INV-MTI-2026-041', 'project': 'مشروع أبراج النرجس الجديدة', 'client': 'هيئة المجتمعات العمرانية', 'amount': '2,450,000 ج.م', 'status': 'معتمد ومحول للصرف', 'date': '2026-10-25'},
      {'code': 'INV-MTI-2026-038', 'project': 'مشروع مول العاصمة الطبي', 'client': 'شركة كابيتال للتطوير', 'amount': '1,890,000 ج.م', 'status': 'مستخلص جاري الفحص', 'date': '2026-10-20'},
      {'code': 'INV-MTI-2026-035', 'project': 'مشروع مجمع الواحة الإنشائي', 'client': 'مجموعة الواحة العقارية', 'amount': '3,120,000 ج.م', 'status': 'تم التحصيل', 'date': '2026-10-10'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // KPI summary row
        Row(
          children: [
            Expanded(
              child: _buildFinKpi('إجمالي المطالبات', '7,460,000 ج.م', AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildFinKpi('المحصل فعلياً', '5,570,000 ج.م', AppColors.emerald),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildFinKpi('مستخلصات معلقة', '1,890,000 ج.م', AppColors.secondary),
            ),
          ],
        ),
        const SizedBox(height: 18),

        Text(
          'قائمة مستخلصات وفواتير المشاريع الميدانية:',
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...invoices.map((inv) {
          final isPaid = inv['status'] == 'تم التحصيل';
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        inv['code']!,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.secondary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (isPaid ? AppColors.emerald : AppColors.primary).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          inv['status']!,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isPaid ? AppColors.emerald : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    inv['project']!,
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  Text(
                    'العميل: ${inv['client']} | التاريخ: ${inv['date']}',
                    style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const Divider(height: 20, color: AppColors.cardBorder),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'قيمة المستخلص:',
                        style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      Text(
                        inv['amount']!,
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.emerald,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildFinKpi(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted)),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOffersTab() {
    final offers = [
      {'title': 'مناقصة تنفيذ أعمال الهيكل الخرساني - المرحلة الثانية', 'client': 'شركة إعمار مصر', 'value': '48,000,000 ج.م', 'status': 'مقدم وفي مرحلة البت الفني'},
      {'title': 'أعمال التشطيبات المتكاملة والموقع العام', 'client': 'مجموعة طلعت مصطفى', 'value': '32,500,000 ج.م', 'status': 'تمت الترسية المبدئية'},
      {'title': 'تنفيذ شبكات الكهروميكانيك ومحطة المعالجة', 'client': 'الشركة القابضة للمياه', 'value': '19,200,000 ج.م', 'status': 'مقبول فنياً'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'سجل العطاءات والعروض الفنية والمالية المقدمة:',
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...offers.map((of) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.cardBorder,
                  child: Icon(Icons.business_center_rounded, color: AppColors.primary, size: 20),
                ),
                title: Text(of['title']!, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('الجهة: ${of['client']} | القيمة التقديرية: ${of['value']}', style: GoogleFonts.cairo(fontSize: 11)),
                trailing: Text(
                  of['status']!,
                  style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.secondary),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildCashFlowTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'مؤشرات التدفقات النقدية والمصروفات الميدانية',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 8),
              Text(
                'يتم ربط الصرف الفعلي للمواقع بنسب الإنجاز المعتمدة لمنع تجاوز الميزانيات المخططة.',
                style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              _buildProgressRow('مشروع أبراج النرجس', 0.72, '72% من الميزانية'),
              const SizedBox(height: 12),
              _buildProgressRow('مشروع مول العاصمة', 0.58, '58% من الميزانية'),
              const SizedBox(height: 12),
              _buildProgressRow('مشروع مجمع الواحة', 0.84, '84% من الميزانية'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressRow(String title, double val, String text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 12)),
            Text(text, style: GoogleFonts.cairo(fontSize: 11, color: AppColors.primary)),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: val,
          backgroundColor: AppColors.cardBorder,
          valueColor: const AlwaysStoppedAnimation(AppColors.primary),
        ),
      ],
    );
  }
}

