import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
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
  final DioClient _dio = DioClient();

  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _departments = [];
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
          actions: [
            IconButton(
              tooltip: 'تحديث',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadOrganizationData,
            ),
            const HelpAppBarAction(topicId: 'organization_overview'),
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
    if (_departments.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        children: [
          const SizedBox(height: 60),
          const Icon(
            Icons.account_tree_outlined,
            size: 56,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(height: 12),
          Text(
            'لا توجد أقسام مسجلة على الخادم حالياً.',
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

    final palette = [
      AppColors.primary,
      AppColors.secondary,
      AppColors.emerald,
      AppColors.purple,
      AppColors.teal,
      AppColors.rose,
    ];

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: _departments.length + 1,
      itemBuilder: (context, idx) {
        if (idx == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'شجرة الإدارات والأقسام (${_departments.length}):',
              style: GoogleFonts.cairo(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
          );
        }
        final d = _departments[idx - 1] as Map;
        final color = palette[(idx - 1) % palette.length];
        final name =
            (d['name'] ?? d['nameAr'] ?? d['title'] ?? 'قسم').toString();
        final lead =
            (d['managerName'] ?? d['leadName'] ?? d['headName'] ?? 'غير محدد')
                .toString();
        final count =
            (d['membersCount'] ?? d['memberCount'] ?? d['count'] ?? 0)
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
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Icon(Icons.corporate_fare_rounded, color: color, size: 20),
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
              ],
            ),
          ),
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
