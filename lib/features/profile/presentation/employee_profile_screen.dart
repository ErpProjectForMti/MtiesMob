import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          emp.fullName,
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      body:
          _isLoading
              ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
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
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.cardBorder),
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
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      emp.isActive
                                          ? AppColors.emerald
                                          : AppColors.textMuted,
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
                              color: AppColors.textMuted,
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
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.black87,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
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
                                    side: const BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.mail_outline_rounded,
                                    size: 16,
                                    color: AppColors.textPrimary,
                                  ),
                                  label: Text(
                                    'مراسلة',
                                    style: GoogleFonts.cairo(
                                      color: AppColors.textPrimary,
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
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withValues(alpha: 0.12),
                            AppColors.card,
                          ],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.history_toggle_off_rounded,
                                color: AppColors.primary,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'مدة الخدمة بالشركة (محسوبة بدقة):',
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  color: AppColors.primary,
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
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Divider(
                            height: 14,
                            color: AppColors.cardBorder,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'كود الموظف:',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              Text(
                                emp.employeeCode,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                              Text(
                                'تاريخ الالتحاق:',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              Text(
                                startDateFormatted,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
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
                        color: AppColors.textPrimary,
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
                        color: AppColors.textPrimary,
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
                          color: AppColors.textPrimary,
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
                                      style: GoogleFonts.cairo(fontSize: 11),
                                    ),
                                    backgroundColor: AppColors.card,
                                    side: const BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                )
                                .toList(),
                      ),
                    ],
                  ],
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
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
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
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              item.isCurrent
                  ? AppColors.primary.withValues(alpha: 0.5)
                  : AppColors.cardBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color:
                  item.isCurrent
                      ? AppColors.primary.withValues(alpha: 0.2)
                      : AppColors.surface,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              item.period,
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: item.isCurrent ? AppColors.primary : AppColors.textMuted,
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
                            ? AppColors.primary
                            : AppColors.textPrimary,
                  ),
                ),
                Text(
                  item.department,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textMuted,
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
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Text(
            label,
            style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted),
          ),
          const Spacer(),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
