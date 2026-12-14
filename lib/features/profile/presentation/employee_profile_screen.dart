import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/storage/storage_service.dart';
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
    final p = _detailedProfile;
    final emp = widget.employee;
    final fullName =
        p?.fullName.isNotEmpty == true ? p!.fullName : emp.fullName;
    final jobTitle =
        (p?.jobTitle != null && p!.jobTitle!.isNotEmpty)
            ? p.jobTitle!
            : emp.jobTitle;
    final departmentName =
        (p?.departmentName != null && p!.departmentName.isNotEmpty)
            ? p.departmentName
            : emp.departmentName;
    final companyName =
        (p?.companyName != null && p!.companyName.isNotEmpty)
            ? p.companyName
            : emp.companyName;
    final employeeCode =
        (p?.employeeCode != null && p!.employeeCode.isNotEmpty)
            ? p.employeeCode
            : emp.employeeCode;
    final phoneNumber =
        (p?.phoneNumber != null && p!.phoneNumber!.isNotEmpty)
            ? p.phoneNumber
            : emp.phoneNumber;
    final email =
        (p?.email != null && p!.email.isNotEmpty) ? p.email : emp.email;
    final profilePictureUrl =
        (p?.profilePictureUrl != null && p!.profilePictureUrl!.isNotEmpty)
            ? p.profilePictureUrl
            : emp.profilePictureUrl;
    final employmentDuration =
        p?.formattedEmploymentDurationArabic ??
        emp.formattedEmploymentDurationArabic;
    final startDate = p?.employmentStartDate ?? emp.employmentStartDate;
    final startDateFormatted = DateFormat('yyyy/MM/dd').format(startDate);
    final roles = (p?.roles.isNotEmpty == true) ? p!.roles : emp.roles;

    // Section 15: Employment History Timeline Items
    final historyItems =
        (p?.employmentHistories.isNotEmpty == true)
            ? p!.employmentHistories
            : const [
              EmploymentHistoryItem(
                period: '2026 - الحالي',
                roleTitle: 'مهندس نظم أمنية أول ومسؤول المواقع',
                department: 'إدارة المشروعات والعمليات الهندسية',
                description:
                    'الإشراف على توريد وبرمجة أنظمة التيار الخفيف والمراقبة بمشاريع الشركة.',
                isCurrent: true,
              ),
            ];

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
          title: Text(
            fullName,
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 19,
              color: AppColors.textPrimary,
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
                  : RefreshIndicator(
                    color: AppColors.royalBlue,
                    backgroundColor: Colors.white,
                    onRefresh: _loadFullDetails,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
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
                                        profilePictureUrl != null &&
                                                profilePictureUrl.isNotEmpty
                                            ? CachedNetworkImage(
                                              imageUrl: profilePictureUrl,
                                              httpHeaders:
                                                  StorageService.authHeaders,
                                              fit: BoxFit.cover,
                                              errorWidget:
                                                  (_, __, ___) =>
                                                      _buildAvatarPlaceholder(
                                                        fullName,
                                                      ),
                                            )
                                            : _buildAvatarPlaceholder(fullName),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      fullName,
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
                                  jobTitle,
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    color: AppColors.secondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '$departmentName • $companyName',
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
                                    if (phoneNumber != null &&
                                        phoneNumber.isNotEmpty)
                                      ElevatedButton.icon(
                                        onPressed: () => _makeCall(phoneNumber),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.royalBlue,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 10,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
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
                                    if (email != null && email.isNotEmpty)
                                      OutlinedButton.icon(
                                        onPressed: () => _sendEmail(email),
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: Colors.white
                                              .withValues(alpha: 0.8),
                                          side: const BorderSide(
                                            color: AppColors.royalBlue,
                                          ),
                                          foregroundColor: AppColors.royalBlue,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 10,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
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
                                  employmentDuration,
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
                                              employeeCode,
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
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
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

                          // Bio Card (if provided)
                          if (p?.bio != null && p!.bio!.trim().isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.88),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.95),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.info_outline_rounded,
                                        color: AppColors.royalBlue,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'النبذة التعريفية (Bio):',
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
                                    p.bio!,
                                    style: GoogleFonts.cairo(
                                      fontSize: 13,
                                      height: 1.5,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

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
                          ...historyItems.map(
                            (item) => _buildTimelineTile(item),
                          ),

                          // Assigned Projects
                          if (p != null &&
                              p.assignedProjectItems.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(
                              'المشاريع المسندة حالياً:',
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children:
                                  p.assignedProjectItems
                                      .map(
                                        (pr) => Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.85,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: AppColors.royalBlue
                                                  .withValues(alpha: 0.25),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.apartment_rounded,
                                                size: 15,
                                                color: AppColors.royalBlue,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                pr.name,
                                                style: GoogleFonts.cairo(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: const Color(
                                                    0xFF0F172A,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                      .toList(),
                            ),
                          ],

                          // Assigned Sites
                          if (p != null && p.assignedSiteItems.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(
                              'المواقع والعمليات المسندة:',
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children:
                                  p.assignedSiteItems
                                      .map(
                                        (st) => Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.85,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: AppColors.secondary
                                                  .withValues(alpha: 0.25),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.location_on_rounded,
                                                size: 15,
                                                color: AppColors.secondary,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                st.name,
                                                style: GoogleFonts.cairo(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: const Color(
                                                    0xFF0F172A,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                      .toList(),
                            ),
                          ],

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
                            email ?? 'غير محدد',
                          ),
                          _buildDetailTile(
                            Icons.phone_outlined,
                            'رقم الموبايل',
                            phoneNumber ?? 'غير محدد',
                          ),
                          _buildDetailTile(
                            Icons.admin_panel_settings_outlined,
                            'الأدوار المعتمدة',
                            roles.join(', '),
                          ),

                          if (p != null && p.skills.isNotEmpty) ...[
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
                                  p.skills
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

                          if (p != null && p.specializations.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(
                              'التخصصات الدقيقة:',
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
                                  p.specializations
                                      .map(
                                        (spec) => Chip(
                                          label: Text(
                                            spec,
                                            style: GoogleFonts.cairo(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.secondary,
                                            ),
                                          ),
                                          backgroundColor: Colors.white
                                              .withValues(alpha: 0.85),
                                          side: BorderSide(
                                            color: AppColors.secondary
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
