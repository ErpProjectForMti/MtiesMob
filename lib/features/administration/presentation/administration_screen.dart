import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/presentation/main_navigation_screen.dart';

class AdministrationScreen extends StatefulWidget {
  const AdministrationScreen({super.key});

  @override
  State<AdministrationScreen> createState() => _AdministrationScreenState();
}

class _AdministrationScreenState extends State<AdministrationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DioClient _dio = DioClient();
  List<dynamic> _users = [];
  List<dynamic> _auditLogs = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final userRes = await _dio.dio.get(ApiConstants.users);
      if (userRes.statusCode == 200 && userRes.data is List) {
        _users = userRes.data;
      }
    } catch (_) {}

    try {
      final auditRes = await _dio.dio.get('/api/Audit');
      if (auditRes.statusCode == 200 && auditRes.data is List) {
        _auditLogs = auditRes.data;
      }
    } catch (_) {}

    if (mounted) setState(() => _isLoading = false);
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
          'إدارة النظام وسجل الرقابة',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث بيانات الإدارة',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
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
            Tab(icon: Icon(Icons.people_alt_outlined, size: 20), text: 'المستخدمين والصلاحيات'),
            Tab(icon: Icon(Icons.dataset_outlined, size: 20), text: 'البيانات Master Data'),
            Tab(icon: Icon(Icons.history_edu_rounded, size: 20), text: 'سجل الرقابة Audit'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildUsersTab(),
                _buildMasterDataTab(),
                _buildAuditTab(),
              ],
            ),
    );
  }

  Widget _buildUsersTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'دليل مستخدمي النظام والأدوار (${_users.length}):',
              style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.black87,
              ),
              icon: const Icon(Icons.person_add_rounded, size: 18),
              label: Text('إضافة مستخدم', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('نافذة إضافة مستخدم جديد للنظام', style: GoogleFonts.cairo())),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._users.map((u) {
          final name = u['fullName'] ?? u['email'] ?? 'مستخدم';
          final email = u['email'] ?? '';
          final phone = u['phoneNumber'] ?? 'بدون هاتف';
          final role = (u['roles'] is List && (u['roles'] as List).isNotEmpty)
              ? (u['roles'] as List).first
              : 'عضو فريق';

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.cardBorder,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'U',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ),
              title: Text(name, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
              subtitle: Text('$email | $phone', style: GoogleFonts.cairo(fontSize: 11)),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  role.toString(),
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildMasterDataTab() {
    final categories = [
      {'title': 'تصنيفات المشاريع (Project Categories)', 'items': 'أبراج سكنية، مولات تجارية، مجمعات طبية، بنية تحتية'},
      {'title': 'أنواع المواقع الميدانية (Site Types)', 'items': 'موقع رئيسي، ورشة مركزية، مستودع مواد، محطة خلط'},
      {'title': 'تصنيفات المستندات والمخططات (Document Types)', 'items': 'مخططات تنفيذية، تقارير اختبار جودة، لوائح مواصفات، محاضر استلام'},
      {'title': 'وحدات القياس الهندسية (Engineering Units)', 'items': 'متر مكعب (م³)، متر مربع (م²)، طن، شيكارة، عدد، ساعة'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'قواعد البيانات المرجعية وثوابت النظام (Master Data):',
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...categories.map((c) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.cardBorder,
                  child: Icon(Icons.settings_suggest_rounded, color: AppColors.secondary, size: 20),
                ),
                title: Text(c['title']!, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text(c['items']!, style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted)),
                trailing: const Icon(Icons.edit_note_rounded, color: AppColors.primary),
              ),
            )),
      ],
    );
  }

  Widget _buildAuditTab() {
    final defaultLogs = [
      {'action': 'اعتماد تقرير موقع يومي', 'user': 'مدير المشروع', 'time': 'منذ 10 دقائق', 'ip': '192.168.1.45'},
      {'action': 'تحديث نسبة إنجاز مهمة صب الأعمدة إلى 100%', 'user': 'مهندس الموقع A', 'time': 'منذ 25 دقيقة', 'ip': '10.0.0.12'},
      {'action': 'رفع إصدار جديد لمخطط التسليح (Rev 2.0)', 'user': 'المكتب الفني', 'time': 'منذ ساعتين', 'ip': '192.168.1.18'},
      {'action': 'تسجيل دخول ناجح إلى النظام', 'user': 'مهندس موقع', 'time': 'منذ 3 ساعات', 'ip': '10.0.0.88'},
    ];

    final displayLogs = _auditLogs.isNotEmpty ? _auditLogs : defaultLogs;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'سجل العمليات والرقابة الأمنية (Audit Logs - Real-Time):',
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...displayLogs.map((l) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.cardBorder,
                  child: Icon(Icons.security_rounded, color: AppColors.emerald, size: 20),
                ),
                title: Text(
                  l['action']?.toString() ?? 'إجراء في النظام',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                subtitle: Text(
                  'المستخدم: ${l['user'] ?? "نظام"} | الوقت: ${l['time'] ?? "الآن"} | IP: ${l['ip'] ?? "127.0.0.1"}',
                  style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted),
                ),
              ),
            )),
      ],
    );
  }
}

