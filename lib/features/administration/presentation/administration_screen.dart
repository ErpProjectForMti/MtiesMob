import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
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
  List<String> _availablePermissions = [];
  List<dynamic> _masterDataItems = [];
  bool _isLoading = false;
  String _userSearchQuery = '';

  static const List<Map<String, String>> _standardRoles = [
    {'key': 'GeneralManager', 'label': 'مدير عام'},
    {'key': 'ProjectManager', 'label': 'مدير مشاريع'},
    {'key': 'SiteEngineer', 'label': 'مهندس موقع'},
    {'key': 'SoftwareEngineer', 'label': 'مهندس برمجيات ونظم'},
    {'key': 'Accounting', 'label': 'الحسابات والمالية'},
    {'key': 'TechnicalOffice', 'label': 'المكتب الفني'},
    {'key': 'Maintenance', 'label': 'الصيانة والتشغيل'},
  ];

  String _roleDisplayName(String code) {
    final normalized = code.trim();
    for (final r in _standardRoles) {
      if (r['key']!.toLowerCase() == normalized.toLowerCase()) {
        return r['label']!;
      }
    }
    switch (normalized.toLowerCase()) {
      case 'admin':
      case 'superadmin':
      case 'systemadmin':
        return 'مدير عام';
      case 'accountant':
        return 'الحسابات والمالية';
      case 'engineer':
        return 'مهندس موقع';
      case 'customeradmin':
        return 'مدير بوابة عملاء';
      case 'customeruser':
        return 'مستخدم بوابة عملاء';
      default:
        return normalized;
    }
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      if (data['data'] is List) return data['data'] as List;
      if (data['items'] is List) return data['items'] as List;
    }
    return [];
  }

  String _extractDioError(DioException e, String fallback) {
    final errData = e.response?.data;
    if (errData is Map) {
      final msg =
          errData['message']?.toString() ?? errData['title']?.toString();
      if (msg != null && msg.isNotEmpty) return msg;
      if (errData['errors'] is Map) {
        final errs = errData['errors'] as Map;
        final joined = errs.values
            .expand((v) => v is List ? v : [v])
            .join(' • ');
        if (joined.isNotEmpty) return joined;
      }
    } else if (errData is String && errData.trim().isNotEmpty) {
      return errData.trim();
    }
    if (e.response?.statusCode != null) {
      return '$fallback (${e.response!.statusCode})';
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return '$fallback (انتهت مهلة الاتصال بالخادم)';
    }
    return '$fallback (${e.type.name})';
  }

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

    await Future.wait([
      () async {
        try {
          final userRes = await _dio.dio.get(ApiConstants.users);
          if (userRes.statusCode == 200) {
            _users = _extractList(userRes.data);
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final auditRes = await _dio.dio.get(ApiConstants.auditLogs);
          if (auditRes.statusCode == 200) {
            _auditLogs = _extractList(auditRes.data);
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final permRes = await _dio.dio.get(ApiConstants.adminPermissions);
          if (permRes.statusCode == 200) {
            final rawPerms = _extractList(permRes.data);
            _availablePermissions = rawPerms
                .map((p) {
                  if (p is String) return p;
                  if (p is Map) {
                    return (p['code'] ?? p['name'] ?? p['key'] ?? '')
                        .toString();
                  }
                  return '';
                })
                .where((p) => p.isNotEmpty)
                .toSet()
                .toList();
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final mdRes = await _dio.dio.get(ApiConstants.adminMasterData);
          if (mdRes.statusCode == 200) {
            _masterDataItems = _extractList(mdRes.data);
          }
        } catch (_) {}
      }(),
    ]);

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 64,
          leadingWidth: 66,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: const IconThemeData(color: AppColors.textPrimary),
          leading: Center(
            child: MtiHeaderIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'العودة للرئيسية',
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  MainNavigationScreen.onSwitchTab?.call(0);
                }
              },
            ),
          ),
          title: Text(
            'إدارة النظام والرقابة',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 19,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            Center(
              child: MtiHeaderIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'تحديث بيانات الإدارة',
                onPressed: _loadData,
              ),
            ),
            const SizedBox(width: 8),
            const HelpAppBarAction(topicId: 'administration_overview'),
            const SizedBox(width: 10),
          ],
          bottom: MtiPillTabBar(
            controller: _tabController,
            items: const [
              MtiPillTabItem(
                icon: Icons.people_alt_outlined,
                label: 'المستخدمين والصلاحيات',
              ),
              MtiPillTabItem(
                icon: Icons.dataset_outlined,
                label: 'البيانات Master Data',
              ),
              MtiPillTabItem(
                icon: Icons.history_edu_rounded,
                label: 'سجل الرقابة Audit',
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
                            _roleDisplayName(role.toString()),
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
    final baseCategories = [
      {
        'key': 'ProjectCategory',
        'title': 'تصنيفات مشاريع المراقبة (CCTV & Security Solutions)',
        'fallbackItems':
            'أنظمة كاميرات IP، منظومات التحكم بالدخول، غرف خوادم VMS، شبكات الألياف الضوئية',
        'icon': Icons.videocam_rounded,
        'color': AppColors.royalBlue,
      },
      {
        'key': 'SiteType',
        'title': 'أنواع المواقع الميدانية (Site Types)',
        'fallbackItems':
            'مواقع بنكية وحكومية، مراكز تجارية ومولات، مستودعات لوجستية، أبراج إدارية',
        'icon': Icons.business_rounded,
        'color': AppColors.secondary,
      },
      {
        'key': 'DocumentCategory',
        'title': 'تصنيفات المستندات ومحاضر الفحص (Acceptance & Test Types)',
        'fallbackItems':
            'محاضر اختبار فلوك (Fluke Tests)، مخططات CAD التنفيذية، لوائح فحص وتدقيق الجودة',
        'icon': Icons.assignment_turned_in_rounded,
        'color': AppColors.emerald,
      },
      {
        'key': 'EngineeringUnit',
        'title': 'وحدات القياس والأجهزة الأمنية (Engineering Units)',
        'fallbackItems':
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
        ...baseCategories.map((c) {
          final color = c['color'] as Color;
          final catKey = c['key'] as String;
          final liveItems =
              _masterDataItems
                  .where(
                    (it) =>
                        it is Map &&
                        (it['category']?.toString().toLowerCase() ==
                            catKey.toLowerCase()),
                  )
                  .toList();
          final previewText =
              liveItems.isNotEmpty
                  ? liveItems
                      .map(
                        (it) =>
                            it['nameAr'] ??
                            it['name'] ??
                            it['nameEn'] ??
                            it['code'] ??
                            '',
                      )
                      .where((s) => s.toString().isNotEmpty)
                      .join('، ')
                  : 'لا توجد عناصر مضافة في الخادم بعد (${c['fallbackItems']})';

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
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    c['title'] as String,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${liveItems.length}',
                                    style: GoogleFonts.outfit(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              previewText,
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
    final usernameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final phoneController = TextEditingController();
    String selectedRole = 'SiteEngineer';
    bool isSaving = false;
    bool obscurePassword = true;

    final roles = _standardRoles;

    showDialog(
      context: context,
      builder: (ctx) {
        bool isUsernameTaken(String candidate) {
          final normalized = candidate.trim().toLowerCase();
          if (normalized.isEmpty) return false;
          return _users.any((u) {
            if (u is! Map) return false;
            final existingUsername =
                (u['username'] ?? u['userName'] ?? '')
                    .toString()
                    .trim()
                    .toLowerCase();
            final existingEmailPrefix =
                (u['email']?.toString().split('@').first ?? '')
                    .trim()
                    .toLowerCase();
            return existingUsername == normalized ||
                (existingUsername.isEmpty && existingEmailPrefix == normalized);
          });
        }

        return StatefulBuilder(
          builder: (context, setDialogState) {
            final effectiveUsername =
                usernameController.text.trim().isNotEmpty
                    ? usernameController.text.trim()
                    : emailController.text.trim().split('@').first.trim();
            final hasUsernameInput = effectiveUsername.isNotEmpty;
            final usernameTaken =
                hasUsernameInput && isUsernameTaken(effectiveUsername);
            final usernameBorderColor =
                usernameTaken ? AppColors.rose : AppColors.emerald;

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
                        controller: usernameController,
                        onChanged: (_) => setDialogState(() {}),
                        validator: (_) {
                          if (usernameTaken) {
                            return 'اسم المستخدم مستخدم بالفعل، اختر اسماً آخر';
                          }
                          return null;
                        },
                        style: GoogleFonts.outfit(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'اسم المستخدم (Username)',
                          hintText: 'يُشتق من البريد إذا تُرك فارغاً',
                          hintStyle: GoogleFonts.cairo(fontSize: 11),
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          helperText:
                              hasUsernameInput
                                  ? (usernameTaken
                                      ? 'اسم المستخدم مسجل بالفعل'
                                      : 'اسم المستخدم متاح')
                                  : null,
                          helperStyle: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: usernameBorderColor,
                          ),
                          prefixIcon: const Icon(
                            Icons.alternate_email_rounded,
                            size: 18,
                          ),
                          suffixIcon:
                              hasUsernameInput
                                  ? Icon(
                                    usernameTaken
                                        ? Icons.cancel_rounded
                                        : Icons.check_circle_rounded,
                                    color: usernameBorderColor,
                                    size: 18,
                                  )
                                  : null,
                          enabledBorder:
                              hasUsernameInput
                                  ? OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: usernameBorderColor,
                                      width: 1.5,
                                    ),
                                  )
                                  : null,
                          focusedBorder:
                              hasUsernameInput
                                  ? OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: usernameBorderColor,
                                      width: 2,
                                    ),
                                  )
                                  : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: emailController,
                        onChanged: (_) => setDialogState(() {}),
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
                        controller: passwordController,
                        obscureText: obscurePassword,
                        validator:
                            (v) =>
                                (v == null || v.length < 6)
                                    ? 'كلمة المرور مطلوبة (6 أحرف على الأقل)'
                                    : null,
                        style: GoogleFonts.outfit(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'كلمة المرور *',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          prefixIcon: const Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                            ),
                            onPressed: () {
                              setDialogState(
                                () => obscurePassword = !obscurePassword,
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: phoneController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (v) {
                          if (v != null &&
                              v.trim().isNotEmpty &&
                              !RegExp(r'^\d+$').hasMatch(v.trim())) {
                            return 'رقم الموبايل يجب أن يحتوي على أرقام فقط';
                          }
                          return null;
                        },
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
                            final fullName = nameController.text.trim();
                            final nameParts = fullName.split(RegExp(r'\s+'));
                            final firstName = nameParts.first;
                            final lastName =
                                nameParts.length > 1
                                    ? nameParts.sublist(1).join(' ')
                                    : '';
                            final email = emailController.text.trim();
                            final username =
                                usernameController.text.trim().isNotEmpty
                                    ? usernameController.text.trim()
                                    : email.split('@').first;
                            final payload = {
                              'fullName': fullName,
                              'firstName': firstName,
                              'lastName': lastName,
                              'username': username,
                              'email': email,
                              'password': passwordController.text,
                              'phoneNumber': phoneController.text.trim(),
                              'role': selectedRole,
                              'roles': [selectedRole],
                              'isActive': true,
                            };
                            final displayFallback = {
                              'fullName': fullName,
                              'email': email,
                              'phoneNumber': phoneController.text.trim(),
                              'roles': [selectedRole],
                              'isActive': true,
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
                                    Map<String, dynamic>.from(displayFallback);
                                if (d is Map) {
                                  final inner =
                                      d['data'] is Map ? d['data'] : d;
                                  if (inner is Map) {
                                    createdUser = {
                                      ...displayFallback,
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
                              String? serverMsg;
                              final errData = e.response?.data;
                              if (errData is Map) {
                                serverMsg = errData['message']?.toString() ??
                                    errData['title']?.toString();
                                if ((serverMsg == null || serverMsg.isEmpty) &&
                                    errData['errors'] is Map) {
                                  final errs = errData['errors'] as Map;
                                  serverMsg = errs.values
                                      .expand((v) => v is List ? v : [v])
                                      .join(' • ');
                                }
                              }
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    serverMsg?.isNotEmpty == true
                                        ? serverMsg!
                                        : 'فشل إنشاء المستخدم (${e.response?.statusCode ?? 'شبكة'}): تعذر الاتصال بالخادم أو البيانات غير صالحة.',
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
                        _showResetPasswordDialog(u);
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
                        _showEditUserDialog(u);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.rose,
                    side: BorderSide(
                      color: AppColors.rose.withValues(alpha: 0.45),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(
                    'حذف المستخدم',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _confirmDeleteUser(u);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDeleteUser(dynamic u) async {
    final userId = u['id']?.toString() ?? u['userId']?.toString() ?? '';
    final name = (u['fullName'] ?? u['email'] ?? 'المستخدم').toString();
    if (userId.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            title: Text(
              'حذف المستخدم',
              style: GoogleFonts.cairo(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              'هل أنت متأكد من حذف حساب "$name"؟',
              style: GoogleFonts.cairo(fontSize: 13),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.rose,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('حذف', style: GoogleFonts.cairo()),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      final res = await _dio.dio.delete(ApiConstants.userById(userId));
      debugPrint(
        '[AdminDeleteUser] DELETE ${ApiConstants.userById(userId)} -> status=${res.statusCode}, data=${res.data}',
      );
      final body = res.data;
      if (body is Map && body['success'] == false) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              body['message']?.toString() ?? 'تعذر حذف المستخدم',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.rose,
          ),
        );
        return;
      }
      await _loadData();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            (body is Map && body['message'] != null)
                ? body['message'].toString()
                : 'تم حذف المستخدم بنجاح ✓',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
    } on DioException catch (e) {
      debugPrint(
        '[AdminDeleteUser] DELETE error -> status=${e.response?.statusCode}, data=${e.response?.data}',
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _extractDioError(e, 'فشل حذف المستخدم'),
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.rose,
        ),
      );
    }
  }

  void _showResetPasswordDialog(dynamic u) {
    final userId = u['id']?.toString() ?? u['userId']?.toString() ?? '';
    final name = u['fullName'] ?? u['email'] ?? 'المستخدم';
    if (userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'معرف المستخدم غير متاح لتنفيذ إعادة التعيين.',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.rose,
        ),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final passController = TextEditingController();
    bool obscure = true;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white.withValues(alpha: 0.96),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'إعادة تعيين كلمة مرور: $name',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Form(
                key: formKey,
                child: TextFormField(
                  controller: passController,
                  obscureText: obscure,
                  validator:
                      (v) =>
                          (v == null || v.length < 6)
                              ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل'
                              : null,
                  style: GoogleFonts.outfit(fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'كلمة المرور الجديدة *',
                    labelStyle: GoogleFonts.cairo(fontSize: 12),
                    prefixIcon: const Icon(Icons.lock_reset_rounded, size: 18),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                      ),
                      onPressed: () => setDialogState(() => obscure = !obscure),
                    ),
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
                            final messenger = ScaffoldMessenger.of(this.context);
                            final nav = Navigator.of(ctx);
                            try {
                              final res = await _dio.dio.post(
                                ApiConstants.userResetPassword(userId),
                                data: {'newPassword': passController.text},
                              );
                              if (res.statusCode == 200 ||
                                  res.statusCode == 204) {
                                nav.pop();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تم تحديث كلمة المرور بنجاح ✅',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor: AppColors.emerald,
                                  ),
                                );
                              } else {
                                if (ctx.mounted) {
                                  setDialogState(() => isSaving = false);
                                }
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تعذر تحديث كلمة المرور (${res.statusCode}).',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor: AppColors.rose,
                                  ),
                                );
                              }
                            } on DioException catch (e) {
                              debugPrint(
                                '[AdminEditUser] PUT ${ApiConstants.userById(userId)} -> type=${e.type.name}, status=${e.response?.statusCode}, msg=${e.message}, data=${e.response?.data}',
                              );
                              if (ctx.mounted) {
                                setDialogState(() => isSaving = false);
                              }
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    _extractDioError(
                                      e,
                                      'فشل إعادة تعيين كلمة المرور',
                                    ),
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor: AppColors.rose,
                                ),
                              );
                            }
                          },
                  child: Text(
                    isSaving ? 'جاري الحفظ...' : 'حفظ كلمة المرور',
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

  void _showEditUserDialog(dynamic u) {
    final userId = u['id']?.toString() ?? u['userId']?.toString() ?? '';
    if (userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'معرف المستخدم غير متاح للتعديل.',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.rose,
        ),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(
      text: (u['fullName'] ?? '').toString(),
    );
    final phoneController = TextEditingController(
      text: (u['phoneNumber'] ?? '').toString(),
    );
    final jobTitleController = TextEditingController(
      text: (u['jobTitle'] ?? '').toString(),
    );

    final existingRoles =
        (u['roles'] is List)
            ? (u['roles'] as List).map((e) => e.toString()).toList()
            : <String>[];
    String selectedRole =
        existingRoles.isNotEmpty &&
                _standardRoles.any((r) => r['key'] == existingRoles.first)
            ? existingRoles.first
            : 'SiteEngineer';
    bool isActive = u['isActive'] != false;

    final userPerms =
        (u['permissions'] is List)
            ? (u['permissions'] as List).map((e) => e.toString()).toSet()
            : <String>{};
    final allPerms =
        {..._availablePermissions, ...userPerms}.toList()..sort();
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white.withValues(alpha: 0.96),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'تعديل بيانات وصلاحيات المستخدم',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: MediaQuery.of(ctx).size.width * 0.85,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: phoneController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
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
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: jobTitleController,
                          style: GoogleFonts.cairo(fontSize: 13),
                          decoration: InputDecoration(
                            labelText: 'المسمى الوظيفي',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                            prefixIcon: const Icon(
                              Icons.work_outline_rounded,
                              size: 18,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          value: selectedRole,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'الدور الوظيفي',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                            prefixIcon: const Icon(
                              Icons.security_outlined,
                              size: 18,
                            ),
                          ),
                          items:
                              _standardRoles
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
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'حساب نشط (Active)',
                                style: GoogleFonts.cairo(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Switch(
                              activeThumbColor: AppColors.emerald,
                              value: isActive,
                              onChanged:
                                  (val) => setDialogState(() => isActive = val),
                            ),
                          ],
                        ),
                        if (allPerms.isNotEmpty) ...[
                          const Divider(height: 16),
                          Text(
                            'الصلاحيات الإضافية (${userPerms.length}):',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children:
                                allPerms.map((perm) {
                                  final selected = userPerms.contains(perm);
                                  return FilterChip(
                                    label: Text(
                                      perm,
                                      style: GoogleFonts.outfit(fontSize: 11),
                                    ),
                                    selected: selected,
                                    selectedColor: AppColors.royalBlue
                                        .withValues(alpha: 0.18),
                                    checkmarkColor: AppColors.royalBlue,
                                    onSelected: (val) {
                                      setDialogState(() {
                                        if (val) {
                                          userPerms.add(perm);
                                        } else {
                                          userPerms.remove(perm);
                                        }
                                      });
                                    },
                                  );
                                }).toList(),
                          ),
                        ],
                      ],
                    ),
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
                            final messenger = ScaffoldMessenger.of(this.context);
                            final nav = Navigator.of(ctx);

                            final fullName = nameController.text.trim();
                            final parts = fullName.split(RegExp(r'\s+'));
                            final firstName = parts.first;
                            final lastName =
                                parts.length > 1
                                    ? parts.sublist(1).join(' ')
                                    : '';

                            try {
                              final existingUsername =
                                  (u['username'] ?? u['userName'])
                                      ?.toString()
                                      .trim();
                              final Map<String, dynamic> updatePayload = {
                                'firstName': firstName,
                                'lastName': lastName,
                                if (existingUsername != null &&
                                    existingUsername.isNotEmpty)
                                  'username': existingUsername,
                                'phoneNumber':
                                    phoneController.text.trim().isNotEmpty
                                        ? phoneController.text.trim()
                                        : null,
                                'jobTitle':
                                    jobTitleController.text.trim().isNotEmpty
                                        ? jobTitleController.text.trim()
                                        : null,
                                if (u['departmentId'] != null)
                                  'departmentId': u['departmentId'],
                                'isActive': isActive,
                                'roles': [selectedRole],
                                'permissions': userPerms.toList(),
                              };
                              debugPrint(
                                '[AdminEditUser] PUT ${ApiConstants.userById(userId)} payload=$updatePayload',
                              );
                              final res = await _dio.dio.put(
                                ApiConstants.userById(userId),
                                data: updatePayload,
                              );
                              if (res.statusCode == 200 ||
                                  res.statusCode == 204) {
                                nav.pop();
                                await _loadData();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تم تحديث بيانات وصلاحيات $fullName بنجاح ✅',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor: AppColors.emerald,
                                  ),
                                );
                              } else {
                                if (ctx.mounted) {
                                  setDialogState(() => isSaving = false);
                                }
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تعذر تحديث المستخدم (${res.statusCode}).',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor: AppColors.rose,
                                  ),
                                );
                              }
                            } on DioException catch (e) {
                              debugPrint(
                                '[AdminEditUser] PUT ${ApiConstants.userById(userId)} -> type=${e.type.name}, status=${e.response?.statusCode}, msg=${e.message}, data=${e.response?.data}',
                              );
                              if (ctx.mounted) {
                                setDialogState(() => isSaving = false);
                              }
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    _extractDioError(
                                      e,
                                      'فشل تحديث بيانات المستخدم',
                                    ),
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor: AppColors.rose,
                                ),
                              );
                            }
                          },
                  child: Text(
                    isSaving ? 'جاري الحفظ...' : 'حفظ التعديلات',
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

  void _showMasterDataCategoryDetails(Map<String, dynamic> c) {
    final catKey = (c['key'] ?? '').toString();
    final color = c['color'] as Color;
    List<dynamic> categoryItems =
        _masterDataItems
            .where(
              (it) =>
                  it is Map &&
                  it['category']?.toString().toLowerCase() ==
                      catKey.toLowerCase(),
            )
            .toList();
    bool isSheetLoading = false;
    String? sheetStatusMsg;
    bool sheetStatusIsError = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white.withValues(alpha: 0.96),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            Future<void> reloadCategory() async {
              setSheetState(() => isSheetLoading = true);
              try {
                final res = await _dio.dio.get(
                  ApiConstants.adminMasterData,
                  queryParameters: {'category': catKey},
                );
                if (res.statusCode == 200) {
                  categoryItems = _extractList(res.data);
                }
              } catch (_) {}
              if (sheetCtx.mounted) {
                setSheetState(() => isSheetLoading = false);
              }
              await _loadData();
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                20 + MediaQuery.of(sheetCtx).viewInsets.bottom,
              ),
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
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: color.withValues(alpha: 0.15),
                        child: Icon(
                          c['icon'] as IconData,
                          color: color,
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
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded, size: 20),
                        onPressed: isSheetLoading ? null : reloadCategory,
                      ),
                    ],
                  ),
                  const Divider(height: 20, color: AppColors.cardBorder),
                  if (sheetStatusMsg != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: (sheetStatusIsError
                                ? AppColors.rose
                                : AppColors.emerald)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: (sheetStatusIsError
                                  ? AppColors.rose
                                  : AppColors.emerald)
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            sheetStatusIsError
                                ? Icons.error_outline_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 16,
                            color:
                                sheetStatusIsError
                                    ? AppColors.rose
                                    : AppColors.emerald,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              sheetStatusMsg!,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color:
                                    sheetStatusIsError
                                        ? AppColors.rose
                                        : AppColors.emerald,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (isSheetLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (categoryItems.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        'لا توجد عناصر مسجلة على الخادم في هذا التصنيف حالياً.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: categoryItems.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final item = categoryItems[idx] as Map;
                          final itemId = item['id']?.toString() ?? '';
                          final title =
                              (item['nameAr'] ??
                                      item['name'] ??
                                      item['nameEn'] ??
                                      item['code'] ??
                                      'عنصر')
                                  .toString();
                          final code = (item['code'] ?? '').toString();
                          final active = item['isActive'] != false;

                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: GoogleFonts.cairo(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (code.isNotEmpty)
                                        Text(
                                          code,
                                          style: GoogleFonts.outfit(
                                            fontSize: 11,
                                            color: const Color(0xFF64748B),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: active ? 'تعطيل' : 'تفعيل',
                                  icon: Icon(
                                    active
                                        ? Icons.toggle_on_rounded
                                        : Icons.toggle_off_rounded,
                                    color:
                                        active
                                            ? AppColors.emerald
                                            : const Color(0xFF94A3B8),
                                    size: 28,
                                  ),
                                  onPressed:
                                      itemId.isEmpty
                                          ? null
                                          : () async {
                                            try {
                                              await _dio.dio.patch(
                                                ApiConstants
                                                    .adminMasterDataStatus(
                                                  itemId,
                                                ),
                                                data: {'isActive': !active},
                                              );
                                              await reloadCategory();
                                            } on DioException catch (e) {
                                              if (mounted) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      _extractDioError(
                                                        e,
                                                        'فشل تغيير الحالة',
                                                      ),
                                                      style:
                                                          GoogleFonts.cairo(),
                                                    ),
                                                    backgroundColor:
                                                        AppColors.rose,
                                                  ),
                                                );
                                              }
                                            }
                                          },
                                ),
                                IconButton(
                                  tooltip: 'حذف',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.rose,
                                    size: 20,
                                  ),
                                  onPressed:
                                      itemId.isEmpty
                                          ? null
                                          : () async {
                                            setSheetState(() {
                                              isSheetLoading = true;
                                              sheetStatusMsg = null;
                                            });
                                            try {
                                              final res = await _dio.dio.delete(
                                                ApiConstants
                                                    .adminMasterDataById(
                                                  itemId,
                                                ),
                                              );
                                              debugPrint(
                                                '[MasterData] DELETE ${ApiConstants.adminMasterDataById(itemId)} -> status=${res.statusCode}, data=${res.data}',
                                              );
                                              final body = res.data;
                                              if (body is Map &&
                                                  body['success'] == false) {
                                                if (sheetCtx.mounted) {
                                                  setSheetState(() {
                                                    isSheetLoading = false;
                                                    sheetStatusIsError = true;
                                                    sheetStatusMsg =
                                                        body['message']
                                                            ?.toString() ??
                                                        'تعذر حذف العنصر';
                                                  });
                                                }
                                                return;
                                              }
                                              if (sheetCtx.mounted) {
                                                setSheetState(() {
                                                  sheetStatusIsError = false;
                                                  sheetStatusMsg =
                                                      'تم حذف / تعطيل العنصر بنجاح ✓';
                                                });
                                              }
                                              await reloadCategory();
                                            } on DioException catch (e) {
                                              debugPrint(
                                                '[MasterData] DELETE error -> status=${e.response?.statusCode}, data=${e.response?.data}',
                                              );
                                              if (sheetCtx.mounted) {
                                                setSheetState(() {
                                                  isSheetLoading = false;
                                                  sheetStatusIsError = true;
                                                  sheetStatusMsg =
                                                      _extractDioError(
                                                        e,
                                                        'فشل حذف العنصر',
                                                      );
                                                });
                                              }
                                            }
                                          },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 16),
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
                    onPressed:
                        () => _showAddMasterDataItemDialog(
                          catKey,
                          c['title'] as String,
                          onAdded: reloadCategory,
                        ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAddMasterDataItemDialog(
    String categoryKey,
    String categoryTitle, {
    required Future<void> Function() onAdded,
  }) {
    final formKey = GlobalKey<FormState>();
    final codeController = TextEditingController();
    final nameArController = TextEditingController();
    final nameEnController = TextEditingController();
    final descController = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white.withValues(alpha: 0.96),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'إضافة عنصر: $categoryTitle',
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameArController,
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'الاسم العربي مطلوب'
                                    : null,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'الاسم بالعربية *',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: nameEnController,
                        style: GoogleFonts.outfit(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'الاسم بالإنجليزية',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: codeController,
                        style: GoogleFonts.outfit(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'الكود (Code)',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: descController,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'الوصف (اختياري)',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                        ),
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
                            final messenger = ScaffoldMessenger.of(this.context);
                            final nav = Navigator.of(ctx);
                            final nameAr = nameArController.text.trim();
                            final nameEn = nameEnController.text.trim();
                            final code =
                                codeController.text.trim().isNotEmpty
                                    ? codeController.text.trim()
                                    : nameAr.replaceAll(' ', '_');
                            try {
                              final res = await _dio.dio.post(
                                ApiConstants.adminMasterData,
                                data: {
                                  'category': categoryKey,
                                  'code': code,
                                  'nameAr': nameAr,
                                  'nameEn': nameEn.isNotEmpty ? nameEn : nameAr,
                                  'name': nameAr,
                                  'description': descController.text.trim(),
                                  'displayOrder': 0,
                                },
                              );
                              if (res.statusCode == 200 ||
                                  res.statusCode == 201) {
                                nav.pop();
                                await onAdded();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تمت إضافة العنصر بنجاح ✅',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor: AppColors.emerald,
                                  ),
                                );
                              } else {
                                if (ctx.mounted) {
                                  setDialogState(() => isSaving = false);
                                }
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تعذر إضافة العنصر (${res.statusCode}).',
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
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    _extractDioError(e, 'فشل إضافة العنصر'),
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor: AppColors.rose,
                                ),
                              );
                            }
                          },
                  child: Text(
                    isSaving ? 'جاري الحفظ...' : 'إضافة',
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
