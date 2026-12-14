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

  // RACI Matrix State (requires resourceType + resourceId per backend API)
  String _raciResourceType = 'Project'; // 'Project' | 'Site'
  List<Map<String, dynamic>> _raciProjects = [];
  List<Map<String, dynamic>> _raciSites = [];
  String? _selectedRaciResourceId;
  Map<String, dynamic>? _raciMatrix;
  bool _isLoadingRaci = false;
  String? _raciError;
  List<Map<String, dynamic>> _availableUsers = [];

  // Workload State (Users | Teams | Projects)
  String _workloadMode = 'users'; // 'users' | 'teams' | 'projects'
  List<dynamic> _userWorkloads = [];
  List<dynamic> _teamWorkloads = [];
  List<dynamic> _projectWorkloads = [];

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
      if (data['data'] is Map && data['data']['items'] is List) {
        return data['data']['items'] as List;
      }
    }
    return [];
  }

  Map<String, dynamic>? _extractMap(dynamic data) {
    if (data is Map) {
      if (data['data'] is Map) {
        return Map<String, dynamic>.from(data['data'] as Map);
      }
      return Map<String, dynamic>.from(data);
    }
    return null;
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
          final res = await _dio.dio.get(ApiConstants.projects);
          if (res.statusCode == 200) {
            _raciProjects =
                _extractList(res.data)
                    .whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList();
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.sites);
          if (res.statusCode == 200) {
            _raciSites =
                _extractList(res.data)
                    .whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList();
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.orgWorkloadUsers);
          if (res.statusCode == 200) {
            _userWorkloads = _extractList(res.data);
          }
        } catch (_) {
          failures++;
        }
      }(),
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.orgWorkloadTeams);
          if (res.statusCode == 200) {
            _teamWorkloads = _extractList(res.data);
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final res = await _dio.dio.get(ApiConstants.orgWorkloadProjects);
          if (res.statusCode == 200) {
            _projectWorkloads = _extractList(res.data);
          }
        } catch (_) {}
      }(),
    ]);

    // Ensure a valid RACI resource is selected
    final activeList =
        _raciResourceType == 'Project' ? _raciProjects : _raciSites;
    if (activeList.isNotEmpty) {
      final stillExists = activeList.any(
        (e) => e['id']?.toString() == _selectedRaciResourceId,
      );
      if (!stillExists) {
        _selectedRaciResourceId = activeList.first['id']?.toString();
      }
    } else if (_raciResourceType == 'Project' && _raciSites.isNotEmpty) {
      _raciResourceType = 'Site';
      _selectedRaciResourceId = _raciSites.first['id']?.toString();
    } else {
      _selectedRaciResourceId = null;
      _raciMatrix = null;
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (failures >= 2 &&
            _departments.isEmpty &&
            _userWorkloads.isEmpty &&
            _teamWorkloads.isEmpty) {
          _errorMessage = 'تعذر تحميل بيانات الهيكل التنظيمي من الخادم.';
        }
      });
    }

    if (_selectedRaciResourceId != null) {
      await _loadRaciMatrix();
    }
  }

  Future<void> _loadRaciMatrix() async {
    final resourceId = _selectedRaciResourceId;
    if (resourceId == null || resourceId.isEmpty) {
      if (mounted) {
        setState(() {
          _raciMatrix = null;
          _isLoadingRaci = false;
          _raciError = null;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isLoadingRaci = true;
        _raciError = null;
      });
    }

    try {
      final res = await _dio.dio.get(
        '${ApiConstants.orgRaci}/$_raciResourceType/$resourceId',
      );
      if (res.statusCode == 200) {
        final matrix = _extractMap(res.data);
        if (mounted) {
          setState(() {
            _raciMatrix = matrix;
            _isLoadingRaci = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _raciError = 'تعذر تحميل مصفوفة RACI لهذا النطاق.';
            _isLoadingRaci = false;
          });
        }
      }
    } on DioException catch (e) {
      String msg = 'تعذر تحميل مصفوفة RACI.';
      if (e.response?.statusCode == 403) {
        msg = 'ليس لديك صلاحية عرض مصفوفة RACI لهذا المشروع أو الموقع.';
      } else if (e.response?.data is Map &&
          e.response?.data['message'] != null) {
        msg = e.response!.data['message'].toString();
      }
      if (mounted) {
        setState(() {
          _raciError = msg;
          _isLoadingRaci = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _raciError = 'حدث خطأ غير متوقع أثناء تحميل مصفوفة RACI.';
          _isLoadingRaci = false;
        });
      }
    }
  }

  Future<void> _ensureUsersLoaded() async {
    if (_availableUsers.isNotEmpty) return;
    try {
      final res = await _dio.dio.get(ApiConstants.users);
      if (res.statusCode == 200) {
        _availableUsers =
            _extractList(res.data)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
      }
    } catch (_) {
      // Fallback to workload users list if /api/Users is restricted
      if (_userWorkloads.isNotEmpty) {
        _availableUsers =
            _userWorkloads
                .whereType<Map>()
                .map(
                  (e) => {
                    'id': e['userId'],
                    'fullName': e['userName'],
                    'email': e['userEmail'],
                  },
                )
                .toList();
      }
    }
  }

  Future<void> _removeRaciResponsibility(String id, String assigneeName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Text(
              'إنهاء المسؤولية',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            content: Text(
              'هل تريد إنهاء مسؤولية "$assigneeName" من مصفوفة RACI؟ (سيتم حفظها في السجل التاريخي)',
              style: GoogleFonts.cairo(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(
                  'إلغاء',
                  style: GoogleFonts.cairo(color: AppColors.textSecondary),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'إنهاء',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
    );
    if (confirm != true || !mounted) return;

    try {
      await _dio.dio.delete('${ApiConstants.orgRaci}/$id');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم إنهاء المسؤولية وحفظ السجل التاريخي',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
      await _loadRaciMatrix();
    } on DioException catch (e) {
      String msg = 'تعذر إنهاء المسؤولية.';
      if (e.response?.statusCode == 403) {
        msg = 'هذه العملية متاحة للمدير العام أو مدير المشروع المعني فقط.';
      } else if (e.response?.data is Map &&
          e.response?.data['message'] != null) {
        msg = e.response!.data['message'].toString();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg,
            style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.accent,
        ),
      );
    }
  }

  Future<void> _showAssignRaciSheet() async {
    if (_selectedRaciResourceId == null) return;
    await _ensureUsersLoaded();
    if (!mounted) return;

    String targetMode = 'user'; // 'user' | 'team'
    String? selectedUserId =
        _availableUsers.isNotEmpty
            ? _availableUsers.first['id']?.toString()
            : null;
    String? selectedTeamId =
        _teams.isNotEmpty && _teams.first is Map
            ? (_teams.first as Map)['id']?.toString()
            : null;
    String responsibilityType = 'Responsible';
    final notesController = TextEditingController();
    bool isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(18, 16, 18, 18 + bottomInset),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'إسناد مسؤولية RACI جديدة',
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Target mode: User vs Team
                    Row(
                      children: [
                        Expanded(
                          child: _buildSelectorChip(
                            label: 'موظف',
                            icon: Icons.person_outline_rounded,
                            selected: targetMode == 'user',
                            onTap: () => setSheetState(() => targetMode = 'user'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildSelectorChip(
                            label: 'فريق عمل',
                            icon: Icons.groups_outlined,
                            selected: targetMode == 'team',
                            onTap:
                                () => setSheetState(() {
                                  targetMode = 'team';
                                  if (responsibilityType == 'Accountable') {
                                    responsibilityType = 'Responsible';
                                  }
                                }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (targetMode == 'user')
                      DropdownButtonFormField<String>(
                        value: selectedUserId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'اختر الموظف',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        items:
                            _availableUsers.map((u) {
                              final id = u['id']?.toString() ?? '';
                              final name =
                                  (u['fullName'] ??
                                          u['userName'] ??
                                          u['email'] ??
                                          'موظف')
                                      .toString();
                              return DropdownMenuItem<String>(
                                value: id,
                                child: Text(
                                  name,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(fontSize: 13),
                                ),
                              );
                            }).toList(),
                        onChanged:
                            (v) => setSheetState(() => selectedUserId = v),
                      )
                    else
                      DropdownButtonFormField<String>(
                        value: selectedTeamId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'اختر الفريق',
                          labelStyle: GoogleFonts.cairo(fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        items:
                            _teams.whereType<Map>().map((t) {
                              final id = t['id']?.toString() ?? '';
                              final name = (t['name'] ?? 'فريق').toString();
                              return DropdownMenuItem<String>(
                                value: id,
                                child: Text(
                                  name,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(fontSize: 13),
                                ),
                              );
                            }).toList(),
                        onChanged:
                            (v) => setSheetState(() => selectedTeamId = v),
                      ),
                    const SizedBox(height: 14),
                    Text(
                      'نوع المسؤولية (RACI):',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildRaciChoiceChip(
                          code: 'R',
                          label: 'مسؤول مباشر',
                          value: 'Responsible',
                          selected: responsibilityType == 'Responsible',
                          color: AppColors.primary,
                          onTap:
                              () => setSheetState(
                                () => responsibilityType = 'Responsible',
                              ),
                        ),
                        if (targetMode == 'user')
                          _buildRaciChoiceChip(
                            code: 'A',
                            label: 'معتمد نهائي',
                            value: 'Accountable',
                            selected: responsibilityType == 'Accountable',
                            color: AppColors.accent,
                            onTap:
                                () => setSheetState(
                                  () => responsibilityType = 'Accountable',
                                ),
                          ),
                        _buildRaciChoiceChip(
                          code: 'C',
                          label: 'مستشار فني',
                          value: 'Consulted',
                          selected: responsibilityType == 'Consulted',
                          color: AppColors.amber,
                          onTap:
                              () => setSheetState(
                                () => responsibilityType = 'Consulted',
                              ),
                        ),
                        _buildRaciChoiceChip(
                          code: 'I',
                          label: 'مطّلع إدارياً',
                          value: 'Informed',
                          selected: responsibilityType == 'Informed',
                          color: AppColors.emerald,
                          onTap:
                              () => setSheetState(
                                () => responsibilityType = 'Informed',
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: notesController,
                      maxLines: 2,
                      maxLength: 500,
                      decoration: InputDecoration(
                        labelText: 'ملاحظات (اختياري)',
                        labelStyle: GoogleFonts.cairo(fontSize: 13),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed:
                            isSaving
                                ? null
                                : () async {
                                  final userId =
                                      targetMode == 'user'
                                          ? selectedUserId
                                          : null;
                                  final teamId =
                                      targetMode == 'team'
                                          ? selectedTeamId
                                          : null;
                                  if (userId == null && teamId == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'اختر موظفاً أو فريقاً أولاً.',
                                          style: GoogleFonts.cairo(),
                                        ),
                                        backgroundColor: AppColors.amber,
                                      ),
                                    );
                                    return;
                                  }
                                  setSheetState(() => isSaving = true);
                                  try {
                                    await _dio.dio.post(
                                      ApiConstants.orgRaci,
                                      data: {
                                        'resourceType': _raciResourceType,
                                        'resourceId': _selectedRaciResourceId,
                                        'userId': userId,
                                        'teamId': teamId,
                                        'responsibilityType':
                                            responsibilityType,
                                        'notes':
                                            notesController.text.trim().isEmpty
                                                ? null
                                                : notesController.text.trim(),
                                      },
                                    );
                                    if (!ctx.mounted) return;
                                    Navigator.pop(ctx);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم إسناد المسؤولية بنجاح',
                                          style: GoogleFonts.cairo(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        backgroundColor: AppColors.emerald,
                                      ),
                                    );
                                    await _loadRaciMatrix();
                                  } on DioException catch (e) {
                                    setSheetState(() => isSaving = false);
                                    String msg = 'تعذر إسناد المسؤولية.';
                                    if (e.response?.statusCode == 403) {
                                      msg =
                                          'إسناد مسؤولية RACI متاح للمدير العام أو مدير هذا المشروع فقط.';
                                    } else if (e.response?.data is Map &&
                                        e.response?.data['message'] != null) {
                                      msg =
                                          e.response!.data['message']
                                              .toString();
                                    }
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          msg,
                                          style: GoogleFonts.cairo(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        backgroundColor: AppColors.accent,
                                      ),
                                    );
                                  }
                                },
                        icon:
                            isSaving
                                ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                : const Icon(Icons.check_rounded),
                        label: Text(
                          isSaving ? 'جاري الحفظ...' : 'تأكيد الإسناد',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    notesController.dispose();
  }

  Widget _buildSelectorChip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.chipActive : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.chipActive : AppColors.cardBorder,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRaciChoiceChip({
    required String code,
    required String label,
    required String value,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : AppColors.cardBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              code,
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: selected ? Colors.white : color,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.currentTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 64,
          leadingWidth: 66,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: IconThemeData(color: AppColors.textPrimary),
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
                          Icon(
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
                              color: AppColors.textSecondary,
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
                        backgroundColor: AppColors.surface,
                        onRefresh: _loadOrganizationData,
                        child: _buildDepartmentsTab(),
                      ),
                      RefreshIndicator(
                        color: AppColors.royalBlue,
                        backgroundColor: AppColors.surface,
                        onRefresh: _loadOrganizationData,
                        child: _buildRaciTab(),
                      ),
                      RefreshIndicator(
                        color: AppColors.royalBlue,
                        backgroundColor: AppColors.surface,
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
    // Backend 2026-12-14: Teams management (create/edit/members) is GeneralManager-only
    final canManageTeams =
        user != null && (user.isAdmin || user.isGeneralManager);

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
              if (canManageTeams) ...[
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
            ],
          ),
          const SizedBox(height: 14),
        ],
        Text(
          'شجرة الإدارات والأقسام (${_departments.length}):',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        if (_departments.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Column(
              children: [
                Icon(
                  Icons.account_tree_outlined,
                  size: 48,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: 8),
                Text(
                  'لا توجد أقسام مسجلة على الخادم حالياً.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    color: AppColors.textSecondary,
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
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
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
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'المسؤول: $lead • الأعضاء: $count',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (canManage && deptId.isNotEmpty) ...[
                          IconButton(
                            tooltip: 'تسكين / أعضاء القسم',
                            icon: Icon(
                              Icons.people_outline_rounded,
                              size: 20,
                              color: AppColors.primaryText,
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
                              icon: Icon(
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
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        if (_teams.isEmpty)
          Text(
            'لا توجد فرق مسجلة حالياً.',
            style: GoogleFonts.cairo(
              fontSize: 12,
              color: AppColors.textSecondary,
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
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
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
                            canManage: canManageTeams,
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
                          child: Icon(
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
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'القسم: $deptName • الأعضاء: $count',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (canManageTeams && teamId.isNotEmpty) ...[
                          IconButton(
                            tooltip: 'تسكين / أعضاء الفريق',
                            icon: Icon(
                              Icons.person_add_alt_1_outlined,
                              size: 20,
                              color: AppColors.emerald,
                            ),
                            onPressed:
                                () => _showOrgMembersSheet(
                                  entityId: teamId,
                                  title: '$deptName - $name',
                                  isTeam: true,
                                  canManage: canManageTeams,
                                ),
                          ),
                          if (user.canDelete)
                            IconButton(
                              tooltip: 'حذف الفريق',
                              icon: Icon(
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
            backgroundColor: AppColors.surface,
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
                  backgroundColor: AppColors.surface,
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
                  backgroundColor: AppColors.surface,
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
      backgroundColor: AppColors.surface,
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
                        color: AppColors.primaryText,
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
                          color: AppColors.textSecondary,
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
                              child: Icon(
                                Icons.person_rounded,
                                size: 16,
                                color: AppColors.primaryText,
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
                                      icon: Icon(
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
                                      backgroundColor: AppColors.surface,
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
    final user = context.watch<AuthCubit>().currentUser;
    final canManageRaci =
        user != null &&
        (user.isAdmin || user.isGeneralManager || user.isProjectManager);

    final activeResources =
        _raciResourceType == 'Project' ? _raciProjects : _raciSites;

    final responsible =
        (_raciMatrix?['responsible'] as List?)?.whereType<Map>().toList() ?? [];
    final accountable =
        (_raciMatrix?['accountable'] as List?)?.whereType<Map>().toList() ?? [];
    final consulted =
        (_raciMatrix?['consulted'] as List?)?.whereType<Map>().toList() ?? [];
    final informed =
        (_raciMatrix?['informed'] as List?)?.whereType<Map>().toList() ?? [];
    final totalCount =
        responsible.length +
        accountable.length +
        consulted.length +
        informed.length;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // RACI Legend Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          decoration: appleGlassCard(radius: 18),
          child: Row(
            children: [
              Expanded(
                child: _buildRaciBadge(
                  'R',
                  'Responsible',
                  'المسؤول المباشر',
                  AppColors.primary,
                ),
              ),
              Expanded(
                child: _buildRaciBadge(
                  'A',
                  'Accountable',
                  'المعتمد النهائي',
                  AppColors.accent,
                ),
              ),
              Expanded(
                child: _buildRaciBadge(
                  'C',
                  'Consulted',
                  'المستشار الفني',
                  AppColors.amber,
                ),
              ),
              Expanded(
                child: _buildRaciBadge(
                  'I',
                  'Informed',
                  'المطّلع إدارياً',
                  AppColors.emerald,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Scope Selector Card (Project vs Site + Resource Dropdown + Add CTA)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: appleGlassCard(radius: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildSelectorChip(
                      label: 'المشاريع (${_raciProjects.length})',
                      icon: Icons.business_center_outlined,
                      selected: _raciResourceType == 'Project',
                      onTap: () {
                        if (_raciResourceType == 'Project') return;
                        setState(() {
                          _raciResourceType = 'Project';
                          _selectedRaciResourceId =
                              _raciProjects.isNotEmpty
                                  ? _raciProjects.first['id']?.toString()
                                  : null;
                          _raciMatrix = null;
                        });
                        _loadRaciMatrix();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildSelectorChip(
                      label: 'المواقع (${_raciSites.length})',
                      icon: Icons.location_on_outlined,
                      selected: _raciResourceType == 'Site',
                      onTap: () {
                        if (_raciResourceType == 'Site') return;
                        setState(() {
                          _raciResourceType = 'Site';
                          _selectedRaciResourceId =
                              _raciSites.isNotEmpty
                                  ? _raciSites.first['id']?.toString()
                                  : null;
                          _raciMatrix = null;
                        });
                        _loadRaciMatrix();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (activeResources.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Text(
                    _raciResourceType == 'Project'
                        ? 'لا توجد مشاريع متاحة لعرض مصفوفة RACI لها.'
                        : 'لا توجد مواقع متاحة لعرض مصفوفة RACI لها.',
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  value: _selectedRaciResourceId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText:
                        _raciResourceType == 'Project'
                            ? 'اختر المشروع'
                            : 'اختر الموقع',
                    labelStyle: GoogleFonts.cairo(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                  items:
                      activeResources.map((item) {
                        final id = item['id']?.toString() ?? '';
                        final name =
                            (item['name'] ??
                                    item['projectName'] ??
                                    item['siteName'] ??
                                    'بدون اسم')
                                .toString();
                        final code = item['code']?.toString();
                        return DropdownMenuItem<String>(
                          value: id,
                          child: Text(
                            code != null && code.isNotEmpty
                                ? '$name ($code)'
                                : name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        );
                      }).toList(),
                  onChanged: (val) {
                    if (val == null || val == _selectedRaciResourceId) return;
                    setState(() => _selectedRaciResourceId = val);
                    _loadRaciMatrix();
                  },
                ),
              if (canManageRaci && _selectedRaciResourceId != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: _showAssignRaciSheet,
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                    label: Text(
                      'إسناد مسؤولية RACI جديدة',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: Text(
                'مصفوفة الصلاحيات والمسؤوليات ($totalCount):',
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (_selectedRaciResourceId != null)
              IconButton(
                onPressed: _loadRaciMatrix,
                tooltip: 'تحديث المصفوفة',
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 20,
                  color: AppColors.primaryText,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        if (_isLoadingRaci)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          )
        else if (_raciError != null)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: appleGlassCard(radius: 18),
            child: Column(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 40,
                  color: AppColors.accent,
                ),
                const SizedBox(height: 10),
                Text(
                  _raciError!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: _loadRaciMatrix,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text('إعادة المحاولة', style: GoogleFonts.cairo()),
                ),
              ],
            ),
          )
        else if (_selectedRaciResourceId == null)
          MtiEmptyState(
            icon: Icons.grid_view_rounded,
            title: 'اختر مشروعاً أو موقعاً',
            subtitle: 'حدد المشروع أو الموقع من القائمة أعلاه لعرض مصفوفة RACI.',
          )
        else ...[
          _buildRaciQuadrantCard(
            letter: 'R',
            title: 'المسؤول المباشر (Responsible)',
            subtitle: 'المنفذون الفعليون للعمل والمهام',
            color: AppColors.primary,
            items: responsible,
            canDelete: canManageRaci,
          ),
          _buildRaciQuadrantCard(
            letter: 'A',
            title: 'المعتمد النهائي (Accountable)',
            subtitle: 'صاحب القرار النهائي والمساءلة',
            color: AppColors.accent,
            items: accountable,
            canDelete: canManageRaci,
          ),
          _buildRaciQuadrantCard(
            letter: 'C',
            title: 'المستشار الفني (Consulted)',
            subtitle: 'الخبراء المستشارون قبل اتخاذ القرار',
            color: AppColors.amber,
            items: consulted,
            canDelete: canManageRaci,
          ),
          _buildRaciQuadrantCard(
            letter: 'I',
            title: 'المطّلع إدارياً (Informed)',
            subtitle: 'الجهات المبلّغة بالتحديثات والتقدم',
            color: AppColors.emerald,
            items: informed,
            canDelete: canManageRaci,
          ),
        ],
      ],
    );
  }

  Widget _buildRaciQuadrantCard({
    required String letter,
    required String title,
    required String subtitle,
    required Color color,
    required List<Map> items,
    required bool canDelete,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: appleGlassCard(radius: 18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    letter,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.cairo(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${items.length}',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'لا يوجد أعضاء أو فرق مسندة لهذا الدور حالياً.',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              )
            else
              ...items.map((entry) {
                final id = entry['id']?.toString() ?? '';
                final isTeam =
                    entry['teamId'] != null &&
                    (entry['userId'] == null ||
                        entry['userName'] == null);
                final assigneeName =
                    isTeam
                        ? (entry['teamName'] ?? 'فريق عمل').toString()
                        : (entry['userName'] ??
                                entry['userEmail'] ??
                                'موظف')
                            .toString();
                final notes = entry['notes']?.toString();
                final assignedBy = entry['assignedByName']?.toString();

                return Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardEdge),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: color.withValues(alpha: 0.14),
                        child: Icon(
                          isTeam
                              ? Icons.groups_rounded
                              : Icons.person_rounded,
                          size: 16,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    assigneeName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  child: Text(
                                    isTeam ? 'فريق' : 'موظف',
                                    style: GoogleFonts.cairo(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (notes != null && notes.trim().isNotEmpty)
                              Text(
                                notes,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            if (assignedBy != null && assignedBy.isNotEmpty)
                              Text(
                                'بواسطة: $assignedBy',
                                style: GoogleFonts.cairo(
                                  fontSize: 10.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (canDelete && id.isNotEmpty)
                        IconButton(
                          tooltip: 'إنهاء المسؤولية',
                          onPressed:
                              () => _removeRaciResponsibility(id, assigneeName),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: AppColors.accent,
                          ),
                        ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildRaciBadge(String letter, String code, String desc, Color color) {
    return Column(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: color.withValues(alpha: 0.14),
          child: Text(
            letter,
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w800,
              color: color,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          code,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        Text(
          desc,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.cairo(
            fontSize: 9,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  int _toInt(dynamic value) => int.tryParse((value ?? 0).toString()) ?? 0;

  Widget _buildWorkloadTab() {
    final activeList =
        _workloadMode == 'users'
            ? _userWorkloads
            : _workloadMode == 'teams'
            ? _teamWorkloads
            : _projectWorkloads;

    int totalOpen = 0;
    int totalOverdue = 0;
    int totalCompleted = 0;
    for (final raw in activeList.whereType<Map>()) {
      totalOpen += _toInt(raw['openTasksCount']);
      totalOverdue += _toInt(raw['overdueTasksCount']);
      totalCompleted += _toInt(raw['completedTasksCount']);
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // 3-Way Mode Switcher (Users / Teams / Projects)
        Row(
          children: [
            Expanded(
              child: _buildSelectorChip(
                label: 'الأفراد (${_userWorkloads.length})',
                icon: Icons.person_outline_rounded,
                selected: _workloadMode == 'users',
                onTap: () => setState(() => _workloadMode = 'users'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSelectorChip(
                label: 'الفرق (${_teamWorkloads.length})',
                icon: Icons.groups_outlined,
                selected: _workloadMode == 'teams',
                onTap: () => setState(() => _workloadMode = 'teams'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSelectorChip(
                label: 'المشاريع (${_projectWorkloads.length})',
                icon: Icons.business_center_outlined,
                selected: _workloadMode == 'projects',
                onTap: () => setState(() => _workloadMode = 'projects'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Summary KPI Strip
        Row(
          children: [
            Expanded(
              child: _buildWorkloadKpiCard(
                label: 'مهام مفتوحة',
                value: '$totalOpen',
                color: AppColors.primary,
                icon: Icons.pending_actions_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildWorkloadKpiCard(
                label: 'مهام متأخرة',
                value: '$totalOverdue',
                color: AppColors.accent,
                icon: Icons.warning_amber_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildWorkloadKpiCard(
                label: 'مكتملة',
                value: '$totalCompleted',
                color: AppColors.emerald,
                icon: Icons.check_circle_outline_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (activeList.isEmpty)
          MtiEmptyState(
            icon: Icons.groups_outlined,
            title: 'لا توجد بيانات أحمال',
            subtitle:
                _workloadMode == 'users'
                    ? 'لا توجد بيانات أحمال للأفراد حالياً.'
                    : _workloadMode == 'teams'
                    ? 'لا توجد فرق عمل نشطة مسجلة حالياً.'
                    : 'لا توجد مشاريع نشطة مسجلة حالياً.',
          )
        else if (_workloadMode == 'users')
          ..._userWorkloads.whereType<Map>().map(_buildUserWorkloadCard)
        else if (_workloadMode == 'teams')
          ..._teamWorkloads.whereType<Map>().map(_buildTeamWorkloadCard)
        else
          ..._projectWorkloads.whereType<Map>().map(_buildProjectWorkloadCard),
      ],
    );
  }

  Widget _buildWorkloadKpiCard({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: appleGlassCard(radius: 16),
      child: Column(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkloadMiniStat(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $count',
        style: GoogleFonts.cairo(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _buildUserWorkloadCard(Map wl) {
    final name = (wl['userName'] ?? 'موظف').toString();
    final jobTitle = (wl['jobTitle'] ?? wl['departmentName'] ?? '').toString();
    final projectsCount = _toInt(wl['activeProjectsCount']);
    final sitesCount = _toInt(wl['activeSitesCount']);
    final openTasks = _toInt(wl['openTasksCount']);
    final overdueTasks = _toInt(wl['overdueTasksCount']);
    final upcomingTasks = _toInt(wl['upcomingDeadlinesCount']);
    final completedTasks = _toInt(wl['completedTasksCount']);

    final loadScore = ((openTasks + overdueTasks * 1.5) / 10.0).clamp(0.0, 1.0);
    final isHigh = overdueTasks > 0 || loadScore >= 0.75;
    final isBalanced = !isHigh && loadScore >= 0.35;
    final statusColor =
        isHigh
            ? AppColors.accent
            : (isBalanced ? AppColors.primary : AppColors.emerald);
    final statusText =
        overdueTasks > 0
            ? 'مهام متأخرة'
            : (isHigh
                ? 'ضغط مرتفع'
                : (isBalanced ? 'حمل متوازن' : 'حمل منخفض'));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: appleGlassCard(radius: 18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: statusColor.withValues(alpha: 0.12),
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'U',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (jobTitle.isNotEmpty)
                        Text(
                          jobTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                MtiStatusBadge(label: statusText, color: statusColor),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _buildWorkloadMiniStat('مفتوحة', openTasks, AppColors.primary),
                if (overdueTasks > 0)
                  _buildWorkloadMiniStat(
                    'متأخرة',
                    overdueTasks,
                    AppColors.accent,
                  ),
                if (upcomingTasks > 0)
                  _buildWorkloadMiniStat(
                    'قريبة',
                    upcomingTasks,
                    AppColors.amber,
                  ),
                _buildWorkloadMiniStat(
                  'مكتملة',
                  completedTasks,
                  AppColors.emerald,
                ),
                _buildWorkloadMiniStat(
                  'مشاريع',
                  projectsCount,
                  AppColors.textSecondary,
                ),
                if (sitesCount > 0)
                  _buildWorkloadMiniStat(
                    'مواقع',
                    sitesCount,
                    AppColors.textSecondary,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: loadScore,
                backgroundColor: AppColors.cardEdge,
                valueColor: AlwaysStoppedAnimation(statusColor),
                minHeight: 6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamWorkloadCard(Map wl) {
    final name = (wl['teamName'] ?? 'فريق').toString();
    final code = (wl['teamCode'] ?? '').toString();
    final manager = (wl['managerName'] ?? '').toString();
    final membersCount = _toInt(wl['membersCount']);
    final projectsCount = _toInt(wl['activeProjectsCount']);
    final sitesCount = _toInt(wl['activeSitesCount']);
    final openTasks = _toInt(wl['openTasksCount']);
    final overdueTasks = _toInt(wl['overdueTasksCount']);
    final completedTasks = _toInt(wl['completedTasksCount']);

    final capacity = (membersCount > 0 ? membersCount * 5 : 10).toDouble();
    final loadScore = ((openTasks + overdueTasks * 1.5) / capacity).clamp(
      0.0,
      1.0,
    );
    final isHigh = overdueTasks > 0 || loadScore >= 0.75;
    final statusColor =
        isHigh
            ? AppColors.accent
            : (loadScore >= 0.35 ? AppColors.primary : AppColors.emerald);
    final statusText =
        overdueTasks > 0
            ? 'يوجد تأخير'
            : (isHigh ? 'ضغط مرتفع' : 'متوازن');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: appleGlassCard(radius: 18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.groups_rounded,
                    color: AppColors.primaryText,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        code.isNotEmpty ? '$name ($code)' : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        manager.isNotEmpty
                            ? 'المدير: $manager • $membersCount أعضاء'
                            : '$membersCount أعضاء في الفريق',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                MtiStatusBadge(label: statusText, color: statusColor),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _buildWorkloadMiniStat('مفتوحة', openTasks, AppColors.primary),
                if (overdueTasks > 0)
                  _buildWorkloadMiniStat(
                    'متأخرة',
                    overdueTasks,
                    AppColors.accent,
                  ),
                _buildWorkloadMiniStat(
                  'مكتملة',
                  completedTasks,
                  AppColors.emerald,
                ),
                _buildWorkloadMiniStat(
                  'مشاريع',
                  projectsCount,
                  AppColors.textSecondary,
                ),
                if (sitesCount > 0)
                  _buildWorkloadMiniStat(
                    'مواقع',
                    sitesCount,
                    AppColors.textSecondary,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: loadScore,
                backgroundColor: AppColors.cardEdge,
                valueColor: AlwaysStoppedAnimation(statusColor),
                minHeight: 6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectWorkloadCard(Map wl) {
    final name = (wl['projectName'] ?? 'مشروع').toString();
    final code = (wl['projectCode'] ?? '').toString();
    final membersCount = _toInt(wl['totalMembersCount']);
    final teamsCount = _toInt(wl['totalTeamsCount']);
    final totalTasks = _toInt(wl['totalTasksCount']);
    final openTasks = _toInt(wl['openTasksCount']);
    final overdueTasks = _toInt(wl['overdueTasksCount']);
    final completedTasks = _toInt(wl['completedTasksCount']);

    final progress =
        totalTasks > 0 ? (completedTasks / totalTasks).clamp(0.0, 1.0) : 0.0;
    final progressPct = (progress * 100).round();
    final statusColor =
        overdueTasks > 0
            ? AppColors.accent
            : (progress >= 0.8 ? AppColors.emerald : AppColors.primary);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: appleGlassCard(radius: 18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.business_center_rounded,
                    color: statusColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        code.isNotEmpty ? '$name ($code)' : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '$membersCount أعضاء • $teamsCount فرق • إجمالي المهام: $totalTasks',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                MtiStatusBadge(label: '$progressPct% إنجاز', color: statusColor),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _buildWorkloadMiniStat('مفتوحة', openTasks, AppColors.primary),
                if (overdueTasks > 0)
                  _buildWorkloadMiniStat(
                    'متأخرة',
                    overdueTasks,
                    AppColors.accent,
                  ),
                _buildWorkloadMiniStat(
                  'مكتملة',
                  completedTasks,
                  AppColors.emerald,
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: AppColors.cardEdge,
                valueColor: AlwaysStoppedAnimation(statusColor),
                minHeight: 6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
