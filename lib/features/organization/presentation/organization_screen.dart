import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../home/presentation/main_navigation_screen.dart';

class OrganizationScreen extends StatefulWidget {
  const OrganizationScreen({super.key});

  @override
  State<OrganizationScreen> createState() => _OrganizationScreenState();
}

class _OrganizationScreenState extends State<OrganizationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DioClient _dio = DioClient();

  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _departments = [];
  List<dynamic> _teams = [];
  List<dynamic> _raciItems = [];
  List<dynamic> _workloads = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadOrganizationData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      if (data['data'] is List) return data['data'] as List;
      if (data['items'] is List) return data['items'] as List;
    }
    return [];
  }

  Future<void> _loadOrganizationData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    int failures = 0;

    await Future.wait([
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.orgDepartmentsTree);
          var list = res.statusCode == 200 ? _extractList(res.data) : [];
          if (list.isEmpty) {
            final fallbackRes = await _dio.dio.get(ApiConstants.orgDepartments);
            if (fallbackRes.statusCode == 200) {
              list = _extractList(fallbackRes.data);
            }
          }
          _departments = list;
        } catch (_) {
          failures++;
        }
      }(),
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.orgTeams);
          if (res.statusCode == 200) {
            _teams = _extractList(res.data);
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.orgRaci);
          if (res.statusCode == 200) {
            _raciItems = _extractList(res.data);
          }
        } catch (_) {
          failures++;
        }
      }(),
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.orgWorkloadUsers);
          var list = res.statusCode == 200 ? _extractList(res.data) : [];
          if (list.isEmpty) {
            final teamsRes = await _dio.dio.get(ApiConstants.orgWorkloadTeams);
            if (teamsRes.statusCode == 200) {
              list = _extractList(teamsRes.data);
            }
          }
          _workloads = list;
        } catch (_) {
          failures++;
        }
      }(),
    ]);

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (failures == 3) {
          _errorMessage = 'تعذر تحميل بيانات الهيكل التنظيمي من الخادم.';
        }
      });
    }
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
            'الهيكل التنظيمي و RACI',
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
                tooltip: 'تحديث',
                onPressed: _loadOrganizationData,
              ),
            ),
            const SizedBox(width: 8),
            const HelpAppBarAction(topicId: 'organization_overview'),
            const SizedBox(width: 10),
          ],
          bottom: MtiPillTabBar(
            controller: _tabController,
            items: const [
              MtiPillTabItem(
                icon: Icons.account_tree_outlined,
                label: 'الهيكل الإداري',
              ),
              MtiPillTabItem(
                icon: Icons.grid_view_rounded,
                label: 'مصفوفة RACI',
              ),
              MtiPillTabItem(
                icon: Icons.groups_outlined,
                label: 'ضغط فرق العمل',
              ),
            ],
          ),
        ),
        body: CorporateGlassBackground(
          child:
              _isLoading
                  ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.royalBlue,
                    ),
                  )
                  : _errorMessage != null
                  ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            size: 52,
                            color: AppColors.rose,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.cairo(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: _loadOrganizationData,
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(
                              'إعادة المحاولة',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.royalBlue,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  : TabBarView(
                    controller: _tabController,
                    children: [
                      RefreshIndicator(
                        color: AppColors.royalBlue,
                        backgroundColor: Colors.white,
                        onRefresh: _loadOrganizationData,
                        child: _buildDepartmentsTab(),
                      ),
                      RefreshIndicator(
                        color: AppColors.royalBlue,
                        backgroundColor: Colors.white,
                        onRefresh: _loadOrganizationData,
                        child: _buildRaciTab(),
                      ),
                      RefreshIndicator(
                        color: AppColors.royalBlue,
                        backgroundColor: Colors.white,
                        onRefresh: _loadOrganizationData,
                        child: _buildWorkloadTab(),
                      ),
                    ],
                  ),
        ),
      ),
    );
  }

  Widget _buildDepartmentsTab() {
    final user = context.watch<AuthCubit>().currentUser;
    final canManage =
        user != null &&
        (user.isAdmin ||
            user.isHR ||
            user.hasPermission('Organization.Manage'));

    final palette = [
      AppColors.primary,
      AppColors.secondary,
      AppColors.emerald,
      AppColors.purple,
      AppColors.teal,
      AppColors.rose,
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (canManage) ...[
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.add_business_rounded, size: 17),
                  label: Text(
                    'قسم جديد',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: _showCreateDepartmentDialog,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.emerald,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.group_add_rounded, size: 17),
                  label: Text(
                    'فريق جديد',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed:
                      _departments.isEmpty ? null : _showCreateTeamDialog,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        Text(
          'شجرة الإدارات والأقسام (${_departments.length}):',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 10),
        if (_departments.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Column(
              children: [
                const Icon(
                  Icons.account_tree_outlined,
                  size: 48,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(height: 8),
                Text(
                  'لا توجد أقسام مسجلة على الخادم حالياً.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          )
        else
          ...List.generate(_departments.length, (idx) {
            final d = _departments[idx] as Map;
            final deptId = d['id']?.toString() ?? '';
            final color = palette[idx % palette.length];
            final name =
                (d['name'] ?? d['nameAr'] ?? d['title'] ?? 'قسم').toString();
            final lead =
                (d['managerName'] ??
                        d['leadName'] ??
                        d['headName'] ??
                        'غير محدد')
                    .toString();
            final count =
                (d['membersCount'] ?? d['memberCount'] ?? d['count'] ?? 0)
                    .toString();

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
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
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap:
                      deptId.isEmpty
                          ? null
                          : () => _showOrgMembersSheet(
                            entityId: deptId,
                            title: name,
                            isTeam: false,
                            canManage: canManage,
                          ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: color.withValues(alpha: 0.15),
                          child: Icon(
                            Icons.corporate_fare_rounded,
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
                                name,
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
                                'المسؤول: $lead • الأعضاء: $count',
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
                        if (canManage && deptId.isNotEmpty) ...[
                          IconButton(
                            tooltip: 'تسكين / أعضاء القسم',
                            icon: const Icon(
                              Icons.people_outline_rounded,
                              size: 20,
                              color: AppColors.royalBlue,
                            ),
                            onPressed:
                                () => _showOrgMembersSheet(
                                  entityId: deptId,
                                  title: name,
                                  isTeam: false,
                                  canManage: canManage,
                                ),
                          ),
                          if (user.canDelete)
                            IconButton(
                              tooltip: 'حذف القسم',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: AppColors.rose,
                              ),
                              onPressed:
                                  () => _confirmDeleteOrgEntity(
                                    endpoint:
                                        '${ApiConstants.orgDepartments}/$deptId',
                                    title: 'حذف القسم "$name"',
                                  ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        Text(
          'الفرق التشغيلية التابعة للأقسام (${_teams.length}):',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 10),
        if (_teams.isEmpty)
          Text(
            'لا توجد فرق مسجلة حالياً.',
            style: GoogleFonts.cairo(
              fontSize: 12,
              color: const Color(0xFF64748B),
            ),
          )
        else
          ...List.generate(_teams.length, (idx) {
            final t = _teams[idx] as Map;
            final teamId = t['id']?.toString() ?? '';
            final name = t['name']?.toString() ?? 'فريق';
            final deptName = t['departmentName']?.toString() ?? 'بدون قسم';
            final count = (t['membersCount'] as num?)?.toInt() ?? 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap:
                      teamId.isEmpty
                          ? null
                          : () => _showOrgMembersSheet(
                            entityId: teamId,
                            title: '$deptName - $name',
                            isTeam: true,
                            canManage: canManage,
                          ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.emerald.withValues(
                            alpha: 0.14,
                          ),
                          child: const Icon(
                            Icons.groups_rounded,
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
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                'القسم: $deptName • الأعضاء: $count',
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
                        if (canManage && teamId.isNotEmpty) ...[
                          IconButton(
                            tooltip: 'تسكين / أعضاء الفريق',
                            icon: const Icon(
                              Icons.person_add_alt_1_outlined,
                              size: 20,
                              color: AppColors.emerald,
                            ),
                            onPressed:
                                () => _showOrgMembersSheet(
                                  entityId: teamId,
                                  title: '$deptName - $name',
                                  isTeam: true,
                                  canManage: canManage,
                                ),
                          ),
                          if (user.canDelete)
                            IconButton(
                              tooltip: 'حذف الفريق',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: AppColors.rose,
                              ),
                              onPressed:
                                  () => _confirmDeleteOrgEntity(
                                    endpoint: '${ApiConstants.orgTeams}/$teamId',
                                    title: 'حذف الفريق "$name"',
                                  ),
                            ),
                        ],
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

  String _parseDioError(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map) {
      final msg = data['message']?.toString() ?? data['title']?.toString();
      if (msg != null && msg.isNotEmpty) return msg;
    } else if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }
    return '$fallback (${e.response?.statusCode ?? e.type.name})';
  }

  Future<void> _confirmDeleteOrgEntity({
    required String endpoint,
    required String title,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            title: Text(title, style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold)),
            content: Text(
              'هل أنت متأكد من الحذف؟',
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
    try {
      await _dio.dio.delete(endpoint);
      await _loadOrganizationData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم الحذف بنجاح ✓', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _parseDioError(e, 'تعذر الحذف'),
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    }
  }

  Future<void> _showCreateDepartmentDialog() async {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool saving = false;

    await showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setModalState) => AlertDialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  title: Text(
                    'إنشاء قسم جديد',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  content: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nameCtrl,
                          validator:
                              (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'اسم القسم مطلوب'
                                      : null,
                          decoration: InputDecoration(
                            labelText: 'اسم القسم *',
                            hintText: 'مثال: قسم التركيبات / Software',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: codeCtrl,
                          decoration: InputDecoration(
                            labelText: 'الكود (اختياري)',
                            hintText: 'DEPT-01',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: descCtrl,
                          decoration: InputDecoration(
                            labelText: 'الوصف (اختياري)',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: saving ? null : () => Navigator.pop(ctx),
                      child: Text('إلغاء', style: GoogleFonts.cairo()),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.royalBlue,
                        foregroundColor: Colors.white,
                      ),
                      onPressed:
                          saving
                              ? null
                              : () async {
                                if (!formKey.currentState!.validate()) return;
                                setModalState(() => saving = true);
                                final name = nameCtrl.text.trim();
                                final code =
                                    codeCtrl.text.trim().isNotEmpty
                                        ? codeCtrl.text.trim()
                                        : 'DEPT-${DateTime.now().millisecondsSinceEpoch % 10000}';
                                try {
                                  await _dio.dio.post(
                                    ApiConstants.orgDepartments,
                                    data: {
                                      'code': code,
                                      'name': name,
                                      'nameAr': name,
                                      'nameEn': name,
                                      if (descCtrl.text.trim().isNotEmpty)
                                        'description': descCtrl.text.trim(),
                                    },
                                  );
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  await _loadOrganizationData();
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم إنشاء القسم بنجاح ✓',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                  }
                                } on DioException catch (e) {
                                  if (ctx.mounted) {
                                    setModalState(() => saving = false);
                                  }
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          _parseDioError(e, 'فشل إنشاء القسم'),
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.rose,
                                      ),
                                    );
                                  }
                                }
                              },
                      child: Text(
                        saving ? 'جاري الحفظ...' : 'إنشاء',
                        style: GoogleFonts.cairo(),
                      ),
                    ),
                  ],
                ),
          ),
    );
  }

  Future<void> _showCreateTeamDialog() async {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String? selectedDeptId =
        _departments.isNotEmpty
            ? (_departments.first as Map)['id']?.toString()
            : null;
    bool saving = false;

    await showDialog(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setModalState) => AlertDialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  title: Text(
                    'إنشاء فريق جديد',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  content: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DropdownButtonFormField<String>(
                          value: selectedDeptId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'القسم التابع له *',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                          ),
                          items:
                              _departments.map((d) {
                                final m = d as Map;
                                return DropdownMenuItem<String>(
                                  value: m['id']?.toString() ?? '',
                                  child: Text(
                                    (m['name'] ?? m['nameAr'] ?? 'قسم')
                                        .toString(),
                                    style: GoogleFonts.cairo(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                          onChanged:
                              (v) => setModalState(() => selectedDeptId = v),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: nameCtrl,
                          validator:
                              (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'اسم الفريق مطلوب'
                                      : null,
                          decoration: InputDecoration(
                            labelText: 'اسم الفريق *',
                            hintText: 'مثال: فريق كاميرات المراقبة',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: codeCtrl,
                          decoration: InputDecoration(
                            labelText: 'الكود (اختياري)',
                            hintText: 'TEAM-01',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: descCtrl,
                          decoration: InputDecoration(
                            labelText: 'الوصف (اختياري)',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: saving ? null : () => Navigator.pop(ctx),
                      child: Text('إلغاء', style: GoogleFonts.cairo()),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emerald,
                        foregroundColor: Colors.white,
                      ),
                      onPressed:
                          saving || selectedDeptId == null
                              ? null
                              : () async {
                                if (!formKey.currentState!.validate()) return;
                                setModalState(() => saving = true);
                                final name = nameCtrl.text.trim();
                                final code =
                                    codeCtrl.text.trim().isNotEmpty
                                        ? codeCtrl.text.trim()
                                        : 'TM-${DateTime.now().millisecondsSinceEpoch % 10000}';
                                try {
                                  await _dio.dio.post(
                                    ApiConstants.orgTeams,
                                    data: {
                                      'departmentId': selectedDeptId,
                                      'code': code,
                                      'name': name,
                                      if (descCtrl.text.trim().isNotEmpty)
                                        'description': descCtrl.text.trim(),
                                    },
                                  );
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  await _loadOrganizationData();
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم إنشاء الفريق بنجاح ✓',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                  }
                                } on DioException catch (e) {
                                  if (ctx.mounted) {
                                    setModalState(() => saving = false);
                                  }
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          _parseDioError(e, 'فشل إنشاء الفريق'),
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.rose,
                                      ),
                                    );
                                  }
                                }
                              },
                      child: Text(
                        saving ? 'جاري الحفظ...' : 'إنشاء',
                        style: GoogleFonts.cairo(),
                      ),
                    ),
                  ],
                ),
          ),
    );
  }

  Future<void> _showOrgMembersSheet({
    required String entityId,
    required String title,
    required bool isTeam,
    required bool canManage,
  }) async {
    final membersUrl =
        isTeam
            ? '${ApiConstants.orgTeams}/$entityId/members'
            : '${ApiConstants.orgDepartments}/$entityId/members';
    List<dynamic> members = [];
    List<Map<String, String>> allUsers = [];
    bool loading = true;
    bool initialized = false;
    String? statusMsg;
    bool statusIsError = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            Future<void> loadSheet() async {
              setSheetState(() => loading = true);
              try {
                final res = await _dio.dio.get(membersUrl);
                if (res.statusCode == 200) {
                  members = _extractList(res.data);
                }
              } catch (_) {}
              if (canManage && allUsers.isEmpty) {
                try {
                  final uRes = await _dio.dio.get(ApiConstants.users);
                  if (uRes.statusCode == 200) {
                    final raw = _extractList(uRes.data);
                    final seen = <String>{};
                    final parsed = <Map<String, String>>[];
                    for (final u in raw) {
                      if (u is! Map) continue;
                      final id = (u['id'] ?? u['userId'])?.toString() ?? '';
                      if (id.isEmpty || !seen.add(id)) continue;
                      final name =
                          (u['fullName'] ?? u['name'] ?? u['userName'])
                              ?.toString() ??
                          'مستخدم';
                      parsed.add({'id': id, 'name': name});
                    }
                    allUsers = parsed;
                  }
                } catch (_) {}
              }
              if (sheetCtx.mounted) {
                setSheetState(() => loading = false);
              }
            }

            if (!initialized) {
              initialized = true;
              Future(loadSheet);
            }

            final existingUserIds =
                members.map((m) => (m as Map)['userId']?.toString() ?? '').toSet();
            final availableUsers =
                allUsers
                    .where((u) => !existingUserIds.contains(u['id']))
                    .toList();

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
                  Row(
                    children: [
                      Icon(
                        isTeam
                            ? Icons.groups_rounded
                            : Icons.corporate_fare_rounded,
                        color: AppColors.royalBlue,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'أعضاء: $title (${members.length})',
                          style: GoogleFonts.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  if (statusMsg != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: (statusIsError
                                ? AppColors.rose
                                : AppColors.emerald)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        statusMsg!,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color:
                              statusIsError
                                  ? AppColors.rose
                                  : AppColors.emerald,
                        ),
                      ),
                    ),
                  ],
                  const Divider(height: 18),
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (members.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'لا يوجد أعضاء مسكنون هنا بعد.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 260),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: members.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (_, i) {
                          final m = members[i] as Map;
                          final memberId = m['id']?.toString() ?? '';
                          final name = m['userName']?.toString() ?? 'عضو';
                          final role =
                              (m['departmentRole'] ?? m['teamRole'] ?? '')
                                  .toString();
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: AppColors.royalBlue.withValues(
                                alpha: 0.12,
                              ),
                              child: const Icon(
                                Icons.person_rounded,
                                size: 16,
                                color: AppColors.royalBlue,
                              ),
                            ),
                            title: Text(
                              name,
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle:
                                role.isNotEmpty
                                    ? Text(
                                      role,
                                      style: GoogleFonts.cairo(fontSize: 11),
                                    )
                                    : null,
                            trailing:
                                canManage && memberId.isNotEmpty
                                    ? IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: AppColors.rose,
                                      ),
                                      onPressed: () async {
                                        try {
                                          await _dio.dio.delete(
                                            '$membersUrl/$memberId',
                                          );
                                          if (sheetCtx.mounted) {
                                            setSheetState(() {
                                              statusIsError = false;
                                              statusMsg = 'تمت إزالة العضو ✓';
                                            });
                                          }
                                          await loadSheet();
                                          await _loadOrganizationData();
                                        } on DioException catch (e) {
                                          if (sheetCtx.mounted) {
                                            setSheetState(() {
                                              statusIsError = true;
                                              statusMsg = _parseDioError(
                                                e,
                                                'تعذر إزالة العضو',
                                              );
                                            });
                                          }
                                        }
                                      },
                                    )
                                    : null,
                          );
                        },
                      ),
                    ),
                  if (canManage && availableUsers.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.royalBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                      label: Text(
                        'تسكين موظف جديد',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onPressed: () async {
                        String? pickedUserId = availableUsers.first['id'];
                        String selectedRole = 'Member';
                        final customRoleCtrl = TextEditingController();
                        final roleOptions =
                            isTeam
                                ? const [
                                  ('Lead', 'قائد الفريق (Lead)'),
                                  ('Supervisor', 'مشرف (Supervisor)'),
                                  ('Coordinator', 'منسق (Coordinator)'),
                                  ('Member', 'عضو (Member)'),
                                  ('Other', 'أخرى (Other)'),
                                ]
                                : const [
                                  ('Manager', 'مدير القسم (Manager)'),
                                  ('Supervisor', 'مشرف (Supervisor)'),
                                  ('Coordinator', 'منسق (Coordinator)'),
                                  ('Member', 'عضو (Member)'),
                                  ('Other', 'أخرى (Other)'),
                                ];
                        final ok = await showDialog<bool>(
                          context: sheetCtx,
                          builder:
                              (dCtx) => StatefulBuilder(
                                builder:
                                    (dCtx, setDState) => AlertDialog(
                                      backgroundColor: Colors.white,
                                      title: Text(
                                        'تسكين موظف في $title',
                                        style: GoogleFonts.cairo(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      content: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          DropdownButtonFormField<String>(
                                            value: pickedUserId,
                                            isExpanded: true,
                                            decoration: InputDecoration(
                                              labelText: 'اختر الموظف',
                                              labelStyle: GoogleFonts.cairo(
                                                fontSize: 12,
                                              ),
                                            ),
                                            items:
                                                availableUsers
                                                    .map(
                                                      (u) => DropdownMenuItem(
                                                        value: u['id'],
                                                        child: Text(
                                                          u['name']!,
                                                          style:
                                                              GoogleFonts.cairo(
                                                                fontSize: 12,
                                                              ),
                                                        ),
                                                      ),
                                                    )
                                                    .toList(),
                                            onChanged:
                                                (v) => setDState(
                                                  () => pickedUserId = v,
                                                ),
                                          ),
                                          const SizedBox(height: 10),
                                          DropdownButtonFormField<String>(
                                            value: selectedRole,
                                            isExpanded: true,
                                            decoration: InputDecoration(
                                              labelText: 'الدور',
                                              labelStyle: GoogleFonts.cairo(
                                                fontSize: 12,
                                              ),
                                            ),
                                            items:
                                                roleOptions
                                                    .map(
                                                      (r) => DropdownMenuItem(
                                                        value: r.$1,
                                                        child: Text(
                                                          r.$2,
                                                          style:
                                                              GoogleFonts.cairo(
                                                                fontSize: 12,
                                                              ),
                                                        ),
                                                      ),
                                                    )
                                                    .toList(),
                                            onChanged: (v) {
                                              if (v != null) {
                                                setDState(
                                                  () => selectedRole = v,
                                                );
                                              }
                                            },
                                          ),
                                          if (selectedRole == 'Other') ...[
                                            const SizedBox(height: 10),
                                            TextField(
                                              controller: customRoleCtrl,
                                              decoration: InputDecoration(
                                                labelText: 'اكتب الدور المخصص',
                                                hintText:
                                                    'مثال: مهندس دعم / استشاري',
                                                labelStyle: GoogleFonts.cairo(
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed:
                                              () => Navigator.pop(dCtx, false),
                                          child: Text(
                                            'إلغاء',
                                            style: GoogleFonts.cairo(),
                                          ),
                                        ),
                                        ElevatedButton(
                                          onPressed:
                                              () => Navigator.pop(dCtx, true),
                                          child: Text(
                                            'تسكين',
                                            style: GoogleFonts.cairo(),
                                          ),
                                        ),
                                      ],
                                    ),
                              ),
                        );
                        if (ok == true && pickedUserId != null) {
                          final finalRole =
                              selectedRole == 'Other'
                                  ? (customRoleCtrl.text.trim().isNotEmpty
                                      ? customRoleCtrl.text.trim()
                                      : 'Member')
                                  : selectedRole;
                          try {
                            await _dio.dio.post(
                              membersUrl,
                              data:
                                  isTeam
                                      ? {
                                        'userId': pickedUserId,
                                        'teamRole': finalRole,
                                        'isPrimaryTeam': true,
                                      }
                                      : {
                                        'userId': pickedUserId,
                                        'departmentRole': finalRole,
                                        'isPrimary': true,
                                      },
                            );
                            if (sheetCtx.mounted) {
                              setSheetState(() {
                                statusIsError = false;
                                statusMsg = 'تم تسكين الموظف بنجاح ✓';
                              });
                            }
                            await loadSheet();
                            await _loadOrganizationData();
                          } on DioException catch (e) {
                            if (sheetCtx.mounted) {
                              setSheetState(() {
                                statusIsError = true;
                                statusMsg = _parseDioError(
                                  e,
                                  'فشل تسكين الموظف',
                                );
                              });
                            }
                          }
                        }
                      },
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRaciTab() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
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
          'مصفوفة الصلاحيات والمسؤوليات (${_raciItems.length}):',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        if (_raciItems.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                const Icon(
                  Icons.grid_view_rounded,
                  size: 48,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(height: 10),
                Text(
                  'لا توجد بنود RACI مسجلة على الخادم حالياً.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF475569),
                  ),
                ),
              ],
            ),
          )
        else
          ..._raciItems.map((raw) {
            final raci = raw as Map;
            final process =
                (raci['processName'] ??
                        raci['process'] ??
                        raci['resourceName'] ??
                        raci['title'] ??
                        'إجراء')
                    .toString();
            final rVal =
                (raci['responsibleName'] ?? raci['r'] ?? '—').toString();
            final aVal =
                (raci['accountableName'] ?? raci['a'] ?? '—').toString();
            final cVal =
                (raci['consultedName'] ?? raci['c'] ?? '—').toString();
            final iVal =
                (raci['informedName'] ?? raci['i'] ?? '—').toString();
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
                    Text(
                      process,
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
                            rVal,
                            AppColors.royalBlue,
                          ),
                        ),
                        Expanded(
                          child: _buildRaciRolePill(
                            'A',
                            aVal,
                            AppColors.rose,
                          ),
                        ),
                        Expanded(
                          child: _buildRaciRolePill(
                            'C',
                            cVal,
                            AppColors.secondary,
                          ),
                        ),
                        Expanded(
                          child: _buildRaciRolePill(
                            'I',
                            iVal,
                            AppColors.emerald,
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
    if (_workloads.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        children: [
          const SizedBox(height: 60),
          const Icon(
            Icons.groups_outlined,
            size: 56,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(height: 12),
          Text(
            'لا توجد بيانات أحمال مسجلة على الخادم حالياً.',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF475569),
            ),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'متابعة حجم العمل وتوزيع المهام (${_workloads.length}):',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        ..._workloads.map((raw) {
          final wl = raw as Map;
          final name =
              (wl['userName'] ??
                      wl['fullName'] ??
                      wl['teamName'] ??
                      wl['name'] ??
                      'عضو / فريق')
                  .toString();
          final tasks =
              int.tryParse(
                (wl['activeTasksCount'] ??
                        wl['tasksCount'] ??
                        wl['openTasks'] ??
                        0)
                    .toString(),
              ) ??
              0;
          final rawLoad =
              double.tryParse(
                (wl['loadPercentage'] ?? wl['load'] ?? (tasks / 10.0))
                    .toString(),
              ) ??
              0.0;
          final load =
              (rawLoad > 1.0 ? rawLoad / 100.0 : rawLoad).clamp(0.0, 1.0);
          final isHigh = load > 0.8;
          final statusText =
              isHigh
                  ? 'ضغط عمل مرتفع'
                  : (load > 0.5 ? 'حجم عمل متوازن' : 'حجم عمل منخفض');
          final subtitle =
              (wl['departmentName'] ?? wl['siteName'] ?? 'القسم الهندسي')
                  .toString();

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
                          name,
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
                          statusText,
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
                    '$subtitle | المهام النشطة: $tasks',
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
