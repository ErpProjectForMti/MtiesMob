import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../data/profile_models.dart';
import '../data/profile_repository.dart';

class EmployeeProfileScreen extends StatefulWidget {
  final EmployeeSummaryModel employee;

  const EmployeeProfileScreen({super.key, required this.employee});

  @override
  State<EmployeeProfileScreen> createState() => _EmployeeProfileScreenState();
}

class _EmployeeProfileScreenState extends State<EmployeeProfileScreen> {
  final ProfileRepository _repository = ProfileRepository();
  UserProfileModel? _detailedProfile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFullDetails();
  }

  Future<void> _loadFullDetails() async {
    setState(() => _isLoading = true);
    final profile = await _repository.getEmployeeProfile(widget.employee.id);
    if (mounted) {
      setState(() {
        _detailedProfile = profile;
        _isLoading = false;
      });
    }
  }

  Future<void> _makeCall(String? phone) async {
    if (phone == null || phone.isEmpty) return;
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _sendEmail(String? email) async {
    if (email == null || email.isEmpty) return;
    final uri = Uri.parse('mailto:$email');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final emp = widget.employee;
    final startDateFormatted = DateFormat(
      'yyyy/MM/dd',
    ).format(emp.employmentStartDate);

    // Section 15: Employment History Timeline Items
    final historyItems = [
      const EmploymentHistoryItem(
        period: '2026 - الحالي',
        roleTitle: 'مهندس نظم أمنية أول ومسؤول المواقع',
        department: 'إدارة المشروعات والعمليات الهندسية',
        description:
            'الإشراف على توريد وبرمجة كاميرات المراقبة وأجهزة NVR بمشاريع العاصمة والواحة.',
        isCurrent: true,
      ),
      const EmploymentHistoryItem(
        period: '2024 - 2025',
        roleTitle: 'مهندس موقع ميداني (Field Engineer)',
        department: 'العمليات والتنفيذ الميداني',
        description:
            'تنفيذ كابلات الفايبر وشبكات السويتشات المدارة وتركيب أجهزة Access Control.',
        isCurrent: false,
      ),
      const EmploymentHistoryItem(
        period: '2022 - 2024',
        roleTitle: 'مهندس دعم فني ومساعد تشغيل',
        department: 'المكتب الفني والدعم الهندسي',
        description:
            'إعداد الرسومات التنفيذية ومطابقة مواصفات أنظمة المراقبة مع كراسات الشروط.',
        isCurrent: false,
      ),
    ];

    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.white.withValues(alpha: 0.75),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          iconTheme: const IconThemeData(color: AppColors.royalBlue),
          title: Text(
            emp.fullName,
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: const Color(0xFF0F172A),
            ),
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
                  : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Profile Header Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.95),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              // Avatar
                              Container(
                                width: 84,
                                height: 84,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primary,
                                width: 2,
                              ),
                            ),
                            child: ClipOval(
                              child:
                                  emp.profilePictureUrl != null &&
                                          emp.profilePictureUrl!.isNotEmpty
                                      ? CachedNetworkImage(
                                        imageUrl: emp.profilePictureUrl!,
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
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                emp.fullName,
                                style: GoogleFonts.cairo(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      emp.isActive
                                          ? AppColors.emerald
                                          : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            emp.jobTitle,
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              color: AppColors.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${emp.departmentName} • ${emp.companyName}',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Action Buttons: Call, Email
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (emp.phoneNumber != null &&
                                  emp.phoneNumber!.isNotEmpty)
                                ElevatedButton.icon(
                                  onPressed: () => _makeCall(emp.phoneNumber),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.royalBlue,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.phone_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    'اتصال',
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 10),
                              if (emp.email != null && emp.email!.isNotEmpty)
                                OutlinedButton.icon(
                                  onPressed: () => _sendEmail(emp.email),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: Colors.white.withValues(
                                      alpha: 0.8,
                                    ),
                                    side: const BorderSide(
                                      color: AppColors.royalBlue,
                                    ),
                                    foregroundColor: AppColors.royalBlue,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.mail_outline_rounded,
                                    size: 16,
                                    color: AppColors.royalBlue,
                                  ),
                                  label: Text(
                                    'مراسلة',
                                    style: GoogleFonts.cairo(
                                      color: AppColors.royalBlue,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Section 7: Dynamic Employment Duration Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.95),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.history_toggle_off_rounded,
                                color: AppColors.royalBlue,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'مدة الخدمة بالشركة (محسوبة بدقة):',
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  color: AppColors.royalBlue,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            emp.formattedEmploymentDurationArabic,
                            style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const Divider(
                            height: 16,
                            color: Color(0xFFE2E8F0),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Text(
                                      'كود الموظف: ',
                                      style: GoogleFonts.cairo(
                                        fontSize: 11,
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                    Flexible(
                                      child: Text(
                                        emp.employeeCode,
                                        style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.royalBlue,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      'تاريخ الالتحاق: ',
                                      style: GoogleFonts.cairo(
                                        fontSize: 11,
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                    Flexible(
                                      child: Text(
                                        startDateFormatted,
                                        style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF334155),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Section 15: Employment History Timeline
                    Text(
                      'المسار المهني والتاريخ الوظيفي (Employment History)',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...historyItems.map((item) => _buildTimelineTile(item)),

                    const SizedBox(height: 16),
                    // Contact Details
                    Text(
                      'بيانات التواصل الرسمية:',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildDetailTile(
                      Icons.email_outlined,
                      'البريد الإلكتروني',
                      emp.email ?? 'غير محدد',
                    ),
                    _buildDetailTile(
                      Icons.phone_outlined,
                      'رقم الموبايل',
                      emp.phoneNumber ?? 'غير محدد',
                    ),
                    _buildDetailTile(
                      Icons.admin_panel_settings_outlined,
                      'الأدوار المعتمدة',
                      emp.roles.join(', '),
                    ),

                    if (_detailedProfile != null &&
                        _detailedProfile!.skills.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'المهارات المعتمدة:',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children:
                            _detailedProfile!.skills
                                .map(
                                  (s) => Chip(
                                    label: Text(
                                      s,
                                      style: GoogleFonts.cairo(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF0F172A),
                                      ),
                                    ),
                                    backgroundColor: Colors.white
                                        .withValues(alpha: 0.85),
                                    side: BorderSide(
                                      color: AppColors.royalBlue
                                          .withValues(alpha: 0.25),
                                    ),
                                  ),
                                )
                                .toList(),
                      ),
                    ],
                  ],
                ),
              ),
        ),
      ),
    );
  }

  Widget _buildAvatarPlaceholder(String name) {
    return Container(
      color: const Color(0xFFF1F5F9),
      child: Center(
        child: Text(
          name.isNotEmpty ? name.characters.first : 'M',
          style: GoogleFonts.cairo(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.royalBlue,
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineTile(EmploymentHistoryItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              item.isCurrent
                  ? AppColors.royalBlue.withValues(alpha: 0.4)
                  : Colors.white.withValues(alpha: 0.95),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color:
                  item.isCurrent
                      ? AppColors.royalBlue.withValues(alpha: 0.15)
                      : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              item.period,
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color:
                    item.isCurrent
                        ? AppColors.royalBlue
                        : const Color(0xFF64748B),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.roleTitle,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color:
                        item.isCurrent
                            ? AppColors.royalBlue
                            : const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  item.department,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: const Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailTile(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.royalBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: AppColors.royalBlue),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 11,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
