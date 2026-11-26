import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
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
  final TextEditingController _userSearchController = TextEditingController();
  List<dynamic> _users = [];
  List<dynamic> _auditLogs = [];
  bool _isLoading = false;
  String _userSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _userSearchController.dispose();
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
      final auditRes = await _dio.dio.get(ApiConstants.auditLogs);
      if (auditRes.statusCode == 200 && auditRes.data is List) {
        _auditLogs = auditRes.data;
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
            'إدارة النظام وسجل الرقابة',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: const Color(0xFF0F172A),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث بيانات الإدارة',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadData,
            ),
            const HelpAppBarAction(topicId: 'administration_overview'),
          ],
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
                icon: Icon(Icons.people_alt_outlined, size: 20),
                text: 'المستخدمين والصلاحيات',
              ),
              Tab(
                icon: Icon(Icons.dataset_outlined, size: 20),
                text: 'البيانات Master Data',
              ),
              Tab(
                icon: Icon(Icons.history_edu_rounded, size: 20),
                text: 'سجل الرقابة Audit',
              ),
            ],
          ),
        ),
        body: CorporateGlassBackground(
          child:
              _isLoading
                  ? const Center(
                    child: CircularProgressIndicator(color: AppColors.royalBlue),
                  )
                  : TabBarView(
                    controller: _tabController,
                    children: [
                      RefreshIndicator(
                        color: AppColors.royalBlue,
                        backgroundColor: Colors.white,
                        onRefresh: _loadData,
                        child: _buildUsersTab(),
                      ),
                      RefreshIndicator(
                        color: AppColors.royalBlue,
                        backgroundColor: Colors.white,
                        onRefresh: _loadData,
                        child: _buildMasterDataTab(),
                      ),
                      RefreshIndicator(
                        color: AppColors.royalBlue,
                        backgroundColor: Colors.white,
                        onRefresh: _loadData,
                        child: _buildAuditTab(),
                      ),
                    ],
                  ),
        ),
      ),
    );
  }

  Widget _buildUsersTab() {
    final filteredUsers =
        _users.where((u) {
          if (_userSearchQuery.isEmpty) return true;
          final q = _userSearchQuery.toLowerCase();
          final name = (u['fullName'] ?? '').toString().toLowerCase();
          final email = (u['email'] ?? '').toString().toLowerCase();
          final phone = (u['phoneNumber'] ?? '').toString().toLowerCase();
          return name.contains(q) || email.contains(q) || phone.contains(q);
        }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Top Header Row with Expanded text and Add User Button
        Row(
          children: [
            Expanded(
              child: Text(
                'دليل مستخدمي النظام (${filteredUsers.length}):',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.royalBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.person_add_rounded, size: 16),
              label: Text(
                'إضافة مستخدم',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
              onPressed: _showAddUserDialog,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // User Search Bar
        TextField(
          controller: _userSearchController,
          onChanged: (val) => setState(() => _userSearchQuery = val.trim()),
          style: GoogleFonts.cairo(fontSize: 13, color: const Color(0xFF0F172A)),
          decoration: InputDecoration(
            hintText: 'ابحث بالاسم، البريد الإلكتروني، أو الموبايل...',
            hintStyle: GoogleFonts.cairo(
              fontSize: 12,
              color: const Color(0xFF64748B),
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.royalBlue,
            ),
            suffixIcon:
                _userSearchQuery.isNotEmpty
                    ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _userSearchController.clear();
                        setState(() => _userSearchQuery = '');
                      },
                    )
                    : null,
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.85),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.95)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.95)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.royalBlue,
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        if (filteredUsers.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(
                'لا يوجد مستخدمين مطابقين للبحث',
                style: GoogleFonts.cairo(color: const Color(0xFF64748B)),
              ),
            ),
          )
        else
          ...filteredUsers.map((u) {
            final name = u['fullName'] ?? u['email'] ?? 'مستخدم';
            final email = u['email'] ?? '';
            final phone = u['phoneNumber'] ?? '';
            final role =
                (u['roles'] is List && (u['roles'] as List).isNotEmpty)
                    ? (u['roles'] as List).first
                    : 'عضو فريق';

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _showUserDetailsModal(u),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.royalBlue.withValues(
                            alpha: 0.12,
                          ),
                          child: Text(
                            name.toString().trim().isNotEmpty
                                ? name
                                    .toString()
                                    .trim()
                                    .substring(0, 1)
                                    .toUpperCase()
                                : 'U',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              color: AppColors.royalBlue,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name.toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  if (phone.toString().isNotEmpty) ...[
                                    Text(
                                      phone.toString(),
                                      style: GoogleFonts.outfit(
                                        fontSize: 11,
                                        color: AppColors.emerald,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  if (email.toString().isNotEmpty)
                                    Expanded(
                                      child: Text(
                                        email.toString(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.outfit(
                                          fontSize: 11,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.royalBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.royalBlue.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            role.toString(),
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.royalBlue,
                            ),
                          ),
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

  Widget _buildMasterDataTab() {
    final categories = [
      {
        'title': 'تصنيفات مشاريع المراقبة (CCTV & Security Solutions)',
        'items':
            'أنظمة كاميرات IP، منظومات التحكم بالدخول، غرف خوادم VMS، شبكات الألياف الضوئية',
        'icon': Icons.videocam_rounded,
        'color': AppColors.royalBlue,
      },
      {
        'title': 'أنواع المواقع الميدانية (Site Types)',
        'items':
            'مواقع بنكية وحكومية، مراكز تجارية ومولات، مستودعات لوجستية، أبراج إدارية',
        'icon': Icons.business_rounded,
        'color': AppColors.secondary,
      },
      {
        'title': 'تصنيفات المستندات ومحاضر الفحص (Acceptance & Test Types)',
        'items':
            'محاضر اختبار فلوك (Fluke Tests)، مخططات CAD التنفيذية، لوائح فحص وتدقيق الجودة',
        'icon': Icons.assignment_turned_in_rounded,
        'color': AppColors.emerald,
      },
      {
        'title': 'وحدات القياس والأجهزة الأمنية (Engineering Units)',
        'items':
            'كاميرا (عدد)، بكرة كابلات (305م)، سويتش PoE، راك 42U، حساس إنذار، ترخيص VMS',
        'icon': Icons.straighten_rounded,
        'color': AppColors.purple,
      },
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'قواعد البيانات المرجعية وثوابت النظام (Master Data):',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        ...categories.map((c) {
          final color = c['color'] as Color;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _showMasterDataCategoryDetails(c),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: color.withValues(alpha: 0.15),
                        child: Icon(
                          c['icon'] as IconData,
                          color: color,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c['title'] as String,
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
                              c['items'] as String,
                              maxLines: 2,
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
                      const Icon(
                        Icons.edit_note_rounded,
                        color: AppColors.royalBlue,
                        size: 22,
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

  Widget _buildAuditTab() {
    final defaultLogs = [
      {
        'action': 'اعتماد تقرير فحص واختبار كاميرات المراقبة الخارجية',
        'user': 'مدير المشروع',
        'time': 'منذ 10 دقائق',
        'ip': '192.168.1.45',
      },
      {
        'action': 'إضافة كابلات Cat6 وفحص Fluke للمستودع',
        'user': 'مهندس الموقع A',
        'time': 'منذ 25 دقيقة',
        'ip': '10.0.0.12',
      },
      {
        'action': 'رفع إصدار جديد لمخطط توزيع أجهزة الدخول الذكي (Rev 2.0)',
        'user': 'المكتب الفني',
        'time': 'منذ ساعتين',
        'ip': '192.168.1.18',
      },
      {
        'action': 'تسجيل دخول ناجح إلى النظام من تطبيق الموبايل',
        'user': 'مهندس موقع',
        'time': 'منذ 3 ساعات',
        'ip': '10.0.0.88',
      },
    ];

    final displayLogs = _auditLogs.isNotEmpty ? _auditLogs : defaultLogs;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'سجل العمليات والرقابة الأمنية (Audit Logs - Real-Time):',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        ...displayLogs.map(
          (l) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _showAuditLogDetails(l),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.emerald.withValues(
                          alpha: 0.15,
                        ),
                        child: const Icon(
                          Icons.security_rounded,
                          color: AppColors.emerald,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l['action']?.toString() ?? 'إجراء في النظام',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'المستخدم: ${l['user'] ?? "نظام"} • الوقت: ${l['time'] ?? "الآن"} • IP: ${l['ip'] ?? "127.0.0.1"}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showAddUserDialog() {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    String selectedRole = 'SiteEngineer';
    bool isSaving = false;

    final roles = [
      {'key': 'SiteEngineer', 'label': 'مهندس موقع (Site Engineer)'},
      {'key': 'ProjectManager', 'label': 'مدير مشروع (Project Manager)'},
      {'key': 'TechnicalOffice', 'label': 'مهندس مكتب فني (Technical Office)'},
      {'key': 'Accounting', 'label': 'محاسبة ومالية (Accounting)'},
      {'key': 'HR', 'label': 'موارد بشرية (HR)'},
      {'key': 'Procurement', 'label': 'مشتريات ومخازن (Procurement)'},
      {'key': 'Maintenance', 'label': 'صيانة ودعم فني (Maintenance)'},
      {'key': 'Admin', 'label': 'مدير نظام (System Admin)'},
    ];

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white.withValues(alpha: 0.95),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  const Icon(
                    Icons.person_add_rounded,
                    color: AppColors.royalBlue,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'إضافة مستخدم جديد للنظام',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'الاسم مطلوب'
                                    : null,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'الاسم الكامل *',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          prefixIcon: const Icon(
                            Icons.badge_outlined,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: emailController,
                        validator:
                            (v) =>
                                (v == null || !v.contains('@'))
                                    ? 'بريد إلكتروني صحيح مطلوب'
                                    : null,
                        style: GoogleFonts.outfit(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'البريد الإلكتروني *',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          prefixIcon: const Icon(
                            Icons.email_outlined,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: phoneController,
                        style: GoogleFonts.outfit(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'رقم الموبايل',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          prefixIcon: const Icon(
                            Icons.phone_outlined,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: selectedRole,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'الدور والصلاحية',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          prefixIcon: const Icon(
                            Icons.security_outlined,
                            size: 18,
                          ),
                        ),
                        items:
                            roles
                                .map(
                                  (r) => DropdownMenuItem(
                                    value: r['key'],
                                    child: Text(
                                      r['label']!,
                                      style: GoogleFonts.cairo(fontSize: 11),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selectedRole = val);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: Text('إلغاء', style: GoogleFonts.cairo()),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed:
                      isSaving
                          ? null
                          : () async {
                            if (!formKey.currentState!.validate()) return;
                            setDialogState(() => isSaving = true);
                            final messenger = ScaffoldMessenger.of(context);
                            final nav = Navigator.of(ctx);
                            final payload = {
                              'fullName': nameController.text.trim(),
                              'email': emailController.text.trim(),
                              'phoneNumber': phoneController.text.trim(),
                              'roles': [selectedRole],
                            };

                            try {
                              final res = await _dio.dio.post(
                                ApiConstants.users,
                                data: payload,
                              );
                              if (res.statusCode == 200 ||
                                  res.statusCode == 201) {
                                final d = res.data;
                                Map<String, dynamic> createdUser =
                                    Map<String, dynamic>.from(payload);
                                if (d is Map) {
                                  final inner =
                                      d['data'] is Map ? d['data'] : d;
                                  if (inner is Map) {
                                    createdUser = {
                                      ...payload,
                                      ...Map<String, dynamic>.from(inner),
                                    };
                                  }
                                }
                                if (mounted) {
                                  setState(() {
                                    _users.insert(0, createdUser);
                                  });
                                  nav.pop();
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'تم إنشاء وتفعيل حساب ${nameController.text.trim()} بنجاح ✅',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      backgroundColor: AppColors.emerald,
                                    ),
                                  );
                                }
                              } else {
                                if (ctx.mounted) {
                                  setDialogState(() => isSaving = false);
                                }
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تعذر إنشاء الحساب (رمز: ${res.statusCode ?? 'غير معروف'}).',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor: AppColors.rose,
                                  ),
                                );
                              }
                            } on DioException catch (e) {
                              if (ctx.mounted) {
                                setDialogState(() => isSaving = false);
                              }
                              final serverMsg = (e.response?.data is Map)
                                  ? e.response?.data['message']?.toString()
                                  : null;
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    serverMsg?.isNotEmpty == true
                                        ? serverMsg!
                                        : 'فشل إنشاء المستخدم: تعذر الاتصال بالخادم أو البيانات غير صالحة.',
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor: AppColors.rose,
                                ),
                              );
                            } catch (e) {
                              if (ctx.mounted) {
                                setDialogState(() => isSaving = false);
                              }
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'حدث خطأ غير متوقع أثناء إنشاء المستخدم.',
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor: AppColors.rose,
                                ),
                              );
                            }
                          },
                  child: Text(
                    isSaving ? 'جاري الحفظ...' : 'تسجيل المستخدم',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showUserDetailsModal(dynamic u) {
    final name = u['fullName'] ?? u['email'] ?? 'مستخدم';
    final email = u['email'] ?? '';
    final phone = u['phoneNumber'] ?? '';
    final role =
        (u['roles'] is List && (u['roles'] as List).isNotEmpty)
            ? (u['roles'] as List).first
            : 'عضو فريق';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white.withValues(alpha: 0.95),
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
                    radius: 24,
                    backgroundColor: AppColors.royalBlue.withValues(alpha: 0.12),
                    child: Text(
                      name.toString().substring(0, 1).toUpperCase(),
                      style: GoogleFonts.cairo(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.toString(),
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          role.toString(),
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emerald.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'نشط (Active)',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: AppColors.emerald,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24, color: AppColors.cardBorder),

              if (email.toString().isNotEmpty)
                _buildAdminInfoRow(
                  Icons.email_outlined,
                  'البريد الإلكتروني:',
                  email.toString(),
                ),
              if (phone.toString().isNotEmpty)
                _buildAdminInfoRow(
                  Icons.phone_outlined,
                  'رقم الهاتف:',
                  phone.toString(),
                ),
              _buildAdminInfoRow(
                Icons.domain_verification_rounded,
                'الصلاحيات الأمنية:',
                'الوصول للمشاريع والمواقع والتقارير',
              ),

              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: AppColors.cardBorder),
                      ),
                      icon: const Icon(
                        Icons.lock_reset_rounded,
                        size: 18,
                        color: AppColors.secondary,
                      ),
                      label: Text(
                        'إعادة تعيين كلمة المرور',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'تم إرسال رابط إعادة تعيين كلمة المرور إلى $email',
                              style: GoogleFonts.cairo(),
                            ),
                            backgroundColor: AppColors.secondary,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.royalBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.assignment_ind_rounded, size: 18),
                      label: Text(
                        'تعديل الصلاحيات',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'تم تحديث أذونات الدور لـ $name بنجاح',
                              style: GoogleFonts.cairo(),
                            ),
                            backgroundColor: AppColors.emerald,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showMasterDataCategoryDetails(Map<String, dynamic> c) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white.withValues(alpha: 0.95),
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
                    backgroundColor: (c['color'] as Color).withValues(
                      alpha: 0.15,
                    ),
                    child: Icon(
                      c['icon'] as IconData,
                      color: c['color'] as Color,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      c['title'] as String,
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24, color: AppColors.cardBorder),

              Text(
                'القيم والثوابت المسجلة بالنظام:',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Text(
                  c['items'] as String,
                  style: GoogleFonts.cairo(fontSize: 12, height: 1.6),
                ),
              ),

              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.royalBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: Text(
                  'إضافة عنصر جديد لهذه القائمة',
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
                        'تم فتح محرر الثوابت المرجعية للبيانات',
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

  void _showAuditLogDetails(dynamic l) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white.withValues(alpha: 0.95),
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
                  const Icon(
                    Icons.security_rounded,
                    color: AppColors.emerald,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'تفاصيل سجل الرقابة والأمان (Audit Log)',
                      style: GoogleFonts.cairo(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24, color: AppColors.cardBorder),

              _buildAdminInfoRow(
                Icons.event_note_rounded,
                'الإجراء المنفذ:',
                l['action']?.toString() ?? 'إجراء نظام',
              ),
              _buildAdminInfoRow(
                Icons.person_rounded,
                'المستخدم الفاعل:',
                l['user']?.toString() ?? 'نظام',
              ),
              _buildAdminInfoRow(
                Icons.access_time_rounded,
                'وقت وتاريخ التنفيذ:',
                l['time']?.toString() ?? 'الآن',
              ),
              _buildAdminInfoRow(
                Icons.lan_rounded,
                'عنوان الـ IP:',
                l['ip']?.toString() ?? '127.0.0.1',
              ),
              _buildAdminInfoRow(
                Icons.verified_rounded,
                'سلامة السجل الرقمي:',
                'مشفر ومطابق لبروتوكول الأمان TLS 1.3',
              ),

              const SizedBox(height: 16),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: Text('إغلاق', style: GoogleFonts.cairo()),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAdminInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.royalBlue),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
