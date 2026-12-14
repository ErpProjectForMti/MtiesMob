import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/storage/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../data/profile_models.dart';
import '../data/profile_repository.dart';
import 'employee_profile_screen.dart';

class PeopleDirectoryScreen extends StatefulWidget {
  const PeopleDirectoryScreen({super.key});

  @override
  State<PeopleDirectoryScreen> createState() => _PeopleDirectoryScreenState();
}

class _PeopleDirectoryScreenState extends State<PeopleDirectoryScreen> {
  final ProfileRepository _repository = ProfileRepository();
  final TextEditingController _searchController = TextEditingController();

  List<EmployeeSummaryModel> _employees = [];
  bool _isLoading = true;
  String _selectedRole = 'all';

  final List<Map<String, String>> _roleFilters = [
    {'key': 'all', 'label': 'كافة الزملاء'},
    {'key': 'Engineer', 'label': 'مهندسو المواقع'},
    {'key': 'ProjectManager', 'label': 'مدراء المشاريع'},
    {'key': 'TechnicalOffice', 'label': 'المكتب الفني'},
    {'key': 'Admin', 'label': 'إدارة النظام'},
    {'key': 'Accounting', 'label': 'الحسابات والمالية'},
    {'key': 'HR', 'label': 'الموارد البشرية'},
  ];

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadEmployees() async {
    setState(() => _isLoading = true);
    final results = await _repository.getEmployees(
      search: _searchController.text.trim(),
      role: _selectedRole,
    );
    if (mounted) {
      setState(() {
        _employees = results;
        _isLoading = false;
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
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: const IconThemeData(color: AppColors.textPrimary),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'دليل الزملاء وفريق العمل',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'شبكة المهندسين والإداريين بشركة MTI',
                style: GoogleFonts.cairo(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث القائمة',
              icon: const Icon(Icons.refresh_rounded, color: AppColors.textPrimary),
              onPressed: _loadEmployees,
            ),
            const HelpAppBarAction(topicId: 'directory_overview'),
            const SizedBox(width: 10),
          ],
        ),
        body: CorporateGlassBackground(
          child: Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => _loadEmployees(),
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: 'ابحث بالاسم، كود الموظف، البريد، أو التخصص...',
                    hintStyle: GoogleFonts.cairo(
                      fontSize: 12,
                      color: const Color(0xFF94A3B8),
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.royalBlue,
                      size: 20,
                    ),
                    suffixIcon:
                        _searchController.text.isNotEmpty
                            ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                _loadEmployees();
                              },
                            )
                            : null,
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.85),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.95),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.95),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.royalBlue,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),

              // Role Filter Chips
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _roleFilters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final filter = _roleFilters[index];
                    final isSelected = _selectedRole == filter['key'];
                    return ChoiceChip(
                      label: Text(
                        filter['label']!,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          color:
                              isSelected
                                  ? Colors.white
                                  : const Color(0xFF334155),
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppColors.royalBlue,
                      backgroundColor: Colors.white.withValues(alpha: 0.8),
                      side: BorderSide(
                        color:
                            isSelected
                                ? AppColors.royalBlue
                                : Colors.white.withValues(alpha: 0.95),
                      ),
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _selectedRole = filter['key']!);
                          _loadEmployees();
                        }
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),

              // Results count
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'إجمالي الزملاء المتاحين: ${_employees.length}',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'بيانات موثقة من قاعدة البيانات الرسمية',
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        color: AppColors.emerald,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 12,
                color: const Color(0xFFE2E8F0).withValues(alpha: 0.8),
              ),

              // Employee Cards List
              Expanded(
                child:
                    _isLoading
                        ? const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.royalBlue,
                          ),
                        )
                        : _employees.isEmpty
                        ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.person_search_rounded,
                                size: 54,
                                color: Color(0xFF94A3B8),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'لم يتم العثور على موظفين يطابقون معايير البحث.',
                                style: GoogleFonts.cairo(
                                  fontSize: 13,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        )
                        : RefreshIndicator(
                          onRefresh: _loadEmployees,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            itemCount: _employees.length,
                            itemBuilder: (context, index) {
                              final emp = _employees[index];
                              return _buildEmployeeCard(context, emp);
                            },
                          ),
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmployeeCard(BuildContext context, EmployeeSummaryModel emp) {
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EmployeeProfileScreen(employee: emp),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Avatar with active badge
                    Stack(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child:
                                emp.profilePictureUrl != null &&
                                        emp.profilePictureUrl!.isNotEmpty
                                    ? CachedNetworkImage(
                                      imageUrl: emp.profilePictureUrl!,
                                      httpHeaders: StorageService.authHeaders,
                                      fit: BoxFit.cover,
                                      errorWidget:
                                          (_, __, ___) =>
                                              _buildAvatarPlaceholder(
                                                emp.fullName,
                                              ),
                                    )
                                    : _buildAvatarPlaceholder(emp.fullName),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              color:
                                  emp.isActive
                                      ? AppColors.emerald
                                      : Colors.grey,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),

                    // Name & Job Title
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  emp.fullName,
                                  style: GoogleFonts.cairo(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0F172A),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.royalBlue.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: AppColors.royalBlue.withValues(
                                      alpha: 0.2,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  emp.employeeCode,
                                  style: GoogleFonts.outfit(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.royalBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            emp.jobTitle,
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.secondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${emp.departmentName} • ${emp.companyName}',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: const Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: Color(0xFF94A3B8),
                    ),
                  ],
                ),
                Divider(
                  height: 18,
                  color: const Color(0xFFE2E8F0).withValues(alpha: 0.8),
                ),

                // Dynamic Employment Duration Chip
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.history_rounded,
                            size: 15,
                            color: AppColors.royalBlue,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'الخبرة: ',
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF334155),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (emp.phoneNumber != null &&
                        emp.phoneNumber!.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        emp.phoneNumber!,
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarPlaceholder(String name) {
    return Container(
      color: AppColors.card,
      child: Center(
        child: Text(
          name.isNotEmpty ? name.characters.first : 'M',
          style: GoogleFonts.cairo(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
